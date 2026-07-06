//
//  StatsView.swift
//  TradePick
//
//  Created by Mark Volkov on 03.07.2026.
//

import Charts
import SwiftData
import SwiftUI

struct StatsView: View {
    @Query(sort: \Trade.closeDate, order: .forward) private var trades: [Trade]
    @Bindable private var preferences = AppPreferences.shared

    @State private var showSettings = false

    private var stats: TradeStats {
        TradeStats.compute(from: trades)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    equityChartSection
                    metricsSection
                }
                .padding(20)
            }
            .background(AppTheme.background.ignoresSafeArea(edges: [.top, .horizontal]))
            .navigationTitle(preferences.t(.statsTitle))
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(AppTheme.background, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                            .foregroundStyle(AppTheme.secondaryText)
                    }
                    .accessibilityLabel(preferences.t(.settings))
                }
            }
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showSettings) {
            NavigationStack {
                SettingsView()
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button(preferences.t(.done)) {
                                showSettings = false
                            }
                            .foregroundStyle(AppTheme.accentGreen)
                        }
                    }
            }
            .appEnvironment()
        }
    }

    private var equityChartSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(preferences.t(.equityCurve))
                .font(.headline)
                .foregroundStyle(.white)

            Group {
                if stats.equityCurve.isEmpty {
                    ContentUnavailableView {
                        Label(preferences.t(.noStatsData), systemImage: "chart.xyaxis.line")
                    } description: {
                        Text(preferences.t(.noStatsDataDescription))
                    }
                    .foregroundStyle(AppTheme.secondaryText)
                } else {
                    Chart(stats.equityCurve) { point in
                        LineMark(
                            x: .value(preferences.t(.chartAxisTime), point.date),
                            y: .value(preferences.t(.chartAxisProfit), point.cumulativeProfit)
                        )
                        .foregroundStyle(AppTheme.accentGreen)
                        .interpolationMethod(.catmullRom)

                        AreaMark(
                            x: .value(preferences.t(.chartAxisTime), point.date),
                            y: .value(preferences.t(.chartAxisProfit), point.cumulativeProfit)
                        )
                        .foregroundStyle(
                            LinearGradient(
                                colors: [
                                    AppTheme.accentGreen.opacity(0.35),
                                    AppTheme.accentGreen.opacity(0.02)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .interpolationMethod(.catmullRom)
                    }
                    .chartXAxis {
                        AxisMarks(values: .automatic) { _ in
                            AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                                .foregroundStyle(AppTheme.secondaryText.opacity(0.25))
                            AxisValueLabel()
                                .foregroundStyle(AppTheme.secondaryText)
                        }
                    }
                    .chartYAxis {
                        AxisMarks { _ in
                            AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                                .foregroundStyle(AppTheme.secondaryText.opacity(0.25))
                            AxisValueLabel()
                                .foregroundStyle(AppTheme.secondaryText)
                        }
                    }
                    .chartPlotStyle { plot in
                        plot
                            .background(AppTheme.cardBackground.opacity(0.35))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }
            }
            .frame(height: 240)
            .frame(maxWidth: .infinity)
            .padding(16)
            .background(AppTheme.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
    }

    private var metricsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(preferences.t(.mainMetrics))
                .font(.headline)
                .foregroundStyle(.white)

            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: 12),
                    GridItem(.flexible(), spacing: 12)
                ],
                spacing: 12
            ) {
                MetricCard(
                    title: preferences.t(.winRate),
                    value: formatWinRate(stats.winRate),
                    valueColor: winRateColor(stats.winRate)
                )

                MetricCard(
                    title: preferences.t(.profitFactor),
                    value: formatProfitFactor(stats),
                    valueColor: profitFactorColor(stats)
                )

                MetricCard(
                    title: preferences.t(.averageTrade),
                    value: formatAverageTrade(stats.averageTrade),
                    valueColor: averageTradeColor(stats.averageTrade)
                )
            }
        }
    }

    private func formatWinRate(_ winRate: Double?) -> String {
        guard let winRate else { return "—" }
        return String(format: "%.1f%%", winRate)
    }

    private func formatProfitFactor(_ stats: TradeStats) -> String {
        if stats.hasInfiniteProfitFactor {
            return "∞"
        }
        guard let profitFactor = stats.profitFactor else { return "—" }
        return String(format: "%.2f", profitFactor)
    }

    private func formatAverageTrade(_ average: Double?) -> String {
        guard let average else { return "—" }
        return CurrencyFormatter.formatSigned(average, currency: preferences.currency)
    }

    private func winRateColor(_ winRate: Double?) -> Color {
        guard let winRate else { return AppTheme.secondaryText }
        return winRate >= 50 ? AppTheme.profitGreen : AppTheme.lossRed
    }

    private func profitFactorColor(_ stats: TradeStats) -> Color {
        if stats.hasInfiniteProfitFactor { return AppTheme.profitGreen }
        guard let profitFactor = stats.profitFactor else { return AppTheme.secondaryText }
        return profitFactor >= 1 ? AppTheme.profitGreen : AppTheme.lossRed
    }

    private func averageTradeColor(_ average: Double?) -> Color {
        guard let average else { return AppTheme.secondaryText }
        return average >= 0 ? AppTheme.profitGreen : AppTheme.lossRed
    }
}

private struct MetricCard: View {
    let title: String
    let value: String
    let valueColor: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.caption)
                .foregroundStyle(AppTheme.secondaryText)

            Text(value)
                .font(.title3.weight(.semibold))
                .foregroundStyle(valueColor)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(AppTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

#Preview {
    StatsView()
        .appEnvironment()
        .modelContainer(for: Trade.self, inMemory: true)
}
