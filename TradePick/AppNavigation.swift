//
//  AppNavigation.swift
//  TradePick
//
//  Created by Mark Volkov on 03.07.2026.
//

import SwiftUI

@Observable
@MainActor
final class AppNavigation {
    static let shared = AppNavigation()

    var selectedTab: MainTab = .journal

    private init() {}
}
