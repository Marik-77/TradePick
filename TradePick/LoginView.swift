//
//  LoginView.swift
//  TradePick
//
//  Created by Mark Volkov on 03.07.2026.
//

import AuthenticationServices
import SwiftUI

struct LoginView: View {
    @Environment(AuthService.self) private var authService
    @Bindable private var preferences = AppPreferences.shared

    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()

            VStack(spacing: 32) {
                Spacer()

                VStack(spacing: 12) {
                    Image(systemName: "chart.line.uptrend.xyaxis.circle.fill")
                        .font(.system(size: 72))
                        .foregroundStyle(AppTheme.accentGreen)

                    Text("TradePick")
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)

                    Text(preferences.t(.loginSubtitle))
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryText)
                }

                Spacer()

                VStack(spacing: 16) {
                    SignInWithAppleButton(.signIn) { request in
                        authService.configureAppleRequest(request)
                    } onCompletion: { result in
                        Task {
                            await authService.handleAppleSignIn(result)
                        }
                    }
                    .signInWithAppleButtonStyle(.white)
                    .frame(height: 52)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .disabled(authService.isLoading)

                    if authService.isLoading {
                        ProgressView()
                            .tint(AppTheme.accentGreen)
                    }

                    if let errorMessage = authService.errorMessage {
                        Text(errorMessage)
                            .font(.footnote)
                            .foregroundStyle(AppTheme.lossRed)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                }
                .padding(.horizontal, 32)
                .padding(.bottom, 48)
            }
        }
        .preferredColorScheme(.dark)
    }
}

#Preview {
    LoginView()
        .appEnvironment()
}
