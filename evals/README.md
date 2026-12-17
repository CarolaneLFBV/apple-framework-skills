# Evals

Evals check that a skill actually changes what an agent writes. For each task, an agent does the same job twice in a fresh copy of a small Swift package: once with the suite's skills installed and once with all skills disabled. Each result is then judged from the outside:

- **Build**: `swift build` with Xcode 27, in the Swift 6 language mode, with a macOS 26 deployment target, so macOS 27 APIs must be gated.
- **Checks**: regular expressions over the edited sources (comments removed), from the task's `checks.json`. A check either catches a known pitfall or confirms the documented API.
- **Skill loaded**: whether the agent loaded one of the suite's skills (with-skill runs).

A run passes when it builds and every check passes. Agents vary from run to run, so run several trials.

## Suites

| Suite | Skills installed | Tasks |
| --- | --- | --- |
| `appkit-whats-new-27` | `appkit-whats-new-27`, `appkit-specialist` | 8: refresh controller, custom gesture recognizer, modifier keys in actions, control tracking events, image-only menu items, segmented control as tabs, table row dragging, pasteboard detection |

## Evals also test the skills

A reference solution that doesn't build means the skill told agents to write wrong code. The `authentication-services-specialist` suite caught one that two expert reviews had missed: the skill gave `ASCredentialDataManager.save(password:for:title:anchor:)` the availability of its class, but the method doesn't exist in native macOS apps (only iOS, iPadOS, Mac Catalyst and visionOS). The reference failed with "'save(password:for:title:anchor:)' is unavailable in macOS", and the skill now says to exclude it with `#if` on native macOS.

## Running

Requirements: macOS with Xcode 27, Python 3, and the [Claude Code](https://claude.com/claude-code) CLI, signed in.

```sh
# 1. Validate the harness: references build and pass, starters build and fail a check.
python3 evals/run.py appkit-whats-new-27 --self-test

# 2. Compare with and without the skills (8 tasks × 2 conditions × 3 trials).
python3 evals/run.py appkit-whats-new-27 --trials 3
```

Options: `--tasks 01,04` runs some tasks, `--conditions with` runs one condition, `--model` picks the agent's model, `--no-build` skips the build, and `--keep` keeps the work directories. Results go to `evals/results/<suite>/<timestamp>/`: `report.md`, `results.json`, and each run's sources and transcript.

The agent runs with `--permission-mode acceptEdits` and only the Read, Edit, Write, Glob, Grep and Skill tools, in a temporary directory. The without-skill condition uses `--disable-slash-commands`. The with-skill condition loads the project's settings only (`--setting-sources project`).

## Adding a task

Create `evals/<suite>/tasks/NN-name/` with:

- `prompt.md`: the request, written as a developer would make it, without naming the pitfall or the skill.
- `starter/*.swift`: the files the agent starts from. They must build.
- `reference/*.swift`: a correct solution. It must build and pass every check.
- `checks.json`: `must` and `must_not` rules, each with a `pattern` and a `why`.
- `Package.swift` (optional): replaces the template package for this task, for example to turn on default MainActor isolation.

Then run `--self-test`.
