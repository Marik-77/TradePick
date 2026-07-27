//
//  TradeService.swift
//  TradePick
//
//  Created by Mark Volkov on 03.07.2026.
//

import Foundation
import SwiftData

@MainActor
final class TradeService {
    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    func addTrade(
        ticker: String,
        closeDate: Date,
        profitLoss: Double,
        strategy: TradeStrategy,
        isBalanceAdjustment: Bool = false
    ) {
        let trade = Trade(
            ticker: ticker,
            closeDate: closeDate,
            profitLoss: profitLoss,
            strategy: strategy,
            isBalanceAdjustment: isBalanceAdjustment
        )
        modelContext.insert(trade)
        saveChanges()
    }

    func updateTrade(
        _ trade: Trade,
        ticker: String,
        closeDate: Date,
        profitLoss: Double,
        strategy: TradeStrategy,
        isBalanceAdjustment: Bool = false
    ) {
        trade.ticker = ticker
        trade.closeDate = closeDate
        trade.profitLoss = profitLoss
        trade.tradeStrategy = strategy
        trade.isBalanceAdjustment = isBalanceAdjustment
        saveChanges()
    }

    func deleteTrade(_ trade: Trade) {
        modelContext.delete(trade)
        saveChanges()
    }

    func deleteTrades(_ trades: [Trade]) {
        guard !trades.isEmpty else { return }
        for trade in trades {
            modelContext.delete(trade)
        }
        saveChanges()
    }

    func excludeTradesFromStats(_ trades: [Trade]) {
        guard !trades.isEmpty else { return }
        for trade in trades where !trade.excludedFromStats {
            trade.excludedFromStats = true
        }
        saveChanges()
    }

    func restoreTradesInStats(_ trades: [Trade]) {
        guard !trades.isEmpty else { return }
        for trade in trades where trade.excludedFromStats {
            trade.excludedFromStats = false
        }
        saveChanges()
    }

    func fetchAllTrades() throws -> [Trade] {
        let descriptor = FetchDescriptor<Trade>(
            sortBy: [SortDescriptor(\.closeDate, order: .reverse)]
        )
        return try modelContext.fetch(descriptor)
    }

    @discardableResult
    func importTrades(_ rows: [TradeCSVRow]) throws -> Int {
        for row in rows {
            let trade = Trade(
                ticker: row.ticker,
                closeDate: row.closeDate,
                profitLoss: row.profitLoss,
                strategy: row.strategy,
                isBalanceAdjustment: row.isBalanceAdjustment
            )
            modelContext.insert(trade)
        }
        saveChanges()
        return rows.count
    }

    private func saveChanges() {
        guard modelContext.hasChanges else { return }
        try? modelContext.save()
        Task {
            await ReminderSettings.syncSchedule(modelContext: modelContext)
            WidgetSnapshotSync.update(from: modelContext)
        }
    }
}
