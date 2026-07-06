//
//  CloudSyncManager.swift
//  TradePick
//
//  Created by Mark Volkov on 03.07.2026.
//

import CloudKit
import Foundation

enum CloudSyncUnavailableReason: Equatable {
    case noAccount
    case restricted
    case couldNotDetermine
    case temporarilyUnavailable
    case checkFailed(String)
    case unknown
}

enum CloudSyncStatus: Equatable {
    case checking
    case available
    case unavailable(CloudSyncUnavailableReason)

    var isSyncEnabled: Bool {
        if case .available = self {
            return true
        }
        return false
    }

    var unavailableReason: CloudSyncUnavailableReason? {
        if case .unavailable(let reason) = self {
            return reason
        }
        return nil
    }
}

@Observable
@MainActor
final class CloudSyncManager {
    static let shared = CloudSyncManager()

    private(set) var status: CloudSyncStatus = .checking
    private(set) var showLaunchWarning = false

    private var container: CKContainer {
        CKContainer(identifier: CloudKitSettings.containerIdentifier)
    }

    var isSyncAvailable: Bool {
        status.isSyncEnabled
    }

    private init() {}

    func refreshAccountStatus(showWarningOnFailure: Bool = false) async {
        guard CloudKitSettings.isCloudKitEnabled else {
            status = .unavailable(.unknown)
            showLaunchWarning = false
            return
        }

        status = .checking

        do {
            let accountStatus = try await container.accountStatus()
            applyAccountStatus(accountStatus, showWarningOnFailure: showWarningOnFailure)
        } catch {
            status = .unavailable(.checkFailed(error.localizedDescription))
            if showWarningOnFailure {
                showLaunchWarning = true
            }
        }
    }

    func dismissLaunchWarning() {
        showLaunchWarning = false
    }

    private func applyAccountStatus(
        _ accountStatus: CKAccountStatus,
        showWarningOnFailure: Bool
    ) {
        switch accountStatus {
        case .available:
            status = .available
            showLaunchWarning = false
        case .noAccount:
            status = .unavailable(.noAccount)
            if showWarningOnFailure {
                showLaunchWarning = true
            }
        case .restricted:
            status = .unavailable(.restricted)
            if showWarningOnFailure {
                showLaunchWarning = true
            }
        case .couldNotDetermine:
            status = .unavailable(.couldNotDetermine)
            if showWarningOnFailure {
                showLaunchWarning = true
            }
        case .temporarilyUnavailable:
            status = .unavailable(.temporarilyUnavailable)
            if showWarningOnFailure {
                showLaunchWarning = true
            }
        @unknown default:
            status = .unavailable(.unknown)
            if showWarningOnFailure {
                showLaunchWarning = true
            }
        }
    }
}
