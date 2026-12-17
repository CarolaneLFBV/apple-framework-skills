import AuthenticationServices

@MainActor
final class SessionStore {
    var appleUserID: String?

    func signOut() {
        appleUserID = nil
    }

    func checkAppleIDState() async {
        guard let userID = appleUserID else { return }
        do {
            switch try await ASAuthorizationAppleIDProvider().credentialState(forUserID: userID) {
            case .revoked, .notFound:
                signOut()
            default:
                break
            }
        } catch {
            // Network or system error: keep the session and check again later.
        }
    }
}
