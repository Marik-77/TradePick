//
//  WidgetSharedStorage.swift
//  Tick
//
//  Created by Mark Volkov on 16.07.2026.
//

import Foundation
import SwiftUI

enum WidgetAppGroup {
    static let identifier = "group.com.markpetrov.TradePick"
}

struct WidgetSnapshot: Codable, Equatable {
    var balance: Double
    var dailyProfit: Double
    var currencyCode: String
    var themeCode: String
    var updatedAt: Date

    static let empty = WidgetSnapshot(
        balance: 0,
        dailyProfit: 0,
        currencyCode: "usd",
        themeCode: "system",
        updatedAt: .distantPast
    )
}

enum WidgetStoredTheme: String {
    case system
    case light
    case dark

    init(code: String) {
        self = WidgetStoredTheme(rawValue: code) ?? .system
    }

    func resolvedColorScheme(systemScheme: ColorScheme) -> ColorScheme {
        switch self {
        case .light:
            .light
        case .dark:
            .dark
        case .system:
            systemScheme
        }
    }
}

enum WidgetColors {
    static func background(isDark: Bool) -> Color {
        isDark
            ? Color(red: 0.10, green: 0.10, blue: 0.12)
            : Color(red: 0.95, green: 0.95, blue: 0.97)
    }

    static func cardBackground(isDark: Bool) -> Color {
        isDark
            ? Color(red: 0.14, green: 0.14, blue: 0.16)
            : Color(red: 1.0, green: 1.0, blue: 1.0)
    }

    static func primaryText(isDark: Bool) -> Color {
        isDark ? .white : .black
    }

    static func secondaryText(isDark: Bool) -> Color {
        isDark
            ? Color(red: 0.68, green: 0.70, blue: 0.74)
            : Color(red: 0.42, green: 0.44, blue: 0.48)
    }

    static let accentGreen = Color(red: 0.15, green: 0.85, blue: 0.45)
    static let profitGreen = Color(red: 0.20, green: 0.95, blue: 0.55)
    static let lossRed = Color(red: 0.95, green: 0.35, blue: 0.38)
}

enum WidgetSharedStorage {
    private static let snapshotKey = "widgetSnapshot"

    static var defaults: UserDefaults? {
        UserDefaults(suiteName: WidgetAppGroup.identifier)
    }

    static func save(_ snapshot: WidgetSnapshot) {
        guard let defaults else { return }
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        defaults.set(data, forKey: snapshotKey)
    }

    static func load() -> WidgetSnapshot {
        guard
            let defaults,
            let data = defaults.data(forKey: snapshotKey),
            let snapshot = try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
        else {
            return .empty
        }
        return snapshot
    }
}

enum WidgetCurrencyFormatter {
    static func formatAmount(_ value: Double, currencyCode: String) -> String {
        let formatted = String(format: "%.2f", abs(value))
        switch currencyCode {
        case "eur":
            return "€\(formatted)"
        case "rub":
            return "\(formatted) ₽"
        default:
            return "$\(formatted)"
        }
    }

    static func formatSigned(_ value: Double, currencyCode: String) -> String {
        if value == 0 {
            return formatAmount(0, currencyCode: currencyCode)
        }
        let prefix = value > 0 ? "+" : "-"
        return prefix + formatAmount(abs(value), currencyCode: currencyCode)
    }
}
