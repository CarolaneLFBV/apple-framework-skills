import AuthenticationServices

@MainActor
final class SessionStore {
    var appleUserID: String?

    func signOut() {
        appleUserID = nil
    }

    func checkAppleIDState() async {
    }
}
