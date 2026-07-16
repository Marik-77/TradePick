//
//  DataStoreErrorView.swift
//  TradePick
//
//  Created by Mark Volkov on 03.07.2026.
//

import SwiftUI

struct DataStoreErrorView: View {
    @Environment(\.tickColorScheme) private var tickColorScheme
    @Bindable private var preferences = AppPreferences.shared

    var body: some View {
        ZStack {
            ThemePalette.background(for: tickColorScheme).ignoresSafeArea()

            VStack(spacing: 16) {
                Image(systemName: "externaldrive.badge.exclamationmark")
                    .font(.system(size: 48))
                    .foregroundStyle(ThemePalette.lossRed)

                Text(preferences.t(.storageErrorTitle))
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.primary)

                Text(preferences.t(.storageErrorMessage))
                    .font(.subheadline)
                    .foregroundStyle(ThemePalette.secondaryText)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
        }
    }
}

#Preview {
    DataStoreErrorView()
        .appEnvironment()
}
