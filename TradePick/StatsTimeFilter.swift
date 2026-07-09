//
//  StatsTimeFilter.swift
//  Tick
//
//  Created by Mark Volkov on 09.07.2026.
//

import Foundation

enum StatsTimeFilter: String, CaseIterable, Identifiable {
    case allTime
    case thisMonth
    case custom

    var id: String { rawValue }

    func title(language: AppLanguage) -> String {
        switch self {
        case .allTime:
            language == .ru ? "За все время" : "All Time"
        case .thisMonth:
            language == .ru ? "Этот месяц" : "This Month"
        case .custom:
            language == .ru ? "Выбрать период" : "Custom Range"
        }
    }
}

enum StatsDateRange {
    static func contains(_ date: Date, from start: Date, through end: Date, calendar: Calendar = .current) -> Bool {
        let day = calendar.startOfDay(for: date)
        let startDay = calendar.startOfDay(for: start)
        let endDay = calendar.startOfDay(for: end)
        return day >= startDay && day <= endDay
    }

    static func thisMonthInterval(calendar: Calendar = .current, referenceDate: Date = .now) -> DateInterval? {
        calendar.dateInterval(of: .month, for: referenceDate)
    }
}
