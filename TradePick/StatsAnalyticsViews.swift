//
//  StatsAnalyticsViews.swift
//  Tick
//
//  Created by Mark Volkov on 16.07.2026.
//

import Charts
import SwiftUI

struct ProfitabilityAnalyticsCard: View {
    @Environment(\.tickColorScheme) private var tickColorScheme
    @Bindable private var preferences = AppPreferences.shared

    let analytics: ProfitabilityAnalytics
    let comparison: ProfitabilityComparison?
    let isLoadingComparisons: Bool
    let onMonthsTap: () -> Void
    let onInfoTap: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            StatsAnalyticsCardHeader(
                title: preferences.t(.statsProfitabilityTitle),
                actionTitle: preferences.t(.statsByMonths),
                action: onMonthsTap
            )

            VStack(alignment: .leading, spacing: 6) {
                Text(returnPercentText)
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundStyle(returnPercentColor)

                Text(monthProfitCaption)
                    .font(.subheadline)
                    .foregroundStyle(ThemePalette.secondaryText)
            }

            if isLoadingComparisons {
                HStack(spacing: 8) {
                    ProgressView()
                        .controlSize(.small)
                    Text(preferences.t(.statsComparisonsLoading))
                        .font(.subheadline)
                        .foregroundStyle(ThemePalette.secondaryText)
                }
            } else if let comparison {
                VStack(alignment: .leading, spacing: 8) {
                    StatsComparisonRow(
                        text: comparisonText(
                            delta: comparison.inflationDeltaPercent,
                            aboveKey: .statsAboveInflation,
                            belowKey: .statsBelowInflation
                        ),
                        isPositive: comparison.beatsInflation
                    )

                    StatsComparisonRow(
                        text: comparisonText(
                            delta: comparison.marketDeltaPercent,
                            aboveKey: .statsAboveMoex,
                            belowKey: .statsBelowMoex
                        ),
                        isPositive: comparison.beatsMarket
                    )
                }
            }

            ProfitabilityMonthlyChart(points: analytics.monthlyPoints)
                .frame(height: 180)

            VStack(spacing: 10) {
                Text(
                    String(
                        format: preferences.t(.statsDataAsOf),
                        StatsFormatters.dayMonth(analytics.dataAsOf, language: preferences.language)
                    )
                )
                .font(.caption)
                .foregroundStyle(ThemePalette.secondaryText)
                .frame(maxWidth: .infinity, alignment: .center)

                Button(action: onInfoTap) {
                    Text(preferences.t(.statsHowProfitabilityCalculated))
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(ThemePalette.accentGreen)
                }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity, alignment: .center)
            }
        }
        .padding(16)
        .background(ThemePalette.cardBackground(for: tickColorScheme))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var returnPercentText: String {
        guard let value = analytics.currentMonthReturnPercent else { return "—" }
        return StatsFormatters.percent(value, language: preferences.language)
    }

    private var returnPercentColor: Color {
        guard let value = analytics.currentMonthReturnPercent else {
            return ThemePalette.secondaryText
        }
        return value >= 0 ? ThemePalette.profitGreen : ThemePalette.lossRed
    }

    private var monthProfitCaption: String {
        let monthName = StatsFormatters.monthName(analytics.currentMonth, language: preferences.language)
        let amount = CurrencyFormatter.formatSigned(analytics.currentMonthProfit, currency: preferences.currency)
        return String(format: preferences.t(.statsProfitForMonth), amount, monthName)
    }

    private func comparisonText(
        delta: Double,
        aboveKey: L10nKey,
        belowKey: L10nKey
    ) -> String {
        if delta >= 0 {
            return String(
                format: preferences.t(aboveKey),
                StatsFormatters.percentDelta(delta, language: preferences.language)
            )
        }
        return String(
            format: preferences.t(belowKey),
            StatsFormatters.percentDelta(abs(delta), language: preferences.language)
        )
    }
}

struct PortfolioAnalyticsCard: View {
    @Environment(\.tickColorScheme) private var tickColorScheme
    @Bindable private var preferences = AppPreferences.shared

    let analytics: PortfolioAnalytics
    let onMonthsTap: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            StatsAnalyticsCardHeader(
                title: preferences.t(.statsPortfolioBlockTitle),
                actionTitle: preferences.t(.statsByMonths),
                action: onMonthsTap
            )

            VStack(alignment: .leading, spacing: 6) {
                Text(CurrencyFormatter.formatAmount(analytics.totalBalance, currency: preferences.currency))
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)

                Text(
                    String(
                        format: preferences.t(.statsBalanceAsOf),
                        StatsFormatters.dayMonth(analytics.dataAsOf, language: preferences.language)
                    )
                )
                .font(.subheadline)
                .foregroundStyle(ThemePalette.secondaryText)
            }

            PortfolioMonthlyChart(
                points: analytics.monthlyPoints,
                currency: preferences.currency
            )
            .frame(height: 180)

            VStack(spacing: 12) {
                StatsDetailRow(
                    title: preferences.t(.statsDeposits),
                    value: CurrencyFormatter.formatAmount(analytics.depositsTotal, currency: preferences.currency)
                )

                StatsDetailRow(
                    title: preferences.t(.statsWithdrawals),
                    value: CurrencyFormatter.formatAmount(analytics.withdrawalsTotal, currency: preferences.currency)
                )
            }
        }
        .padding(16)
        .background(ThemePalette.cardBackground(for: tickColorScheme))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

private struct StatsAnalyticsCardHeader: View {
    let title: String
    let actionTitle: String
    let action: () -> Void

    var body: some View {
        HStack {
            Text(title)
                .font(.title3.weight(.semibold))
                .foregroundStyle(.primary)

            Spacer()

            Button(action: action) {
                Text(actionTitle)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.primary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color(.systemGray5).opacity(0.55))
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
        }
    }
}

private struct StatsComparisonRow: View {
    let text: String
    let isPositive: Bool

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: isPositive ? "checkmark.circle.fill" : "minus.circle.fill")
                .foregroundStyle(isPositive ? ThemePalette.profitGreen : ThemePalette.secondaryText)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(isPositive ? ThemePalette.profitGreen : ThemePalette.secondaryText)
        }
    }
}

private struct StatsDetailRow: View {
    let title: String
    let value: String

    var body: some View {
        HStack {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(ThemePalette.secondaryText)
            Spacer()
            Text(value)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
        }
    }
}

private struct ProfitabilityMonthlyChart: View {
    let points: [MonthlyProfitabilityPoint]

    private var yDomain: ClosedRange<Double> {
        let values = points.map(\.returnPercent)
        guard let minValue = values.min(), let maxValue = values.max() else {
            return -10...10
        }
        let maxAbs = max(abs(minValue), abs(maxValue), 1)
        let padding = max(maxAbs * 0.25, 2)
        return (-maxAbs - padding)...(maxAbs + padding)
    }

    var body: some View {
        Chart {
            RuleMark(y: .value("Zero", 0))
                .foregroundStyle(Color.secondary.opacity(0.35))
                .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))

            ForEach(points) { point in
                BarMark(
                    x: .value("Month", point.label),
                    y: .value("Return", point.returnPercent)
                )
                .foregroundStyle(point.returnPercent >= 0 ? ThemePalette.profitGreen : ThemePalette.lossPink)
                .cornerRadius(3)
            }
        }
        .chartYScale(domain: yDomain)
        .chartXAxis {
            AxisMarks { _ in
                AxisValueLabel()
                    .font(.caption2)
                    .foregroundStyle(ThemePalette.secondaryText)
            }
        }
        .chartYAxis {
            AxisMarks { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [4, 4]))
                    .foregroundStyle(ThemePalette.secondaryText.opacity(0.2))
                AxisValueLabel {
                    if let amount = value.as(Double.self) {
                        Text(formatAxisPercent(amount))
                            .font(.caption2)
                    }
                }
                .foregroundStyle(ThemePalette.secondaryText)
            }
        }
        .chartPlotStyle { plot in
            plot.padding(.top, 8)
        }
    }

    private func formatAxisPercent(_ value: Double) -> String {
        String(format: "%.0f%%", value)
    }
}

private struct PortfolioMonthlyChart: View {
    @Environment(\.tickColorScheme) private var tickColorScheme

    let points: [MonthlyPortfolioPoint]
    let currency: AppCurrency

    private var yDomain: ClosedRange<Double> {
        let values = points.map(\.endBalance)
        guard let minValue = values.min(), let maxValue = values.max() else {
            return 0...1
        }
        let padding = max((maxValue - minValue) * 0.15, maxValue * 0.05, 1)
        return max(0, minValue - padding)...(maxValue + padding)
    }

    var body: some View {
        Chart(points) { point in
            BarMark(
                x: .value("Month", point.label),
                y: .value("Balance", point.endBalance)
            )
            .foregroundStyle(
                point.isCurrentMonth
                    ? ThemePalette.portfolioBlue
                    : ThemePalette.portfolioBlueMuted(for: tickColorScheme)
            )
            .cornerRadius(4)
        }
        .chartYScale(domain: yDomain)
        .chartXAxis {
            AxisMarks { _ in
                AxisValueLabel()
                    .font(.caption2)
                    .foregroundStyle(ThemePalette.secondaryText)
            }
        }
        .chartYAxis {
            AxisMarks { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [4, 4]))
                    .foregroundStyle(ThemePalette.secondaryText.opacity(0.2))
                AxisValueLabel {
                    if let amount = value.as(Double.self) {
                        Text(compactAmount(amount))
                            .font(.caption2)
                    }
                }
                .foregroundStyle(ThemePalette.secondaryText)
            }
        }
        .chartPlotStyle { plot in
            plot.padding(.top, 8)
        }
    }

    private func compactAmount(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 0
        formatter.groupingSeparator = " "
        if value >= 1_000 {
            return formatter.string(from: NSNumber(value: value)) ?? "\(Int(value))"
        }
        return CurrencyFormatter.formatAmount(value, currency: currency)
    }
}
