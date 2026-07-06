//
//  TradeHeatmapBuilder.swift
//  TradePick
//
//  Created by Mark Volkov on 03.07.2026.
//

import Foundation

enum DayTradingResult: Equatable {
    case noTrades
    case profit(Double)
    case loss(Double)

    var fillOpacity: Double {
        switch self {
        case .noTrades: 0.28
        case .profit, .loss: 0.88
        }
    }
}

enum HeatmapCell: Identifiable {
    case padding(UUID = UUID())
    case day(date: Date, dayNumber: Int, result: DayTradingResult)

    var id: String {
        switch self {
        case .padding(let uuid):
            return "padding-\(uuid.uuidString)"
        case .day(let date, _, _):
            return "day-\(date.timeIntervalSinceReferenceDate)"
        }
    }
}

enum TradeHeatmapBuilder {
    static func weekdaySymbols(calendar: Calendar, locale: Locale) -> [String] {
        var calendar = calendar
        calendar.locale = locale
        let symbols = calendar.veryShortWeekdaySymbols.isEmpty
            ? calendar.shortWeekdaySymbols
            : calendar.veryShortWeekdaySymbols
        guard !symbols.isEmpty else {
            return ["M", "T", "W", "T", "F", "S", "S"]
        }

        let startIndex = calendar.firstWeekday - 1
        let ordered = Array(symbols[startIndex...]) + Array(symbols[..<startIndex])
        return ordered.map { $0.uppercased() }
    }

    static func cells(for month: Date, trades: [Trade], calendar: Calendar = .current) -> [HeatmapCell] {
        let components = calendar.dateComponents([.year, .month], from: month)
        guard
            let startOfMonth = calendar.date(from: components),
            let dayRange = calendar.range(of: .day, in: .month, for: startOfMonth)
        else {
            return []
        }

        let firstWeekday = calendar.component(.weekday, from: startOfMonth)
        let leadingPadding = (firstWeekday - calendar.firstWeekday + 7) % 7

        var cells: [HeatmapCell] = []
        cells.reserveCapacity(leadingPadding + dayRange.count)

        for _ in 0..<leadingPadding {
            cells.append(.padding())
        }

        for day in dayRange {
            guard let date = calendar.date(byAdding: .day, value: day - 1, to: startOfMonth) else {
                continue
            }

            let dayTrades = filterTrades(on: date, calendar: calendar, in: trades)
            let tradingTrades = dayTrades.filter { !$0.isBalanceAdjustment }
            let dailyProfitLoss = tradingTrades.reduce(0) { $0 + $1.profitLoss }
            let result: DayTradingResult

            if tradingTrades.isEmpty {
                result = .noTrades
            } else if dailyProfitLoss > 0 {
                result = .profit(dailyProfitLoss)
            } else if dailyProfitLoss < 0 {
                result = .loss(dailyProfitLoss)
            } else {
                result = .noTrades
            }

            cells.append(.day(date: date, dayNumber: day, result: result))
        }

        return cells
    }

    static func trades(on date: Date, from allTrades: [Trade], calendar: Calendar = .current) -> [Trade] {
        filterTrades(on: date, calendar: calendar, in: allTrades)
    }

    private static func filterTrades(on date: Date, calendar: Calendar, in allTrades: [Trade]) -> [Trade] {
        let start = calendar.startOfDay(for: date)
        guard let end = calendar.date(byAdding: .day, value: 1, to: start) else {
            return []
        }

        return allTrades
            .filter { $0.closeDate >= start && $0.closeDate < end }
            .sorted { $0.closeDate > $1.closeDate }
    }
}

struct SelectedHeatmapDay: Identifiable {
    let date: Date

    var id: TimeInterval { date.timeIntervalSinceReferenceDate }
}
