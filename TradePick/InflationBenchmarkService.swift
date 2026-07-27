//
//  InflationBenchmarkService.swift
//  Tick
//
//  Created by Mark Volkov on 16.07.2026.
//

import Foundation

enum InflationBenchmarkService {
    static let defaultAnnualPercent = 8.5

    static func periodReturnPercent(
        annualPercent: Double,
        periodStart: Date,
        periodEnd: Date,
        calendar: Calendar = .current
    ) -> Double {
        let start = calendar.startOfDay(for: periodStart)
        let end = max(start, calendar.startOfDay(for: periodEnd))
        let days = max(calendar.dateComponents([.day], from: start, to: end).day ?? 0, 1)
        let yearFraction = Double(days) / 365.0
        return (pow(1 + annualPercent / 100, yearFraction) - 1) * 100
    }
}
