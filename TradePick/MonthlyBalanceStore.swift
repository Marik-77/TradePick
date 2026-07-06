//
//  MonthlyBalanceStore.swift
//  TradePick
//
//  Created by Mark Volkov on 03.07.2026.
//

import Foundation

enum MonthlyBalanceStore {
    private static let storageKey = "monthlyStartingBalances"

    static func monthKey(for date: Date, calendar: Calendar = .current) -> String {
        let components = calendar.dateComponents([.year, .month], from: date)
        let year = components.year ?? 0
        let month = components.month ?? 0
        return String(format: "%04d-%02d", year, month)
    }

    static func startingBalance(for month: Date, calendar: Calendar = .current) -> Double {
        let balances = UserDefaults.standard.dictionary(forKey: storageKey) as? [String: Double] ?? [:]
        return balances[monthKey(for: month, calendar: calendar)] ?? 0
    }

    static func setStartingBalance(_ value: Double, for month: Date, calendar: Calendar = .current) {
        var balances = UserDefaults.standard.dictionary(forKey: storageKey) as? [String: Double] ?? [:]
        balances[monthKey(for: month, calendar: calendar)] = value
        UserDefaults.standard.set(balances, forKey: storageKey)
    }
}
