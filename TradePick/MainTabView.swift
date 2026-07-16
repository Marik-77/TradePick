//
//  MainTabView.swift
//  TradePick
//
//  Created by Mark Volkov on 03.07.2026.
//

import SwiftData
import SwiftUI

enum MainTab: CaseIterable, Hashable, Identifiable {
    case journal
    case stats
    case calendar

    var id: Self { self }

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

enum FloatingTabBarMetrics {
    static let barHeight: CGFloat = 56
    static let horizontalMargin: CGFloat = 24
    static let bottomMargin: CGFloat = 10
    static let selectionBarGap: CGFloat = 20
    static let contentBottomPadding: CGFloat = barHeight + bottomMargin + 20
}

struct FloatingTabBar: View {
    @Bindable private var navigation = AppNavigation.shared
    @Bindable private var preferences = AppPreferences.shared

    let onSettingsTap: () -> Void

    var body: some View {
        HStack(spacing: 4) {
            ForEach(MainTab.allCases) { tab in
                tabButton(tab)
            }

            settingsButton
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .frame(height: FloatingTabBarMetrics.barHeight)
        .background(barBackground)
        .padding(.horizontal, FloatingTabBarMetrics.horizontalMargin)
        .padding(.bottom, FloatingTabBarMetrics.bottomMargin)
    }

    private var barBackground: some View {
        Capsule(style: .continuous)
            .fill(.ultraThinMaterial)
            .overlay {
                Capsule(style: .continuous)
                    .stroke(Color.primary.opacity(0.12), lineWidth: 1)
            }
            .shadow(color: Color.black.opacity(0.45), radius: 18, y: 10)
    }

    private func tabButton(_ tab: MainTab) -> some View {
        let isSelected = navigation.selectedTab == tab

        return Button {
            withAnimation(.spring(response: 0.32, dampingFraction: 0.78)) {
                navigation.selectedTab = tab
            }
        } label: {
            ZStack {
                if isSelected {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color.primary.opacity(0.12))
                        .frame(width: 54, height: 42)
                }

                Image(systemName: tab.systemImage)
                    .font(.system(size: 21, weight: .semibold))
                    .symbolVariant(isSelected ? .fill : .none)
                    .foregroundStyle(isSelected ? Color.primary : ThemePalette.secondaryText)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tab.title(using: preferences))
    }

    private var settingsButton: some View {
        Button(action: onSettingsTap) {
            Image(systemName: "gearshape")
                .font(.system(size: 21, weight: .semibold))
                .foregroundStyle(ThemePalette.secondaryText)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(preferences.t(.settings))
    }
}

#Preview {
    ZStack {
        ThemePalette.background(for: .light).ignoresSafeArea()

        VStack {
            Spacer()
            FloatingTabBar(onSettingsTap: {})
        }
    }
    .appEnvironment()
}
