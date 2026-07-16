//
//  HeatmapView.swift
//  TradePick
//
//  Created by Mark Volkov on 03.07.2026.
//

import SwiftData
import SwiftUI

struct HeatmapView: View {
    @Bindable private var preferences = AppPreferences.shared

    let month: Date
    let trades: [Trade]
    let onDaySelected: (Date) -> Void

    private var calendar: Calendar {
        var calendar = Calendar.current
        calendar.locale = preferences.language.locale
        return calendar
    }

    private var cells: [HeatmapCell] {
        TradeHeatmapBuilder.cells(for: month, trades: trades, calendar: calendar)
    }

    private var weekdaySymbols: [String] {
        TradeHeatmapBuilder.weekdaySymbols(calendar: calendar, locale: preferences.language.locale)
    }

    private let columns = Array(repeating: GridItem(.flexible(minimum: 36), spacing: 6), count: 7)

    var body: some View {
        VStack(spacing: 12) {
            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(Array(weekdaySymbols.enumerated()), id: \.offset) { _, symbol in
                    Text(symbol)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(ThemePalette.secondaryText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity)
                }
            }

            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(cells) { cell in
                    switch cell {
                    case .padding:
                        Color.clear
                            .aspectRatio(1, contentMode: .fit)
                    case .day(let date, let dayNumber, let result):
                        Button {
                            onDaySelected(date)
                        } label: {
                            HeatmapDayCell(dayNumber: dayNumber, result: result)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            heatmapLegend
        }
    }

    private var heatmapLegend: some View {
        HStack(spacing: 16) {
            legendItem(color: ThemePalette.profitGreen, title: preferences.t(.heatmapLegendProfit))
            legendItem(color: ThemePalette.lossRed, title: preferences.t(.heatmapLegendLoss))
            legendItem(color: ThemePalette.secondaryText.opacity(0.35), title: preferences.t(.heatmapLegendEmpty))
        }
        .font(.caption2)
        .foregroundStyle(ThemePalette.secondaryText)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func legendItem(color: Color, title: String) -> some View {
        HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 4)
                .fill(color)
                .frame(width: 12, height: 12)
            Text(title)
        }
    }
}

private struct HeatmapDayCell: View {
    let dayNumber: Int
    let result: DayTradingResult

    private var backgroundColor: Color {
        switch result {
        case .noTrades:
            ThemePalette.secondaryText.opacity(result.fillOpacity)
        case .profit:
            ThemePalette.profitGreen.opacity(result.fillOpacity)
        case .loss:
            ThemePalette.lossRed.opacity(result.fillOpacity)
        }
    }

    private var textColor: Color {
        switch result {
        case .noTrades:
            Color.primary.opacity(0.55)
        case .profit, .loss:
            .black.opacity(0.85)
        }
    }

    var body: some View {
        GeometryReader { geometry in
            let side = min(geometry.size.width, geometry.size.height)
            let fontSize = max(11, min(side * 0.42, 16))

            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(backgroundColor)

                Text("\(dayNumber)")
                    .font(.system(size: fontSize, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(textColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .allowsTightening(true)
                    .padding(2)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .frame(maxWidth: .infinity)
    }
}

struct HeatmapScreenView: View {
    @Query(sort: \Trade.closeDate, order: .reverse) private var allTrades: [Trade]
    @Environment(\.tickColorScheme) private var tickColorScheme
    @Bindable private var preferences = AppPreferences.shared

    @State private var selectedMonth = Date()
    @State private var selectedDay: SelectedHeatmapDay?

    private var calendar: Calendar {
        var calendar = Calendar.current
        calendar.locale = preferences.language.locale
        return calendar
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    monthPicker

                    HeatmapView(month: selectedMonth, trades: allTrades) { date in
                        selectedDay = SelectedHeatmapDay(date: date)
                    }
                    .padding(16)
                    .background(ThemePalette.cardBackground(for: tickColorScheme))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .padding(20)
            }
            .background(ThemePalette.background(for: tickColorScheme).ignoresSafeArea(edges: [.top, .horizontal]))
            .navigationTitle(preferences.t(.heatmapTitle))
            .navigationBarTitleDisplayMode(.inline)
            .tickNavigationBar()
        }
        .sheet(item: $selectedDay) { day in
            DayTradesSheet(
                date: day.date,
                trades: TradeHeatmapBuilder.trades(on: day.date, from: allTrades, calendar: calendar)
            )
            .appEnvironment()
        }
    }

    private var monthPicker: some View {
        HStack {
            Button {
                shiftMonth(by: -1)
            } label: {
                Image(systemName: "chevron.left")
                    .fontWeight(.semibold)
                    .frame(width: 36, height: 36)
            }

            Spacer()

            Text(selectedMonth, format: .dateTime.month(.wide).year())
                .font(.headline)
                .foregroundStyle(.primary)

            Spacer()

            Button {
                shiftMonth(by: 1)
            } label: {
                Image(systemName: "chevron.right")
                    .fontWeight(.semibold)
                    .frame(width: 36, height: 36)
            }
        }
        .foregroundStyle(.primary)
    }

    private func shiftMonth(by value: Int) {
        if let newDate = calendar.date(byAdding: .month, value: value, to: selectedMonth) {
            selectedMonth = newDate
        }
    }
}

private struct DayTradesSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.tickColorScheme) private var tickColorScheme
    @Bindable private var preferences = AppPreferences.shared

    let date: Date
    let trades: [Trade]

    private var dailyTotal: Double {
        trades
            .filter { !$0.isBalanceAdjustment }
            .reduce(0) { $0 + $1.profitLoss }
    }

    private var dailyTotalColor: Color {
        dailyTotal >= 0 ? ThemePalette.profitGreen : ThemePalette.lossRed
    }

    var body: some View {
        NavigationStack {
            ZStack {
                ThemePalette.background(for: tickColorScheme).ignoresSafeArea()

                if trades.isEmpty {
                    ContentUnavailableView {
                        Label(preferences.t(.noTrades), systemImage: "calendar")
                    } description: {
                        Text(preferences.t(.noTradesThisDay))
                    }
                    .foregroundStyle(ThemePalette.secondaryText)
                } else {
                    List {
                        Section {
                            HStack {
                                Text(preferences.t(.dayTotal))
                                    .foregroundStyle(ThemePalette.secondaryText)
                                Spacer()
                                Text(CurrencyFormatter.formatSigned(dailyTotal, currency: preferences.currency))
                                    .font(.headline.weight(.semibold))
                                    .foregroundStyle(dailyTotalColor)
                            }
                            .listRowBackground(ThemePalette.cardBackground(for: tickColorScheme))
                        }

                        Section {
                            ForEach(trades) { trade in
                                DayTradeRow(trade: trade)
                                    .listRowBackground(ThemePalette.cardBackground(for: tickColorScheme))
                                    .listRowSeparatorTint(ThemePalette.background(for: tickColorScheme))
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                    .scrollContentBackground(.hidden)
                }
            }
            .navigationTitle(date.formatted(.dateTime.day().month(.wide).year().locale(preferences.language.locale)))
            .navigationBarTitleDisplayMode(.inline)
            .tickNavigationBar()
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(preferences.t(.done)) { dismiss() }
                        .foregroundStyle(ThemePalette.accentGreen)
                }
            }
        }
    }
}

private struct DayTradeRow: View {
    @Bindable private var preferences = AppPreferences.shared

    let trade: Trade

    private var profitLossColor: Color {
        trade.profitLoss >= 0 ? ThemePalette.profitGreen : ThemePalette.lossRed
    }

    var body: some View {
        HStack(spacing: 8) {
            Text(trade.displayTicker(using: preferences))
                .font(.body.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .frame(width: 90, alignment: .leading)
                .layoutPriority(0)

            Text(trade.closeDate, format: .dateTime.day().month(.abbreviated))
                .font(.subheadline)
                .foregroundStyle(ThemePalette.secondaryText)
                .lineLimit(1)
                .frame(width: 72, alignment: .center)
                .layoutPriority(0)

            Text(CurrencyFormatter.formatSigned(trade.profitLoss, currency: preferences.currency))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(profitLossColor)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.trailing, 12)
                .layoutPriority(1)
        }
        .padding(.vertical, 4)
    }
}

#Preview("Heatmap") {
    HeatmapScreenView()
        .appEnvironment()
        .modelContainer(for: Trade.self, inMemory: true)
}
