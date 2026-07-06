//
//  ModelContainerFactory.swift
//  TradePick
//
//  Created by Mark Volkov on 03.07.2026.
//

import Foundation
import SwiftData

enum ModelContainerFactory {
    private static var cachedContainer: ModelContainer?

    private static var isRunningForPreviews: Bool {
        ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
    }

    static func loadSharedContainer() -> ModelContainer? {
        if let cachedContainer {
            return cachedContainer
        }

        let container: ModelContainer?
        if isRunningForPreviews {
            container = createInMemoryContainer()
        } else {
            #if targetEnvironment(simulator)
            container = createSimulatorContainer()
            #else
            container = createDeviceContainer()
            #endif
        }

        cachedContainer = container
        return container
    }

    static func previewContainer() -> ModelContainer {
        if let container = createInMemoryContainer() {
            return container
        }
        preconditionFailure("Preview ModelContainer could not be created.")
    }

    // MARK: - Device

    private static func createDeviceContainer() -> ModelContainer? {
        if CloudKitSettings.isCloudKitEnabled,
           let container = createCloudKitContainer() {
            return container
        }

        if !CloudKitSettings.isCloudKitEnabled {
            print("CloudKit entitlements missing, using local store.")
        } else {
            print("CloudKit unavailable, using local store.")
        }

        return createLocalContainer(named: CloudKitSettings.localStoreName)
            ?? createInMemoryContainer()
    }

    // MARK: - Simulator

    private static func createSimulatorContainer() -> ModelContainer? {
        if let container = createLocalContainer(named: CloudKitSettings.localStoreName) {
            return container
        }

        removeSwiftDataStores()

        return createLocalContainer(named: CloudKitSettings.localStoreName)
            ?? createInMemoryContainer()
    }

    // MARK: - Builders

    private static func createCloudKitContainer() -> ModelContainer? {
        let configuration = ModelConfiguration(
            CloudKitSettings.cloudStoreName,
            cloudKitDatabase: .private(CloudKitSettings.containerIdentifier)
        )

        return try? ModelContainer(for: Trade.self, configurations: configuration)
    }

    private static func createLocalContainer(named storeName: String) -> ModelContainer? {
        let configuration = ModelConfiguration(storeName)
        return try? ModelContainer(for: Trade.self, configurations: configuration)
    }

    private static func createInMemoryContainer() -> ModelContainer? {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)

        if let container = try? ModelContainer(for: Trade.self, configurations: configuration) {
            return container
        }

        removeSwiftDataStores()
        return try? ModelContainer(for: Trade.self, configurations: configuration)
    }

    // MARK: - Store cleanup

    private static func removeSwiftDataStores() {
        guard let appSupport = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first else {
            return
        }

        let knownStoreNames = [
            CloudKitSettings.cloudStoreName,
            CloudKitSettings.localStoreName,
            "TradePick",
            "TradePickCloud",
            "TradePickLocal",
            "TradePickPreview",
            "default",
        ]

        for storeName in knownStoreNames {
            deleteStoreFiles(named: storeName, in: appSupport)
        }

        guard let contents = try? FileManager.default.contentsOfDirectory(
            at: appSupport,
            includingPropertiesForKeys: nil
        ) else {
            return
        }

        for url in contents where url.lastPathComponent.contains(".store") {
            try? FileManager.default.removeItem(at: url)
        }
    }

    private static func deleteStoreFiles(named storeName: String, in directory: URL) {
        for suffix in ["", "-shm", "-wal"] {
            let url = directory.appendingPathComponent("\(storeName).store\(suffix)")
            try? FileManager.default.removeItem(at: url)
        }
    }
}
