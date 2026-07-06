//
//  TradeCSVCodec.swift
//  TradePick
//
//  Created by Mark Volkov on 03.07.2026.
//

import Foundation
import SwiftUI
import UniformTypeIdentifiers

struct TradeCSVRow {
    let ticker: String
    let closeDate: Date
    let profitLoss: Double
    let strategy: TradeStrategy
    let isBalanceAdjustment: Bool
}

enum TradeCSVError: LocalizedError {
    case emptyFile
    case invalidEncoding
    case invalidHeader
    case invalidRow(line: Int, detail: String)
    case missingRequiredColumns
    case exportFailed

    var errorDescription: String? {
        switch self {
        case .emptyFile:
            return "CSV file is empty."
        case .invalidEncoding:
            return "Could not read the file encoding."
        case .invalidHeader:
            return "CSV header row is invalid."
        case .invalidRow(let line, let detail):
            return "Invalid data on line \(line): \(detail)"
        case .missingRequiredColumns:
            return "Required columns are missing."
        case .exportFailed:
            return "Could not export trades."
        }
    }
}

enum TradeCSVCodec {
    private static let header = "ticker,close_date,profit_loss,strategy,is_balance_adjustment"

    private static let exportDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    private static let importDateFormatters: [DateFormatter] = {
        let formats = ["yyyy-MM-dd", "yyyy-MM-dd'T'HH:mm:ssZ", "dd.MM.yyyy", "MM/dd/yyyy"]
        return formats.map { format in
            let formatter = DateFormatter()
            formatter.calendar = Calendar(identifier: .gregorian)
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.timeZone = TimeZone.current
            formatter.dateFormat = format
            return formatter
        }
    }()

    static func exportString(from trades: [Trade]) -> String {
        var lines = [header]
        lines.reserveCapacity(trades.count + 1)

        let sortedTrades = trades.sorted { $0.closeDate < $1.closeDate }
        for trade in sortedTrades {
            let fields = [
                escape(trade.ticker),
                escape(exportDateFormatter.string(from: trade.closeDate)),
                escape(String(format: "%.2f", trade.profitLoss)),
                escape(trade.strategy),
                escape(trade.isBalanceAdjustment ? "true" : "false")
            ]
            lines.append(fields.joined(separator: ","))
        }

        return lines.joined(separator: "\n")
    }

    static func parse(data: Data) throws -> [TradeCSVRow] {
        guard !data.isEmpty else {
            throw TradeCSVError.emptyFile
        }

        guard let content = String(data: data, encoding: .utf8) ??
                String(data: data, encoding: .utf16) ??
                String(data: data, encoding: .isoLatin1) else {
            throw TradeCSVError.invalidEncoding
        }

        return try parse(content: content)
    }

    static func parse(content: String) throws -> [TradeCSVRow] {
        let lines = content
            .split(whereSeparator: \.isNewline)
            .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        guard let headerLine = lines.first else {
            throw TradeCSVError.emptyFile
        }

        let columnMap = try columnIndexes(from: headerLine)
        guard columnMap.ticker != nil, columnMap.closeDate != nil, columnMap.profitLoss != nil else {
            throw TradeCSVError.missingRequiredColumns
        }

        var rows: [TradeCSVRow] = []
        rows.reserveCapacity(max(lines.count - 1, 0))

        for (index, line) in lines.dropFirst().enumerated() {
            let lineNumber = index + 2
            let fields = parseLine(line)

            do {
                rows.append(try parseRow(fields: fields, columns: columnMap))
            } catch let error as TradeCSVError {
                switch error {
                case .invalidRow(_, let detail):
                    throw TradeCSVError.invalidRow(line: lineNumber, detail: detail)
                default:
                    throw error
                }
            }
        }

        return rows
    }

    private struct ColumnMap {
        var ticker: Int?
        var closeDate: Int?
        var profitLoss: Int?
        var strategy: Int?
        var isBalanceAdjustment: Int?
    }

    private static func columnIndexes(from headerLine: String) throws -> ColumnMap {
        let headers = parseLine(headerLine).map { normalizeHeader($0) }
        guard !headers.isEmpty else {
            throw TradeCSVError.invalidHeader
        }

        var map = ColumnMap()

        for (index, header) in headers.enumerated() {
            switch header {
            case "ticker", "symbol", "тикер":
                map.ticker = index
            case "close_date", "closedate", "date", "close", "дата":
                map.closeDate = index
            case "profit_loss", "profitloss", "pl", "pnl", "profit", "прибыль":
                map.profitLoss = index
            case "strategy", "стратегия":
                map.strategy = index
            case "is_balance_adjustment", "balance_adjustment", "isbalanceadjustment":
                map.isBalanceAdjustment = index
            default:
                continue
            }
        }

        return map
    }

    private static func parseRow(fields: [String], columns: ColumnMap) throws -> TradeCSVRow {
        guard let tickerIndex = columns.ticker, tickerIndex < fields.count else {
            throw TradeCSVError.invalidRow(line: 0, detail: "ticker is missing")
        }
        guard let dateIndex = columns.closeDate, dateIndex < fields.count else {
            throw TradeCSVError.invalidRow(line: 0, detail: "close date is missing")
        }
        guard let profitIndex = columns.profitLoss, profitIndex < fields.count else {
            throw TradeCSVError.invalidRow(line: 0, detail: "profit/loss is missing")
        }

        let ticker = fields[tickerIndex].trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard !ticker.isEmpty else {
            throw TradeCSVError.invalidRow(line: 0, detail: "ticker is empty")
        }

        let dateString = fields[dateIndex].trimmingCharacters(in: .whitespacesAndNewlines)
        guard let closeDate = parseDate(dateString) else {
            throw TradeCSVError.invalidRow(line: 0, detail: "invalid date '\(dateString)'")
        }

        let profitString = fields[profitIndex]
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")
        guard let profitLoss = Double(profitString) else {
            throw TradeCSVError.invalidRow(line: 0, detail: "invalid profit/loss '\(fields[profitIndex])'")
        }

        let strategy: TradeStrategy
        if let strategyIndex = columns.strategy, strategyIndex < fields.count {
            let rawStrategy = fields[strategyIndex].trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            if rawStrategy.isEmpty {
                strategy = .breakout
            } else if let parsed = TradeStrategy(rawValue: rawStrategy) {
                strategy = parsed
            } else if let parsed = strategyFromLocalizedName(rawStrategy) {
                strategy = parsed
            } else {
                throw TradeCSVError.invalidRow(line: 0, detail: "unknown strategy '\(fields[strategyIndex])'")
            }
        } else {
            strategy = .breakout
        }

        let isBalanceAdjustment: Bool
        if let adjustmentIndex = columns.isBalanceAdjustment, adjustmentIndex < fields.count {
            let rawValue = fields[adjustmentIndex]
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .lowercased()
            isBalanceAdjustment = rawValue == "true" || rawValue == "1" || rawValue == "yes"
        } else {
            isBalanceAdjustment = false
        }

        return TradeCSVRow(
            ticker: ticker,
            closeDate: closeDate,
            profitLoss: profitLoss,
            strategy: strategy,
            isBalanceAdjustment: isBalanceAdjustment
        )
    }

    private static func strategyFromLocalizedName(_ value: String) -> TradeStrategy? {
        let normalized = value.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
        switch normalized {
        case "пробой", "breakout":
            return .breakout
        case "отскок", "bounce":
            return .bounce
        case "скальпинг", "scalping":
            return .scalping
        case "интрадей", "intraday":
            return .intraday
        default:
            return nil
        }
    }

    private static func parseDate(_ value: String) -> Date? {
        for formatter in importDateFormatters {
            if let date = formatter.date(from: value) {
                return date
            }
        }
        return nil
    }

    private static func normalizeHeader(_ value: String) -> String {
        value
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: " ", with: "_")
    }

    private static func escape(_ value: String) -> String {
        if value.contains(",") || value.contains("\"") || value.contains("\n") {
            let escaped = value.replacingOccurrences(of: "\"", with: "\"\"")
            return "\"\(escaped)\""
        }
        return value
    }

    private static func parseLine(_ line: String) -> [String] {
        var fields: [String] = []
        var current = ""
        var insideQuotes = false
        var index = line.startIndex

        while index < line.endIndex {
            let character = line[index]

            if character == "\"" {
                let nextIndex = line.index(after: index)
                if insideQuotes, nextIndex < line.endIndex, line[nextIndex] == "\"" {
                    current.append("\"")
                    index = line.index(after: nextIndex)
                    continue
                }
                insideQuotes.toggle()
                index = line.index(after: index)
                continue
            }

            if character == ",", !insideQuotes {
                fields.append(current)
                current = ""
                index = line.index(after: index)
                continue
            }

            current.append(character)
            index = line.index(after: index)
        }

        fields.append(current)
        return fields
    }
}

struct CSVDocument: FileDocument {
    static var readableContentTypes: [UTType] {
        [.commaSeparatedText, .plainText, .data]
    }

    var text: String

    init(text: String = "") {
        self.text = text
    }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else {
            throw TradeCSVError.invalidEncoding
        }
        guard let content = String(data: data, encoding: .utf8) ??
                String(data: data, encoding: .utf16) ??
                String(data: data, encoding: .isoLatin1) else {
            throw TradeCSVError.invalidEncoding
        }
        text = content
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Data(text.utf8))
    }
}

extension TradeCSVError {
    func localizedMessage(language: AppLanguage) -> String {
        switch self {
        case .emptyFile:
            return L10n.string(.csvErrorEmptyFile, language: language)
        case .invalidEncoding:
            return L10n.string(.csvErrorInvalidEncoding, language: language)
        case .invalidHeader:
            return L10n.string(.csvErrorInvalidHeader, language: language)
        case .invalidRow(let line, let detail):
            return String(format: L10n.string(.csvErrorInvalidRow, language: language), line, detail)
        case .missingRequiredColumns:
            return L10n.string(.csvErrorMissingColumns, language: language)
        case .exportFailed:
            return L10n.string(.csvErrorExportFailed, language: language)
        }
    }
}
