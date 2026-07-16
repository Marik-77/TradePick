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
    @Environment(\.tickColorScheme) private var tickColorScheme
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
        .background(ThemePalette.background(for: tickColorScheme))
        .sheet(isPresented: $showSettings) {
            NavigationStack {
                SettingsView()
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button(AppPreferences.shared.t(.done)) {
                                showSettings = false
                            }
                            .foregroundStyle(ThemePalette.accentGreen)
                        }
                    }
            }
            .appEnvironment()
        }
    }
}

private struct JournalHomeView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.tickColorScheme) private var tickColorScheme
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

    private var dailyTradingProfitLoss: Double {
        let calendar = Calendar.current
        let startOfToday = calendar.startOfDay(for: Date())
        guard let endOfToday = calendar.date(byAdding: .day, value: 1, to: startOfToday) else {
            return 0
        }

        return allTrades
            .filter {
                !$0.isBalanceAdjustment &&
                $0.closeDate >= startOfToday &&
                $0.closeDate < endOfToday
            }
            .reduce(0) { $0 + $1.profitLoss }
    }

    private var headerIndicatorColor: Color {
        if dailyTradingProfitLoss > 0 {
            ThemePalette.profitGreen
        } else if dailyTradingProfitLoss < 0 {
            ThemePalette.lossRed
        } else {
            ThemePalette.secondaryText
        }
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                ThemePalette.background(for: tickColorScheme).ignoresSafeArea(edges: [.top, .horizontal])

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
            .navigationBarTitleDisplayMode(.inline)
            .tickNavigationBar()
            .toolbar {
                ToolbarItem(placement: .principal) {
                    journalHeaderTitle
                }
            }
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

    private var journalHeaderTitle: some View {
        HStack(spacing: 10) {
            Text("Tick")
                .font(.system(size: 34, weight: .bold))
                .foregroundStyle(.primary)

            TrendLineView(color: headerIndicatorColor)
        }
        .padding(.top, 4)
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
                    .foregroundStyle(monthTradingProfitLoss >= 0 ? ThemePalette.profitGreen : ThemePalette.lossRed)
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
            .tint(ThemePalette.accentGreen)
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
        .foregroundStyle(.primary)
        .padding(.horizontal, 20)
        .padding(.bottom, 12)
    }

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(ThemePalette.secondaryText)

            TextField(preferences.t(.searchPrompt), text: $searchText)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .keyboardType(.asciiCapable)
                .environment(\.locale, Locale(identifier: "en_US"))
                .foregroundStyle(.primary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(ThemePalette.cardBackground(for: tickColorScheme))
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
                .background(ThemePalette.accentGreen)
                .clipShape(Circle())
                .shadow(color: ThemePalette.accentGreen.opacity(0.4), radius: 12, y: 6)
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
                .foregroundStyle(ThemePalette.secondaryText)

            HStack(spacing: 4) {
                if preferences.currency == .rub {
                    balanceTextField(placeholder: placeholder, text: text, isFocused: isFocused)
                    Text(prefix)
                        .foregroundStyle(ThemePalette.secondaryText)
                } else {
                    Text(prefix)
                        .foregroundStyle(ThemePalette.secondaryText)
                    balanceTextField(placeholder: placeholder, text: text, isFocused: isFocused)
                }
            }
            .padding(12)
            .background(ThemePalette.cardBackground(for: tickColorScheme))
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
                .foregroundStyle(.primary)
                .focused(isFocused)
        } else {
            TextField(placeholder, text: text)
                .keyboardType(.decimalPad)
                .foregroundStyle(.primary)
        }
    }

    private func refreshBalanceFieldDisplay() {
        balanceFieldText = formatAmount(currentBalance)
    }

    private func saveStartingBalanceFromField() {
        let parsed = Double(balanceFieldText.replacingOccurrences(of: ",", with: ".")) ?? 0
        MonthlyBalanceStore.setStartingBalance(parsed, for: selectedMonth)
        WidgetSnapshotSync.update(from: modelContext)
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
    @Environment(\.tickColorScheme) private var tickColorScheme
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
                                .fill(ThemePalette.background(for: tickColorScheme))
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
                .foregroundStyle(ThemePalette.secondaryText)

            Spacer()

            Button(action: deleteSelectedTrades) {
                Text(String(format: preferences.t(.deleteSelected), selectedTradeIDs.count))
                    .font(.body.weight(.semibold))
            }
            .disabled(selectedTradeIDs.isEmpty)
            .foregroundStyle(selectedTradeIDs.isEmpty ? ThemePalette.secondaryText : ThemePalette.lossRed)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .background {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(Color.primary.opacity(0.12), lineWidth: 1)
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
        .foregroundStyle(ThemePalette.secondaryText)
        .textCase(.uppercase)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(ThemePalette.background(for: tickColorScheme))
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
        .foregroundStyle(ThemePalette.secondaryText)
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
        trade.profitLoss >= 0 ? ThemePalette.profitGreen : ThemePalette.lossRed
    }

    var body: some View {
        TradeListRowContainer(
            ticker: {
                Text(trade.displayTicker(using: preferences))
                    .font(.body.weight(.medium))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            },
            date: {
                Text(trade.closeDate, format: .dateTime.day().month(.abbreviated))
                    .font(.subheadline)
                    .foregroundStyle(ThemePalette.secondaryText)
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
    @Environment(\.tickColorScheme) private var tickColorScheme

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
                        .foregroundStyle(isSelected ? ThemePalette.accentGreen : ThemePalette.secondaryText)
                        .frame(width: 28)
                        .transition(.scale.combined(with: .opacity))
                }

                TradeTableRow(trade: trade)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.leading, isSelectionMode ? 12 : 0)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(ThemePalette.cardBackground(for: tickColorScheme))
            .overlay {
                if isSelectionMode && isSelected {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(ThemePalette.accentGreen.opacity(0.55), lineWidth: 1.5)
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

private struct TrendLineView: View {
    let color: Color

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let height = geometry.size.height

            Path { path in
                path.move(to: CGPoint(x: width * 0.0, y: height * 0.82))
                path.addLine(to: CGPoint(x: width * 0.32, y: height * 0.38))
                path.addLine(to: CGPoint(x: width * 0.58, y: height * 0.64))
                path.addLine(to: CGPoint(x: width * 1.0, y: height * 0.10))
            }
            .stroke(
                color,
                style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round)
            )
        }
        .aspectRatio(1.5, contentMode: .fit)
        .frame(height: 30)
    }
}

#Preview {
    ContentView()
        .appEnvironment()
        .modelContainer(for: Trade.self, inMemory: true)
}
