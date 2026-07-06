//
//  AddTradeView.swift
//  TradePick
//
//  Created by Mark Volkov on 03.07.2026.
//

import SwiftUI
import SwiftData

struct AddTradeView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable private var preferences = AppPreferences.shared

    private let trade: Trade?
    let onSave: (String, Date, Double, TradeStrategy) -> Void
    let onDelete: (() -> Void)?

    @State private var ticker: String
    @State private var closeDateText: String
    @State private var profitLossText: String
    @State private var selectedStrategy: TradeStrategy
    @State private var showDeleteConfirmation = false
    @FocusState private var focusedField: Field?

    private enum Field {
        case ticker, closeDate, profitLoss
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
        onSave: @escaping (String, Date, Double, TradeStrategy) -> Void,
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
            _profitLossText = State(initialValue: String(format: "%.2f", trade.profitLoss))
            _selectedStrategy = State(initialValue: trade.tradeStrategy)
        } else {
            _ticker = State(initialValue: "")
            _closeDateText = State(initialValue: formatter.string(from: Date()))
            _profitLossText = State(initialValue: "")
            _selectedStrategy = State(initialValue: .breakout)
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background.ignoresSafeArea()

                VStack(spacing: 20) {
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

                    formField(
                        title: preferences.t(.closeDate),
                        placeholder: preferences.t(.datePlaceholder)
                    ) {
                        TextField(preferences.t(.datePlaceholder), text: $closeDateText)
                            .keyboardType(.numbersAndPunctuation)
                            .focused($focusedField, equals: .closeDate)
                    }

                    formField(
                        title: preferences.t(.profitLoss),
                        placeholder: preferences.t(.profitLossPlaceholder)
                    ) {
                        TextField("0.00", text: $profitLossText)
                            .keyboardType(.decimalPad)
                            .focused($focusedField, equals: .profitLoss)
                    }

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

                    Spacer()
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

    private var canSave: Bool {
        !ticker.trimmingCharacters(in: .whitespaces).isEmpty &&
        parsedCloseDate != nil &&
        Double(profitLossText.replacingOccurrences(of: ",", with: ".")) != nil
    }

    private var parsedCloseDate: Date? {
        dateFormatter.date(from: closeDateText.trimmingCharacters(in: .whitespaces))
    }

    private func saveTrade() {
        guard
            let closeDate = parsedCloseDate,
            let profitLoss = Double(profitLossText.replacingOccurrences(of: ",", with: "."))
        else { return }

        let trimmedTicker = ticker.trimmingCharacters(in: .whitespaces).uppercased()
        onSave(trimmedTicker, closeDate, profitLoss, selectedStrategy)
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
    AddTradeView { _, _, _, _ in }
        .appEnvironment()
}

#Preview("Edit") {
    let trade = Trade(
        ticker: "AAPL",
        closeDate: Date(),
        profitLoss: 120.50,
        strategy: .scalping
    )
    return AddTradeView(trade: trade, onSave: { _, _, _, _ in }, onDelete: {})
        .appEnvironment()
}
