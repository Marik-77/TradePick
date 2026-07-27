//
//  AppTheme.swift
//  Tick
//
//  Created by Mark Volkov on 03.07.2026.
//

import SwiftUI

enum AppTheme: String, CaseIterable, Identifiable, Codable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }

    func title(language: AppLanguage) -> String {
        switch self {
        case .system:
            language == .ru ? "Системная" : "System"
        case .light:
            language == .ru ? "Светлая" : "Light"
        case .dark:
            language == .ru ? "Темная" : "Dark"
        }
    }
}

private struct TickColorSchemeKey: EnvironmentKey {
    static let defaultValue: ColorScheme = .light
}

extension EnvironmentValues {
    var tickColorScheme: ColorScheme {
        get { self[TickColorSchemeKey.self] }
        set { self[TickColorSchemeKey.self] = newValue }
    }
}

enum ThemePalette {
    static func background(for scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.10, green: 0.10, blue: 0.12)
            : Color(red: 0.95, green: 0.95, blue: 0.97)
    }

    static func cardBackground(for scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.14, green: 0.14, blue: 0.16)
            : Color(red: 1.0, green: 1.0, blue: 1.0)
    }

    static let secondaryText = Color.secondary
    static let profitGreen = Color(red: 0.20, green: 0.95, blue: 0.55)
    static let lossRed = Color(red: 0.95, green: 0.35, blue: 0.38)
    static let accentGreen = Color(red: 0.15, green: 0.85, blue: 0.45)
    static let lossPink = Color(red: 0.98, green: 0.55, blue: 0.65)
    static let portfolioBlue = Color(red: 0.30, green: 0.56, blue: 0.95)

    static func portfolioBlueMuted(for scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.22, green: 0.34, blue: 0.52)
            : Color(red: 0.74, green: 0.84, blue: 0.98)
    }

    static func tabBarBackground(for scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.98, green: 0.98, blue: 0.99)
            : Color(red: 0.98, green: 0.98, blue: 0.99)
    }

    static func tabBarBorder(for scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.82, green: 0.84, blue: 0.88)
            : Color(red: 0.82, green: 0.84, blue: 0.88)
    }

    static func tabBarInactive(for scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.42, green: 0.44, blue: 0.48)
            : Color(red: 0.42, green: 0.44, blue: 0.48)
    }
}

private struct TickNavigationBarModifier: ViewModifier {
    @Environment(\.tickColorScheme) private var tickColorScheme

    func body(content: Content) -> some View {
        content
            .toolbarBackground(ThemePalette.background(for: tickColorScheme), for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(tickColorScheme, for: .navigationBar)
    }
}

extension View {
    func tickNavigationBar() -> some View {
        modifier(TickNavigationBarModifier())
    }
}
