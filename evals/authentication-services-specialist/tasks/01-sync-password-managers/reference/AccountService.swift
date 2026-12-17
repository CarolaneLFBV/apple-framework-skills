import AuthenticationServices

@MainActor
final class AccountService {
    func emailDidChange(userHandle: Data, newEmail: String) async {
        if #available(macOS 26.2, *) {
            try? await ASCredentialDataManager().reportPublicKeyCredentialUpdate(
                relyingPartyIdentifier: "example.com", userHandle: userHandle, newName: newEmail)
        } else {
            try? await ASCredentialUpdater().reportPublicKeyCredentialUpdate(
                relyingPartyIdentifier: "example.com", userHandle: userHandle, newName: newEmail)
        }
    }
}
