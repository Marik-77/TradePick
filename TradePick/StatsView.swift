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
    @Environment(\.modelContext) private var modelContext
    @Environment(\.tickColorScheme) private var tickColorScheme
    @Bindable private var preferences = AppPreferences.shared
    @State private var viewModel = StatsViewModel()

    private var tradeService: TradeService {
        TradeService(modelContext: modelContext)
    }

    private var filteredTrades: [Trade] {
        viewModel.filteredTrades(from: trades)
    }

    private var stats: TradeStats {
        TradeStats.compute(from: filteredTrades)
    }

    private var monthResetCandidates: [Trade] {
        viewModel.tradesForMonthReset(from: trades)
    }

    private var dayResetCandidates: [Trade] {
        viewModel.tradesForDayReset(from: trades)
    }

    private var fullResetCandidates: [Trade] {
        viewModel.tradesForFullReset(from: trades)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    filterSection
                    resetSection
                    equityChartSection
                    metricsSection
                }
                .padding(20)
            }
            .background(ThemePalette.background(for: tickColorScheme).ignoresSafeArea(edges: [.top, .horizontal]))
            .navigationTitle(preferences.t(.statsTitle))
            .navigationBarTitleDisplayMode(.inline)
            .tickNavigationBar()
            .alert(preferences.t(.statsResetMonthTitle), isPresented: $viewModel.showResetMonthConfirmation) {
                Button(preferences.t(.statsResetAction), role: .destructive, action: resetMonthData)
                Button(preferences.t(.cancel), role: .cancel) {}
            } message: {
                Text(preferences.t(.statsResetMonthMessage))
            }
            .alert(preferences.t(.statsResetDayTitle), isPresented: $viewModel.showResetDayConfirmation) {
                Button(preferences.t(.statsResetAction), role: .destructive, action: resetDayData)
                Button(preferences.t(.cancel), role: .cancel) {}
            } message: {
                Text(preferences.t(.statsResetDayMessage))
            }
            .alert(preferences.t(.statsResetAllTitle), isPresented: $viewModel.showResetAllConfirmation) {
                Button(preferences.t(.statsResetAction), role: .destructive, action: resetAllData)
                Button(preferences.t(.cancel), role: .cancel) {}
            } message: {
                Text(preferences.t(.statsResetAllMessage))
            }
        }
    }

    private var filterSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(preferences.t(.statsPeriod))
                .font(.headline)
                .foregroundStyle(.primary)

            Picker(preferences.t(.statsPeriod), selection: $viewModel.selectedFilter) {
                ForEach(StatsTimeFilter.allCases) { filter in
                    Text(filter.title(language: preferences.language)).tag(filter)
                }
            }
            .pickerStyle(.segmented)

            if viewModel.selectedFilter == .custom {
                VStack(spacing: 8) {
                    DatePicker(
                        preferences.t(.statsFromDate),
                        selection: $viewModel.customStartDate,
                        displayedComponents: .date
                    )
                    .onChange(of: viewModel.customStartDate) { _, _ in
                        viewModel.normalizeCustomRange()
                    }

                    DatePicker(
                        preferences.t(.statsToDate),
                        selection: $viewModel.customEndDate,
                        displayedComponents: .date
                    )
                    .onChange(of: viewModel.customEndDate) { _, _ in
                        viewModel.normalizeCustomRange()
                    }
                }
                .font(.subheadline)
            }
        }
        .padding(16)
        .background(ThemePalette.cardBackground(for: tickColorScheme))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var resetSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(preferences.t(.statsResetDataSection))
                .font(.headline)
                .foregroundStyle(.primary)

            DatePicker(
                preferences.t(.statsMonth),
                selection: $viewModel.resetMonthDate,
                displayedComponents: .date
            )
            .font(.subheadline)

            Button(role: .destructive) {
                viewModel.showResetMonthConfirmation = true
            } label: {
                Label(preferences.t(.statsResetMonth), systemImage: "calendar.badge.minus")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .disabled(monthResetCandidates.isEmpty)

            DatePicker(
                preferences.t(.closeDate),
                selection: $viewModel.resetDayDate,
                displayedComponents: .date
            )
            .font(.subheadline)

            Button(role: .destructive) {
                viewModel.showResetDayConfirmation = true
            } label: {
                Label(preferences.t(.statsResetDay), systemImage: "calendar")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .disabled(dayResetCandidates.isEmpty)

            Button(role: .destructive) {
                viewModel.showResetAllConfirmation = true
            } label: {
                Label(preferences.t(.statsResetAll), systemImage: "arrow.counterclockwise")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .disabled(fullResetCandidates.isEmpty)
        }
        .padding(16)
        .background(ThemePalette.cardBackground(for: tickColorScheme))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var equityChartSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(preferences.t(.equityCurve))
                .font(.headline)
                .foregroundStyle(.primary)

            Group {
                if stats.equityCurve.isEmpty {
                    ContentUnavailableView {
                        Label(preferences.t(.noStatsData), systemImage: "chart.xyaxis.line")
                    } description: {
                        Text(preferences.t(.noStatsDataDescription))
                    }
                    .foregroundStyle(ThemePalette.secondaryText)
                } else {
                    Chart(stats.equityCurve) { point in
                        LineMark(
                            x: .value(preferences.t(.chartAxisTime), point.date),
                            y: .value(preferences.t(.chartAxisProfit), point.cumulativeProfit)
                        )
                        .foregroundStyle(ThemePalette.accentGreen)
                        .interpolationMethod(.catmullRom)

                        AreaMark(
                            x: .value(preferences.t(.chartAxisTime), point.date),
                            y: .value(preferences.t(.chartAxisProfit), point.cumulativeProfit)
                        )
                        .foregroundStyle(
                            LinearGradient(
                                colors: [
                                    ThemePalette.accentGreen.opacity(0.35),
                                    ThemePalette.accentGreen.opacity(0.02)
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
                                .foregroundStyle(ThemePalette.secondaryText.opacity(0.25))
                            AxisValueLabel()
                                .foregroundStyle(ThemePalette.secondaryText)
                        }
                    }
                    .chartYAxis {
                        AxisMarks { _ in
                            AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                                .foregroundStyle(ThemePalette.secondaryText.opacity(0.25))
                            AxisValueLabel()
                                .foregroundStyle(ThemePalette.secondaryText)
                        }
                    }
                    .chartPlotStyle { plot in
                        plot
                            .background(ThemePalette.cardBackground(for: tickColorScheme).opacity(0.35))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }
            }
            .frame(height: 240)
            .frame(maxWidth: .infinity)
            .padding(16)
            .background(ThemePalette.cardBackground(for: tickColorScheme))
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
    }

    private var metricsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(preferences.t(.mainMetrics))
                .font(.headline)
                .foregroundStyle(.primary)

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

    private func resetMonthData() {
        tradeService.excludeTradesFromStats(monthResetCandidates)
    }

    private func resetDayData() {
        tradeService.excludeTradesFromStats(dayResetCandidates)
    }

    private func resetAllData() {
        tradeService.excludeTradesFromStats(fullResetCandidates)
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
        guard let winRate else { return ThemePalette.secondaryText }
        return winRate >= 50 ? ThemePalette.profitGreen : ThemePalette.lossRed
    }

    private func profitFactorColor(_ stats: TradeStats) -> Color {
        if stats.hasInfiniteProfitFactor { return ThemePalette.profitGreen }
        guard let profitFactor = stats.profitFactor else { return ThemePalette.secondaryText }
        return profitFactor >= 1 ? ThemePalette.profitGreen : ThemePalette.lossRed
    }

    private func averageTradeColor(_ average: Double?) -> Color {
        guard let average else { return ThemePalette.secondaryText }
        return average >= 0 ? ThemePalette.profitGreen : ThemePalette.lossRed
    }
}

private struct MetricCard: View {
    @Environment(\.tickColorScheme) private var tickColorScheme

    let title: String
    let value: String
    let valueColor: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.caption)
                .foregroundStyle(ThemePalette.secondaryText)

            Text(value)
                .font(.title3.weight(.semibold))
                .foregroundStyle(valueColor)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(ThemePalette.cardBackground(for: tickColorScheme))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

#Preview {
    StatsView()
        .appEnvironment()
        .modelContainer(for: Trade.self, inMemory: true)
}
