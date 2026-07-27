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
    var showRestoreMonthConfirmation = false
    var showRestoreDayConfirmation = false
    var showRestoreAllConfirmation = false
    var isFullscreenChartPresented = false
    var chartRefreshToken = UUID()
    var analyticsMonthCount = 7
    var showProfitabilityInfo = false
    var profitabilityComparison: ProfitabilityComparison?
    var isLoadingComparisons = false

    private let calendar = Calendar.current
    private let moexService: MoexIndexServicing

    init(now: Date = .now, moexService: MoexIndexServicing = MoexIndexService.shared) {
        let calendar = Calendar.current
        customStartDate = calendar.date(from: calendar.dateComponents([.year, .month], from: now)) ?? now
        customEndDate = now
        resetMonthDate = now
        resetDayDate = now
        self.moexService = moexService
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

    func statsExcludedTrades(from trades: [Trade]) -> [Trade] {
        trades.filter(\.excludedFromStats)
    }

    func tradesForMonthRestore(from trades: [Trade]) -> [Trade] {
        statsExcludedTrades(from: trades).filter { trade in
            calendar.isDate(trade.closeDate, equalTo: resetMonthDate, toGranularity: .month)
        }
    }

    func tradesForDayRestore(from trades: [Trade]) -> [Trade] {
        statsExcludedTrades(from: trades).filter { trade in
            calendar.isDate(trade.closeDate, inSameDayAs: resetDayDate)
        }
    }

    func tradesForFullRestore(from trades: [Trade]) -> [Trade] {
        statsExcludedTrades(from: trades)
    }

    func refreshChart() {
        chartRefreshToken = UUID()
    }

    func toggleAnalyticsMonthWindow() {
        analyticsMonthCount = analyticsMonthCount == 7 ? 12 : 7
        chartRefreshToken = UUID()
    }

    func refreshBenchmarkComparisons(
        portfolioReturnPercent: Double?,
        month: Date,
        annualInflationPercent: Double,
        now: Date = .now
    ) async {
        guard let portfolioReturnPercent else {
            profitabilityComparison = nil
            return
        }

        guard let monthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: month)),
              let monthEnd = calendar.date(byAdding: .month, value: 1, to: monthStart) else {
            profitabilityComparison = nil
            return
        }

        let periodEnd = min(now, monthEnd)
        isLoadingComparisons = true
        defer { isLoadingComparisons = false }

        profitabilityComparison = await BenchmarkComparisonService.buildComparison(
            portfolioReturnPercent: portfolioReturnPercent,
            periodStart: monthStart,
            periodEnd: periodEnd,
            annualInflationPercent: annualInflationPercent,
            moexService: moexService,
            calendar: calendar
        )
    }

    func normalizeCustomRange() {
        if customStartDate > customEndDate {
            swap(&customStartDate, &customEndDate)
        }
    }

    func resetFilters(now: Date = .now) {
        selectedFilter = .allTime
        customStartDate = calendar.date(from: calendar.dateComponents([.year, .month], from: now)) ?? now
        customEndDate = now
        chartRefreshToken = UUID()
    }
}
