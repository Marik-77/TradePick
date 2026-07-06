//
//  TradeStats.swift
//  TradePick
//
//  Created by Mark Volkov on 03.07.2026.
//

import Foundation

struct EquityPoint: Identifiable {
    let date: Date
    let cumulativeProfit: Double

    var id: TimeInterval { date.timeIntervalSinceReferenceDate }
}

struct TradeStats {
    let equityCurve: [EquityPoint]
    let winRate: Double?
    let profitFactor: Double?
    let averageTrade: Double?
    let totalTrades: Int

    static func compute(from trades: [Trade]) -> TradeStats {
        let tradingTrades = trades.filter { !$0.isBalanceAdjustment }
        let sortedTrades = tradingTrades.sorted { $0.closeDate < $1.closeDate }
        let totalTrades = sortedTrades.count

        guard totalTrades > 0 else {
            return TradeStats(
                equityCurve: [],
                winRate: nil,
                profitFactor: nil,
                averageTrade: nil,
                totalTrades: 0
            )
        }

        let winningTrades = sortedTrades.filter { $0.profitLoss > 0 }.count
        let winRate = Double(winningTrades) / Double(totalTrades) * 100

        let grossProfit = sortedTrades.filter { $0.profitLoss > 0 }.reduce(0) { $0 + $1.profitLoss }
        let grossLoss = sortedTrades.filter { $0.profitLoss < 0 }.reduce(0) { $0 + $1.profitLoss }
        let profitFactor: Double?
        if grossLoss < 0 {
            profitFactor = grossProfit / abs(grossLoss)
        } else if grossProfit > 0 {
            profitFactor = nil
        } else {
            profitFactor = 0
        }

        let averageTrade = sortedTrades.reduce(0) { $0 + $1.profitLoss } / Double(totalTrades)

        var equityCurve: [EquityPoint] = []
        if let firstTrade = sortedTrades.first {
            let dayStart = Calendar.current.startOfDay(for: firstTrade.closeDate)
            equityCurve.append(EquityPoint(date: dayStart, cumulativeProfit: 0))
        }

        var cumulativeProfit = 0.0
        for trade in sortedTrades {
            cumulativeProfit += trade.profitLoss
            equityCurve.append(EquityPoint(date: trade.closeDate, cumulativeProfit: cumulativeProfit))
        }

        return TradeStats(
            equityCurve: equityCurve,
            winRate: winRate,
            profitFactor: profitFactor,
            averageTrade: averageTrade,
            totalTrades: totalTrades
        )
    }
}

extension TradeStats {
    var hasInfiniteProfitFactor: Bool {
        profitFactor == nil && totalTrades > 0
    }
}
