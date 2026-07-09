//
//  BiometricManager.swift
//  TradePick
//
//  Created by Mark Volkov on 03.07.2026.
//

import Foundation
import LocalAuthentication

enum BiometricType: Equatable {
    case none
    case touchID
    case faceID
    case opticID

    var title: String {
        switch self {
        case .none: "Biometrics"
        case .touchID: "Touch ID"
        case .faceID: "Face ID"
        case .opticID: "Optic ID"
        }
    }

    var systemImage: String {
        switch self {
        case .none: "lock.fill"
        case .touchID: "touchid"
        case .faceID: "faceid"
        case .opticID: "opticid"
        }
    }
}

enum BiometricSettingsStorage {
    static let enabledKey = "biometricLockEnabled"
}

enum BiometricManagerError: LocalizedError {
    case notAvailable
    case authenticationFailed

    var errorDescription: String? {
        switch self {
        case .notAvailable:
            "Biometric authentication is not available on this device."
        case .authenticationFailed:
            "Biometric authentication failed."
        }
    }
}

@Observable
@MainActor
final class BiometricManager {
    static let shared = BiometricManager()

    private(set) var biometricType: BiometricType = .none
    private(set) var isUnlocked = true
    private(set) var isAuthenticating = false
    private(set) var lastErrorMessage: String?
    private(set) var hasUnlockedThisSession = false

    var isBiometricAvailable: Bool {
        biometricType != .none
    }

    var needsAuthentication: Bool {
        isBiometricAvailable && !hasUnlockedThisSession && !isUnlocked
    }

    private init() {
        refreshAvailability()
    }

    func refreshAvailability() {
        let context = LAContext()
        var error: NSError?

        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            biometricType = .none
            return
        }

        switch context.biometryType {
        case .touchID:
            biometricType = .touchID
        case .faceID:
            biometricType = .faceID
        case .opticID:
            biometricType = .opticID
        case .none:
            biometricType = .none
        @unknown default:
            biometricType = .none
        }
    }

    func lock() {
        guard !hasUnlockedThisSession else { return }
        isUnlocked = false
    }

    func unlockWithoutAuthentication() {
        isUnlocked = true
        lastErrorMessage = nil
    }

    func resetSession() {
        hasUnlockedThisSession = false
        isUnlocked = true
        isAuthenticating = false
        lastErrorMessage = nil
    }

    func markSessionUnlocked() {
        hasUnlockedThisSession = true
        isUnlocked = true
        lastErrorMessage = nil
    }

    @discardableResult
    func authenticate(reason: String? = nil) async -> Bool {
        if hasUnlockedThisSession {
            isUnlocked = true
            return true
        }

        guard isBiometricAvailable else {
            lastErrorMessage = BiometricManagerError.notAvailable.errorDescription
            return false
        }

        guard !isAuthenticating else { return false }

        isAuthenticating = true
        defer { isAuthenticating = false }

        let context = LAContext()
        context.localizedCancelTitle = "Cancel"

        let prompt = reason ?? "Unlock Tick to view your trading data."

        do {
            let success = try await context.evaluatePolicy(
                .deviceOwnerAuthenticationWithBiometrics,
                localizedReason: prompt
            )
            if success {
                markSessionUnlocked()
            } else {
                isUnlocked = false
                lastErrorMessage = BiometricManagerError.authenticationFailed.errorDescription
            }
            return success
        } catch {
            isUnlocked = false
            lastErrorMessage = error.localizedDescription
            return false
        }
    }
}
