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

    private var monthRestoreCandidates: [Trade] {
        viewModel.tradesForMonthRestore(from: trades)
    }

    private var dayRestoreCandidates: [Trade] {
        viewModel.tradesForDayRestore(from: trades)
    }

    private var fullRestoreCandidates: [Trade] {
        viewModel.tradesForFullRestore(from: trades)
    }

    private var hasExcludedTrades: Bool {
        !fullRestoreCandidates.isEmpty
    }

    private var analyticsTrades: [Trade] {
        viewModel.statsVisibleTrades(from: trades)
    }

    private var profitabilityAnalytics: ProfitabilityAnalytics {
        StatsAnalytics.computeProfitability(
            from: analyticsTrades,
            monthCount: viewModel.analyticsMonthCount,
            language: preferences.language
        )
    }

    private var portfolioAnalytics: PortfolioAnalytics {
        StatsAnalytics.computePortfolio(
            from: analyticsTrades,
            monthCount: viewModel.analyticsMonthCount,
            language: preferences.language
        )
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    filterSection
                    profitabilityAnalyticsSection
                    portfolioAnalyticsSection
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
            .task(id: benchmarkComparisonTaskID) {
                await refreshBenchmarkComparisons()
            }
            .fullScreenCover(isPresented: $viewModel.isFullscreenChartPresented) {
                StatsFullscreenChartView(
                    equityCurve: stats.equityCurve,
                    refreshToken: viewModel.chartRefreshToken,
                    onClose: { viewModel.isFullscreenChartPresented = false }
                )
                .appEnvironment()
            }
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
            .alert(preferences.t(.statsRestoreMonthTitle), isPresented: $viewModel.showRestoreMonthConfirmation) {
                Button(preferences.t(.statsRestoreAction), action: restoreMonthData)
                Button(preferences.t(.cancel), role: .cancel) {}
            } message: {
                Text(preferences.t(.statsRestoreMonthMessage))
            }
            .alert(preferences.t(.statsRestoreDayTitle), isPresented: $viewModel.showRestoreDayConfirmation) {
                Button(preferences.t(.statsRestoreAction), action: restoreDayData)
                Button(preferences.t(.cancel), role: .cancel) {}
            } message: {
                Text(preferences.t(.statsRestoreDayMessage))
            }
            .alert(preferences.t(.statsRestoreAllTitle), isPresented: $viewModel.showRestoreAllConfirmation) {
                Button(preferences.t(.statsRestoreAction), action: restoreAllData)
                Button(preferences.t(.cancel), role: .cancel) {}
            } message: {
                Text(preferences.t(.statsRestoreAllMessage))
            }
            .alert(preferences.t(.statsProfitabilityInfoTitle), isPresented: $viewModel.showProfitabilityInfo) {
                Button(preferences.t(.ok), role: .cancel) {}
            } message: {
                Text(preferences.t(.statsProfitabilityInfoMessage))
            }
        }
    }

    private var filterSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(preferences.t(.statsPeriod))
                    .font(.headline)
                    .foregroundStyle(.primary)

                Spacer()

                Button {
                    viewModel.resetFilters()
                } label: {
                    Label(preferences.t(.statsResetFilters), systemImage: "arrow.counterclockwise")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(ThemePalette.accentGreen)
                }
                .buttonStyle(.plain)
                .opacity(viewModel.selectedFilter == .allTime ? 0.45 : 1)
                .disabled(viewModel.selectedFilter == .allTime)
            }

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

    private var profitabilityAnalyticsSection: some View {
        ProfitabilityAnalyticsCard(
            analytics: profitabilityAnalytics,
            comparison: viewModel.profitabilityComparison,
            isLoadingComparisons: viewModel.isLoadingComparisons,
            onMonthsTap: { viewModel.toggleAnalyticsMonthWindow() },
            onInfoTap: { viewModel.showProfitabilityInfo = true }
        )
    }

    private var benchmarkComparisonTaskID: String {
        let returnValue = profitabilityAnalytics.currentMonthReturnPercent.map { String($0) } ?? "nil"
        return "\(analyticsTrades.count)-\(returnValue)-\(profitabilityAnalytics.currentMonth.timeIntervalSince1970)-\(preferences.annualInflationPercent)-\(viewModel.chartRefreshToken)"
    }

    private func refreshBenchmarkComparisons() async {
        await viewModel.refreshBenchmarkComparisons(
            portfolioReturnPercent: profitabilityAnalytics.currentMonthReturnPercent,
            month: profitabilityAnalytics.currentMonth,
            annualInflationPercent: preferences.annualInflationPercent
        )
    }

    private var portfolioAnalyticsSection: some View {
        PortfolioAnalyticsCard(
            analytics: portfolioAnalytics,
            onMonthsTap: { viewModel.toggleAnalyticsMonthWindow() }
        )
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

            if hasExcludedTrades {
                Divider()
                    .padding(.vertical, 4)

                Text(preferences.t(.statsRestoreDataSection))
                    .font(.headline)
                    .foregroundStyle(.primary)

                Button {
                    viewModel.showRestoreMonthConfirmation = true
                } label: {
                    Label(preferences.t(.statsRestoreMonth), systemImage: "calendar.badge.plus")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .disabled(monthRestoreCandidates.isEmpty)

                Button {
                    viewModel.showRestoreDayConfirmation = true
                } label: {
                    Label(preferences.t(.statsRestoreDay), systemImage: "calendar.badge.clock")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .disabled(dayRestoreCandidates.isEmpty)

                Button {
                    viewModel.showRestoreAllConfirmation = true
                } label: {
                    Label(preferences.t(.statsRestoreAll), systemImage: "arrow.clockwise")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .disabled(fullRestoreCandidates.isEmpty)
            }
        }
        .padding(16)
        .background(ThemePalette.cardBackground(for: tickColorScheme))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var equityChartSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(preferences.t(.equityCurve))
                    .font(.headline)
                    .foregroundStyle(.primary)

                Spacer()

                if !stats.equityCurve.isEmpty {
                    Button {
                        viewModel.isFullscreenChartPresented = true
                    } label: {
                        Image(systemName: "arrow.up.left.and.arrow.down.right")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(ThemePalette.accentGreen)
                            .frame(width: 32, height: 32)
                            .background(ThemePalette.accentGreen.opacity(0.12))
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(preferences.t(.statsFullscreenChart))
                }
            }

            EquityChartView(
                equityCurve: stats.equityCurve,
                chartHeight: 240,
                refreshToken: viewModel.chartRefreshToken
            )
            .id(viewModel.chartRefreshToken)
            .equityChartCardStyle(tickColorScheme: tickColorScheme)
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
        viewModel.refreshChart()
    }

    private func resetDayData() {
        tradeService.excludeTradesFromStats(dayResetCandidates)
        viewModel.refreshChart()
    }

    private func resetAllData() {
        tradeService.excludeTradesFromStats(fullResetCandidates)
        viewModel.refreshChart()
    }

    private func restoreMonthData() {
        tradeService.restoreTradesInStats(monthRestoreCandidates)
        viewModel.refreshChart()
    }

    private func restoreDayData() {
        tradeService.restoreTradesInStats(dayRestoreCandidates)
        viewModel.refreshChart()
    }

    private func restoreAllData() {
        tradeService.restoreTradesInStats(fullRestoreCandidates)
        viewModel.refreshChart()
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

private struct EquityChartView: View {
    @Environment(\.tickColorScheme) private var tickColorScheme
    @Bindable private var preferences = AppPreferences.shared

    let equityCurve: [EquityPoint]
    let chartHeight: CGFloat
    let refreshToken: UUID

    var body: some View {
        Group {
            if equityCurve.isEmpty {
                ContentUnavailableView {
                    Label(preferences.t(.noStatsData), systemImage: "chart.xyaxis.line")
                } description: {
                    Text(preferences.t(.noStatsDataDescription))
                }
                .foregroundStyle(ThemePalette.secondaryText)
            } else {
                EquityChartContent(
                    equityCurve: equityCurve,
                    chartHeight: chartHeight,
                    isInteractive: false,
                    visibleDomainLength: .constant(0),
                    scrollPosition: .constant(Date()),
                    refreshToken: refreshToken
                )
            }
        }
        .frame(height: chartHeight + EquityChartMetrics.axisHeight)
        .frame(maxWidth: .infinity)
    }
}

private enum EquityChartMetrics {
    static let axisHeight: CGFloat = 52
}

private struct EquityChartContent: View {
    @Environment(\.tickColorScheme) private var tickColorScheme
    @Bindable private var preferences = AppPreferences.shared

    let equityCurve: [EquityPoint]
    let chartHeight: CGFloat
    let isInteractive: Bool
    @Binding var visibleDomainLength: TimeInterval
    @Binding var scrollPosition: Date
    let refreshToken: UUID

    @State private var lastMagnification: CGFloat = 1.0

    private var dateRange: (start: Date, end: Date, length: TimeInterval)? {
        guard equityCurve.count >= 2,
              let first = equityCurve.first?.date,
              let last = equityCurve.last?.date else {
            return nil
        }
        let length = max(last.timeIntervalSince(first), 86_400)
        return (first, last, length)
    }

    private var defaultVisibleDomain: TimeInterval {
        guard let range = dateRange else { return 86_400 * 14 }
        return min(range.length, max(range.length / 3, 86_400 * 14))
    }

    private var minVisibleDomain: TimeInterval {
        guard let range = dateRange else { return 86_400 }
        if equityCurve.count <= 4 {
            return range.length
        }
        return max(range.length / 20, 86_400 * 2)
    }

    private var preferredScrollPosition: Date {
        guard let range = dateRange else { return Date() }
        return range.start.addingTimeInterval(range.length / 2)
    }

    private var resolvedVisibleDomain: TimeInterval {
        guard let range = dateRange else { return defaultVisibleDomain }
        let base = visibleDomainLength > 0 ? visibleDomainLength : defaultVisibleDomain
        return min(max(base, minVisibleDomain), range.length)
    }

    private var yBaseline: Double {
        let values = equityCurve.map(\.cumulativeProfit)
        guard let minValue = values.min() else { return 0 }
        return min(0, minValue)
    }

    private var yDomain: ClosedRange<Double> {
        let values = equityCurve.map(\.cumulativeProfit)
        guard let minValue = values.min(), let maxValue = values.max() else {
            return 0...1
        }
        let padding = max((maxValue - minValue) * 0.12, 250)
        return (min(yBaseline, minValue - padding))...(maxValue + padding)
    }

    var body: some View {
        chart
            .frame(height: chartHeight + EquityChartMetrics.axisHeight)
            .onAppear {
                guard isInteractive else { return }
                if visibleDomainLength <= 0 {
                    visibleDomainLength = defaultVisibleDomain
                }
                scrollPosition = preferredScrollPosition
            }
            .onChange(of: refreshToken) { _, _ in
                guard isInteractive else { return }
                visibleDomainLength = defaultVisibleDomain
                scrollPosition = preferredScrollPosition
                lastMagnification = 1.0
            }
    }

    @ViewBuilder
    private var chart: some View {
        let baseChart = Chart(equityCurve) { point in
            AreaMark(
                x: .value(preferences.t(.chartAxisTime), point.date),
                yStart: .value(preferences.t(.chartAxisProfit), yBaseline),
                yEnd: .value(preferences.t(.chartAxisProfit), point.cumulativeProfit)
            )
            .foregroundStyle(
                LinearGradient(
                    colors: [
                        ThemePalette.accentGreen.opacity(0.28),
                        ThemePalette.accentGreen.opacity(0.02)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .interpolationMethod(.linear)

            LineMark(
                x: .value(preferences.t(.chartAxisTime), point.date),
                y: .value(preferences.t(.chartAxisProfit), point.cumulativeProfit)
            )
            .foregroundStyle(ThemePalette.accentGreen)
            .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
            .interpolationMethod(.linear)
        }
        .chartXScale(domain: xScaleDomain)
        .chartYScale(domain: yDomain)
        .chartXAxis {
            AxisMarks(values: xAxisMarkDates) { _ in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                    .foregroundStyle(ThemePalette.secondaryText.opacity(0.2))
            }
        }
        .chartYAxis {
            AxisMarks { _ in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                    .foregroundStyle(ThemePalette.secondaryText.opacity(0.25))
                AxisValueLabel()
                    .font(.caption2)
                    .foregroundStyle(ThemePalette.secondaryText)
            }
        }
        .chartOverlay { proxy in
            EquityChartXAxisLabelsOverlay(
                dates: xAxisMarkDates,
                format: xAxisLabelFormat,
                proxy: proxy
            )
        }
        .chartPlotStyle { plot in
            plot
                .background(ThemePalette.cardBackground(for: tickColorScheme).opacity(0.35))
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }

        if isInteractive, dateRange != nil {
            baseChart
                .chartScrollableAxes(.horizontal)
                .chartXVisibleDomain(length: resolvedVisibleDomain)
                .chartScrollPosition(x: $scrollPosition)
                .chartGesture { _ in
                    MagnifyGesture()
                        .onChanged { value in
                            let delta = value.magnification / lastMagnification
                            lastMagnification = value.magnification
                            let nextLength = resolvedVisibleDomain / Double(delta)
                            visibleDomainLength = min(
                                max(nextLength, minVisibleDomain),
                                dateRange?.length ?? nextLength
                            )
                            scrollPosition = preferredScrollPosition
                        }
                        .onEnded { _ in
                            lastMagnification = 1.0
                        }
                }
        } else {
            baseChart
        }
    }

    private var xScaleDomain: ClosedRange<Date> {
        guard let range = dateRange else {
            let now = Date()
            return now...now
        }
        return range.start...range.end
    }

    private var xAxisMarkDates: [Date] {
        guard let range = dateRange else { return [] }

        let calendar = Calendar.current
        let uniqueDays = Array(
            Set(equityCurve.map { calendar.startOfDay(for: $0.date) })
        ).sorted()

        if uniqueDays.count <= 1 {
            return equityCurve.map(\.date)
        }

        if uniqueDays.count <= 7 {
            return uniqueDays
        }

        let start = calendar.startOfDay(for: range.start)
        let end = calendar.startOfDay(for: range.end)
        let dayCount = max(calendar.dateComponents([.day], from: start, to: end).day ?? 0, 1)

        let visibleDays = max(1, Int(ceil(resolvedVisibleDomain / 86_400)))
        let markCount: Int
        if visibleDays <= 7 {
            markCount = min(7, dayCount + 1)
        } else if visibleDays <= 31 {
            markCount = 6
        } else {
            markCount = 5
        }

        let step = max(1, dayCount / max(markCount - 1, 1))
        return (0..<markCount).map { index in
            let offset = min(index * step, dayCount)
            return calendar.date(byAdding: .day, value: offset, to: start) ?? start
        }
    }

    private var xAxisLabelFormat: Date.FormatStyle {
        let visibleDays = resolvedVisibleDomain / 86_400
        if visibleDays > 300 {
            return .dateTime.month(.abbreviated).year(.twoDigits)
        }
        if visibleDays > 45 {
            return .dateTime.month(.abbreviated).day()
        }
        return .dateTime.day().month(.abbreviated)
    }
}

private struct EquityChartXAxisLabelsOverlay: View {
    let dates: [Date]
    let format: Date.FormatStyle
    let proxy: ChartProxy

    var body: some View {
        GeometryReader { geometry in
            let plotFrame = geometry[proxy.plotAreaFrame]

            ForEach(dates, id: \.timeIntervalSince1970) { date in
                if let xPosition = proxy.position(forX: date) {
                    let absoluteX = plotFrame.minX + xPosition
                    if absoluteX >= plotFrame.minX - 4, absoluteX <= plotFrame.maxX + 4 {
                        Text(date, format: format)
                            .font(.caption2)
                            .foregroundStyle(ThemePalette.secondaryText)
                            .fixedSize()
                            .position(x: absoluteX, y: plotFrame.maxY + 18)
                    }
                }
            }
        }
    }
}

private struct InteractiveEquityChartView: View {
    let equityCurve: [EquityPoint]
    let chartHeight: CGFloat
    let refreshToken: UUID

    @State private var visibleDomainLength: TimeInterval = 0
    @State private var scrollPosition: Date

    init(equityCurve: [EquityPoint], chartHeight: CGFloat, refreshToken: UUID) {
        self.equityCurve = equityCurve
        self.chartHeight = chartHeight
        self.refreshToken = refreshToken

        if let first = equityCurve.first?.date, let last = equityCurve.last?.date {
            let midpoint = first.addingTimeInterval(last.timeIntervalSince(first) / 2)
            _scrollPosition = State(initialValue: midpoint)
        } else {
            _scrollPosition = State(initialValue: Date())
        }
    }

    var body: some View {
        EquityChartContent(
            equityCurve: equityCurve,
            chartHeight: chartHeight,
            isInteractive: true,
            visibleDomainLength: $visibleDomainLength,
            scrollPosition: $scrollPosition,
            refreshToken: refreshToken
        )
    }
}

private struct StatsFullscreenChartView: View {
    @Environment(\.tickColorScheme) private var tickColorScheme
    @Bindable private var preferences = AppPreferences.shared

    let equityCurve: [EquityPoint]
    let refreshToken: UUID
    let onClose: () -> Void

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Text(preferences.t(.equityCurve))
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.primary)
                    .padding(.horizontal, 20)
                    .padding(.top, 8)

                InteractiveEquityChartView(
                    equityCurve: equityCurve,
                    chartHeight: 420,
                    refreshToken: refreshToken
                )
                .id(refreshToken)
                .equityChartCardStyle(tickColorScheme: tickColorScheme)
                .padding(.horizontal, 20)

                Text(preferences.t(.statsChartPinchHint))
                    .font(.caption)
                    .foregroundStyle(ThemePalette.secondaryText)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.horizontal, 20)

                Spacer(minLength: 0)
            }
            .background(ThemePalette.background(for: tickColorScheme).ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .tickNavigationBar()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(action: onClose) {
                        Image(systemName: "xmark")
                            .font(.body.weight(.semibold))
                    }
                    .accessibilityLabel(preferences.t(.cancel))
                }
            }
        }
    }
}

private extension View {
    func equityChartCardStyle(tickColorScheme: ColorScheme) -> some View {
        padding(.horizontal, 12)
            .padding(.top, 12)
            .padding(.bottom, 28)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(ThemePalette.cardBackground(for: tickColorScheme))
            )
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
