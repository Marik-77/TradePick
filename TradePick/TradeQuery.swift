//
//  TradeQuery.swift
//  Tick
//
//  Created by Mark Volkov on 16.07.2026.
//

import Foundation
import SwiftData

enum TradeQuery {
    @MainActor
    static func hasTradesToday(in modelContext: ModelContext, calendar: Calendar = .current) -> Bool {
        let start = calendar.startOfDay(for: Date())
        guard let end = calendar.date(byAdding: .day, value: 1, to: start) else {
            return false
        }

        var descriptor = FetchDescriptor<Trade>(
            predicate: #Predicate<Trade> { trade in
                trade.closeDate >= start && trade.closeDate < end
            }
        )
        descriptor.fetchLimit = 1

        return (try? modelContext.fetch(descriptor).isEmpty == false) ?? false
    }
}
