//
//  CloudKitSettings.swift
//  TradePick
//
//  Created by Mark Volkov on 03.07.2026.
//

import Foundation

enum CloudKitSettings {
    /// SwiftData store used when CloudKit sync is enabled.
    static let cloudStoreName = "TradePickCloud"

    /// Separate local-only store when CloudKit is unavailable.
    static let localStoreName = "TradePickLocal"

    /// Requires a paid Apple Developer Program membership in Signing & Capabilities.
    /// Format: iCloud.<bundle-identifier>
    static let containerIdentifier = "iCloud.com.markpetrov.TradePick"

    /// CloudKit requires iCloud entitlements from a paid Apple Developer account.
    /// Set to `true` only after adding the iCloud capability back to TradePick.entitlements.
    static let isCloudKitEnabled = false
}
