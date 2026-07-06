//
//  AddTradeView.swift
//  TradePick
//
//  Created by Mark Volkov on 03.07.2026.
//

import SwiftUI
import SwiftData

private enum TradeEntryKind: String, CaseIterable, Identifiable {
    case trade
    case deposit
    case withdrawal

    var id: String { rawValue }
}

struct AddTradeView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable private var preferences = AppPreferences.shared

    private let trade: Trade?
    let onSave: (String, Date, Double, TradeStrategy, Bool) -> Void
    let onDelete: (() -> Void)?

    @State private var ticker: String
    @State private var closeDateText: String
    @State private var amountText: String
    @State private var isAmountNegative: Bool
    @State private var selectedStrategy: TradeStrategy
    @State private var entryKind: TradeEntryKind
    @State private var showDeleteConfirmation = false
    @FocusState private var focusedField: Field?

    private enum Field {
        case ticker, closeDate, amount
    }

    private var isEditing: Bool { trade != nil }

    private var dateFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = preferences.language.locale
        formatter.dateFormat = preferences.language == .ru ? "dd.MM.yyyy" : "MM/dd/yyyy"
        return formatter
    }

    init(
        trade: Trade? = nil,
        onSave: @escaping (String, Date, Double, TradeStrategy, Bool) -> Void,
        onDelete: (() -> Void)? = nil
    ) {
        self.trade = trade
        self.onSave = onSave
        self.onDelete = onDelete

        let language = AppPreferences.shared.language
        let formatter = DateFormatter()
        formatter.locale = language.locale
        formatter.dateFormat = language == .ru ? "dd.MM.yyyy" : "MM/dd/yyyy"

        if let trade {
            _ticker = State(initialValue: trade.ticker)
            _closeDateText = State(initialValue: formatter.string(from: trade.closeDate))
            _amountText = State(initialValue: String(format: "%.2f", abs(trade.profitLoss)))
            _isAmountNegative = State(initialValue: trade.profitLoss < 0)
            _selectedStrategy = State(initialValue: trade.tradeStrategy)

            if trade.isBalanceAdjustment {
                _entryKind = State(initialValue: trade.profitLoss >= 0 ? .deposit : .withdrawal)
            } else {
                _entryKind = State(initialValue: .trade)
            }
        } else {
            _ticker = State(initialValue: "")
            _closeDateText = State(initialValue: formatter.string(from: Date()))
            _amountText = State(initialValue: "")
            _isAmountNegative = State(initialValue: false)
            _selectedStrategy = State(initialValue: .breakout)
            _entryKind = State(initialValue: .trade)
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background
                    .ignoresSafeArea()
                    .contentShape(Rectangle())
                    .onTapGesture(perform: dismissKeyboard)

                VStack(spacing: 20) {
                    entryKindPicker

                    if entryKind == .trade {
                        formField(title: preferences.t(.ticker), placeholder: "AAPL") {
                            TextField("AAPL", text: $ticker)
                                .textInputAutocapitalization(.characters)
                                .autocorrectionDisabled()
                                .keyboardType(.asciiCapable)
                                .environment(\.locale, Locale(identifier: "en_US"))
                                .focused($focusedField, equals: .ticker)
                                .onChange(of: ticker) { _, newValue in
                                    let filtered = newValue.uppercased().filter {
                                        $0.isLetter || $0.isNumber || $0 == "."
                                    }
                                    if filtered != newValue {
                                        ticker = filtered
                                    }
                                }
                        }
                    }

                    formField(
                        title: preferences.t(.closeDate),
                        placeholder: preferences.t(.datePlaceholder)
                    ) {
                        TextField(preferences.t(.datePlaceholder), text: $closeDateText)
                            .keyboardType(.numbersAndPunctuation)
                            .focused($focusedField, equals: .closeDate)
                    }

                    formField(
                        title: entryKind == .trade ? preferences.t(.profitLoss) : preferences.t(.amount),
                        placeholder: preferences.t(.profitLossPlaceholder)
                    ) {
                        amountInputField
                    }

                    if entryKind == .trade {
                        formField(title: preferences.t(.strategy)) {
                            Picker(preferences.t(.strategy), selection: $selectedStrategy) {
                                ForEach(TradeStrategy.allCases) { strategy in
                                    Text(preferences.t(strategy.l10nKey))
                                        .tag(strategy)
                                }
                            }
                            .pickerStyle(.menu)
                            .tint(AppTheme.accentGreen)
                        }
                    }

                    Button(action: saveTrade) {
                        Text(preferences.t(.save))
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(canSave ? AppTheme.accentGreen : AppTheme.cardBackground)
                            .foregroundStyle(canSave ? Color.black : AppTheme.secondaryText)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .disabled(!canSave)
                    .padding(.top, 8)

                    if isEditing, onDelete != nil {
                        Button(role: .destructive) {
                            showDeleteConfirmation = true
                        } label: {
                            Text(preferences.t(.delete))
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(AppTheme.lossRed.opacity(0.15))
                                .foregroundStyle(AppTheme.lossRed)
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                    }

                    Spacer(minLength: 0)
                        .contentShape(Rectangle())
                        .onTapGesture(perform: dismissKeyboard)
                }
                .padding(24)
            }
            .navigationTitle(isEditing ? preferences.t(.editTrade) : preferences.t(.newTrade))
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(AppTheme.background, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(preferences.t(.cancel)) { dismiss() }
                        .foregroundStyle(AppTheme.secondaryText)
                }

                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button(preferences.t(.done), action: dismissKeyboard)
                        .foregroundStyle(AppTheme.accentGreen)
                }
            }
        }
        .preferredColorScheme(.dark)
        .confirmationDialog(
            preferences.t(.deleteTradeTitle),
            isPresented: $showDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button(preferences.t(.delete), role: .destructive) {
                onDelete?()
                dismiss()
            }
            Button(preferences.t(.cancel), role: .cancel) {}
        } message: {
            Text(preferences.t(.deleteTradeMessage))
        }
    }

    private var entryKindPicker: some View {
        Picker("", selection: $entryKind) {
            Text(preferences.t(.entryTypeTrade)).tag(TradeEntryKind.trade)
            Text(preferences.t(.entryTypeDeposit)).tag(TradeEntryKind.deposit)
            Text(preferences.t(.entryTypeWithdrawal)).tag(TradeEntryKind.withdrawal)
        }
        .pickerStyle(.segmented)
        .onChange(of: entryKind) { _, newKind in
            if newKind != .trade {
                isAmountNegative = false
            }
        }
    }

    private var amountInputField: some View {
        HStack(spacing: 12) {
            if entryKind == .trade {
                Button {
                    isAmountNegative.toggle()
                } label: {
                    Text(isAmountNegative ? "−" : "+")
                        .font(.title2.weight(.semibold))
                        .frame(width: 44, height: 44)
                        .background(
                            isAmountNegative
                                ? AppTheme.lossRed.opacity(0.18)
                                : AppTheme.profitGreen.opacity(0.18)
                        )
                        .foregroundStyle(isAmountNegative ? AppTheme.lossRed : AppTheme.profitGreen)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(preferences.t(.toggleSign))
            }

            TextField("0.00", text: $amountText)
                .keyboardType(.decimalPad)
                .focused($focusedField, equals: .amount)
        }
    }

    private var canSave: Bool {
        let hasValidAmount = parsedAmount != nil
        let hasValidDate = parsedCloseDate != nil

        switch entryKind {
        case .trade:
            return !ticker.trimmingCharacters(in: .whitespaces).isEmpty && hasValidDate && hasValidAmount
        case .deposit, .withdrawal:
            return hasValidDate && hasValidAmount
        }
    }

    private var parsedCloseDate: Date? {
        dateFormatter.date(from: closeDateText.trimmingCharacters(in: .whitespaces))
    }

    private var parsedAmount: Double? {
        guard let value = Double(amountText.replacingOccurrences(of: ",", with: ".")) else {
            return nil
        }
        return abs(value)
    }

    private var resolvedProfitLoss: Double? {
        guard let amount = parsedAmount else { return nil }

        switch entryKind {
        case .trade:
            return isAmountNegative ? -amount : amount
        case .deposit:
            return amount
        case .withdrawal:
            return -amount
        }
    }

    private var resolvedTicker: String {
        switch entryKind {
        case .trade:
            return ticker.trimmingCharacters(in: .whitespaces).uppercased()
        case .deposit:
            return "DEPOSIT"
        case .withdrawal:
            return "WITHDRAW"
        }
    }

    private func dismissKeyboard() {
        focusedField = nil
    }

    private func saveTrade() {
        guard
            let closeDate = parsedCloseDate,
            let profitLoss = resolvedProfitLoss
        else { return }

        dismissKeyboard()
        let isBalanceAdjustment = entryKind != .trade
        onSave(resolvedTicker, closeDate, profitLoss, selectedStrategy, isBalanceAdjustment)
        dismiss()
    }

    @ViewBuilder
    private func formField<Content: View>(
        title: String,
        placeholder: String = "",
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryText)

            content()
                .padding(14)
                .background(AppTheme.cardBackground)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .foregroundStyle(.white)
        }
    }
}

#Preview("Add") {
    AddTradeView { _, _, _, _, _ in }
        .appEnvironment()
}

#Preview("Edit") {
    let trade = Trade(
        ticker: "AAPL",
        closeDate: Date(),
        profitLoss: 120.50,
        strategy: .scalping
    )
    return AddTradeView(trade: trade, onSave: { _, _, _, _, _ in }, onDelete: {})
        .appEnvironment()
}
