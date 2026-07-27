//
//  MoexIndexService.swift
//  Tick
//
//  Created by Mark Volkov on 16.07.2026.
//

import Foundation

protocol MoexIndexServicing: Sendable {
    func returnPercent(from startDate: Date, to endDate: Date) async -> Double?
}

struct MoexIndexService: MoexIndexServicing {
    static let shared = MoexIndexService()

    private let session: URLSession
    private let cache = MoexIndexCache()

    init(session: URLSession = .shared) {
        self.session = session
    }

    func returnPercent(from startDate: Date, to endDate: Date) async -> Double? {
        let cacheKey = Self.cacheKey(from: startDate, to: endDate)
        if let cached = await cache.value(for: cacheKey) {
            return cached
        }

        guard let value = try? await fetchReturnPercent(from: startDate, to: endDate) else {
            return nil
        }

        await cache.store(value, for: cacheKey)
        return value
    }

    private func fetchReturnPercent(from startDate: Date, to endDate: Date) async throws -> Double {
        let from = Self.apiDateFormatter.string(from: startDate)
        let till = Self.apiDateFormatter.string(from: endDate)
        var components = URLComponents(string: "https://iss.moex.com/iss/history/engines/stock/markets/index/boards/SNDX/securities/IMOEX.json")
        components?.queryItems = [
            URLQueryItem(name: "from", value: from),
            URLQueryItem(name: "till", value: till),
            URLQueryItem(name: "iss.meta", value: "off")
        ]

        guard let url = components?.url else {
            throw MoexIndexServiceError.invalidURL
        }

        let (data, response) = try await session.data(from: url)
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw MoexIndexServiceError.invalidResponse
        }

        return try Self.parseReturnPercent(from: data)
    }

    private static func parseReturnPercent(from data: Data) throws -> Double {
        let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        guard let history = object?["history"] as? [String: Any],
              let columns = history["columns"] as? [String],
              let rows = history["data"] as? [[Any]],
              rows.count >= 2,
              let closeIndex = columns.firstIndex(of: "CLOSE"),
              let firstClose = doubleValue(rows.first?[safe: closeIndex]),
              let lastClose = doubleValue(rows.last?[safe: closeIndex]),
              firstClose > 0 else {
            throw MoexIndexServiceError.insufficientData
        }

        return (lastClose - firstClose) / firstClose * 100
    }

    private static func doubleValue(_ value: Any?) -> Double? {
        switch value {
        case let number as Double:
            return number
        case let number as Int:
            return Double(number)
        case let string as String:
            return Double(string)
        default:
            return nil
        }
    }

    private static func cacheKey(from startDate: Date, to endDate: Date) -> String {
        "\(apiDateFormatter.string(from: startDate))_\(apiDateFormatter.string(from: endDate))"
    }

    private static let apiDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()
}

enum MoexIndexServiceError: Error {
    case invalidURL
    case invalidResponse
    case insufficientData
}

private actor MoexIndexCache {
    private var storage: [String: Double] = [:]

    func value(for key: String) -> Double? {
        storage[key]
    }

    func store(_ value: Double, for key: String) {
        storage[key] = value
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
