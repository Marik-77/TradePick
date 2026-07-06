//
//  BiometricLockOverlay.swift
//  TradePick
//
//  Created by Mark Volkov on 03.07.2026.
//

import SwiftUI

struct BiometricLockOverlay: View {
    @Bindable private var preferences = AppPreferences.shared

    let biometricType: BiometricType
    let isAuthenticating: Bool
    let errorMessage: String?
    let onUnlock: () -> Void

    var body: some View {
        ZStack {
            Rectangle()
                .fill(.ultraThickMaterial)
                .background(AppTheme.background.opacity(0.92))
                .ignoresSafeArea()

            VStack(spacing: 20) {
                Image(systemName: biometricType.systemImage)
                    .font(.system(size: 48))
                    .foregroundStyle(AppTheme.accentGreen)

                Text(preferences.t(.lockedTitle))
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.white)

                Text(String(format: preferences.t(.lockedSubtitle), biometricType.title))
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)

                Button(action: onUnlock) {
                    HStack(spacing: 8) {
                        if isAuthenticating {
                            ProgressView()
                                .tint(.black)
                        }
                        Text(isAuthenticating ? preferences.t(.authenticating) : preferences.t(.unlock))
                            .fontWeight(.semibold)
                    }
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(AppTheme.accentGreen)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .disabled(isAuthenticating)
                .padding(.horizontal, 40)
                .padding(.top, 8)

                if let errorMessage {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundStyle(AppTheme.lossRed)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                }
            }
        }
    }
}

#Preview {
    BiometricLockOverlay(
        biometricType: .faceID,
        isAuthenticating: false,
        errorMessage: nil,
        onUnlock: {}
    )
    .appEnvironment()
}
