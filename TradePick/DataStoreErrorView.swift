//
//  DataStoreErrorView.swift
//  TradePick
//
//  Created by Mark Volkov on 03.07.2026.
//

import SwiftUI

struct DataStoreErrorView: View {
    @Bindable private var preferences = AppPreferences.shared

    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()

            VStack(spacing: 16) {
                Image(systemName: "externaldrive.badge.exclamationmark")
                    .font(.system(size: 48))
                    .foregroundStyle(AppTheme.lossRed)

                Text(preferences.t(.storageErrorTitle))
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.white)

                Text(preferences.t(.storageErrorMessage))
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
        }
        .preferredColorScheme(.dark)
    }
}

#Preview {
    DataStoreErrorView()
        .appEnvironment()
}
