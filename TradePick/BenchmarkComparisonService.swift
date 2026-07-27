//
//  BenchmarkComparisonService.swift
//  Tick
//
//  Created by Mark Volkov on 16.07.2026.
//

import Foundation

struct ProfitabilityComparison: Equatable {
    let portfolioReturnPercent: Double
    let inflationReturnPercent: Double
    let marketReturnPercent: Double
    let inflationDeltaPercent: Double
    let marketDeltaPercent: Double
    let usesLiveMarketData: Bool

    var beatsInflation: Bool { inflationDeltaPercent > 0 }
    var beatsMarket: Bool { marketDeltaPercent > 0 }
}

enum BenchmarkComparisonService {
    static func buildComparison(
        portfolioReturnPercent: Double,
        periodStart: Date,
        periodEnd: Date,
        annualInflationPercent: Double,
        moexService: MoexIndexServicing,
        calendar: Calendar = .current
    ) async -> ProfitabilityComparison {
        let inflationReturn = InflationBenchmarkService.periodReturnPercent(
            annualPercent: annualInflationPercent,
            periodStart: periodStart,
            periodEnd: periodEnd,
            calendar: calendar
        )

        let liveMarketReturn = await moexService.returnPercent(from: periodStart, to: periodEnd)
        let marketReturn: Double
        let usesLiveMarketData: Bool
        if let liveMarketReturn {
            marketReturn = liveMarketReturn
            usesLiveMarketData = true
        } else {
            marketReturn = InflationBenchmarkService.periodReturnPercent(
                annualPercent: BenchmarkFallbackConfig.defaultAnnualMoexReturnPercent,
                periodStart: periodStart,
                periodEnd: periodEnd,
                calendar: calendar
            )
            usesLiveMarketData = false
        }

        return ProfitabilityComparison(
            portfolioReturnPercent: portfolioReturnPercent,
            inflationReturnPercent: inflationReturn,
            marketReturnPercent: marketReturn,
            inflationDeltaPercent: portfolioReturnPercent - inflationReturn,
            marketDeltaPercent: portfolioReturnPercent - marketReturn,
            usesLiveMarketData: usesLiveMarketData
        )
    }
}

enum BenchmarkFallbackConfig {
    /// Used only when MOEX ISS is unavailable.
    static let defaultAnnualMoexReturnPercent = 12.0
}
