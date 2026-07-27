//
//  SettingsView.swift
//  TradePick
//
//  Created by Mark Volkov on 03.07.2026.
//

import SwiftData
import SwiftUI
import UniformTypeIdentifiers

enum ReminderFrequency: String, CaseIterable, Identifiable {
    case daily
    case everyTwoDays
    case weekly

    var id: String { rawValue }

    func repeatInterval(weekday: Int) -> NotificationRepeatInterval {
        switch self {
        case .daily:
            .daily
        case .everyTwoDays:
            .everyTwoDays
        case .weekly:
            .weekly(weekday: weekday)
        }
    }
}

enum ReminderSettingsStorage {
    static let notificationsEnabledKey = "notificationsEnabled"
    static let reminderHourKey = "reminderHour"
    static let reminderMinuteKey = "reminderMinute"
    static let reminderFrequencyKey = "reminderFrequency"
    static let reminderWeekdayKey = "reminderWeekday"
    static let disableIfRecordedKey = "disableNotificationIfTradesRecorded"
}

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.tickColorScheme) private var tickColorScheme
    @Environment(AuthService.self) private var authService
    @Environment(BiometricManager.self) private var biometricManager
    @Environment(CloudSyncManager.self) private var cloudSyncManager
    @Bindable private var preferences = AppPreferences.shared

    @AppStorage(BiometricSettingsStorage.enabledKey)
    private var biometricLockEnabled = false

    @AppStorage(ReminderSettingsStorage.notificationsEnabledKey)
    private var notificationsEnabled = false

    @AppStorage(ReminderSettingsStorage.reminderHourKey)
    private var reminderHour = 9

    @AppStorage(ReminderSettingsStorage.reminderMinuteKey)
    private var reminderMinute = 0

    @AppStorage(ReminderSettingsStorage.reminderFrequencyKey)
    private var reminderFrequencyRaw = ReminderFrequency.daily.rawValue

    @AppStorage(ReminderSettingsStorage.reminderWeekdayKey)
    private var reminderWeekday = Calendar.current.component(.weekday, from: Date())

    @AppStorage(ReminderSettingsStorage.disableIfRecordedKey)
    private var disableIfRecorded = false

    @State private var authorizationDenied = false
    @State private var showCSVExporter = false
    @State private var showCSVImporter = false
    @State private var exportDocument = CSVDocument()
    @State private var alertTitle = ""
    @State private var alertMessage = ""
    @State private var showAlert = false

    private var tradeService: TradeService {
        TradeService(modelContext: modelContext)
    }

    private var reminderTime: Binding<Date> {
        Binding(
            get: {
                Calendar.current.date(
                    from: DateComponents(hour: reminderHour, minute: reminderMinute)
                ) ?? Date()
            },
            set: { newValue in
                let components = Calendar.current.dateComponents([.hour, .minute], from: newValue)
                reminderHour = components.hour ?? 9
                reminderMinute = components.minute ?? 0
            }
        )
    }

    var body: some View {
        ZStack {
            ThemePalette.background(for: tickColorScheme).ignoresSafeArea()

            Form {
                Section {
                    Picker(preferences.t(.theme), selection: $preferences.selectedTheme) {
                        ForEach(AppTheme.allCases) { theme in
                            Text(theme.title(language: preferences.language)).tag(theme)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: preferences.selectedTheme) { _, _ in
                        WidgetSnapshotSync.update(from: modelContext)
                    }

                    Picker(preferences.t(.language), selection: $preferences.language) {
                        ForEach(AppLanguage.allCases) { language in
                            Text(language.displayName).tag(language)
                        }
                    }

                    Picker(preferences.t(.currency), selection: $preferences.currency) {
                        ForEach(AppCurrency.allCases) { currency in
                            Text(currency.title(language: preferences.language)).tag(currency)
                        }
                    }
                    .onChange(of: preferences.currency) { _, _ in
                        WidgetSnapshotSync.update(from: modelContext)
                    }

                    HStack {
                        Text(preferences.t(.settingsAnnualInflation))
                        Spacer()
                        TextField(
                            "8.5",
                            value: $preferences.annualInflationPercent,
                            format: .number.precision(.fractionLength(1))
                        )
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: 72)
                        Text("%")
                            .foregroundStyle(ThemePalette.secondaryText)
                    }
                } header: {
                    Text(preferences.t(.appearanceSection))
                } footer: {
                    Text(preferences.t(.settingsAnnualInflationFooter))
                        .font(.footnote)
                }

                Section {
                    Button(preferences.t(.exportCSV)) {
                        prepareCSVExport()
                    }

                    Button(preferences.t(.importCSV)) {
                        showCSVImporter = true
                    }
                } header: {
                    Text(preferences.t(.dataSection))
                } footer: {
                    Text(preferences.t(.csvFormatHint))
                        .font(.footnote)
                }

                if let user = authService.currentUser {
                    Section {
                        if let displayName = user.displayName {
                            LabeledContent(preferences.t(.name), value: displayName)
                        }
                        if let email = user.email {
                            LabeledContent(preferences.t(.email), value: email)
                        }
                        LabeledContent("UID", value: user.uid)
                            .font(.caption.monospaced())
                    } header: {
                        Text(preferences.t(.account))
                    }

                    Section {
                        Button(preferences.t(.signOut), role: .destructive) {
                            authService.signOut()
                        }
                    }
                }

                Section {
                    HStack {
                        Text(preferences.t(.iCloudSync))
                        Spacer()
                        Text(cloudSyncManager.status.isSyncEnabled
                             ? preferences.t(.syncOn)
                             : preferences.t(.syncOff))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(
                                cloudSyncManager.isSyncAvailable
                                    ? ThemePalette.profitGreen
                                    : ThemePalette.lossRed
                            )
                    }

                    if cloudSyncManager.status == .checking {
                        HStack(spacing: 8) {
                            ProgressView()
                                .controlSize(.small)
                            Text(preferences.t(.iCloudChecking))
                                .font(.footnote)
                                .foregroundStyle(ThemePalette.secondaryText)
                        }
                    } else if let reason = cloudSyncManager.status.unavailableReason {
                        Text(preferences.cloudSyncMessage(for: reason))
                            .font(.footnote)
                            .foregroundStyle(ThemePalette.secondaryText)
                    } else {
                        Text(preferences.t(.iCloudSyncEnabledDescription))
                            .font(.footnote)
                            .foregroundStyle(ThemePalette.secondaryText)
                    }
                } header: {
                    Text(preferences.t(.iCloudSection))
                }

                Section {
                    if biometricManager.isBiometricAvailable {
                        Toggle(biometricManager.biometricType.title, isOn: $biometricLockEnabled)
                            .tint(ThemePalette.accentGreen)
                    } else {
                        Text(preferences.t(.biometricUnavailable))
                            .font(.footnote)
                            .foregroundStyle(ThemePalette.secondaryText)
                    }
                } header: {
                    Text(preferences.t(.security))
                } footer: {
                    if biometricManager.isBiometricAvailable {
                        Text(preferences.t(.biometricFooter))
                    }
                }

                Section {
                    Toggle(preferences.t(.notifications), isOn: $notificationsEnabled)
                        .tint(ThemePalette.accentGreen)
                        .onChange(of: notificationsEnabled) { _, _ in
                            Task { await applyNotificationSchedule() }
                        }

                    if authorizationDenied {
                        Text(preferences.t(.notificationsDenied))
                            .font(.footnote)
                            .foregroundStyle(ThemePalette.lossRed)
                    }
                } header: {
                    Text(preferences.t(.reminders))
                }

                if notificationsEnabled {
                    Section {
                        DatePicker(
                            preferences.t(.time),
                            selection: reminderTime,
                            displayedComponents: .hourAndMinute
                        )
                        .tint(ThemePalette.accentGreen)
                        .environment(\.locale, preferences.language.locale)
                        .onChange(of: reminderHour) { _, _ in
                            Task { await applyNotificationSchedule() }
                        }
                        .onChange(of: reminderMinute) { _, _ in
                            Task { await applyNotificationSchedule() }
                        }

                        Picker(preferences.t(.frequency), selection: frequencyBinding) {
                            ForEach(ReminderFrequency.allCases) { frequency in
                                Text(frequencyTitle(frequency)).tag(frequency)
                            }
                        }
                        .onChange(of: reminderFrequencyRaw) { _, newValue in
                            if newValue == ReminderFrequency.weekly.rawValue {
                                reminderWeekday = Calendar.current.component(.weekday, from: Date())
                            }
                            Task { await applyNotificationSchedule() }
                        }

                        Toggle(preferences.t(.disableNotificationIfTradesRecorded), isOn: $disableIfRecorded)
                            .tint(ThemePalette.accentGreen)
                            .onChange(of: disableIfRecorded) { _, _ in
                                Task { await applyNotificationSchedule() }
                            }
                    } header: {
                        Text(preferences.t(.schedule))
                    }
                }
            }
            .scrollContentBackground(.hidden)
        }
        .navigationTitle(preferences.t(.settingsTitle))
        .navigationBarTitleDisplayMode(.inline)
        .tickNavigationBar()
        .task {
            await applyNotificationSchedule()
            await cloudSyncManager.refreshAccountStatus(showWarningOnFailure: false)
        }
        .fileExporter(
            isPresented: $showCSVExporter,
            document: exportDocument,
            contentType: .commaSeparatedText,
            defaultFilename: defaultExportFilename
        ) { result in
            handleExportResult(result)
        }
        .fileImporter(
            isPresented: $showCSVImporter,
            allowedContentTypes: [.commaSeparatedText, .plainText, .data],
            allowsMultipleSelection: false
        ) { result in
            handleImportResult(result)
        }
        .alert(alertTitle, isPresented: $showAlert) {
            Button(preferences.t(.ok), role: .cancel) {}
        } message: {
            Text(alertMessage)
        }
    }

    private var defaultExportFilename: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return "Tick-\(formatter.string(from: Date()))"
    }

    private var frequencyBinding: Binding<ReminderFrequency> {
        Binding(
            get: { ReminderFrequency(rawValue: reminderFrequencyRaw) ?? .daily },
            set: { reminderFrequencyRaw = $0.rawValue }
        )
    }

    private func frequencyTitle(_ frequency: ReminderFrequency) -> String {
        switch frequency {
        case .daily:
            preferences.t(.frequencyDaily)
        case .everyTwoDays:
            preferences.t(.frequencyEveryTwoDays)
        case .weekly:
            preferences.t(.frequencyWeekly)
        }
    }

    @MainActor
    private func applyNotificationSchedule() async {
        authorizationDenied = false
        await ReminderSettings.syncSchedule(modelContext: modelContext) { denied in
            authorizationDenied = denied
            if denied {
                notificationsEnabled = false
            }
        }
    }

    private func prepareCSVExport() {
        do {
            let trades = try tradeService.fetchAllTrades()
            exportDocument = CSVDocument(text: TradeCSVCodec.exportString(from: trades))
            showCSVExporter = true
        } catch {
            presentCSVError(.exportFailed)
        }
    }

    private func handleExportResult(_ result: Result<URL, Error>) {
        switch result {
        case .success:
            presentSuccess(
                title: preferences.t(.exportSuccessTitle),
                message: preferences.t(.exportSuccessMessage)
            )
        case .failure(let error):
            if (error as? CocoaError)?.code == .userCancelled {
                return
            }
            presentCSVError(.exportFailed, underlying: error)
        }
    }

    private func handleImportResult(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else {
                presentCSVError(.emptyFile)
                return
            }
            importCSV(from: url)
        case .failure(let error):
            if (error as? CocoaError)?.code == .userCancelled {
                return
            }
            presentMessage(
                title: preferences.t(.csvErrorTitle),
                message: preferences.t(.csvErrorImportFailed)
            )
        }
    }

    private func importCSV(from url: URL) {
        let didStartAccess = url.startAccessingSecurityScopedResource()
        defer {
            if didStartAccess {
                url.stopAccessingSecurityScopedResource()
            }
        }

        do {
            let data = try Data(contentsOf: url)
            let rows = try TradeCSVCodec.parse(data: data)
            let importedCount = try tradeService.importTrades(rows)
            presentSuccess(
                title: preferences.t(.importSuccessTitle),
                message: String(format: preferences.t(.importSuccessMessage), importedCount)
            )
        } catch let error as TradeCSVError {
            presentCSVError(error)
        } catch {
            presentMessage(
                title: preferences.t(.csvErrorTitle),
                message: preferences.t(.csvErrorImportFailed)
            )
        }
    }

    private func presentCSVError(_ error: TradeCSVError, underlying: Error? = nil) {
        var message = error.localizedMessage(language: preferences.language)
        if let underlying, underlying.localizedDescription.isEmpty == false {
            message += "\n\(underlying.localizedDescription)"
        }
        presentMessage(title: preferences.t(.csvErrorTitle), message: message)
    }

    private func presentSuccess(title: String, message: String) {
        alertTitle = title
        alertMessage = message
        showAlert = true
    }

    private func presentMessage(title: String, message: String) {
        alertTitle = title
        alertMessage = message
        showAlert = true
    }
}

enum ReminderSettings {
    @MainActor
    static func applyStoredSchedule(modelContext: ModelContext) async {
        await syncSchedule(modelContext: modelContext)
    }

    @MainActor
    static func syncSchedule(
        modelContext: ModelContext,
        onAuthorizationDenied: ((Bool) -> Void)? = nil
    ) async {
        let defaults = UserDefaults.standard
        let enabled = defaults.bool(forKey: ReminderSettingsStorage.notificationsEnabledKey)

        guard enabled else {
            NotificationManager.shared.clearAllScheduledNotifications()
            return
        }

        let hour = defaults.object(forKey: ReminderSettingsStorage.reminderHourKey) as? Int ?? 9
        let minute = defaults.object(forKey: ReminderSettingsStorage.reminderMinuteKey) as? Int ?? 0
        let frequencyRaw = defaults.string(forKey: ReminderSettingsStorage.reminderFrequencyKey)
            ?? ReminderFrequency.daily.rawValue
        let frequency = ReminderFrequency(rawValue: frequencyRaw) ?? .daily
        let weekday = defaults.object(forKey: ReminderSettingsStorage.reminderWeekdayKey) as? Int
            ?? Calendar.current.component(.weekday, from: Date())
        let language = AppLanguage(rawValue: defaults.string(forKey: AppSettingsStorage.languageKey) ?? "")
            ?? .ru
        let disableIfRecorded = defaults.bool(forKey: ReminderSettingsStorage.disableIfRecordedKey)
        let hasTradesToday = TradeQuery.hasTradesToday(in: modelContext)
        let skipToday = disableIfRecorded && hasTradesToday

        do {
            try await NotificationManager.shared.rescheduleReminders(
                title: "Tick",
                body: language == .ru ? "Пора записать сделки" : "Time to log your trades",
                hour: hour,
                minute: minute,
                repeatInterval: frequency.repeatInterval(weekday: weekday),
                useSmartScheduling: disableIfRecorded,
                skipToday: skipToday
            )
            onAuthorizationDenied?(false)
        } catch NotificationManagerError.authorizationDenied {
            defaults.set(false, forKey: ReminderSettingsStorage.notificationsEnabledKey)
            NotificationManager.shared.clearAllScheduledNotifications()
            onAuthorizationDenied?(true)
        } catch {
            onAuthorizationDenied?(true)
        }
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
    .appEnvironment()
    .modelContainer(for: Trade.self, inMemory: true)
}
