import SwiftUI

/// 3-step guided meal plan interview powered by Groq AI:
/// 1. Budget & Days  2. Rhythm & Pots  3. Taste & Build
struct PlanWizardView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: FoodMoodStore

    /// When provided, pre-fills all 3 steps and regenerates this plan in place instead of creating a duplicate.
    var editingPlan: BudgetPlan? = nil

    enum Step: Int, CaseIterable {
        case money = 0
        case rhythmAndPots = 1
        case tasteAndBuild = 2

        var title: String {
            switch self {
            case .money: return "Budget & Days"
            case .rhythmAndPots: return "Rhythm & Pots"
            case .tasteAndBuild: return "Taste & Build"
            }
        }
    }

    enum WizardMode: String, CaseIterable, Identifiable {
        case budget = "Budget Plan"
        case fromStock = "From What I Have"
        var id: String { rawValue }
    }

    @State private var step: Step = .money

    // Step 1: Mode, Money & Period (or On-Hand Stock)
    @State private var wizardMode: WizardMode = .budget
    @State private var stayStrictlyOnStock: Bool = false
    @State private var stockSearch = ""
    @State private var checkedStockIDs: Set<String> = []
    @State private var stockQuantityText: [String: String] = [:]

    @State private var budgetText = "150,000"
    @State private var durationDays = 30
    @State private var householdSize = 1
    @State private var spendMode: SpendMode = .balanced
    @State private var eatOutCostText = "1,000"
    @State private var includedBillIDs: Set<UUID> = []
    @State private var planTitle = ""
    @State private var showAddBill = false

    // Steps 2–5: Persisted Taste Profile draft
    @State private var profile = UserTasteProfile()
    @State private var favoriteSearch = ""
    @FocusState private var isMoodNoteFocused: Bool

    // Generation state
    @State private var isGenerating = false
    @State private var progressMessage = ""
    @State private var errorMessage: String?
    @State private var showSettings = false

    private var hasGroqKey: Bool {
        GroqService.savedAPIKey != nil
    }

    private var parsedBudget: Decimal {
        NairaFormat.parse(budgetText) ?? 0
    }

    private var billsDeduction: Decimal {
        BudgetEngine.totalBillsDeduction(
            bills: store.bills,
            includedBillIDs: includedBillIDs,
            durationDays: durationDays
        )
    }

    private var foodBudget: Decimal {
        BudgetEngine.spendableFoodBudget(totalBudget: parsedBudget, billsDeduction: billsDeduction)
    }

    private var activePantryMode: PantryPlanMode {
        switch wizardMode {
        case .budget: return .budget
        case .fromStock: return stayStrictlyOnStock ? .strictlyStockOnly : .useStockAndMix
        }
    }

    private var stockableIngredients: [Ingredient] {
        let q = stockSearch.trimmingCharacters(in: .whitespacesAndNewlines)
        return store.ingredients
            .filter { !$0.isExcluded && !$0.isMinorSeasoning }
            .filter { q.isEmpty || $0.name.localizedCaseInsensitiveContains(q) }
            .sorted { $0.name < $1.name }
    }

    private var strictStockMatchingMealCount: Int {
        store.meals.filter { meal in
            guard !meal.isBlocked(by: store.excludedIngredientIDs) else { return false }
            let core = meal.ingredients.filter {
                !Ingredient.optionalFlavoringIDs.contains($0.ingredientID)
                    && !Ingredient.minorSeasoningIDs.contains($0.ingredientID)
            }
            guard !core.isEmpty else { return false }
            return core.allSatisfy { checkedStockIDs.contains($0.ingredientID) }
        }.count
    }

    private var canAdvanceFromStepOne: Bool {
        switch wizardMode {
        case .budget:
            return parsedBudget > 0
        case .fromStock:
            if stayStrictlyOnStock {
                return !checkedStockIDs.isEmpty && strictStockMatchingMealCount > 0
            }
            return !checkedStockIDs.isEmpty
        }
    }

    private var eligibleMealsForFavorites: [Meal] {
        let excluded = store.excludedIngredientIDs
        let query = favoriteSearch.trimmingCharacters(in: .whitespacesAndNewlines)
        return store.meals
            .filter { meal in
                guard !meal.isBlocked(by: excluded) else { return false }
                return query.isEmpty || meal.name.localizedCaseInsensitiveContains(query)
            }
            .sorted { $0.name < $1.name }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                stepHeader

                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 24) {
                            switch step {
                            case .money:
                                stepMoney
                            case .rhythmAndPots:
                                stepRhythmAndPots
                            case .tasteAndBuild:
                                stepTasteAndBuild
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 16)
                        .padding(.bottom, isMoodNoteFocused ? 40 : 120)
                    }
                    .scrollDismissesKeyboard(.interactively)
                    .onChange(of: isMoodNoteFocused) { _, focused in
                        guard focused else { return }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                            withAnimation(.easeInOut(duration: 0.25)) {
                                proxy.scrollTo("moodNoteEditor", anchor: .bottom)
                            }
                        }
                    }
                }
            }
            .background(FoodMoodTheme.canvas)
            .navigationTitle(editingPlan == nil ? "New Plan" : "Edit Plan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .disabled(isGenerating)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .disabled(isGenerating)
                }
            }
            .safeAreaInset(edge: .bottom) {
                if !isMoodNoteFocused {
                    bottomBar
                }
            }
            .sheet(isPresented: $showAddBill) {
                BillEditorSheet(existing: nil) { bill in
                    store.addBill(bill, includeInActivePlan: false)
                    includedBillIDs.insert(bill.id)
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsSheet()
            }
            .onAppear {
                profile = store.tasteProfile
                // Pre-load any items currently marked At Home in Kitchen.
                var initialChecked: Set<String> = []
                var initialQty: [String: String] = [:]
                for ing in store.ingredients where ing.inPantry && !ing.isExcluded && !ing.isMinorSeasoning {
                    initialChecked.insert(ing.id)
                    if let q = ing.pantryQuantity, q > 0 {
                        initialQty[ing.id] = q.truncatingRemainder(dividingBy: 1) == 0 ? "\(Int(q))" : String(format: "%.1f", q)
                    }
                }
                checkedStockIDs = initialChecked
                stockQuantityText = initialQty

                if let target = editingPlan ?? store.activePlan {
                    budgetText = NairaFormat.editableString(from: target.input.totalBudgetNaira)
                    durationDays = target.input.durationDays
                    householdSize = target.input.householdSize
                    spendMode = target.input.spendMode
                    eatOutCostText = NairaFormat.editableString(from: target.input.eatOutCostNaira)
                    includedBillIDs = target.input.includedBillIDs.isEmpty
                        ? Set(store.bills.filter(\.isEnabled).map(\.id))
                        : target.input.includedBillIDs
                    planTitle = target.input.title
                    switch target.input.pantryMode {
                    case .budget:
                        wizardMode = .budget
                        stayStrictlyOnStock = false
                    case .useStockAndMix:
                        wizardMode = .fromStock
                        stayStrictlyOnStock = false
                    case .strictlyStockOnly:
                        wizardMode = .fromStock
                        stayStrictlyOnStock = true
                    }
                } else {
                    includedBillIDs = Set(store.bills.filter(\.isEnabled).map(\.id))
                }
            }
        }
    }

    // MARK: - Step Progress Header

    private var stepHeader: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("STEP \(step.rawValue + 1) OF \(Step.allCases.count)")
                    .font(.caption2.weight(.semibold))
                    .tracking(0.6)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(step.title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.primary)
            }
            ProgressView(value: Double(step.rawValue + 1) / Double(Step.allCases.count))
                .tint(FoodMoodTheme.ink)
                .scaleEffect(x: 1, y: 0.7, anchor: .center)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
        .background(FoodMoodTheme.canvas)
    }

    // MARK: - Step 1: Budget Plan OR From What I Have

    private var stepMoney: some View {
        VStack(alignment: .leading, spacing: 24) {
            Picker("Planning Mode", selection: $wizardMode) {
                ForEach(WizardMode.allCases) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .pickerStyle(.segmented)

            if wizardMode == .fromStock {
                fromStockStepSection
            } else {
                budgetStepSection
            }
        }
    }

    private var fromStockStepSection: some View {
        VStack(alignment: .leading, spacing: 22) {
            VStack(alignment: .leading, spacing: 10) {
                Text("HOW SHOULD WE PLAN?")
                    .font(.caption2.weight(.semibold))
                    .tracking(0.6)
                    .foregroundStyle(.secondary)

                Picker("Stock Mode", selection: $stayStrictlyOnStock) {
                    Text("Mix with Extras").tag(false)
                    Text("Strictly What I Have").tag(true)
                }
                .pickerStyle(.segmented)

                Text(
                    stayStrictlyOnStock
                    ? "₦0 market run — Groq only plans meals from your checked items and respects your amounts."
                    : "Uses what you have first, mixes in other meals for variety, and Market only asks you to buy the difference."
                )
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("HOW LONG")
                    .font(.caption2.weight(.semibold))
                    .tracking(0.6)
                    .foregroundStyle(.secondary)

                Picker("Duration", selection: $durationDays) {
                    Text("1 Week").tag(7)
                    Text("2 Weeks").tag(14)
                    Text("1 Month").tag(30)
                }
                .pickerStyle(.segmented)

                Stepper("Household: \(householdSize) \(householdSize == 1 ? "person" : "people")", value: $householdSize, in: 1...10)
                    .font(.subheadline)
                    .padding(.top, 4)
            }

            if !stayStrictlyOnStock {
                VStack(alignment: .leading, spacing: 8) {
                    Text("TOP-UP BUDGET (OPTIONAL)")
                        .font(.caption2.weight(.semibold))
                        .tracking(0.6)
                        .foregroundStyle(.secondary)

                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text("₦")
                            .font(.title2.weight(.semibold))
                            .foregroundStyle(.secondary)
                        TextField("50,000", text: $budgetText)
                            .nairaFormatted($budgetText)
                            .font(.title.weight(.bold).monospacedDigit())
                    }
                    HairlineDivider()
                }
            }

            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("WHAT YOU HAVE AT HOME (\(checkedStockIDs.count))")
                        .font(.caption2.weight(.semibold))
                        .tracking(0.6)
                        .foregroundStyle(.secondary)
                    Spacer()
                    if stayStrictlyOnStock {
                        Text("\(strictStockMatchingMealCount) dishes match")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(strictStockMatchingMealCount > 0 ? Color.secondary : FoodMoodTheme.shortfallAlert)
                    }
                }

                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.tertiary)
                    TextField("Search ingredients...", text: $stockSearch)
                        .font(.subheadline)
                }
                .padding(10)
                .background(FoodMoodTheme.subtleSurface)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                VStack(spacing: 0) {
                    ForEach(stockableIngredients) { ing in
                        let isChecked = checkedStockIDs.contains(ing.id)
                        VStack(spacing: 8) {
                            Button {
                                if isChecked {
                                    checkedStockIDs.remove(ing.id)
                                } else {
                                    checkedStockIDs.insert(ing.id)
                                }
                            } label: {
                                HStack(spacing: 12) {
                                    CircularCheck(isChecked: isChecked)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(ing.name)
                                            .font(.subheadline.weight(.medium))
                                            .foregroundStyle(.primary)
                                        Text("in \(ing.marketUnit.plural)")
                                            .font(.caption2)
                                            .foregroundStyle(.tertiary)
                                    }
                                    Spacer()
                                }
                                .padding(.vertical, 8)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)

                            if isChecked {
                                HStack(spacing: 8) {
                                    Text("Amount:")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    TextField("Plenty (or e.g. 0.5, 2)", text: Binding(
                                        get: { stockQuantityText[ing.id] ?? "" },
                                        set: { stockQuantityText[ing.id] = $0 }
                                    ))
                                    .keyboardType(.decimalPad)
                                    .font(.subheadline.monospacedDigit())
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(FoodMoodTheme.subtleSurface)
                                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                    Text(ing.marketUnit.plural)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                .padding(.leading, 34)
                                .padding(.bottom, 8)
                            }
                        }
                        HairlineDivider()
                    }
                }
            }
        }
    }

    private var budgetStepSection: some View {
        VStack(alignment: .leading, spacing: 26) {
            VStack(alignment: .leading, spacing: 8) {
                Text("TOTAL CASH AVAILABLE")
                    .font(.caption2.weight(.semibold))
                    .tracking(0.6)
                    .foregroundStyle(.secondary)

                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("₦")
                        .font(.system(size: 32, weight: .semibold, design: .rounded))
                        .foregroundStyle(.secondary)
                    TextField("150,000", text: $budgetText)
                        .nairaFormatted($budgetText)
                        .font(.system(size: 40, weight: .bold, design: .rounded).monospacedDigit())
                }
                HairlineDivider()

                if billsDeduction > 0 {
                    HStack {
                        Text("For food after bills")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(NairaFormat.string(from: foodBudget))
                            .font(.footnote.weight(.semibold).monospacedDigit())
                            .foregroundStyle(foodBudget > 0 ? Color.primary : FoodMoodTheme.shortfallAlert)
                    }
                    .padding(.top, 2)
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("HOW LONG")
                    .font(.caption2.weight(.semibold))
                    .tracking(0.6)
                    .foregroundStyle(.secondary)

                Picker("Duration", selection: $durationDays) {
                    Text("1 Week").tag(7)
                    Text("2 Weeks").tag(14)
                    Text("1 Month").tag(30)
                }
                .pickerStyle(.segmented)

                Stepper("Household: \(householdSize) \(householdSize == 1 ? "person" : "people")", value: $householdSize, in: 1...10)
                    .font(.subheadline)
                    .padding(.top, 4)
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("SPENDING STYLE")
                    .font(.caption2.weight(.semibold))
                    .tracking(0.6)
                    .foregroundStyle(.secondary)

                Picker("Style", selection: $spendMode) {
                    ForEach(SpendMode.allCases) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
                .pickerStyle(.segmented)

                Text(spendMode.subtitle)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("EATING OUT COST (PER MEAL)")
                    .font(.caption2.weight(.semibold))
                    .tracking(0.6)
                    .foregroundStyle(.secondary)

                HStack(spacing: 6) {
                    Text("₦").foregroundStyle(.secondary)
                    TextField("e.g. 1,000 (optional)", text: $eatOutCostText)
                        .nairaFormatted($eatOutCostText)
                        .font(.body.weight(.medium).monospacedDigit())
                }
                HairlineDivider()
                Text("Groq can schedule Eat Out for busy afternoons or when buying outside makes more sense.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("BILLS TO DEDUCT")
                        .font(.caption2.weight(.semibold))
                        .tracking(0.6)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button("Add bill") { showAddBill = true }
                        .font(.footnote.weight(.medium))
                }

                if store.bills.isEmpty {
                    Text("No bills yet — add fuel, gas, or power if they come out of this money.")
                        .font(.footnote)
                        .foregroundStyle(.tertiary)
                } else {
                    ForEach(store.bills) { bill in
                        let included = includedBillIDs.contains(bill.id)
                        Button {
                            if included { includedBillIDs.remove(bill.id) }
                            else { includedBillIDs.insert(bill.id) }
                        } label: {
                            HStack(spacing: 12) {
                                CircularCheck(isChecked: included)
                                Text(bill.name)
                                    .font(.subheadline)
                                    .foregroundStyle(.primary)
                                Spacer()
                                Text(NairaFormat.string(from: bill.proratedCost(forDays: durationDays)))
                                    .font(.subheadline.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 6)
                        }
                        .buttonStyle(.plain)
                        HairlineDivider()
                    }
                }
            }
        }
    }

    // MARK: - Step 2: Rhythm & Pots

    private var stepRhythmAndPots: some View {
        VStack(alignment: .leading, spacing: 24) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Daily rhythm & batch pots")
                    .font(.title3.weight(.semibold))
                Text("Saved for future plans. Each stew or soup pot is counted ONCE on Market — paired meals only add their base.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 14) {
                slotSelector("WEEKDAYS (MON–FRI)", selection: $profile.weekdaySlots)
                slotSelector("WEEKENDS (SAT–SUN)", selection: $profile.weekendSlots)
            }

            VStack(alignment: .leading, spacing: 14) {
                Toggle("Keep weekday mornings quick (≤ 15 min)", isOn: $profile.quickWeekdayMornings)
                    .tint(FoodMoodTheme.toggleTint)
                    .font(.subheadline)
                HairlineDivider()
                Toggle("Prefer quick meals or Eat Out in the afternoon", isOn: $profile.preferQuickOrBuyOutAfternoon)
                    .tint(FoodMoodTheme.toggleTint)
                    .font(.subheadline)
                HairlineDivider()
                Toggle("Weekend treat nights (fun Fri–Sun dinners)", isOn: $profile.weekendTreatNights)
                    .tint(FoodMoodTheme.toggleTint)
                    .font(.subheadline)
            }

            // Stew Pot
            VStack(alignment: .leading, spacing: 14) {
                Toggle("Cook Tomato Stew pots", isOn: $profile.cookStew)
                    .tint(FoodMoodTheme.toggleTint)
                    .font(.subheadline.weight(.semibold))

                if profile.cookStew {
                    Text("STEW PROTEIN")
                        .font(.caption2.weight(.semibold))
                        .tracking(0.6)
                        .foregroundStyle(.secondary)

                    FlowWrap(spacing: 8) {
                        ForEach(StewProteinChoice.allCases) { choice in
                            let active = profile.stewProtein == choice
                            Button(choice.title) {
                                profile.stewProtein = choice
                            }
                            .font(.caption.weight(.medium))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(active ? FoodMoodTheme.ink : FoodMoodTheme.subtleSurface)
                            .foregroundStyle(active ? FoodMoodTheme.inkOnAccent : .primary)
                            .clipShape(Capsule())
                        }
                    }

                    Stepper("1 stew pot lasts \(profile.stewDaysPerPot) days", value: $profile.stewDaysPerPot, in: 2...7)
                        .font(.subheadline)
                }
            }
            .padding(14)
            .background(FoodMoodTheme.subtleSurface.opacity(0.65))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

            // Soup Pot
            VStack(alignment: .leading, spacing: 14) {
                Toggle("Cook Soup pots (for Swallow & White Rice)", isOn: $profile.cookSoup)
                    .tint(FoodMoodTheme.toggleTint)
                    .font(.subheadline.weight(.semibold))

                if profile.cookSoup {
                    Text("WHICH SOUPS")
                        .font(.caption2.weight(.semibold))
                        .tracking(0.6)
                        .foregroundStyle(.secondary)

                    FlowWrap(spacing: 8) {
                        ForEach(SoupChoice.allCases) { choice in
                            let active = profile.soupChoices.contains(choice)
                            Button(choice.title) {
                                if active && profile.soupChoices.count > 1 {
                                    profile.soupChoices.remove(choice)
                                } else {
                                    profile.soupChoices.insert(choice)
                                }
                            }
                            .font(.caption.weight(.medium))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(active ? FoodMoodTheme.ink : FoodMoodTheme.subtleSurface)
                            .foregroundStyle(active ? FoodMoodTheme.inkOnAccent : .primary)
                            .clipShape(Capsule())
                        }
                    }

                    Stepper("1 soup pot lasts \(profile.soupDaysPerPot) days", value: $profile.soupDaysPerPot, in: 2...7)
                        .font(.subheadline)
                }
            }
            .padding(14)
            .background(FoodMoodTheme.subtleSurface.opacity(0.65))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }

    // MARK: - Step 3: Taste & Build

    private var stepTasteAndBuild: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Your taste & special notes")
                    .font(.title3.weight(.semibold))
                Text("Heart must-haves (♥), thumbs-down dishes to skip, or add a quick note. Groq AI builds \(durationDays > 15 ? "all \(durationDays) unique days" : "\(durationDays) days").")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            if !hasGroqKey {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Groq API key required")
                        .font(.subheadline.weight(.semibold))
                    Text("Add your free Groq key from console.groq.com in Settings to build plans with Groq AI.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Button("Open Settings") { showSettings = true }
                        .buttonStyle(.bordered)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(FoodMoodTheme.subtleSurface)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            if let errorMessage {
                Text(errorMessage)
                    .font(.footnote)
                    .foregroundStyle(FoodMoodTheme.shortfallAlert)
            }

            if isGenerating {
                HStack(spacing: 12) {
                    ProgressView()
                    Text(progressMessage.isEmpty ? "Building your plan with Groq AI..." : progressMessage)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(FoodMoodTheme.subtleSurface)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("ANYTHING SPECIAL THIS PLAN? (OPTIONAL)")
                    .font(.caption2.weight(.semibold))
                    .tracking(0.6)
                    .foregroundStyle(.secondary)

                TextEditor(text: $profile.moodNote)
                    .focused($isMoodNoteFocused)
                    .font(.subheadline)
                    .frame(minHeight: 76)
                    .padding(10)
                    .scrollContentBackground(.hidden)
                    .background(FoodMoodTheme.subtleSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(alignment: .topLeading) {
                        if profile.moodNote.isEmpty {
                            Text("e.g. More rice and chicken, lighter breakfasts, soaked garri in afternoons...")
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                                .padding(16)
                                .allowsHitTesting(false)
                        }
                    }
            }
            .id("moodNoteEditor")

            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.tertiary)
                TextField("Filter \(eligibleMealsForFavorites.count) eligible dishes...", text: $favoriteSearch)
                    .font(.subheadline)
            }
            .padding(10)
            .background(FoodMoodTheme.subtleSurface)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

            VStack(spacing: 0) {
                ForEach(eligibleMealsForFavorites) { meal in
                    let isFav = profile.favoriteMealIDs.contains(meal.id)
                    let isDisliked = profile.dislikedMealIDs.contains(meal.id)
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(meal.name)
                                .font(.subheadline.weight(.medium))
                                .strikethrough(isDisliked)
                                .foregroundStyle(isDisliked ? Color(.tertiaryLabel) : Color.primary)
                            Text("\(meal.category.title) · \(meal.totalMinutes) min")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button {
                            if isFav {
                                profile.favoriteMealIDs.remove(meal.id)
                            } else {
                                profile.favoriteMealIDs.insert(meal.id)
                                profile.dislikedMealIDs.remove(meal.id)
                            }
                        } label: {
                            Image(systemName: isFav ? "heart.fill" : "heart")
                                .foregroundStyle(isFav ? FoodMoodTheme.shortfallAlert : .secondary)
                        }
                        .buttonStyle(.plain)

                        Button {
                            if isDisliked {
                                profile.dislikedMealIDs.remove(meal.id)
                            } else {
                                profile.dislikedMealIDs.insert(meal.id)
                                profile.favoriteMealIDs.remove(meal.id)
                            }
                        } label: {
                            Image(systemName: isDisliked ? "hand.thumbsdown.fill" : "hand.thumbsdown")
                                .foregroundStyle(isDisliked ? Color.primary : Color(.tertiaryLabel))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.vertical, 10)
                    HairlineDivider()
                }
            }
        }
    }

    // MARK: - Bottom Bar

    private var bottomBar: some View {
        HStack(spacing: 12) {
            if step.rawValue > 0 {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        step = Step(rawValue: step.rawValue - 1) ?? .money
                    }
                } label: {
                    Text("Back")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 14)
                        .background(FoodMoodTheme.subtleSurface)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .disabled(isGenerating)
            }

            if step == .tasteAndBuild {
                PrimaryInkButton(
                    title: isGenerating
                        ? (editingPlan == nil ? "Building..." : "Regenerating...")
                        : (editingPlan == nil ? "Build with Groq AI" : "Regenerate with Groq AI"),
                    systemImage: isGenerating ? nil : "sparkles",
                    isDisabled: isGenerating || !canAdvanceFromStepOne || !hasGroqKey
                ) {
                    Task { await buildWithGroq() }
                }
            } else {
                PrimaryInkButton(
                    title: "Next: \(Step(rawValue: step.rawValue + 1)?.title ?? "")",
                    isDisabled: step == .money && !canAdvanceFromStepOne
                ) {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        step = Step(rawValue: step.rawValue + 1) ?? .tasteAndBuild
                    }
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 16)
        .background(.ultraThinMaterial)
    }

    // MARK: - Helpers

    private func slotSelector(_ title: String, selection: Binding<Set<MealSlot>>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.caption2.weight(.semibold))
                .tracking(0.6)
                .foregroundStyle(.secondary)
            HStack(spacing: 8) {
                ForEach(MealSlot.allCases) { slot in
                    let on = selection.wrappedValue.contains(slot)
                    Button(slot.title) {
                        if on && selection.wrappedValue.count > 1 {
                            selection.wrappedValue.remove(slot)
                        } else {
                            selection.wrappedValue.insert(slot)
                        }
                    }
                    .font(.caption.weight(.medium))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background(on ? FoodMoodTheme.ink : FoodMoodTheme.subtleSurface)
                    .foregroundStyle(on ? FoodMoodTheme.inkOnAccent : .primary)
                    .clipShape(Capsule())
                }
            }
        }
    }

    @MainActor
    private func buildWithGroq() async {
        isGenerating = true
        errorMessage = nil
        progressMessage = "Preparing your kitchen & taste profile..."

        store.updateTasteProfile(profile)

        // Sync any on-hand stock selections & quantities back to Kitchen before building.
        if wizardMode == .fromStock {
            for ing in store.ingredients where !ing.isExcluded && !ing.isMinorSeasoning {
                let checked = checkedStockIDs.contains(ing.id)
                let rawText = (stockQuantityText[ing.id] ?? "").replacingOccurrences(of: ",", with: ".").trimmingCharacters(in: .whitespacesAndNewlines)
                let parsedQty = Double(rawText)
                if checked != ing.inPantry || (checked && parsedQty != ing.pantryQuantity) {
                    store.updateIngredientPantry(
                        ingredientID: ing.id,
                        inPantry: checked,
                        quantity: checked ? parsedQty : nil
                    )
                }
            }
        }

        let parsedEatOut = NairaFormat.parse(eatOutCostText)
        let effectiveBudget: Decimal = (wizardMode == .fromStock && stayStrictlyOnStock) ? 0 : parsedBudget
        let input = PlanInput(
            title: planTitle.trimmingCharacters(in: .whitespacesAndNewlines),
            totalBudgetNaira: effectiveBudget,
            durationDays: durationDays,
            startDate: Date(),
            householdSize: householdSize,
            spendMode: spendMode,
            varietyPreference: .mixed,
            useBatchCooking: profile.cookStew || profile.cookSoup,
            weekdaySlots: profile.weekdaySlots,
            weekendSlots: profile.weekendSlots,
            enabledCategories: Set(MealCategory.allCases),
            excludedIngredientIDs: store.excludedIngredientIDs,
            includedBillIDs: (wizardMode == .fromStock && stayStrictlyOnStock) ? [] : includedBillIDs,
            eatOutCostNaira: (wizardMode == .fromStock && stayStrictlyOnStock) ? nil : ((parsedEatOut ?? 0) > 0 ? parsedEatOut : nil),
            preferQuickOrBuyOutAfternoon: profile.preferQuickOrBuyOutAfternoon,
            pantryMode: activePantryMode
        )

        do {
            let result = try await GroqService.generateGuidedPlan(
                input: input,
                tasteProfile: profile,
                foodBudgetNaira: (wizardMode == .fromStock && stayStrictlyOnStock) ? 0 : foodBudget,
                catalog: store.meals,
                ingredients: store.ingredients,
                onProgress: { msg in
                    progressMessage = msg
                }
            )
            store.applyGroqCuratedPlan(
                input: input,
                curatedSlots: result.slots,
                curatedDays: input.durationDays,
                scheduledPots: result.pots,
                replacingPlanID: editingPlan?.id
            )
            isGenerating = false
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
            isGenerating = false
        }
    }
}

/// Lightweight wrapping layout for compact tag chips (zero dependencies).
private struct FlowWrap<Content: View>: View {
    let spacing: CGFloat
    @ViewBuilder let content: () -> Content

    init(spacing: CGFloat = 8, @ViewBuilder content: @escaping () -> Content) {
        self.spacing = spacing
        self.content = content
    }

    var body: some View {
        _FlowLayout(spacing: spacing) { content() }
    }
}

private struct _FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? 320
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0

        for sub in subviews {
            let size = sub.sizeThatFits(.unspecified)
            if x + size.width > maxWidth && x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: maxWidth, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0

        for sub in subviews {
            let size = sub.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX && x > bounds.minX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            sub.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}
