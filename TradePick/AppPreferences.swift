//
//  AppPreferences.swift
//  TradePick
//
//  Created by Mark Volkov on 03.07.2026.
//

import Foundation

enum AppSettingsStorage {
    static let currencyKey = "appCurrency"
    static let languageKey = "appLanguage"
    static let themeKey = "selectedTheme"
    static let annualInflationPercentKey = "annualInflationPercent"
}

enum AppCurrency: String, CaseIterable, Identifiable, Codable {
    case usd
    case eur
    case rub

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .usd: "$"
        case .eur: "€"
        case .rub: "₽"
        }
    }

    func title(language: AppLanguage) -> String {
        switch self {
        case .usd:
            language == .ru ? "Доллары (USD)" : "US Dollar (USD)"
        case .eur:
            language == .ru ? "Евро (EUR)" : "Euro (EUR)"
        case .rub:
            language == .ru ? "Рубли (RUB)" : "Russian Ruble (RUB)"
        }
    }
}

enum AppLanguage: String, CaseIterable, Identifiable, Codable {
    case ru
    case en

    var id: String { rawValue }

    var locale: Locale {
        switch self {
        case .ru: Locale(identifier: "ru_RU")
        case .en: Locale(identifier: "en_US")
        }
    }

    var displayName: String {
        switch self {
        case .ru: "Русский"
        case .en: "English"
        }
    }
}

@Observable
@MainActor
final class AppPreferences {
    static let shared = AppPreferences()

    var currency: AppCurrency {
        didSet {
            UserDefaults.standard.set(currency.rawValue, forKey: AppSettingsStorage.currencyKey)
        }
    }

    var language: AppLanguage {
        didSet {
            UserDefaults.standard.set(language.rawValue, forKey: AppSettingsStorage.languageKey)
        }
    }

    var selectedTheme: AppTheme {
        didSet {
            UserDefaults.standard.set(selectedTheme.rawValue, forKey: AppSettingsStorage.themeKey)
        }
    }

    var annualInflationPercent: Double {
        didSet {
            let clamped = min(max(annualInflationPercent, 0), 100)
            if clamped != annualInflationPercent {
                annualInflationPercent = clamped
                return
            }
            UserDefaults.standard.set(clamped, forKey: AppSettingsStorage.annualInflationPercentKey)
        }
    }

    private init() {
        let defaults = UserDefaults.standard
        currency = AppCurrency(rawValue: defaults.string(forKey: AppSettingsStorage.currencyKey) ?? "")
            ?? .usd
        language = AppLanguage(rawValue: defaults.string(forKey: AppSettingsStorage.languageKey) ?? "")
            ?? .ru
        selectedTheme = AppTheme(rawValue: defaults.string(forKey: AppSettingsStorage.themeKey) ?? "")
            ?? .system

        let storedInflation = defaults.object(forKey: AppSettingsStorage.annualInflationPercentKey) as? Double
        annualInflationPercent = storedInflation ?? InflationBenchmarkService.defaultAnnualPercent
    }

    func t(_ key: L10nKey) -> String {
        L10n.string(key, language: language)
    }
}
