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
    @State private var showSettings = false

    var body: some View {
        TabView(selection: $navigation.selectedTab) {
            JournalHomeView()
                .tag(MainTab.journal)

            StatsView()
                .tag(MainTab.stats)

            HeatmapScreenView()
                .tag(MainTab.calendar)
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .safeAreaInset(edge: .bottom, spacing: 0) {
            FloatingTabBar {
                showSettings = true
            }
        }
        .background(AppTheme.background)
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showSettings) {
            NavigationStack {
                SettingsView()
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button(AppPreferences.shared.t(.done)) {
                                showSettings = false
                            }
                            .foregroundStyle(AppTheme.accentGreen)
                        }
                    }
            }
            .appEnvironment()
        }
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
    @State private var editingTrade: Trade?
    @State private var isTradeSelectionMode = false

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
                        .contentShape(Rectangle())
                        .onTapGesture(perform: dismissTradeSelectionIfNeeded)

                    monthPicker
                        .contentShape(Rectangle())
                        .onTapGesture(perform: dismissTradeSelectionIfNeeded)

                    searchField
                        .contentShape(Rectangle())
                        .onTapGesture(perform: dismissTradeSelectionIfNeeded)

                    TradesListView(
                        month: selectedMonth,
                        searchText: searchText,
                        isSelectionMode: $isTradeSelectionMode,
                        onEdit: { editingTrade = $0 }
                    )
                }

                if !isTradeSelectionMode {
                    floatingActionButton
                }
            }
            .navigationTitle("TradePick")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(AppTheme.background, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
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
        .padding(.bottom, 8)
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

    private func dismissTradeSelectionIfNeeded() {
        guard isTradeSelectionMode else { return }
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            isTradeSelectionMode = false
        }
    }
}

struct TradesListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var trades: [Trade]
    @Bindable private var preferences = AppPreferences.shared

    @Binding var isSelectionMode: Bool
    @State private var selectedTradeIDs = Set<PersistentIdentifier>()

    let onEdit: (Trade) -> Void

    private var tradeService: TradeService {
        TradeService(modelContext: modelContext)
    }

    init(
        month: Date,
        searchText: String,
        isSelectionMode: Binding<Bool>,
        onEdit: @escaping (Trade) -> Void
    ) {
        self._isSelectionMode = isSelectionMode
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
                    .contentShape(Rectangle())
                    .onTapGesture {
                        if isSelectionMode {
                            exitSelectionMode()
                        }
                    }
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(trades) { trade in
                            SelectableTradeRow(
                                trade: trade,
                                isSelectionMode: isSelectionMode,
                                isSelected: selectedTradeIDs.contains(trade.persistentModelID),
                                onTap: { handleTradeTap(trade) },
                                onLongPress: { enterSelectionMode(selecting: trade) },
                                onEdit: { onEdit(trade) },
                                onDelete: { deleteTrade(trade) }
                            )

                            Rectangle()
                                .fill(AppTheme.background)
                                .frame(height: 1)
                        }

                        if isSelectionMode {
                            Color.clear
                                .frame(maxWidth: .infinity, minHeight: 200)
                                .contentShape(Rectangle())
                                .onTapGesture(perform: exitSelectionMode)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                .scrollIndicators(.hidden)
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if isSelectionMode {
                selectionActionBar
                    .padding(.bottom, FloatingTabBarMetrics.selectionBarGap)
            }
        }
        .onChange(of: isSelectionMode) { _, isActive in
            if !isActive {
                selectedTradeIDs.removeAll()
            }
        }
    }

    private var selectionActionBar: some View {
        HStack(spacing: 16) {
            Button(preferences.t(.cancel), action: exitSelectionMode)
                .foregroundStyle(AppTheme.secondaryText)

            Spacer()

            Button(action: deleteSelectedTrades) {
                Text(String(format: preferences.t(.deleteSelected), selectedTradeIDs.count))
                    .font(.body.weight(.semibold))
            }
            .disabled(selectedTradeIDs.isEmpty)
            .foregroundStyle(selectedTradeIDs.isEmpty ? AppTheme.secondaryText : AppTheme.lossRed)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .background {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(Color.white.opacity(0.12), lineWidth: 1)
                }
        }
        .padding(.horizontal, 16)
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }

    private func handleTradeTap(_ trade: Trade) {
        if isSelectionMode {
            toggleSelection(for: trade)
        } else {
            onEdit(trade)
        }
    }

    private func enterSelectionMode(selecting trade: Trade) {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            isSelectionMode = true
            selectedTradeIDs.insert(trade.persistentModelID)
        }
    }

    private func toggleSelection(for trade: Trade) {
        withAnimation(.easeInOut(duration: 0.15)) {
            let id = trade.persistentModelID
            if selectedTradeIDs.contains(id) {
                selectedTradeIDs.remove(id)
            } else {
                selectedTradeIDs.insert(id)
            }
        }
    }

    private func exitSelectionMode() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            isSelectionMode = false
            selectedTradeIDs.removeAll()
        }
    }

    private func deleteSelectedTrades() {
        let tradesToDelete = trades.filter { selectedTradeIDs.contains($0.persistentModelID) }
        withAnimation {
            tradeService.deleteTrades(tradesToDelete)
            exitSelectionMode()
        }
    }

    private func deleteTrade(_ trade: Trade) {
        withAnimation {
            tradeService.deleteTrade(trade)
            selectedTradeIDs.remove(trade.persistentModelID)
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
        .contentShape(Rectangle())
        .onTapGesture {
            if isSelectionMode {
                exitSelectionMode()
            }
        }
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

private struct SelectableTradeRow: View {
    let trade: Trade
    let isSelectionMode: Bool
    let isSelected: Bool
    let onTap: () -> Void
    let onLongPress: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                if isSelectionMode {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundStyle(isSelected ? AppTheme.accentGreen : AppTheme.secondaryText)
                        .frame(width: 28)
                        .transition(.scale.combined(with: .opacity))
                }

                TradeTableRow(trade: trade)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.leading, isSelectionMode ? 12 : 0)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppTheme.cardBackground)
            .overlay {
                if isSelectionMode && isSelected {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(AppTheme.accentGreen.opacity(0.55), lineWidth: 1.5)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 4)
                }
            }
        }
        .buttonStyle(.plain)
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 0.4)
                .onEnded { _ in
                    onLongPress()
                }
        )
        .contextMenu {
            Button(action: onEdit) {
                Label(
                    AppPreferences.shared.t(.edit),
                    systemImage: "pencil"
                )
            }
            Button(role: .destructive, action: onDelete) {
                Label(
                    AppPreferences.shared.t(.delete),
                    systemImage: "trash"
                )
            }
        }
    }
}

#Preview {
    ContentView()
        .appEnvironment()
        .modelContainer(for: Trade.self, inMemory: true)
}
