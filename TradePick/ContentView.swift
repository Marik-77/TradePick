//
//  ContentView.swift
//  TradePick
//
//  Created by Mark Volkov on 03.07.2026.
//

import SwiftUI
import SwiftData

struct ContentView: View {
    @Bindable private var navigation = AppNavigation.shared

    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $navigation.selectedTab) {
                JournalHomeView()
                    .tag(MainTab.journal)

                StatsView()
                    .tag(MainTab.stats)

                HeatmapScreenView()
                    .tag(MainTab.calendar)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            AppTabBar()
                .layoutPriority(1)
        }
        .background(AppTheme.background)
        .preferredColorScheme(.dark)
    }
}

private struct JournalHomeView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable private var preferences = AppPreferences.shared
    @Query(sort: \Trade.closeDate, order: .reverse) private var allTrades: [Trade]

    @AppStorage("monthlyGoal") private var monthlyGoal: Double = 0
    @State private var balanceFieldText = ""
    @State private var goalText = ""
    @FocusState private var isBalanceFieldFocused: Bool
    @State private var selectedMonth = Date()
    @State private var searchText = ""
    @State private var showAddTrade = false
    @State private var showSettings = false
    @State private var editingTrade: Trade?

    private var tradeService: TradeService {
        TradeService(modelContext: modelContext)
    }

    private var currencySymbol: String {
        CurrencyFormatter.symbol(for: preferences.currency)
    }

    private var tradesInSelectedMonth: [Trade] {
        let calendar = Calendar.current
        let components = calendar.dateComponents([.year, .month], from: selectedMonth)
        guard
            let startOfMonth = calendar.date(from: components),
            let endOfMonth = calendar.date(byAdding: .month, value: 1, to: startOfMonth)
        else {
            return []
        }

        return allTrades.filter { $0.closeDate >= startOfMonth && $0.closeDate < endOfMonth }
    }

    private var monthTradingProfitLoss: Double {
        tradesInSelectedMonth
            .filter { !$0.isBalanceAdjustment }
            .reduce(0) { $0 + $1.profitLoss }
    }

    private var monthBalanceChange: Double {
        tradesInSelectedMonth.reduce(0) { $0 + $1.profitLoss }
    }

    private var startingBalance: Double {
        MonthlyBalanceStore.startingBalance(for: selectedMonth)
    }

    private var currentBalance: Double {
        startingBalance + monthBalanceChange
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                AppTheme.background.ignoresSafeArea(edges: [.top, .horizontal])

                VStack(spacing: 0) {
                    topBar
                    monthPicker
                    searchField
                    TradesListView(
                        month: selectedMonth,
                        searchText: searchText,
                        onEdit: { editingTrade = $0 }
                    )
                }

                floatingActionButton
            }
            .navigationTitle("TradePick")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(AppTheme.background, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                            .foregroundStyle(AppTheme.secondaryText)
                    }
                    .accessibilityLabel(preferences.t(.settings))
                }
            }
        }
        .sheet(isPresented: $showSettings) {
            NavigationStack {
                SettingsView()
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button(preferences.t(.done)) {
                                showSettings = false
                            }
                            .foregroundStyle(AppTheme.accentGreen)
                        }
                    }
            }
            .appEnvironment()
        }
        .sheet(isPresented: $showAddTrade) {
            AddTradeView { ticker, closeDate, profitLoss, strategy, isBalanceAdjustment in
                withAnimation {
                    tradeService.addTrade(
                        ticker: ticker,
                        closeDate: closeDate,
                        profitLoss: profitLoss,
                        strategy: strategy,
                        isBalanceAdjustment: isBalanceAdjustment
                    )
                    selectedMonth = closeDate
                }
            }
            .appEnvironment()
        }
        .sheet(item: $editingTrade) { trade in
            AddTradeView(
                trade: trade,
                onSave: { ticker, closeDate, profitLoss, strategy, isBalanceAdjustment in
                    withAnimation {
                        tradeService.updateTrade(
                            trade,
                            ticker: ticker,
                            closeDate: closeDate,
                            profitLoss: profitLoss,
                            strategy: strategy,
                            isBalanceAdjustment: isBalanceAdjustment
                        )
                        selectedMonth = closeDate
                    }
                },
                onDelete: {
                    withAnimation {
                        tradeService.deleteTrade(trade)
                    }
                }
            )
            .appEnvironment()
        }
        .onAppear {
            refreshBalanceFieldDisplay()
            if monthlyGoal != 0 {
                goalText = formatAmount(monthlyGoal)
            }
        }
        .onChange(of: preferences.currency) { _, _ in
            refreshBalanceFieldDisplay()
            if monthlyGoal != 0 {
                goalText = formatAmount(monthlyGoal)
            }
        }
        .onChange(of: selectedMonth) { _, _ in
            if isBalanceFieldFocused {
                saveStartingBalanceFromField()
                isBalanceFieldFocused = false
            }
            refreshBalanceFieldDisplay()
        }
        .onChange(of: monthBalanceChange) { _, _ in
            guard !isBalanceFieldFocused else { return }
            refreshBalanceFieldDisplay()
        }
        .onChange(of: isBalanceFieldFocused) { _, isFocused in
            if isFocused {
                balanceFieldText = startingBalance == 0 ? "" : formatAmount(startingBalance)
            } else {
                saveStartingBalanceFromField()
                refreshBalanceFieldDisplay()
            }
        }
    }

    private var topBar: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                inputField(
                    label: isBalanceFieldFocused
                        ? preferences.t(.balanceOpeningHint)
                        : preferences.t(.balance),
                    placeholder: "0.00",
                    text: $balanceFieldText,
                    prefix: currencySymbol,
                    isFocused: $isBalanceFieldFocused
                )

                if !isBalanceFieldFocused, monthTradingProfitLoss != 0 {
                    Text(
                        String(
                            format: preferences.t(.balanceFromTrades),
                            CurrencyFormatter.formatSigned(monthTradingProfitLoss, currency: preferences.currency)
                        )
                    )
                    .font(.caption2)
                    .foregroundStyle(monthTradingProfitLoss >= 0 ? AppTheme.profitGreen : AppTheme.lossRed)
                }
            }

            inputField(
                label: preferences.t(.goal),
                placeholder: "0.00",
                text: $goalText,
                prefix: currencySymbol
            )
            .onChange(of: goalText) { _, newValue in
                monthlyGoal = Double(newValue.replacingOccurrences(of: ",", with: ".")) ?? 0
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
    }

    private var monthPicker: some View {
        HStack {
            Button {
                shiftMonth(by: -1)
            } label: {
                Image(systemName: "chevron.left")
                    .fontWeight(.semibold)
                    .frame(width: 36, height: 36)
            }

            Spacer()

            DatePicker(
                "",
                selection: $selectedMonth,
                displayedComponents: [.date]
            )
            .datePickerStyle(.compact)
            .labelsHidden()
            .tint(AppTheme.accentGreen)
            .environment(\.locale, preferences.language.locale)

            Spacer()

            Button {
                shiftMonth(by: 1)
            } label: {
                Image(systemName: "chevron.right")
                    .fontWeight(.semibold)
                    .frame(width: 36, height: 36)
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 20)
        .padding(.bottom, 12)
    }

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(AppTheme.secondaryText)

            TextField(preferences.t(.searchPrompt), text: $searchText)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .keyboardType(.asciiCapable)
                .environment(\.locale, Locale(identifier: "en_US"))
                .foregroundStyle(.white)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(AppTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
    }

    private var floatingActionButton: some View {
        Button {
            showAddTrade = true
        } label: {
            Image(systemName: "plus")
                .font(.title2.weight(.semibold))
                .foregroundStyle(.black)
                .frame(width: 60, height: 60)
                .background(AppTheme.accentGreen)
                .clipShape(Circle())
                .shadow(color: AppTheme.accentGreen.opacity(0.4), radius: 12, y: 6)
        }
        .padding(.trailing, 24)
        .padding(.bottom, 20)
        .frame(maxWidth: .infinity, alignment: .trailing)
    }

    private func inputField(
        label: String,
        placeholder: String,
        text: Binding<String>,
        prefix: String,
        isFocused: FocusState<Bool>.Binding? = nil
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.caption)
                .foregroundStyle(AppTheme.secondaryText)

            HStack(spacing: 4) {
                if preferences.currency == .rub {
                    balanceTextField(placeholder: placeholder, text: text, isFocused: isFocused)
                    Text(prefix)
                        .foregroundStyle(AppTheme.secondaryText)
                } else {
                    Text(prefix)
                        .foregroundStyle(AppTheme.secondaryText)
                    balanceTextField(placeholder: placeholder, text: text, isFocused: isFocused)
                }
            }
            .padding(12)
            .background(AppTheme.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private func balanceTextField(
        placeholder: String,
        text: Binding<String>,
        isFocused: FocusState<Bool>.Binding?
    ) -> some View {
        if let isFocused {
            TextField(placeholder, text: text)
                .keyboardType(.decimalPad)
                .foregroundStyle(.white)
                .focused(isFocused)
        } else {
            TextField(placeholder, text: text)
                .keyboardType(.decimalPad)
                .foregroundStyle(.white)
        }
    }

    private func refreshBalanceFieldDisplay() {
        balanceFieldText = formatAmount(currentBalance)
    }

    private func saveStartingBalanceFromField() {
        let parsed = Double(balanceFieldText.replacingOccurrences(of: ",", with: ".")) ?? 0
        MonthlyBalanceStore.setStartingBalance(parsed, for: selectedMonth)
    }

    private func shiftMonth(by value: Int) {
        if let newDate = Calendar.current.date(byAdding: .month, value: value, to: selectedMonth) {
            selectedMonth = newDate
        }
    }

    private func formatAmount(_ value: Double) -> String {
        String(format: "%.2f", value)
    }
}

struct TradesListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var trades: [Trade]
    @Bindable private var preferences = AppPreferences.shared

    let onEdit: (Trade) -> Void

    private var tradeService: TradeService {
        TradeService(modelContext: modelContext)
    }

    init(month: Date, searchText: String, onEdit: @escaping (Trade) -> Void) {
        self.onEdit = onEdit

        let calendar = Calendar.current
        let components = calendar.dateComponents([.year, .month], from: month)
        let startOfMonth = calendar.date(from: components) ?? month
        let endOfMonth = calendar.date(byAdding: .month, value: 1, to: startOfMonth) ?? month

        let trimmedSearch = searchText.trimmingCharacters(in: .whitespaces)

        if trimmedSearch.isEmpty {
            let predicate = #Predicate<Trade> { trade in
                trade.closeDate >= startOfMonth && trade.closeDate < endOfMonth
            }
            _trades = Query(filter: predicate, sort: \Trade.closeDate, order: .reverse)
        } else {
            let query = trimmedSearch
            let predicate = #Predicate<Trade> { trade in
                trade.closeDate >= startOfMonth &&
                trade.closeDate < endOfMonth &&
                trade.ticker.localizedStandardContains(query)
            }
            _trades = Query(filter: predicate, sort: \Trade.closeDate, order: .reverse)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            tableHeader

            if trades.isEmpty {
                emptyState
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(trades) { trade in
                            Button {
                                onEdit(trade)
                            } label: {
                                TradeTableRow(trade: trade)
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.plain)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(AppTheme.cardBackground)
                            .contextMenu {
                                Button(preferences.t(.edit)) {
                                    onEdit(trade)
                                }
                                Button(preferences.t(.delete), role: .destructive) {
                                    withAnimation {
                                        tradeService.deleteTrade(trade)
                                    }
                                }
                            }

                            Rectangle()
                                .fill(AppTheme.background)
                                .frame(height: 1)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                .scrollIndicators(.hidden)
            }
        }
    }

    private var tableHeader: some View {
        TradeListRowContainer(
            ticker: {
                Text(preferences.t(.ticker))
            },
            date: {
                Text(preferences.t(.closeDate))
            },
            amount: {
                Text(preferences.t(.profitLoss))
            }
        )
        .font(.caption.weight(.semibold))
        .foregroundStyle(AppTheme.secondaryText)
        .textCase(.uppercase)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(AppTheme.background)
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label(preferences.t(.noTrades), systemImage: "chart.line.uptrend.xyaxis")
        } description: {
            Text(preferences.t(.noTradesDescription))
        }
        .foregroundStyle(AppTheme.secondaryText)
        .frame(maxHeight: .infinity)
    }
}

private enum TradeRowLayout {
    static let tickerWidth: CGFloat = 90
    static let dateWidth: CGFloat = 80
    static let columnSpacing: CGFloat = 8
    static let horizontalInset: CGFloat = 20
}

private struct TradeListRowContainer<Ticker: View, Date: View, Amount: View>: View {
    @ViewBuilder let ticker: Ticker
    @ViewBuilder let date: Date
    @ViewBuilder let amount: Amount

    var body: some View {
        HStack(spacing: TradeRowLayout.columnSpacing) {
            ticker
                .frame(width: TradeRowLayout.tickerWidth, alignment: .leading)
                .layoutPriority(0)

            date
                .frame(width: TradeRowLayout.dateWidth, alignment: .center)
                .layoutPriority(0)

            amount
                .frame(maxWidth: .infinity, alignment: .center)
                .layoutPriority(1)
        }
        .padding(.horizontal, TradeRowLayout.horizontalInset)
        .frame(maxWidth: .infinity)
    }
}

struct TradeTableRow: View {
    @Bindable private var preferences = AppPreferences.shared

    let trade: Trade

    private var profitLossColor: Color {
        trade.profitLoss >= 0 ? AppTheme.profitGreen : AppTheme.lossRed
    }

    var body: some View {
        TradeListRowContainer(
            ticker: {
                Text(trade.displayTicker(using: preferences))
                    .font(.body.weight(.medium))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            },
            date: {
                Text(trade.closeDate, format: .dateTime.day().month(.abbreviated))
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
                    .lineLimit(1)
            },
            amount: {
                Text(CurrencyFormatter.formatSigned(trade.profitLoss, currency: preferences.currency))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(profitLossColor)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
        )
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }
}

#Preview {
    ContentView()
        .appEnvironment()
        .modelContainer(for: Trade.self, inMemory: true)
}
