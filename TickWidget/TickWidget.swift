//
//  TickWidget.swift
//  TickWidget
//
//  Created by Mark Volkov on 16.07.2026.
//

import SwiftUI
import WidgetKit

struct TickEntry: TimelineEntry {
    let date: Date
    let balance: Double
    let dailyProfit: Double
    let currencyCode: String
    let themeCode: String
}

struct TickWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> TickEntry {
        TickEntry(date: .now, balance: 12_450, dailyProfit: 320.5, currencyCode: "usd", themeCode: "dark")
    }

    func getSnapshot(in context: Context, completion: @escaping (TickEntry) -> Void) {
        completion(makeEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TickEntry>) -> Void) {
        let entry = makeEntry()
        let refreshDate = Calendar.current.date(byAdding: .minute, value: 30, to: .now) ?? .now.addingTimeInterval(1_800)
        completion(Timeline(entries: [entry], policy: .after(refreshDate)))
    }

    private func makeEntry() -> TickEntry {
        let snapshot = WidgetSharedStorage.load()
        return TickEntry(
            date: snapshot.updatedAt == .distantPast ? .now : snapshot.updatedAt,
            balance: snapshot.balance,
            dailyProfit: snapshot.dailyProfit,
            currencyCode: snapshot.currencyCode,
            themeCode: snapshot.themeCode
        )
    }
}

struct TickWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var systemColorScheme

    let entry: TickEntry

    private var isDark: Bool {
        let theme = WidgetStoredTheme(code: entry.themeCode)
        return theme.resolvedColorScheme(systemScheme: systemColorScheme) == .dark
    }

    private var profitColor: Color {
        if entry.dailyProfit > 0 {
            WidgetColors.profitGreen
        } else if entry.dailyProfit < 0 {
            WidgetColors.lossRed
        } else {
            WidgetColors.secondaryText(isDark: isDark)
        }
    }

    var body: some View {
        Group {
            switch family {
            case .systemMedium:
                mediumLayout
            default:
                smallLayout
            }
        }
        .containerBackground(for: .widget) {
            WidgetColors.background(isDark: isDark)
        }
        .environment(\.colorScheme, isDark ? .dark : .light)
    }

    private var header: some View {
        HStack(spacing: 8) {
            Image(systemName: "chart.line.uptrend.xyaxis")
                .font(.caption.weight(.bold))
                .foregroundStyle(WidgetColors.accentGreen)

            Text("Tick")
                .font(.headline.weight(.bold))
                .foregroundStyle(WidgetColors.primaryText(isDark: isDark))
        }
    }

    private var smallLayout: some View {
        VStack(alignment: .leading, spacing: 10) {
            header

            metricBlock(
                title: "Баланс",
                value: WidgetCurrencyFormatter.formatAmount(entry.balance, currencyCode: entry.currencyCode),
                valueColor: WidgetColors.primaryText(isDark: isDark)
            )

            metricBlock(
                title: "Сегодня",
                value: WidgetCurrencyFormatter.formatSigned(entry.dailyProfit, currencyCode: entry.currencyCode),
                valueColor: profitColor
            )
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var mediumLayout: some View {
        VStack(alignment: .leading, spacing: 12) {
            header

            HStack(spacing: 12) {
                metricCard(
                    title: "Баланс",
                    value: WidgetCurrencyFormatter.formatAmount(entry.balance, currencyCode: entry.currencyCode),
                    valueColor: WidgetColors.primaryText(isDark: isDark)
                )

                metricCard(
                    title: "Прибыль за сегодня",
                    value: WidgetCurrencyFormatter.formatSigned(entry.dailyProfit, currencyCode: entry.currencyCode),
                    valueColor: profitColor
                )
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func metricBlock(title: String, value: String, valueColor: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(WidgetColors.secondaryText(isDark: isDark))
            Text(value)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(valueColor)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
        }
    }

    private func metricCard(title: String, value: String, valueColor: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption)
                .foregroundStyle(WidgetColors.secondaryText(isDark: isDark))
            Text(value)
                .font(.title3.weight(.semibold))
                .foregroundStyle(valueColor)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(WidgetColors.cardBackground(isDark: isDark))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

struct TickWidget: Widget {
    let kind = "TickWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: TickWidgetProvider()) { entry in
            TickWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Tick")
        .description("Баланс и прибыль за сегодня")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct TickWidgetBundle: WidgetBundle {
    var body: some Widget {
        TickWidget()
    }
}
