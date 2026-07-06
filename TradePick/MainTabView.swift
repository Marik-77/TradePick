//
//  MainTabView.swift
//  TradePick
//
//  Created by Mark Volkov on 03.07.2026.
//

import SwiftData
import SwiftUI

enum MainTab: CaseIterable, Hashable {
    case journal
    case stats
    case calendar

    func title(using preferences: AppPreferences) -> String {
        switch self {
        case .journal: preferences.t(.journalTab)
        case .stats: preferences.t(.statsTab)
        case .calendar: preferences.t(.heatmapTab)
        }
    }

    var systemImage: String {
        switch self {
        case .journal: "list.bullet.rectangle"
        case .stats: "chart.line.uptrend.xyaxis"
        case .calendar: "calendar"
        }
    }
}

struct AppTabBar: View {
    @Bindable private var navigation = AppNavigation.shared
    @Bindable private var preferences = AppPreferences.shared

    var body: some View {
        HStack(spacing: 0) {
            ForEach(MainTab.allCases, id: \.self) { tab in
                Button {
                    navigation.selectedTab = tab
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: tab.systemImage)
                            .font(.system(size: 22, weight: .semibold))
                            .symbolVariant(navigation.selectedTab == tab ? .fill : .none)

                        Text(tab.title(using: preferences))
                            .font(.caption.weight(.semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .foregroundStyle(
                        navigation.selectedTab == tab
                            ? AppTheme.accentGreen
                            : AppTheme.tabBarInactive
                    )
                    .background(
                        navigation.selectedTab == tab
                            ? AppTheme.accentGreen.opacity(0.14)
                            : Color.clear
                    )
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 4)
        .frame(minHeight: 64)
        .background(Color.white)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(AppTheme.tabBarBorder)
                .frame(height: 1)
        }
        .shadow(color: Color.black.opacity(0.25), radius: 10, x: 0, y: -3)
    }
}

#Preview {
    AppTabBar()
        .appEnvironment()
}
