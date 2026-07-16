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
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Bindable private var preferences = AppPreferences.shared

    private let authService = AuthService.shared
    private let biometricManager = BiometricManager.shared
    private let cloudSyncManager = CloudSyncManager.shared

    @AppStorage(BiometricSettingsStorage.enabledKey)
    private var biometricLockEnabled = false

    @State private var hasRequestedBiometricThisSession = false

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
            await ReminderSettings.applyStoredSchedule(modelContext: modelContext)
            WidgetSnapshotSync.update(from: modelContext)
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
            requestBiometricIfNeeded()
        }
        .onChange(of: scenePhase) { _, newPhase in
            guard newPhase == .active else { return }
            Task {
                await cloudSyncManager.refreshAccountStatus(showWarningOnFailure: false)
            }
        }
        .onChange(of: authService.isAuthenticated) { _, isAuthenticated in
            if isAuthenticated {
                requestBiometricIfNeeded()
            } else {
                hasRequestedBiometricThisSession = false
                biometricManager.resetSession()
            }
        }
        .onChange(of: biometricLockEnabled) { _, isEnabled in
            if isEnabled {
                requestBiometricIfNeeded()
            } else {
                biometricManager.unlockWithoutAuthentication()
            }
        }
    }

    private var shouldShowLockOverlay: Bool {
        authService.isAuthenticated &&
        biometricLockEnabled &&
        biometricManager.isBiometricAvailable &&
        biometricManager.needsAuthentication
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

    private func requestBiometricIfNeeded() {
        guard authService.isAuthenticated else { return }

        guard biometricLockEnabled, biometricManager.isBiometricAvailable else {
            biometricManager.unlockWithoutAuthentication()
            return
        }

        guard !biometricManager.hasUnlockedThisSession else { return }
        guard !hasRequestedBiometricThisSession else { return }

        hasRequestedBiometricThisSession = true
        biometricManager.lock()

        Task { await requestBiometricUnlock() }
    }

    private func requestBiometricUnlock() async {
        _ = await biometricManager.authenticate(
            reason: "Unlock Tick to view your trading data."
        )
    }
}

#Preview {
    RootView()
        .appEnvironment()
        .modelContainer(for: Trade.self, inMemory: true)
}
