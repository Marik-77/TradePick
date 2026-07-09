//
//  StatsViewModel.swift
//  Tick
//
//  Created by Mark Volkov on 09.07.2026.
//

import Foundation

@Observable
@MainActor
final class StatsViewModel {
    var selectedFilter: StatsTimeFilter = .allTime
    var customStartDate: Date
    var customEndDate: Date
    var resetMonthDate: Date
    var resetDayDate: Date

    var showResetMonthConfirmation = false
    var showResetDayConfirmation = false
    var showResetAllConfirmation = false

    private let calendar = Calendar.current

    init(now: Date = .now) {
        let calendar = Calendar.current
        customStartDate = calendar.date(from: calendar.dateComponents([.year, .month], from: now)) ?? now
        customEndDate = now
        resetMonthDate = now
        resetDayDate = now
    }

    func statsVisibleTrades(from trades: [Trade]) -> [Trade] {
        trades.filter { !$0.excludedFromStats }
    }

    func filteredTrades(from trades: [Trade]) -> [Trade] {
        let visibleTrades = statsVisibleTrades(from: trades)

        switch selectedFilter {
        case .allTime:
            return visibleTrades
        case .thisMonth:
            return visibleTrades.filter { trade in
                calendar.isDate(trade.closeDate, equalTo: .now, toGranularity: .month)
            }
        case .custom:
            let start = min(customStartDate, customEndDate)
            let end = max(customStartDate, customEndDate)
            return visibleTrades.filter { trade in
                StatsDateRange.contains(trade.closeDate, from: start, through: end, calendar: calendar)
            }
        }
    }

    func tradesForMonthReset(from trades: [Trade]) -> [Trade] {
        statsVisibleTrades(from: trades).filter { trade in
            calendar.isDate(trade.closeDate, equalTo: resetMonthDate, toGranularity: .month)
        }
    }

    func tradesForDayReset(from trades: [Trade]) -> [Trade] {
        statsVisibleTrades(from: trades).filter { trade in
            calendar.isDate(trade.closeDate, inSameDayAs: resetDayDate)
        }
    }

    func tradesForFullReset(from trades: [Trade]) -> [Trade] {
        statsVisibleTrades(from: trades)
    }

    func normalizeCustomRange() {
        if customStartDate > customEndDate {
            swap(&customStartDate, &customEndDate)
        }
    }
}
