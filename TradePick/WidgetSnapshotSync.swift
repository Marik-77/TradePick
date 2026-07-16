//
//  WidgetSnapshotSync.swift
//  Tick
//
//  Created by Mark Volkov on 16.07.2026.
//

import Foundation
import SwiftData
import WidgetKit

@MainActor
enum WidgetSnapshotSync {
    static func update(from modelContext: ModelContext) {
        let snapshot = makeSnapshot(from: modelContext)
        WidgetSharedStorage.save(snapshot)
        WidgetCenter.shared.reloadAllTimelines()
    }

    private static func makeSnapshot(from modelContext: ModelContext) -> WidgetSnapshot {
        let calendar = Calendar.current
        let now = Date()
        let trades = (try? modelContext.fetch(FetchDescriptor<Trade>())) ?? []

        let monthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: now)) ?? now
        let monthEnd = calendar.date(byAdding: .month, value: 1, to: monthStart) ?? now
        let monthChange = trades
            .filter { $0.closeDate >= monthStart && $0.closeDate < monthEnd }
            .reduce(0) { $0 + $1.profitLoss }
        let balance = MonthlyBalanceStore.startingBalance(for: now) + monthChange

        let todayStart = calendar.startOfDay(for: now)
        let todayEnd = calendar.date(byAdding: .day, value: 1, to: todayStart) ?? now
        let dailyProfit = trades
            .filter {
                !$0.isBalanceAdjustment &&
                $0.closeDate >= todayStart &&
                $0.closeDate < todayEnd
            }
            .reduce(0) { $0 + $1.profitLoss }

        return WidgetSnapshot(
            balance: balance,
            dailyProfit: dailyProfit,
            currencyCode: AppPreferences.shared.currency.rawValue,
            themeCode: AppPreferences.shared.selectedTheme.rawValue,
            updatedAt: now
        )
    }
}
