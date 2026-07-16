//
//  AppEnvironment.swift
//  TradePick
//
//  Created by Mark Volkov on 03.07.2026.
//

import SwiftUI

private struct AppEnvironmentModifier: ViewModifier {
    @Bindable private var preferences = AppPreferences.shared
    @Environment(\.colorScheme) private var systemColorScheme

    private var resolvedColorScheme: ColorScheme {
        preferences.selectedTheme.colorScheme ?? systemColorScheme
    }

    func body(content: Content) -> some View {
        content
            .environment(\.tickColorScheme, resolvedColorScheme)
            .preferredColorScheme(preferences.selectedTheme.colorScheme)
            .environment(AuthService.shared)
            .environment(BiometricManager.shared)
            .environment(CloudSyncManager.shared)
            .environment(preferences)
    }
}

extension View {
    func appEnvironment() -> some View {
        modifier(AppEnvironmentModifier())
    }
}
