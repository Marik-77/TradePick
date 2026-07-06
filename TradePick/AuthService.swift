//
//  AuthService.swift
//  TradePick
//
//  Created by Mark Volkov on 03.07.2026.
//

import AuthenticationServices
import CryptoKit
import FirebaseAuth
import FirebaseCore
import Foundation

enum AuthServiceError: LocalizedError {
    case missingNonce
    case missingIdentityToken
    case missingFirebaseUser
    case firebaseNotConfigured

    var errorDescription: String? {
        switch self {
        case .missingNonce:
            "Apple Sign In nonce is missing."
        case .missingIdentityToken:
            "Apple identity token is missing."
        case .missingFirebaseUser:
            "Firebase user was not returned."
        case .firebaseNotConfigured:
            "Firebase is not configured. Add GoogleService-Info.plist to the project."
        }
    }
}

@Observable
@MainActor
final class AuthService {
    static let shared = AuthService()

    private(set) var isAuthenticated = false
    private(set) var currentUser: UserSession?
    private(set) var isLoading = false
    private(set) var errorMessage: String?

    private var currentNonce: String?
    private var authStateHandle: AuthStateDidChangeListenerHandle?

    private init() {}

    func start() {
        restoreSessionFromKeychain()

        guard FirebaseApp.app() != nil else {
            activateLocalSessionIfNeeded()
            return
        }

        authStateHandle = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            Task { @MainActor in
                self?.syncWithFirebaseUser(user)
            }
        }

        syncWithFirebaseUser(Auth.auth().currentUser)
    }

    private func activateLocalSessionIfNeeded() {
        guard !isAuthenticated else { return }

        if currentUser == nil {
            currentUser = UserSession(
                uid: "local-user",
                email: nil,
                displayName: "TradePick"
            )
        }

        isAuthenticated = true
        errorMessage = nil
    }

    func configureAppleRequest(_ request: ASAuthorizationAppleIDRequest) {
        errorMessage = nil
        let nonce = randomNonceString()
        currentNonce = nonce
        request.requestedScopes = [.fullName, .email]
        request.nonce = sha256(nonce)
    }

    func handleAppleSignIn(_ result: Result<ASAuthorization, Error>) async {
        guard FirebaseApp.app() != nil else {
            errorMessage = AuthServiceError.firebaseNotConfigured.errorDescription
            return
        }

        isLoading = true
        defer { isLoading = false }

        switch result {
        case .success(let authorization):
            do {
                try await signInWithFirebase(authorization: authorization)
            } catch {
                errorMessage = error.localizedDescription
            }
        case .failure(let error):
            if (error as NSError).code != ASAuthorizationError.canceled.rawValue {
                errorMessage = error.localizedDescription
            }
        }
    }

    func signOut() {
        do {
            try Auth.auth().signOut()
        } catch {
            errorMessage = error.localizedDescription
        }

        KeychainHelper.delete()
        currentUser = nil
        isAuthenticated = false
        currentNonce = nil
    }

    // MARK: - Private

    private func signInWithFirebase(authorization: ASAuthorization) async throws {
        guard let appleIDCredential = authorization.credential as? ASAuthorizationAppleIDCredential else {
            throw AuthServiceError.missingIdentityToken
        }

        guard let nonce = currentNonce else {
            throw AuthServiceError.missingNonce
        }

        guard
            let appleIDToken = appleIDCredential.identityToken,
            let idTokenString = String(data: appleIDToken, encoding: .utf8)
        else {
            throw AuthServiceError.missingIdentityToken
        }

        let credential = OAuthProvider.appleCredential(
            withIDToken: idTokenString,
            rawNonce: nonce,
            fullName: appleIDCredential.fullName
        )

        let authResult = try await Auth.auth().signIn(with: credential)
        persistUser(authResult.user, appleCredential: appleIDCredential)
        currentNonce = nil
    }

    private func persistUser(_ user: User, appleCredential: ASAuthorizationAppleIDCredential? = nil) {
        let displayName = user.displayName
            ?? formattedName(from: appleCredential?.fullName)
            ?? currentUser?.displayName

        let session = UserSession(
            uid: user.uid,
            email: user.email ?? appleCredential?.email ?? currentUser?.email,
            displayName: displayName
        )

        currentUser = session
        isAuthenticated = true
        errorMessage = nil

        do {
            try KeychainHelper.save(session)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func restoreSessionFromKeychain() {
        do {
            if let session = try KeychainHelper.load() {
                currentUser = session
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func syncWithFirebaseUser(_ user: User?) {
        guard let user else {
            if !isLoading {
                KeychainHelper.delete()
                currentUser = nil
                isAuthenticated = false
            }
            return
        }

        persistUser(user)
    }

    private func formattedName(from components: PersonNameComponents?) -> String? {
        guard let components else { return nil }
        let formatter = PersonNameComponentsFormatter()
        let name = formatter.string(from: components).trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? nil : name
    }

    private func randomNonceString(length: Int = 32) -> String {
        precondition(length > 0)
        let charset = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._")
        var result = ""
        var remainingLength = length

        while remainingLength > 0 {
            var randomBytes = [UInt8](repeating: 0, count: 16)
            let errorCode = SecRandomCopyBytes(kSecRandomDefault, randomBytes.count, &randomBytes)
            if errorCode != errSecSuccess {
                fatalError("Unable to generate nonce. SecRandomCopyBytes failed with OSStatus \(errorCode)")
            }

            randomBytes.forEach { byte in
                if remainingLength == 0 { return }
                if byte < charset.count {
                    result.append(charset[Int(byte)])
                    remainingLength -= 1
                }
            }
        }

        return result
    }

    private func sha256(_ input: String) -> String {
        let inputData = Data(input.utf8)
        let hashedData = SHA256.hash(data: inputData)
        return hashedData.map { String(format: "%02x", $0) }.joined()
    }
}
