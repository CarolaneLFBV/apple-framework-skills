#!/usr/bin/env python3
"""Before/after evals for the skills in this repo.

For each task of a suite, an agent (Claude Code, headless) does the task in a
fresh copy of a small Swift package, once with the suite's skills installed in
the project and once with all skills disabled. Each result is then judged from
the outside:

- build: `swift build` with the installed Xcode (Swift 6 language mode,
  the deployment target set in template/Package.swift);
- checks: regular expressions over the edited Swift sources (comments removed),
  from each task's checks.json;
- triggered: whether the agent loaded one of the suite's skills (with-skill runs).

A run passes when it builds and every check passes.

Usage:
  python3 evals/run.py appkit-whats-new-27 --self-test           # validate the harness
  python3 evals/run.py appkit-whats-new-27 --trials 3            # with vs without
  python3 evals/run.py appkit-whats-new-27 --tasks 01,04 --conditions with

Needs macOS with Xcode 27 (swift build) and the `claude` CLI, signed in.
"""

from __future__ import annotations

import argparse
import datetime as dt
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

EVALS = Path(__file__).resolve().parent
REPO = EVALS.parent
TEMPLATE = EVALS / "template"
SOURCES = Path("Sources/EvalTarget")

# Skills installed for each suite in the "with" condition.
SUITE_SKILLS = {
    "appkit-whats-new-27": ["ui/appkit-whats-new-27", "ui/appkit-specialist"],
    "authentication-services-specialist": ["security-and-identity/authentication-services-specialist"],
    "keychain-cryptokit-specialist": ["security-and-identity/keychain-cryptokit-specialist"],
}

ALLOWED_TOOLS = "Read,Edit,Write,Glob,Grep,Skill"


def strip_comments(source: str) -> str:
    source = re.sub(r"/\*.*?\*/", "", source, flags=re.S)
    return re.sub(r"//[^\n]*", "", source)


def swift_sources(workdir: Path) -> str:
    files = sorted((workdir / SOURCES).rglob("*.swift"))
    return "\n".join(strip_comments(f.read_text(encoding="utf-8")) for f in files)


def run_checks(task: Path, workdir: Path) -> list[dict]:
    spec = json.loads((task / "checks.json").read_text(encoding="utf-8"))
    code = swift_sources(workdir)
    results = []
    for rule in spec.get("must", []):
        ok = re.search(rule["pattern"], code) is not None
        results.append({"kind": "must", "pattern": rule["pattern"], "why": rule["why"], "ok": ok})
    for rule in spec.get("must_not", []):
        ok = re.search(rule["pattern"], code) is None
        results.append({"kind": "must_not", "pattern": rule["pattern"], "why": rule["why"], "ok": ok})
    return results


def build(workdir: Path, timeout: int) -> dict:
    cmd = ["xcrun", "swift", "build"] if shutil.which("xcrun") else ["swift", "build"]
    try:
        proc = subprocess.run(cmd, cwd=workdir, capture_output=True, text=True, timeout=timeout)
    except subprocess.TimeoutExpired:
        return {"ok": False, "log": "build timed out"}
    except FileNotFoundError:
        return {"ok": False, "log": "swift not found (run on macOS with Xcode 27)"}
    log = proc.stdout + proc.stderr
    errors = [line.strip() for line in log.splitlines()
              if "error:" in line and "error: Build failed" not in line and not line.lstrip().startswith("/Applications")]
    errors = list(dict.fromkeys(errors))  # unique, in order
    return {"ok": proc.returncode == 0, "errors": errors[:20], "log": log[-4000:]}


def make_workdir(task: Path, sources_from: str) -> Path:
    workdir = Path(tempfile.mkdtemp(prefix=f"eval-{task.name}-"))
    shutil.copytree(TEMPLATE, workdir, dirs_exist_ok=True)
    if (task / "Package.swift").exists():  # a task can override the package (for example default isolation)
        shutil.copy(task / "Package.swift", workdir / "Package.swift")
    (workdir / SOURCES).mkdir(parents=True, exist_ok=True)
    for f in (task / sources_from).glob("*.swift"):
        shutil.copy(f, workdir / SOURCES / f.name)
    return workdir


def install_skills(suite: str, workdir: Path) -> None:
    target = workdir / ".claude" / "skills"
    target.mkdir(parents=True, exist_ok=True)
    for rel in SUITE_SKILLS[suite]:
        src = REPO / "skills" / rel
        shutil.copytree(src, target / src.name)


def run_agent(task: Path, workdir: Path, condition: str, model: str | None, timeout: int) -> dict:
    prompt = (task / "prompt.md").read_text(encoding="utf-8").strip()
    cmd = [
        "claude", "-p", prompt,
        "--permission-mode", "acceptEdits",
        "--allowedTools", ALLOWED_TOOLS,
        "--output-format", "stream-json", "--verbose",
    ]
    if condition == "without":
        cmd.append("--disable-slash-commands")  # no skills at all
    else:
        cmd += ["--setting-sources", "project"]  # the project's skills, not your own
    if model:
        cmd += ["--model", model]
    try:
        proc = subprocess.run(cmd, cwd=workdir, capture_output=True, text=True, timeout=timeout)
        transcript = proc.stdout
    except subprocess.TimeoutExpired as exc:
        transcript = exc.stdout.decode() if isinstance(exc.stdout, bytes) else (exc.stdout or "")
        return {"ok": False, "triggered": skills_loaded(transcript), "note": "agent timed out"}
    except FileNotFoundError:
        sys.exit("The `claude` CLI isn't installed or isn't on PATH.")
    (workdir / "transcript.jsonl").write_text(transcript, encoding="utf-8")
    error = agent_error(transcript)
    ok = proc.returncode == 0 and error is None
    return {"ok": ok, "triggered": skills_loaded(transcript),
            "note": error or (proc.stderr[-500:] if proc.returncode else "")}


def agent_error(transcript: str) -> str | None:
    """The final result event's error, if the agent run itself failed (sign-in, API)."""
    for line in reversed(transcript.splitlines()):
        try:
            event = json.loads(line)
        except json.JSONDecodeError:
            continue
        if isinstance(event, dict) and event.get("type") == "result":
            return str(event.get("result"))[:300] if event.get("is_error") else None
    return "no result event in the transcript"


def skills_loaded(transcript: str) -> list[str]:
    """Names of skills the agent loaded with the Skill tool (best effort)."""
    names = set()
    for line in transcript.splitlines():
        try:
            event = json.loads(line)
        except json.JSONDecodeError:
            continue
        if not isinstance(event, dict):
            continue
        message = event.get("message")
        content = message.get("content") if isinstance(message, dict) else None
        for block in content if isinstance(content, list) else []:
            if not isinstance(block, dict):
                continue
            if block.get("type") == "tool_use" and block.get("name") == "Skill":
                tool_input = block.get("input") if isinstance(block.get("input"), dict) else {}
                skill = tool_input.get("skill") or tool_input.get("name") or tool_input.get("command")
                if skill:
                    names.add(str(skill))
    return sorted(names)


def judge(task: Path, workdir: Path, build_timeout: int, do_build: bool) -> dict:
    checks = run_checks(task, workdir)
    built = build(workdir, build_timeout) if do_build else {"ok": True, "skipped": True}
    return {"checks": checks, "build": built,
            "pass": built["ok"] and all(c["ok"] for c in checks)}


def self_test(suite: str, tasks: list[Path], do_build: bool, build_timeout: int) -> int:
    """References must pass; starters must build and fail at least one check."""
    problems = 0
    for task in tasks:
        ref = make_workdir(task, "reference")
        r = judge(task, ref, build_timeout, do_build)
        start = make_workdir(task, "starter")
        s = judge(task, start, build_timeout, do_build)
        failing = [c for c in r["checks"] if not c["ok"]]
        starter_caught = any(not c["ok"] for c in s["checks"])
        status = []
        if failing:
            status.append("reference fails: " + ", ".join(c["why"] for c in failing))
        if not r["build"]["ok"]:
            status.append("reference doesn't build:\n    " + "\n    ".join(r["build"].get("errors") or [r["build"]["log"][-800:]]))
        if not s["build"]["ok"]:
            status.append("starter doesn't build:\n    " + "\n    ".join(s["build"].get("errors") or [s["build"]["log"][-800:]]))
        if not starter_caught:
            status.append("checks don't catch the untouched starter")
        problems += bool(status)
        print(f"{'OK  ' if not status else 'FAIL'} {task.name}")
        for line in status:
            print("    " + line)
        shutil.rmtree(ref, ignore_errors=True)
        shutil.rmtree(start, ignore_errors=True)
    print(f"\n{len(tasks) - problems}/{len(tasks)} tasks ready" + ("" if do_build else " (build skipped)"))
    return 1 if problems else 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("suite", choices=sorted(SUITE_SKILLS))
    parser.add_argument("--self-test", action="store_true", help="validate references, starters and checks")
    parser.add_argument("--tasks", help="comma-separated task prefixes, e.g. 01,04")
    parser.add_argument("--conditions", default="without,with")
    parser.add_argument("--trials", type=int, default=3)
    parser.add_argument("--model", help="model passed to claude --model")
    parser.add_argument("--no-build", action="store_true", help="skip swift build (checks only)")
    parser.add_argument("--keep", action="store_true", help="keep work directories")
    parser.add_argument("--agent-timeout", type=int, default=900)
    parser.add_argument("--build-timeout", type=int, default=600)
    args = parser.parse_args()

    tasks = sorted(p for p in (EVALS / args.suite / "tasks").iterdir() if p.is_dir())
    if args.tasks:
        wanted = args.tasks.split(",")
        tasks = [t for t in tasks if any(t.name.startswith(w) for w in wanted)]

    if args.self_test:
        return self_test(args.suite, tasks, not args.no_build, args.build_timeout)

    conditions = [c.strip() for c in args.conditions.split(",")]
    stamp = dt.datetime.now().strftime("%Y%m%d-%H%M%S")
    out_dir = EVALS / "results" / args.suite / stamp
    out_dir.mkdir(parents=True, exist_ok=True)
    runs = []
    for task in tasks:
        for condition in conditions:
            for trial in range(1, args.trials + 1):
                workdir = make_workdir(task, "starter")
                if condition == "with":
                    install_skills(args.suite, workdir)
                print(f"{task.name} [{condition} #{trial}] … ", end="", flush=True)
                agent = run_agent(task, workdir, condition, args.model, args.agent_timeout)
                if not agent["ok"]:
                    print(f"AGENT ERROR: {agent['note']}")
                    print("Stopping: fix the agent run (is `claude` signed in?) and start again.")
                    shutil.rmtree(workdir, ignore_errors=True)
                    return 2
                verdict = judge(task, workdir, args.build_timeout, not args.no_build)
                run = {"task": task.name, "condition": condition, "trial": trial,
                       "agent": agent, **verdict}
                runs.append(run)
                failed = [c["why"] for c in verdict["checks"] if not c["ok"]]
                if not verdict["build"]["ok"]:
                    failed.insert(0, "build")
                print("pass" if verdict["pass"] else "FAIL: " + "; ".join(failed))
                keep_dir = out_dir / f"{task.name}-{condition}-{trial}"
                shutil.copytree(workdir / SOURCES, keep_dir / "Sources")
                if (workdir / "transcript.jsonl").exists():
                    shutil.copy(workdir / "transcript.jsonl", keep_dir / "transcript.jsonl")
                if not args.keep:
                    shutil.rmtree(workdir, ignore_errors=True)

    (out_dir / "results.json").write_text(json.dumps(runs, indent=2), encoding="utf-8")
    report = summarize(args.suite, runs, conditions)
    (out_dir / "report.md").write_text(report, encoding="utf-8")
    print("\n" + report)
    print(f"Saved to {out_dir.relative_to(REPO)}")
    return 0


def summarize(suite: str, runs: list[dict], conditions: list[str]) -> str:
    def rate(rs: list[dict], key=lambda r: r["pass"]) -> str:
        return f"{sum(1 for r in rs if key(r))}/{len(rs)}" if rs else "–"

    lines = [f"# {suite}: with vs without skills", "",
             "| Task | " + " | ".join(f"Pass ({c})" for c in conditions) + " | Builds (with) | Skill loaded (with) |",
             "| --- | " + " | ".join("---" for _ in conditions) + " | --- | --- |"]
    for task in sorted({r["task"] for r in runs}):
        rs = [r for r in runs if r["task"] == task]
        cells = [rate([r for r in rs if r["condition"] == c]) for c in conditions]
        with_runs = [r for r in rs if r["condition"] == "with"]
        lines.append(f"| {task} | " + " | ".join(cells)
                     + f" | {rate(with_runs, lambda r: r['build']['ok'])}"
                     + f" | {rate(with_runs, lambda r: bool(r['agent']['triggered']))} |")
    totals = [rate([r for r in runs if r["condition"] == c]) for c in conditions]
    lines.append("| **Total** | " + " | ".join(f"**{t}**" for t in totals) + " | | |")
    lines += ["", "Pass = `swift build` succeeds (Swift 6, macOS 26 deployment target) and every check passes."]
    return "\n".join(lines) + "\n"


if __name__ == "__main__":
    sys.exit(main())
