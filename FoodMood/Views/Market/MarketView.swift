import SwiftUI

struct MarketView: View {
    @EnvironmentObject private var store: FoodMoodStore

    enum MarketSegment: String, CaseIterable, Identifiable {
        case stockUp = "Stock-Up"
        case fresh = "Fresh"
        var id: String { rawValue }
    }

    enum FreshWindow: String, CaseIterable, Identifiable {
        case thisWeek = "This Week"
        case fullPlan = "Full Plan"
        var id: String { rawValue }
    }

    @State private var segment: MarketSegment = .stockUp
    @State private var freshWindow: FreshWindow = .thisWeek
    @State private var searchText = ""

    @State private var showDone = false
    @State private var showPantryCheck = false
    @State private var showMissingPrices = false
    @State private var showTripTotalAlert = false
    @State private var tripTotalDraft = ""

    @State private var editingLine: GroceryLine?
    @State private var unitPriceDraft = ""
    @State private var actualPaidDraft = ""

    var body: some View {
        NavigationStack {
            Group {
                if let plan = store.activePlan {
                    marketList(plan: plan)
                } else {
                    ContentUnavailableView(
                        "No market list yet",
                        systemImage: "checklist",
                        description: Text("Create a plan first and your exact shopping quantities appear here.")
                    )
                }
            }
            .background(FoodMoodTheme.canvas)
            .navigationTitle("Market")
            .searchable(text: $searchText, prompt: "Search market list")
            .toolbar {
                if let plan = store.activePlan {
                    ToolbarItem(placement: .topBarTrailing) {
                        HStack(spacing: 14) {
                            Menu {
                                Button {
                                    tripTotalDraft = NairaFormat.editableString(from: plan.loggedActualTripSpend)
                                    showTripTotalAlert = true
                                } label: {
                                    Label("Log Actual Trip Total", systemImage: "banknote")
                                }
                            } label: {
                                Image(systemName: "ellipsis.circle")
                            }

                            ShareLink(
                                item: GroceryAggregator.exportText(plan: plan),
                                preview: SharePreview(plan.displayTitle)
                            ) {
                                Image(systemName: "square.and.arrow.up")
                            }
                            .accessibilityLabel("Share list")
                        }
                    }
                }
            }
            .sheet(isPresented: $showMissingPrices) {
                if let plan = store.activePlan {
                    let missingIDs = Set(plan.groceryLines.filter { !$0.haveAtHome && $0.needsPrice }.map(\.ingredientID))
                    QuickPriceSheet(filterIngredientIDs: missingIDs.isEmpty ? nil : missingIDs, title: "Missing Prices")
                }
            }
            .sheet(item: $editingLine) { line in
                lineEditor(line)
            }
            .alert("Log Market Trip Total", isPresented: $showTripTotalAlert) {
                TextField("Total paid (₦)", text: $tripTotalDraft)
                    .nairaFormatted($tripTotalDraft)
                Button("Clear", role: .destructive) {
                    store.updateLoggedTripSpend(nil)
                }
                Button("Cancel", role: .cancel) {}
                Button("Save") {
                    store.updateLoggedTripSpend(NairaFormat.parse(tripTotalDraft))
                }
            } message: {
                Text("Enter what you actually spent on this market run if you prefer not to price items one by one.")
            }
        }
    }

    private func marketList(plan: BudgetPlan) -> some View {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let isSearching = !query.isEmpty
        let fullSummary = GroceryAggregator.summarize(plan.groceryLines)

        let activeFreshLines: [GroceryLine] = {
            if freshWindow == .thisWeek && plan.input.durationDays > 7 {
                return weeklyFreshLines(for: plan)
            }
            return plan.groceryLines.filter(\.isPerishable)
        }()

        let stockUpLines = plan.groceryLines.filter { !$0.isPerishable }
        let displayedSource: [GroceryLine] = {
            if isSearching {
                return plan.groceryLines.filter { $0.ingredientName.localizedCaseInsensitiveContains(query) }
            }
            return segment == .stockUp ? stockUpLines : activeFreshLines
        }()

        let toBuy = displayedSource.filter { !$0.isBought && !$0.haveAtHome }
        let pantryToCheck = plan.groceryLines.filter {
            $0.haveAtHome && !$0.isBought && Ingredient.minorSeasoningIDs.contains($0.ingredientID)
                && (!isSearching || $0.ingredientName.localizedCaseInsensitiveContains(query))
        }
        let completed = displayedSource.filter {
            let isPantryReminder = $0.haveAtHome && !$0.isBought && Ingredient.minorSeasoningIDs.contains($0.ingredientID)
            return ($0.isBought || $0.haveAtHome) && !isPantryReminder
        }

        let segmentRemaining = toBuy.reduce(Decimal(0)) { $0 + ($1.estimatedLineTotal ?? 0) }
        let heroAmount: Decimal = {
            if let logged = plan.loggedActualTripSpend { return logged }
            if isSearching { return fullSummary.remainingEstimatedToBuy }
            return segmentRemaining
        }()
        let heroCaption: String = {
            if plan.loggedActualTripSpend != nil { return "LOGGED TRIP TOTAL" }
            if isSearching { return "ALL GROCERIES TO BUY" }
            if segment == .stockUp { return "STOCK-UP NOW (BULK)" }
            if freshWindow == .thisWeek && plan.input.durationDays > 7 {
                return "FRESH · THIS WEEK"
            }
            return "FRESH · ALL \(plan.input.durationDays) DAYS"
        }()

        let totalCount = displayedSource.filter { !$0.haveAtHome }.count
        let boughtCount = displayedSource.filter { !$0.haveAtHome && $0.isBought }.count
        let progress = totalCount > 0 ? Double(boughtCount) / Double(totalCount) : 0

        return List {
            // Minimal hero header + Stock-Up / Fresh switcher
            Section {
                VStack(alignment: .leading, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(heroCaption)
                            .font(.caption2.weight(.semibold))
                            .tracking(0.6)
                            .foregroundStyle(.secondary)

                        HStack(alignment: .firstTextBaseline) {
                            Text(NairaFormat.string(from: heroAmount))
                                .font(.system(size: 34, weight: .bold, design: .rounded).monospacedDigit())
                                .tracking(-0.6)
                            Spacer()
                            Text("\(toBuy.count) left")
                                .font(.footnote.weight(.medium))
                                .foregroundStyle(.secondary)
                        }

                        if !isSearching && plan.loggedActualTripSpend == nil {
                            Text("All groceries: \(NairaFormat.string(from: fullSummary.remainingEstimatedToBuy)) · \(fullSummary.boughtCount) of \(fullSummary.totalToBuyCount) bought")
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                        }
                    }

                    ProgressView(value: progress)
                        .tint(FoodMoodTheme.ink)
                        .scaleEffect(x: 1, y: 0.7, anchor: .center)

                    if !isSearching {
                        Picker("Section", selection: $segment) {
                            Text("Stock-Up").tag(MarketSegment.stockUp)
                            Text("Fresh").tag(MarketSegment.fresh)
                        }
                        .pickerStyle(.segmented)

                        if segment == .fresh && plan.input.durationDays > 7 {
                            HStack(spacing: 8) {
                                windowPill("This Week", active: freshWindow == .thisWeek) {
                                    withAnimation(.easeInOut(duration: 0.16)) {
                                        freshWindow = .thisWeek
                                    }
                                }
                                windowPill("All \(plan.input.durationDays) Days", active: freshWindow == .fullPlan) {
                                    withAnimation(.easeInOut(duration: 0.16)) {
                                        freshWindow = .fullPlan
                                    }
                                }
                                Spacer()
                            }
                        }
                    }

                    if plan.loggedActualTripSpend == nil && fullSummary.unpricedActiveCount > 0 {
                        Button {
                            showMissingPrices = true
                        } label: {
                            Text("\(fullSummary.unpricedActiveCount) \(fullSummary.unpricedActiveCount == 1 ? "item" : "items") still unpriced — add prices →")
                                .font(.footnote.weight(.medium))
                                .foregroundStyle(FoodMoodTheme.ink)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.top, 4)
                .padding(.bottom, 8)
                .listRowInsets(EdgeInsets(top: 0, leading: 20, bottom: 0, trailing: 20))
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
            }

            // Active To Buy items
            if toBuy.isEmpty {
                Section {
                    Text(emptyMessage(isSearching: isSearching))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .padding(.vertical, 12)
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                }
            } else {
                Section {
                    ForEach(toBuy) { line in
                        marketRow(line)
                    }
                }
            }

            // Quiet collapsible pantry top-up reminder (only on Stock-Up or Search)
            if !pantryToCheck.isEmpty && (segment == .stockUp || isSearching) {
                Section {
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            showPantryCheck.toggle()
                        }
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Check Pantry (\(pantryToCheck.count))")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(.secondary)
                                Text("Tap any item if you're running low to add it to To Buy")
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
                            }
                            Spacer()
                            Image(systemName: showPantryCheck ? "chevron.up" : "chevron.down")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                    }
                    .buttonStyle(.plain)
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)

                    if showPantryCheck || isSearching {
                        ForEach(pantryToCheck) { line in
                            Button {
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    store.toggleHaveAtHome(ingredientID: line.ingredientID)
                                }
                            } label: {
                                HStack {
                                    Text(line.ingredientName)
                                        .font(.subheadline)
                                        .foregroundStyle(.primary)
                                    Spacer()
                                    Label("Add", systemImage: "plus.circle")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(FoodMoodTheme.ink)
                                }
                                .padding(.vertical, 4)
                            }
                            .buttonStyle(.plain)
                            .listRowInsets(EdgeInsets(top: 4, leading: 20, bottom: 4, trailing: 20))
                            .listRowBackground(Color.clear)
                        }
                    }
                }
            }

            // Quiet collapsible completed / at home section
            if !completed.isEmpty {
                Section {
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            showDone.toggle()
                        }
                    } label: {
                        HStack {
                            Text("Done & at home (\(completed.count))")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.secondary)
                            Spacer()
                            Image(systemName: showDone ? "chevron.up" : "chevron.down")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                    }
                    .buttonStyle(.plain)
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)

                    if showDone || isSearching {
                        ForEach(completed) { line in
                            marketRow(line)
                        }
                    }
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .scrollDismissesKeyboard(.interactively)
    }

    private func windowPill(_ title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(active ? FoodMoodTheme.ink : FoodMoodTheme.subtleSurface)
                .foregroundStyle(active ? FoodMoodTheme.inkOnAccent : .secondary)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private func emptyMessage(isSearching: Bool) -> String {
        if isSearching { return "No matching items on your market list." }
        if segment == .fresh && freshWindow == .thisWeek {
            return "All fresh items for this week are done."
        }
        return "All done — nothing left to buy here."
    }

    /// Computes just the next 7 days of fresh/perishable items starting from today's day index.
    private func weeklyFreshLines(for plan: BudgetPlan) -> [GroceryLine] {
        let cal = Calendar.current
        let start = cal.startOfDay(for: plan.input.startDate)
        let today = cal.startOfDay(for: Date())
        let delta = cal.dateComponents([.day], from: start, to: today).day ?? 0
        let todayIdx = max(0, min(plan.input.durationDays - 1, delta))
        let endIdx = min(plan.input.durationDays, todayIdx + 7)
        let weekRange = todayIdx..<endIdx

        let weekMeals = plan.plannedMeals.filter { weekRange.contains($0.dayIndex) }
        let weekPots = plan.scheduledPots.filter { weekRange.contains($0.startDayIndex) }

        return GroceryAggregator.aggregate(
            plannedMeals: weekMeals,
            householdSize: plan.input.householdSize,
            catalog: store.meals,
            ingredients: store.ingredients,
            previousLines: plan.groceryLines,
            excludedIngredientIDs: plan.input.excludedIngredientIDs,
            scheduledPots: weekPots
        ).filter(\.isPerishable)
    }

    private func marketRow(_ line: GroceryLine) -> some View {
        let checked = line.isBought || line.haveAtHome

        return HStack(spacing: 14) {
            Button {
                if line.haveAtHome {
                    store.toggleHaveAtHome(ingredientID: line.ingredientID)
                } else {
                    store.toggleBought(ingredientID: line.ingredientID)
                }
            } label: {
                CircularCheck(
                    isChecked: checked,
                    tint: line.haveAtHome ? Color(.systemGray) : FoodMoodTheme.ink
                )
            }
            .buttonStyle(.plain)
            .sensoryFeedback(.impact(weight: .light), trigger: checked)

            Button {
                unitPriceDraft = NairaFormat.editableString(from: line.unitPriceNaira)
                actualPaidDraft = NairaFormat.editableString(from: line.actualPaidNaira)
                editingLine = line
            } label: {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(line.ingredientName)
                            .font(.body)
                            .strikethrough(checked)
                            .foregroundStyle(checked ? .secondary : .primary)
                        Text(secondaryLabel(for: line))
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    if let price = displayedPrice(for: line) {
                        Text(price)
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(checked ? .tertiary : .secondary)
                    } else if line.haveAtHome {
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                store.markIngredientRanOut(ingredientID: line.ingredientID)
                            }
                        } label: {
                            Text("Ran out")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(FoodMoodTheme.ink)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(FoodMoodTheme.subtleSurface)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    } else {
                        Text("Price?")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(FoodMoodTheme.ink)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 5)
        .listRowInsets(EdgeInsets(top: 4, leading: 20, bottom: 4, trailing: 20))
        .listRowBackground(Color.clear)
        .swipeActions(edge: .leading, allowsFullSwipe: true) {
            Button {
                store.toggleHaveAtHome(ingredientID: line.ingredientID)
            } label: {
                Label(line.haveAtHome ? "Need" : "At Home", systemImage: line.haveAtHome ? "basket" : "house")
            }
            .tint(Color(.systemGray))
        }
    }

    private func secondaryLabel(for line: GroceryLine) -> String {
        let qty = line.marketUnit.display(for: line.roundedQuantity)
        if line.haveAtHome {
            return "\(qty) · at home"
        }
        let mealLabel = line.mealCount == 1 ? "1 meal" : "\(line.mealCount) meals"
        return "\(qty) · \(mealLabel)"
    }

    private func displayedPrice(for line: GroceryLine) -> String? {
        if line.haveAtHome { return nil }
        if let actual = line.actualPaidNaira { return NairaFormat.string(from: actual) }
        if let est = line.estimatedLineTotal { return NairaFormat.string(from: est) }
        return nil
    }

    private func lineEditor(_ line: GroceryLine) -> some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent("Quantity", value: line.marketUnit.display(for: line.roundedQuantity))
                    LabeledContent("Used in", value: "\(line.mealCount) \(line.mealCount == 1 ? "meal" : "meals")")
                }

                Section("Unit Price (saved to Kitchen)") {
                    HStack {
                        Text("₦").foregroundStyle(.secondary)
                        TextField("per \(line.marketUnit.singular)", text: $unitPriceDraft)
                            .nairaFormatted($unitPriceDraft)
                    }
                }

                Section("Actual Paid (optional)") {
                    HStack {
                        Text("₦").foregroundStyle(.secondary)
                        TextField("Total paid for this item", text: $actualPaidDraft)
                            .nairaFormatted($actualPaidDraft)
                    }
                }

                Section {
                    if line.haveAtHome {
                        Button("Ran out — move to To Buy") {
                            store.markIngredientRanOut(ingredientID: line.ingredientID)
                            editingLine = nil
                        }
                    } else {
                        Button("Already have at home") {
                            store.toggleHaveAtHome(ingredientID: line.ingredientID)
                            editingLine = nil
                        }
                    }
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(line.ingredientName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { editingLine = nil }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        store.updateIngredientPrice(ingredientID: line.ingredientID, price: NairaFormat.parse(unitPriceDraft))
                        store.updateActualPaid(ingredientID: line.ingredientID, actualAmount: NairaFormat.parse(actualPaidDraft))
                        editingLine = nil
                    }
                }
            }
        }
        .presentationDetents([.medium])
    }
}
