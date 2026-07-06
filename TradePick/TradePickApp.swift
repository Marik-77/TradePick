//
//  TradePickApp.swift
//  TradePick
//
//  Created by Mark Volkov on 03.07.2026.
//

import FirebaseCore
import SwiftUI
import SwiftData

@main
struct TradePickApp: App {
    private let sharedModelContainer = ModelContainerFactory.loadSharedContainer()

    init() {
        if Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") != nil {
            FirebaseApp.configure()
        }
    }

    var body: some Scene {
        WindowGroup {
            if let sharedModelContainer {
                RootView()
                    .task {
                        await ReminderSettings.applyStoredSchedule()
                    }
                    .modelContainer(sharedModelContainer)
                    .appEnvironment()
            } else {
                DataStoreErrorView()
                    .appEnvironment()
            }
        }
    }
}
