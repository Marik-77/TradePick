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

enum ThemePalette {
    static let background = Color.adaptive(
        light: Color(red: 0.95, green: 0.95, blue: 0.97),
        dark: Color(red: 0.10, green: 0.10, blue: 0.12)
    )
    static let cardBackground = Color.adaptive(
        light: Color(red: 1.0, green: 1.0, blue: 1.0),
        dark: Color(red: 0.14, green: 0.14, blue: 0.16)
    )
    static let secondaryText = Color.secondary
    static let profitGreen = Color(red: 0.20, green: 0.95, blue: 0.55)
    static let lossRed = Color(red: 0.95, green: 0.35, blue: 0.38)
    static let accentGreen = Color(red: 0.15, green: 0.85, blue: 0.45)
    static let tabBarBackground = Color.adaptive(
        light: Color(red: 0.98, green: 0.98, blue: 0.99),
        dark: Color(red: 0.98, green: 0.98, blue: 0.99)
    )
    static let tabBarBorder = Color.adaptive(
        light: Color(red: 0.82, green: 0.84, blue: 0.88),
        dark: Color(red: 0.82, green: 0.84, blue: 0.88)
    )
    static let tabBarInactive = Color.adaptive(
        light: Color(red: 0.42, green: 0.44, blue: 0.48),
        dark: Color(red: 0.42, green: 0.44, blue: 0.48)
    )
}

private extension Color {
    static func adaptive(light: Color, dark: Color) -> Color {
        Color(
            uiColor: UIColor { traits in
                traits.userInterfaceStyle == .dark ? UIColor(dark) : UIColor(light)
            }
        )
    }
}
