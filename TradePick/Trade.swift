//
//  Trade.swift
//  TradePick
//
//  Created by Mark Volkov on 03.07.2026.
//

import Foundation
import SwiftData

@Model
final class Trade {
    var ticker: String = ""
    var closeDate: Date = Date(timeIntervalSinceReferenceDate: 0)
    var profitLoss: Double = 0
    var strategy: String = TradeStrategy.breakout.rawValue
    var isBalanceAdjustment: Bool = false
    var excludedFromStats: Bool = false

    init(
        ticker: String,
        closeDate: Date,
        profitLoss: Double,
        strategy: TradeStrategy = .breakout,
        isBalanceAdjustment: Bool = false,
        excludedFromStats: Bool = false
    ) {
        self.ticker = ticker
        self.closeDate = closeDate
        self.profitLoss = profitLoss
        self.strategy = strategy.rawValue
        self.isBalanceAdjustment = isBalanceAdjustment
        self.excludedFromStats = excludedFromStats
    }
}
