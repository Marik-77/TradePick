//
//  TradeStrategy.swift
//  TradePick
//
//  Created by Mark Volkov on 03.07.2026.
//

import Foundation

enum TradeStrategy: String, CaseIterable, Identifiable, Codable {
    case breakout
    case bounce
    case scalping
    case intraday

    var id: String { rawValue }

    var l10nKey: L10nKey {
        switch self {
        case .breakout: .strategyBreakout
        case .bounce: .strategyBounce
        case .scalping: .strategyScalping
        case .intraday: .strategyIntraday
        }
    }

    init(storedValue: String) {
        self = TradeStrategy(rawValue: storedValue) ?? .breakout
    }
}

extension Trade {
    var tradeStrategy: TradeStrategy {
        get { TradeStrategy(storedValue: strategy) }
        set { strategy = newValue.rawValue }
    }

    @MainActor
    func displayTicker(using preferences: AppPreferences) -> String {
        guard isBalanceAdjustment else { return ticker }
        return profitLoss >= 0
            ? preferences.t(.entryTypeDeposit)
            : preferences.t(.entryTypeWithdrawal)
    }
}
