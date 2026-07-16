//
//  L10n.swift
//  TradePick
//
//  Created by Mark Volkov on 03.07.2026.
//

import Foundation

enum L10nKey {
    case balance
    case balanceFromTrades
    case balanceOpeningHint
    case goal
    case ticker
    case closeDate
    case profitLoss
    case strategy
    case strategyBreakout
    case strategyBounce
    case strategyScalping
    case strategyIntraday
    case searchPrompt
    case settings
    case done
    case noTrades
    case noTradesDescription
    case edit
    case delete
    case save
    case cancel
    case newTrade
    case editTrade
    case deleteTradeTitle
    case deleteTradeMessage
    case datePlaceholder
    case profitLossPlaceholder
    case entryTypeTrade
    case entryTypeDeposit
    case entryTypeWithdrawal
    case amount
    case balanceAdjustment
    case toggleSign
    case deleteSelected
    case loginSubtitle
    case settingsTitle
    case account
    case name
    case email
    case signOut
    case iCloudSync
    case iCloudChecking
    case iCloudSyncEnabledDescription
    case iCloudSection
    case security
    case biometricUnavailable
    case biometricFooter
    case notifications
    case notificationsDenied
    case disableNotificationIfTradesRecorded
    case reminders
    case schedule
    case time
    case frequency
    case frequencyDaily
    case frequencyEveryTwoDays
    case frequencyWeekly
    case syncOn
    case syncOff
    case language
    case currency
    case appearanceSection
    case theme
    case iCloudUnavailableTitle
    case ok
    case lockedTitle
    case lockedSubtitle
    case unlock
    case authenticating
    case storageErrorTitle
    case storageErrorMessage
    case iCloudNoAccount
    case iCloudRestricted
    case iCloudCouldNotDetermine
    case iCloudTemporarilyUnavailable
    case iCloudUnknown
    case iCloudCheckFailed
    case iCloudUnavailableFallback
    case statsTitle
    case statsTab
    case journalTab
    case equityCurve
    case mainMetrics
    case winRate
    case profitFactor
    case averageTrade
    case noStatsData
    case noStatsDataDescription
    case chartAxisTime
    case chartAxisProfit
    case statsPeriod
    case statsFromDate
    case statsToDate
    case statsDeleteDataSection
    case statsDeletePeriod
    case statsDeleteDay
    case statsDeletePeriodTitle
    case statsDeletePeriodMessage
    case statsDeleteDayTitle
    case statsDeleteDayMessage
    case statsResetDataSection
    case statsMonth
    case statsResetMonth
    case statsResetDay
    case statsResetAll
    case statsResetMonthTitle
    case statsResetMonthMessage
    case statsResetDayTitle
    case statsResetDayMessage
    case statsResetAllTitle
    case statsResetAllMessage
    case statsResetAction
    case heatmapTab
    case heatmapTitle
    case heatmapLegendProfit
    case heatmapLegendLoss
    case heatmapLegendEmpty
    case noTradesThisDay
    case dayTotal
    case dataSection
    case exportCSV
    case importCSV
    case exportSuccessTitle
    case exportSuccessMessage
    case importSuccessTitle
    case importSuccessMessage
    case csvErrorTitle
    case csvErrorEmptyFile
    case csvErrorInvalidEncoding
    case csvErrorInvalidHeader
    case csvErrorInvalidRow
    case csvErrorMissingColumns
    case csvErrorExportFailed
    case csvErrorImportFailed
    case csvFormatHint
}

enum L10n {
    static func string(_ key: L10nKey, language: AppLanguage) -> String {
        switch language {
        case .ru:
            russian(key)
        case .en:
            english(key)
        }
    }

    private static func russian(_ key: L10nKey) -> String {
        switch key {
        case .balance: "Баланс"
        case .balanceFromTrades: "По сделкам: %@"
        case .balanceOpeningHint: "Баланс на начало месяца"
        case .goal: "Цель"
        case .ticker: "Тикер"
        case .closeDate: "Дата закрытия"
        case .profitLoss: "P / L"
        case .strategy: "Стратегия"
        case .strategyBreakout: "Пробой"
        case .strategyBounce: "Отскок"
        case .strategyScalping: "Скальпинг"
        case .strategyIntraday: "Интрадей"
        case .searchPrompt: "Поиск по тикеру"
        case .settings: "Настройки"
        case .done: "Готово"
        case .noTrades: "Нет сделок"
        case .noTradesDescription: "Нет сделок по вашим фильтрам"
        case .edit: "Изменить"
        case .delete: "Удалить"
        case .save: "Сохранить"
        case .cancel: "Отмена"
        case .newTrade: "Новая сделка"
        case .editTrade: "Редактирование"
        case .deleteTradeTitle: "Удалить сделку?"
        case .deleteTradeMessage: "Это действие нельзя отменить."
        case .datePlaceholder: "03.07.2026"
        case .profitLossPlaceholder: "150.00 или -50.00"
        case .entryTypeTrade: "Сделка"
        case .entryTypeDeposit: "Пополнение"
        case .entryTypeWithdrawal: "Вывод"
        case .amount: "Сумма"
        case .balanceAdjustment: "Корректировка баланса"
        case .toggleSign: "Сменить знак"
        case .deleteSelected: "Удалить выбранные (%d)"
        case .loginSubtitle: "Ваш дневник трейдера"
        case .settingsTitle: "Настройки"
        case .account: "Аккаунт"
        case .name: "Имя"
        case .email: "Email"
        case .signOut: "Выйти"
        case .iCloudSync: "Синхронизация с iCloud"
        case .iCloudChecking: "Проверка статуса iCloud..."
        case .iCloudSyncEnabledDescription: "Сделки синхронизируются между вашими устройствами через iCloud."
        case .iCloudSection: "iCloud"
        case .security: "Безопасность"
        case .biometricUnavailable: "Face ID / Touch ID недоступен на этом устройстве."
        case .biometricFooter: "При включении приложение запросит биометрию один раз при запуске."
        case .notifications: "Уведомления"
        case .notificationsDenied: "Разрешите уведомления в настройках iOS."
        case .disableNotificationIfTradesRecorded: "Не присылать уведомление, если сделки за сегодня уже записаны"
        case .reminders: "Напоминания"
        case .schedule: "Расписание"
        case .time: "Время"
        case .frequency: "Частота"
        case .frequencyDaily: "Ежедневно"
        case .frequencyEveryTwoDays: "Каждые 2 дня"
        case .frequencyWeekly: "Еженедельно"
        case .syncOn: "ВКЛ"
        case .syncOff: "ВЫКЛ"
        case .language: "Язык"
        case .currency: "Валюта"
        case .appearanceSection: "Отображение"
        case .theme: "Тема"
        case .iCloudUnavailableTitle: "Синхронизация недоступна"
        case .ok: "OK"
        case .lockedTitle: "Tick заблокирован"
        case .lockedSubtitle: "Подтвердите личность через %@, чтобы продолжить"
        case .unlock: "Разблокировать"
        case .authenticating: "Проверка..."
        case .storageErrorTitle: "Ошибка хранилища"
        case .storageErrorMessage: "Не удалось открыть базу данных. Удалите приложение и установите его снова."
        case .iCloudNoAccount: "Вы не вошли в iCloud. Сделки сохраняются локально."
        case .iCloudRestricted: "Доступ к iCloud ограничен. Данные только на этом устройстве."
        case .iCloudCouldNotDetermine: "Статус iCloud не определён. Синхронизация временно недоступна."
        case .iCloudTemporarilyUnavailable: "iCloud временно недоступен. Данные только на этом устройстве."
        case .iCloudUnknown: "iCloud недоступен. Данные только на этом устройстве."
        case .iCloudCheckFailed: "Не удалось проверить iCloud: %@. Данные только на этом устройстве."
        case .iCloudUnavailableFallback: "iCloud недоступен. Данные сохраняются только локально."
        case .statsTitle: "Статистика"
        case .statsTab: "Статистика"
        case .journalTab: "Журнал"
        case .equityCurve: "Кривая доходности"
        case .mainMetrics: "Основные метрики"
        case .winRate: "Win Rate"
        case .profitFactor: "Profit Factor"
        case .averageTrade: "Средняя сделка"
        case .noStatsData: "Нет данных"
        case .noStatsDataDescription: "Добавьте сделки, чтобы увидеть статистику"
        case .chartAxisTime: "Время"
        case .chartAxisProfit: "Прибыль"
        case .statsPeriod: "Период"
        case .statsFromDate: "С"
        case .statsToDate: "По"
        case .statsDeleteDataSection: "Удаление данных"
        case .statsDeletePeriod: "Удалить за период"
        case .statsDeleteDay: "Удалить за день"
        case .statsDeletePeriodTitle: "Удалить данные за период?"
        case .statsDeletePeriodMessage: "Удалить данные за выбранный период? Это действие необратимо."
        case .statsDeleteDayTitle: "Удалить данные за день?"
        case .statsDeleteDayMessage: "Удалить все записи за выбранный день? Это действие необратимо."
        case .statsResetDataSection: "Сброс статистики"
        case .statsMonth: "Месяц"
        case .statsResetMonth: "Сбросить за месяц"
        case .statsResetDay: "Сбросить за день"
        case .statsResetAll: "Сбросить полностью"
        case .statsResetMonthTitle: "Сбросить статистику за месяц?"
        case .statsResetMonthMessage: "Сделки за выбранный месяц исчезнут из статистики, но останутся в дневнике."
        case .statsResetDayTitle: "Сбросить статистику за день?"
        case .statsResetDayMessage: "Сделки за выбранный день исчезнут из статистики, но останутся в дневнике."
        case .statsResetAllTitle: "Сбросить всю статистику?"
        case .statsResetAllMessage: "Все сделки исчезнут из статистики, но останутся в дневнике."
        case .statsResetAction: "Сбросить"
        case .heatmapTab: "Календарь"
        case .heatmapTitle: "Календарь P/L"
        case .heatmapLegendProfit: "Прибыль"
        case .heatmapLegendLoss: "Убыток"
        case .heatmapLegendEmpty: "Нет сделок"
        case .noTradesThisDay: "В этот день сделок не было"
        case .dayTotal: "Итого за день"
        case .dataSection: "Данные"
        case .exportCSV: "Экспорт в CSV"
        case .importCSV: "Импорт из CSV"
        case .exportSuccessTitle: "Экспорт завершён"
        case .exportSuccessMessage: "Файл сохранён в приложение «Файлы»."
        case .importSuccessTitle: "Импорт завершён"
        case .importSuccessMessage: "Добавлено сделок: %d"
        case .csvErrorTitle: "Ошибка CSV"
        case .csvErrorEmptyFile: "Файл пустой."
        case .csvErrorInvalidEncoding: "Не удалось прочитать кодировку файла."
        case .csvErrorInvalidHeader: "Неверная строка заголовка CSV."
        case .csvErrorInvalidRow: "Строка %d: %@"
        case .csvErrorMissingColumns: "В файле нет обязательных колонок (ticker, close_date, profit_loss)."
        case .csvErrorExportFailed: "Не удалось экспортировать сделки."
        case .csvErrorImportFailed: "Не удалось импортировать файл."
        case .csvFormatHint: "Формат: ticker, close_date, profit_loss, strategy, is_balance_adjustment"
        }
    }

    private static func english(_ key: L10nKey) -> String {
        switch key {
        case .balance: "Balance"
        case .balanceFromTrades: "From trades: %@"
        case .balanceOpeningHint: "Opening balance for this month"
        case .goal: "Goal"
        case .ticker: "Ticker"
        case .closeDate: "Close Date"
        case .profitLoss: "P / L"
        case .strategy: "Strategy"
        case .strategyBreakout: "Breakout"
        case .strategyBounce: "Bounce"
        case .strategyScalping: "Scalping"
        case .strategyIntraday: "Intraday"
        case .searchPrompt: "Search by ticker"
        case .settings: "Settings"
        case .done: "Done"
        case .noTrades: "No Trades"
        case .noTradesDescription: "No trades match your filters"
        case .edit: "Edit"
        case .delete: "Delete"
        case .save: "Save"
        case .cancel: "Cancel"
        case .newTrade: "New Trade"
        case .editTrade: "Edit Trade"
        case .deleteTradeTitle: "Delete Trade?"
        case .deleteTradeMessage: "This action cannot be undone."
        case .datePlaceholder: "07/03/2026"
        case .profitLossPlaceholder: "150.00 or -50.00"
        case .entryTypeTrade: "Trade"
        case .entryTypeDeposit: "Deposit"
        case .entryTypeWithdrawal: "Withdrawal"
        case .amount: "Amount"
        case .balanceAdjustment: "Balance adjustment"
        case .toggleSign: "Toggle sign"
        case .deleteSelected: "Delete Selected (%d)"
        case .loginSubtitle: "Your trading journal"
        case .settingsTitle: "Settings"
        case .account: "Account"
        case .name: "Name"
        case .email: "Email"
        case .signOut: "Sign Out"
        case .iCloudSync: "iCloud Sync"
        case .iCloudChecking: "Checking iCloud status..."
        case .iCloudSyncEnabledDescription: "Trades sync across your devices via iCloud."
        case .iCloudSection: "iCloud"
        case .security: "Security"
        case .biometricUnavailable: "Face ID / Touch ID is not available on this device."
        case .biometricFooter: "When enabled, the app asks for biometrics once at launch."
        case .notifications: "Notifications"
        case .notificationsDenied: "Allow notifications in iOS Settings."
        case .disableNotificationIfTradesRecorded: "Don't notify if today's trades are already logged"
        case .reminders: "Reminders"
        case .schedule: "Schedule"
        case .time: "Time"
        case .frequency: "Frequency"
        case .frequencyDaily: "Daily"
        case .frequencyEveryTwoDays: "Every 2 days"
        case .frequencyWeekly: "Weekly"
        case .syncOn: "ON"
        case .syncOff: "OFF"
        case .language: "Language"
        case .currency: "Currency"
        case .appearanceSection: "Display"
        case .theme: "Theme"
        case .iCloudUnavailableTitle: "Sync Unavailable"
        case .ok: "OK"
        case .lockedTitle: "Tick Locked"
        case .lockedSubtitle: "Authenticate with %@ to continue"
        case .unlock: "Unlock"
        case .authenticating: "Authenticating..."
        case .storageErrorTitle: "Storage Error"
        case .storageErrorMessage: "Tick could not open its database. Delete the app and reinstall it."
        case .iCloudNoAccount: "You are not signed in to iCloud. Trades are stored locally."
        case .iCloudRestricted: "iCloud access is restricted. Local storage only."
        case .iCloudCouldNotDetermine: "Could not determine iCloud status. Sync is temporarily unavailable."
        case .iCloudTemporarilyUnavailable: "iCloud is temporarily unavailable. Local storage only."
        case .iCloudUnknown: "iCloud is unavailable. Local storage only."
        case .iCloudCheckFailed: "Could not check iCloud: %@. Local storage only."
        case .iCloudUnavailableFallback: "iCloud is unavailable. Data is stored locally only."
        case .statsTitle: "Statistics"
        case .statsTab: "Stats"
        case .journalTab: "Journal"
        case .equityCurve: "Equity Curve"
        case .mainMetrics: "Key Metrics"
        case .winRate: "Win Rate"
        case .profitFactor: "Profit Factor"
        case .averageTrade: "Average Trade"
        case .noStatsData: "No Data"
        case .noStatsDataDescription: "Add trades to see your statistics"
        case .chartAxisTime: "Time"
        case .chartAxisProfit: "Profit"
        case .statsPeriod: "Period"
        case .statsFromDate: "From"
        case .statsToDate: "To"
        case .statsDeleteDataSection: "Delete Data"
        case .statsDeletePeriod: "Delete Period Data"
        case .statsDeleteDay: "Delete Day Data"
        case .statsDeletePeriodTitle: "Delete Period Data?"
        case .statsDeletePeriodMessage: "Delete data for the selected period? This action cannot be undone."
        case .statsDeleteDayTitle: "Delete Day Data?"
        case .statsDeleteDayMessage: "Delete all entries for the selected day? This action cannot be undone."
        case .statsResetDataSection: "Reset Statistics"
        case .statsMonth: "Month"
        case .statsResetMonth: "Reset Month"
        case .statsResetDay: "Reset Day"
        case .statsResetAll: "Reset All"
        case .statsResetMonthTitle: "Reset statistics for this month?"
        case .statsResetMonthMessage: "Trades for the selected month will be hidden from statistics but remain in the journal."
        case .statsResetDayTitle: "Reset statistics for this day?"
        case .statsResetDayMessage: "Trades for the selected day will be hidden from statistics but remain in the journal."
        case .statsResetAllTitle: "Reset all statistics?"
        case .statsResetAllMessage: "All trades will be hidden from statistics but remain in the journal."
        case .statsResetAction: "Reset"
        case .heatmapTab: "Calendar"
        case .heatmapTitle: "P/L Calendar"
        case .heatmapLegendProfit: "Profit"
        case .heatmapLegendLoss: "Loss"
        case .heatmapLegendEmpty: "No trades"
        case .noTradesThisDay: "No trades on this day"
        case .dayTotal: "Daily total"
        case .dataSection: "Data"
        case .exportCSV: "Export to CSV"
        case .importCSV: "Import from CSV"
        case .exportSuccessTitle: "Export Complete"
        case .exportSuccessMessage: "The file was saved to the Files app."
        case .importSuccessTitle: "Import Complete"
        case .importSuccessMessage: "Trades imported: %d"
        case .csvErrorTitle: "CSV Error"
        case .csvErrorEmptyFile: "The file is empty."
        case .csvErrorInvalidEncoding: "Could not read the file encoding."
        case .csvErrorInvalidHeader: "The CSV header row is invalid."
        case .csvErrorInvalidRow: "Line %d: %@"
        case .csvErrorMissingColumns: "Required columns are missing (ticker, close_date, profit_loss)."
        case .csvErrorExportFailed: "Could not export trades."
        case .csvErrorImportFailed: "Could not import the file."
        case .csvFormatHint: "Format: ticker, close_date, profit_loss, strategy, is_balance_adjustment"
        }
    }
}

extension AppPreferences {
    func cloudSyncMessage(for reason: CloudSyncUnavailableReason) -> String {
        switch reason {
        case .noAccount:
            return t(.iCloudNoAccount)
        case .restricted:
            return t(.iCloudRestricted)
        case .couldNotDetermine:
            return t(.iCloudCouldNotDetermine)
        case .temporarilyUnavailable:
            return t(.iCloudTemporarilyUnavailable)
        case .checkFailed(let details):
            return String(format: t(.iCloudCheckFailed), details)
        case .unknown:
            return t(.iCloudUnknown)
        }
    }
}
