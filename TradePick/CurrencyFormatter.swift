//
//  CurrencyFormatter.swift
//  TradePick
//
//  Created by Mark Volkov on 03.07.2026.
//

import Foundation

enum CurrencyFormatter {
    static func symbol(for currency: AppCurrency) -> String {
        currency.symbol
    }

    static func formatAmount(_ value: Double, currency: AppCurrency) -> String {
        let formatted = String(format: "%.2f", abs(value))

        switch currency {
        case .usd:
            return "$\(formatted)"
        case .eur:
            return "€\(formatted)"
        case .rub:
            return "\(formatted) ₽"
        }
    }

    static func formatSigned(_ value: Double, currency: AppCurrency) -> String {
        let prefix = value >= 0 ? "+" : "-"
        return prefix + formatAmount(abs(value), currency: currency)
    }
}
