//
//  StatsAnalytics.swift
//  Tick
//
//  Created by Mark Volkov on 16.07.2026.
//

import Foundation

struct MonthlyProfitabilityPoint: Identifiable {
    let id: String
    let month: Date
    let label: String
    let returnPercent: Double
    let profitAmount: Double
    let isCurrentMonth: Bool
}

struct MonthlyPortfolioPoint: Identifiable {
    let id: String
    let month: Date
    let label: String
    let endBalance: Double
    let isCurrentMonth: Bool
}

struct ProfitabilityAnalytics {
    let currentMonthReturnPercent: Double?
    let currentMonthProfit: Double
    let currentMonth: Date
    let monthlyPoints: [MonthlyProfitabilityPoint]
    let dataAsOf: Date
}

struct PortfolioAnalytics {
    let totalBalance: Double
    let dataAsOf: Date
    let monthlyPoints: [MonthlyPortfolioPoint]
    let depositsTotal: Double
    let withdrawalsTotal: Double
}

enum StatsAnalytics {
    private static let defaultMonthCount = 7

    static func computeProfitability(
        from trades: [Trade],
        monthCount: Int = defaultMonthCount,
        now: Date = .now,
        calendar: Calendar = .current,
        language: AppLanguage
    ) -> ProfitabilityAnalytics {
        let visibleTrades = trades.filter { !$0.excludedFromStats }
        let months = monthSequence(endingAt: now, count: monthCount, calendar: calendar)
        let snapshots = monthlySnapshots(
            for: months,
            trades: visibleTrades,
            calendar: calendar
        )

        let monthlyPoints = snapshots.map { snapshot in
            let returnPercent = profitabilityPercent(
                tradingProfit: snapshot.tradingProfit,
                openingBalance: snapshot.openingBalance
            )
            return MonthlyProfitabilityPoint(
                id: snapshot.key,
                month: snapshot.month,
                label: StatsFormatters.shortMonth(snapshot.month, language: language),
                returnPercent: returnPercent,
                profitAmount: snapshot.tradingProfit,
                isCurrentMonth: calendar.isDate(snapshot.month, equalTo: now, toGranularity: .month)
            )
        }

        let currentSnapshot = snapshots.last
        let currentReturn: Double?
        if let currentSnapshot {
            if currentSnapshot.openingBalance > 0 {
                currentReturn = profitabilityPercent(
                    tradingProfit: currentSnapshot.tradingProfit,
                    openingBalance: currentSnapshot.openingBalance
                )
            } else if currentSnapshot.tradingProfit != 0 {
                currentReturn = nil
            } else {
                currentReturn = 0
            }
        } else {
            currentReturn = nil
        }
        let currentProfit = currentSnapshot?.tradingProfit ?? 0

        return ProfitabilityAnalytics(
            currentMonthReturnPercent: currentReturn,
            currentMonthProfit: currentProfit,
            currentMonth: months.last ?? now,
            monthlyPoints: monthlyPoints,
            dataAsOf: now
        )
    }

    static func computePortfolio(
        from trades: [Trade],
        monthCount: Int = defaultMonthCount,
        now: Date = .now,
        calendar: Calendar = .current,
        language: AppLanguage
    ) -> PortfolioAnalytics {
        let visibleTrades = trades.filter { !$0.excludedFromStats }
        let months = monthSequence(endingAt: now, count: monthCount, calendar: calendar)
        let snapshots = monthlySnapshots(
            for: months,
            trades: visibleTrades,
            calendar: calendar
        )

        let monthlyPoints = snapshots.map { snapshot in
            MonthlyPortfolioPoint(
                id: snapshot.key,
                month: snapshot.month,
                label: StatsFormatters.shortMonth(snapshot.month, language: language),
                endBalance: max(0, snapshot.endBalance),
                isCurrentMonth: calendar.isDate(snapshot.month, equalTo: now, toGranularity: .month)
            )
        }

        let periodTrades = visibleTrades.filter { trade in
            guard let firstMonth = months.first,
                  let lastMonth = months.last,
                  let periodStart = calendar.date(from: calendar.dateComponents([.year, .month], from: firstMonth)),
                  let periodEnd = calendar.date(byAdding: .month, value: 1, to: calendar.date(from: calendar.dateComponents([.year, .month], from: lastMonth)) ?? lastMonth) else {
                return false
            }
            return trade.closeDate >= periodStart && trade.closeDate < periodEnd
        }

        let deposits = periodTrades
            .filter { $0.isBalanceAdjustment && $0.profitLoss > 0 }
            .reduce(0) { $0 + $1.profitLoss }

        let withdrawals = periodTrades
            .filter { $0.isBalanceAdjustment && $0.profitLoss < 0 }
            .reduce(0) { $0 + abs($1.profitLoss) }

        let totalBalance = snapshots.last?.endBalance ?? 0

        return PortfolioAnalytics(
            totalBalance: max(0, totalBalance),
            dataAsOf: now,
            monthlyPoints: monthlyPoints,
            depositsTotal: deposits,
            withdrawalsTotal: withdrawals
        )
    }

    private struct MonthSnapshot {
        let key: String
        let month: Date
        let openingBalance: Double
        let tradingProfit: Double
        let endBalance: Double
    }

    private static func monthlySnapshots(
        for months: [Date],
        trades: [Trade],
        calendar: Calendar
    ) -> [MonthSnapshot] {
        var carriedBalance = 0.0
        var snapshots: [MonthSnapshot] = []

        for month in months {
            guard let monthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: month)),
                  let monthEnd = calendar.date(byAdding: .month, value: 1, to: monthStart) else {
                continue
            }

            let storedOpening = MonthlyBalanceStore.startingBalance(for: monthStart, calendar: calendar)
            let openingBalance = storedOpening > 0 ? storedOpening : carriedBalance

            let monthTrades = trades.filter { $0.closeDate >= monthStart && $0.closeDate < monthEnd }
            let tradingProfit = monthTrades
                .filter { !$0.isBalanceAdjustment }
                .reduce(0) { $0 + $1.profitLoss }
            let totalChange = monthTrades.reduce(0) { $0 + $1.profitLoss }
            let endBalance = openingBalance + totalChange

            snapshots.append(
                MonthSnapshot(
                    key: MonthlyBalanceStore.monthKey(for: monthStart, calendar: calendar),
                    month: monthStart,
                    openingBalance: openingBalance,
                    tradingProfit: tradingProfit,
                    endBalance: endBalance
                )
            )

            carriedBalance = endBalance
        }

        return snapshots
    }

    private static func monthSequence(
        endingAt date: Date,
        count: Int,
        calendar: Calendar
    ) -> [Date] {
        guard let currentMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: date)) else {
            return []
        }

        return (0..<count).compactMap { offset in
            let reversedOffset = count - 1 - offset
            return calendar.date(byAdding: .month, value: -reversedOffset, to: currentMonth)
        }
    }

    private static func profitabilityPercent(tradingProfit: Double, openingBalance: Double) -> Double {
        guard openingBalance > 0 else {
            return tradingProfit == 0 ? 0 : 0
        }
        return tradingProfit / openingBalance * 100
    }
}

enum StatsFormatters {
    static func percent(_ value: Double, language: AppLanguage) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 2
        formatter.maximumFractionDigits = 2
        formatter.decimalSeparator = language == .ru ? "," : "."
        let number = formatter.string(from: NSNumber(value: abs(value))) ?? (language == .ru ? "0,00" : "0.00")
        let sign = value >= 0 ? "+" : "-"
        return "\(sign)\(number)%"
    }

    static func percentDelta(_ value: Double, language: AppLanguage) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 2
        formatter.maximumFractionDigits = 2
        formatter.decimalSeparator = language == .ru ? "," : "."
        let number = formatter.string(from: NSNumber(value: abs(value))) ?? (language == .ru ? "0,00" : "0.00")
        let sign = value >= 0 ? "+" : "-"
        return "\(sign)\(number)%"
    }

    static func shortMonth(_ date: Date, language: AppLanguage) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: language == .ru ? "ru_RU" : "en_US")
        formatter.setLocalizedDateFormatFromTemplate("MMM")
        return formatter.string(from: date).capitalized
    }

    static func dayMonth(_ date: Date, language: AppLanguage) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: language == .ru ? "ru_RU" : "en_US")
        formatter.setLocalizedDateFormatFromTemplate("d MMMM")
        return formatter.string(from: date)
    }

    static func monthName(_ date: Date, language: AppLanguage) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: language == .ru ? "ru_RU" : "en_US")
        formatter.setLocalizedDateFormatFromTemplate("LLLL")
        return formatter.string(from: date)
    }
}
