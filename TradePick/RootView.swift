//
//  RootView.swift
//  TradePick
//
//  Created by Mark Volkov on 03.07.2026.
//

import CloudKit
import SwiftData
import SwiftUI

struct RootView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Bindable private var preferences = AppPreferences.shared

    private let authService = AuthService.shared
    private let biometricManager = BiometricManager.shared
    private let cloudSyncManager = CloudSyncManager.shared

    @AppStorage(BiometricSettingsStorage.enabledKey)
    private var biometricLockEnabled = false

    var body: some View {
        ZStack {
            Group {
                if authService.isAuthenticated {
                    ContentView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    LoginView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            if shouldShowLockOverlay {
                BiometricLockOverlay(
                    biometricType: biometricManager.biometricType,
                    isAuthenticating: biometricManager.isAuthenticating,
                    errorMessage: biometricManager.lastErrorMessage,
                    onUnlock: {
                        Task { await requestBiometricUnlock() }
                    }
                )
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: shouldShowLockOverlay)
        .task {
            await cloudSyncManager.refreshAccountStatus(showWarningOnFailure: true)
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name.CKAccountChanged)) { _ in
            Task {
                await cloudSyncManager.refreshAccountStatus(showWarningOnFailure: false)
            }
        }
        .alert(preferences.t(.iCloudUnavailableTitle), isPresented: launchWarningBinding) {
            Button(preferences.t(.ok)) {
                cloudSyncManager.dismissLaunchWarning()
            }
        } message: {
            if let reason = cloudSyncManager.status.unavailableReason {
                Text(preferences.cloudSyncMessage(for: reason))
            } else {
                Text(preferences.t(.iCloudUnavailableFallback))
            }
        }
        .onAppear {
            authService.start()
            biometricManager.refreshAvailability()
            prepareBiometricLockIfNeeded(forceAuthentication: true)
        }
        .onChange(of: scenePhase) { _, newPhase in
            switch newPhase {
            case .background:
                lockIfNeeded()
            case .active:
                prepareBiometricLockIfNeeded(forceAuthentication: true)
                Task {
                    await cloudSyncManager.refreshAccountStatus(showWarningOnFailure: false)
                }
            default:
                break
            }
        }
        .onChange(of: authService.isAuthenticated) { _, isAuthenticated in
            if isAuthenticated {
                prepareBiometricLockIfNeeded(forceAuthentication: true)
            } else {
                biometricManager.unlockWithoutAuthentication()
            }
        }
        .onChange(of: biometricLockEnabled) { _, isEnabled in
            if isEnabled {
                prepareBiometricLockIfNeeded(forceAuthentication: true)
            } else {
                biometricManager.unlockWithoutAuthentication()
            }
        }
    }

    private var shouldShowLockOverlay: Bool {
        authService.isAuthenticated &&
        biometricLockEnabled &&
        biometricManager.isBiometricAvailable &&
        !biometricManager.isUnlocked
    }

    private var launchWarningBinding: Binding<Bool> {
        Binding(
            get: {
                authService.isAuthenticated && cloudSyncManager.showLaunchWarning
            },
            set: { isPresented in
                if !isPresented {
                    cloudSyncManager.dismissLaunchWarning()
                }
            }
        )
    }

    private func lockIfNeeded() {
        guard authService.isAuthenticated, biometricLockEnabled, biometricManager.isBiometricAvailable else {
            return
        }
        biometricManager.lock()
    }

    private func prepareBiometricLockIfNeeded(forceAuthentication: Bool) {
        guard authService.isAuthenticated, biometricLockEnabled, biometricManager.isBiometricAvailable else {
            biometricManager.unlockWithoutAuthentication()
            return
        }

        biometricManager.lock()

        if forceAuthentication {
            Task { await requestBiometricUnlock() }
        }
    }

    private func requestBiometricUnlock() async {
        _ = await biometricManager.authenticate(
            reason: "Unlock TradePick to view your trading data."
        )
    }
}

#Preview {
    RootView()
        .appEnvironment()
        .modelContainer(for: Trade.self, inMemory: true)
}
