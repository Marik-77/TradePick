//
//  NotificationManager.swift
//  TradePick
//
//  Created by Mark Volkov on 03.07.2026.
//

import Foundation
import UserNotifications

enum NotificationRepeatInterval: Equatable {
    case daily
    case everyTwoDays
    case weekly(weekday: Int)
}

enum NotificationManagerError: LocalizedError {
    case authorizationDenied
    case invalidHour
    case invalidMinute
    case invalidWeekday

    var errorDescription: String? {
        switch self {
        case .authorizationDenied:
            "Notification permission was denied."
        case .invalidHour:
            "Hour must be between 0 and 23."
        case .invalidMinute:
            "Minute must be between 0 and 59."
        case .invalidWeekday:
            "Weekday must be between 1 (Sunday) and 7 (Saturday)."
        }
    }
}

final class NotificationManager {
    static let shared = NotificationManager()

    private let center = UNUserNotificationCenter.current()
    private let reminderIdentifierPrefix = "tradepick.reminder"

    private init() {}

    // MARK: - Authorization

    @discardableResult
    func requestAuthorization() async -> Bool {
        do {
            return try await center.requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }

    func authorizationStatus() async -> UNAuthorizationStatus {
        let settings = await center.notificationSettings()
        return settings.authorizationStatus
    }

    // MARK: - Scheduling

    func scheduleNotification(
        identifier: String,
        title: String,
        body: String,
        hour: Int,
        minute: Int,
        repeatInterval: NotificationRepeatInterval
    ) async throws {
        try validateTime(hour: hour, minute: minute, repeatInterval: repeatInterval)

        let granted = await requestAuthorizationIfNeeded()
        guard granted else {
            throw NotificationManagerError.authorizationDenied
        }

        switch repeatInterval {
        case .everyTwoDays:
            try await scheduleEveryTwoDaysNotifications(
                title: title,
                body: body,
                hour: hour,
                minute: minute,
                skipToday: false
            )
        case .daily, .weekly:
            let request = try makeRepeatingRequest(
                identifier: identifier,
                title: title,
                body: body,
                hour: hour,
                minute: minute,
                repeatInterval: repeatInterval
            )
            try await center.add(request)
        }
    }

    func rescheduleReminders(
        title: String,
        body: String,
        hour: Int,
        minute: Int,
        repeatInterval: NotificationRepeatInterval,
        useSmartScheduling: Bool = false,
        skipToday: Bool = false
    ) async throws {
        clearAllScheduledNotifications()

        if useSmartScheduling {
            try await scheduleRollingReminders(
                title: title,
                body: body,
                hour: hour,
                minute: minute,
                repeatInterval: repeatInterval,
                skipToday: skipToday
            )
            return
        }

        try await scheduleNotification(
            identifier: "\(reminderIdentifierPrefix).main",
            title: title,
            body: body,
            hour: hour,
            minute: minute,
            repeatInterval: repeatInterval
        )
    }

    // MARK: - Cleanup

    func clearAllScheduledNotifications() {
        center.removeAllPendingNotificationRequests()
    }

    func clearScheduledNotification(withIdentifier identifier: String) {
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
    }

    // MARK: - Private

    private func requestAuthorizationIfNeeded() async -> Bool {
        let status = await authorizationStatus()
        switch status {
        case .authorized, .provisional, .ephemeral:
            return true
        case .notDetermined:
            return await requestAuthorization()
        case .denied:
            return false
        @unknown default:
            return false
        }
    }

    private func validateTime(
        hour: Int,
        minute: Int,
        repeatInterval: NotificationRepeatInterval
    ) throws {
        guard (0...23).contains(hour) else {
            throw NotificationManagerError.invalidHour
        }
        guard (0...59).contains(minute) else {
            throw NotificationManagerError.invalidMinute
        }

        if case .weekly(let weekday) = repeatInterval {
            guard (1...7).contains(weekday) else {
                throw NotificationManagerError.invalidWeekday
            }
        }
    }

    private func makeRepeatingRequest(
        identifier: String,
        title: String,
        body: String,
        hour: Int,
        minute: Int,
        repeatInterval: NotificationRepeatInterval
    ) throws -> UNNotificationRequest {
        var dateComponents = DateComponents()
        dateComponents.hour = hour
        dateComponents.minute = minute

        if case .weekly(let weekday) = repeatInterval {
            dateComponents.weekday = weekday
        }

        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let trigger = UNCalendarNotificationTrigger(
            dateMatching: dateComponents,
            repeats: true
        )

        return UNNotificationRequest(
            identifier: identifier,
            content: content,
            trigger: trigger
        )
    }

    private func scheduleRollingReminders(
        title: String,
        body: String,
        hour: Int,
        minute: Int,
        repeatInterval: NotificationRepeatInterval,
        skipToday: Bool
    ) async throws {
        try validateTime(hour: hour, minute: minute, repeatInterval: repeatInterval)

        let granted = await requestAuthorizationIfNeeded()
        guard granted else {
            throw NotificationManagerError.authorizationDenied
        }

        switch repeatInterval {
        case .everyTwoDays:
            try await scheduleEveryTwoDaysNotifications(
                title: title,
                body: body,
                hour: hour,
                minute: minute,
                skipToday: skipToday
            )
        case .daily:
            try await scheduleDailyNotifications(
                title: title,
                body: body,
                hour: hour,
                minute: minute,
                skipToday: skipToday
            )
        case .weekly(let weekday):
            try await scheduleWeeklyNotifications(
                title: title,
                body: body,
                hour: hour,
                minute: minute,
                weekday: weekday,
                skipToday: skipToday
            )
        }
    }

    private func scheduleDailyNotifications(
        title: String,
        body: String,
        hour: Int,
        minute: Int,
        skipToday: Bool,
        count: Int = 45
    ) async throws {
        let calendar = Calendar.current
        var nextDate = firstReminderDate(
            hour: hour,
            minute: minute,
            calendar: calendar,
            skipToday: skipToday
        )

        for index in 0..<count {
            try await addOneOffReminder(
                identifier: "\(reminderIdentifierPrefix).\(index)",
                title: title,
                body: body,
                date: nextDate,
                calendar: calendar
            )

            guard let advanced = calendar.date(byAdding: .day, value: 1, to: nextDate) else { break }
            nextDate = advanced
        }
    }

    private func scheduleEveryTwoDaysNotifications(
        title: String,
        body: String,
        hour: Int,
        minute: Int,
        skipToday: Bool
    ) async throws {
        let calendar = Calendar.current
        var nextDate = firstReminderDate(
            hour: hour,
            minute: minute,
            calendar: calendar,
            skipToday: skipToday
        )

        for index in 0..<30 {
            try await addOneOffReminder(
                identifier: "\(reminderIdentifierPrefix).\(index)",
                title: title,
                body: body,
                date: nextDate,
                calendar: calendar
            )

            guard let advanced = calendar.date(byAdding: .day, value: 2, to: nextDate) else { break }
            nextDate = advanced
        }
    }

    private func scheduleWeeklyNotifications(
        title: String,
        body: String,
        hour: Int,
        minute: Int,
        weekday: Int,
        skipToday: Bool,
        count: Int = 12
    ) async throws {
        let calendar = Calendar.current
        var nextDate = firstWeeklyReminderDate(
            hour: hour,
            minute: minute,
            weekday: weekday,
            calendar: calendar,
            skipToday: skipToday
        )

        for index in 0..<count {
            try await addOneOffReminder(
                identifier: "\(reminderIdentifierPrefix).\(index)",
                title: title,
                body: body,
                date: nextDate,
                calendar: calendar
            )

            guard let advanced = calendar.date(byAdding: .weekOfYear, value: 1, to: nextDate) else { break }
            nextDate = advanced
        }
    }

    private func addOneOffReminder(
        identifier: String,
        title: String,
        body: String,
        date: Date,
        calendar: Calendar
    ) async throws {
        let components = calendar.dateComponents(
            [.year, .month, .day, .hour, .minute],
            from: date
        )

        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let trigger = UNCalendarNotificationTrigger(
            dateMatching: components,
            repeats: false
        )

        let request = UNNotificationRequest(
            identifier: identifier,
            content: content,
            trigger: trigger
        )

        try await center.add(request)
    }

    private func firstReminderDate(
        hour: Int,
        minute: Int,
        calendar: Calendar,
        skipToday: Bool
    ) -> Date {
        var candidate = nextOccurrence(hour: hour, minute: minute, calendar: calendar)

        if skipToday, calendar.isDateInToday(candidate) {
            candidate = calendar.date(byAdding: .day, value: 1, to: candidate) ?? candidate
        }

        return candidate
    }

    private func firstWeeklyReminderDate(
        hour: Int,
        minute: Int,
        weekday: Int,
        calendar: Calendar,
        skipToday: Bool
    ) -> Date {
        var candidate = nextWeeklyOccurrence(
            hour: hour,
            minute: minute,
            weekday: weekday,
            calendar: calendar
        )

        if skipToday, calendar.isDateInToday(candidate) {
            candidate = calendar.date(byAdding: .weekOfYear, value: 1, to: candidate) ?? candidate
        }

        return candidate
    }

    private func nextOccurrence(hour: Int, minute: Int, calendar: Calendar) -> Date {
        var components = calendar.dateComponents([.year, .month, .day], from: Date())
        components.hour = hour
        components.minute = minute
        components.second = 0

        guard var candidate = calendar.date(from: components) else {
            return Date()
        }

        if candidate <= Date() {
            candidate = calendar.date(byAdding: .day, value: 1, to: candidate) ?? candidate
        }

        return candidate
    }

    private func nextWeeklyOccurrence(
        hour: Int,
        minute: Int,
        weekday: Int,
        calendar: Calendar
    ) -> Date {
        var components = DateComponents()
        components.hour = hour
        components.minute = minute
        components.second = 0
        components.weekday = weekday

        let now = Date()
        guard var candidate = calendar.nextDate(
            after: now,
            matching: components,
            matchingPolicy: .nextTime
        ) else {
            return nextOccurrence(hour: hour, minute: minute, calendar: calendar)
        }

        if calendar.isDate(candidate, inSameDayAs: now), candidate <= now {
            candidate = calendar.date(byAdding: .weekOfYear, value: 1, to: candidate) ?? candidate
        }

        return candidate
    }
}
