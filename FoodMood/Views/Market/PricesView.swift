import SwiftUI

/// Dedicated kitchen profile & pricebook tab/sheet:
/// - Set real user-entered prices & buying unit (`kg`, `derica`, `paint bucket`, etc.)
/// - Set exact usage per meal (`At once`, `2+ / meal`, or `Lasts many` with count helper)
/// - Mark items `At home` so they skip pricing & shopping
/// - Remove items you don't eat and restore them anytime
struct PricesView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: FoodMoodStore

    var embeddedInTab: Bool = false
    var selectedTab: Binding<AppTab>? = nil

    @State private var searchText = ""
    @State private var filter: PriceFilter = .all
    @State private var editingIngredient: Ingredient?
    @State private var showNewPlan = false
    @State private var showLongLastingPantry = false

    enum PriceFilter: String, CaseIterable, Identifiable {
        case all = "All"
        case missing = "Missing"
        case home = "Home"
        case removed = "Removed"
        var id: String { rawValue }
    }

    private var filteredIngredients: [Ingredient] {
        store.ingredients.filter { ing in
            let matchesFilter: Bool = {
                switch filter {
                case .all: return !ing.isExcluded
                case .missing: return !ing.isExcluded && !ing.isReadyForPlanning
                case .home: return !ing.isExcluded && ing.inPantry
                case .removed: return ing.isExcluded
                }
            }()
            let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
            let matchesSearch = q.isEmpty || ing.name.localizedCaseInsensitiveContains(q)
            return matchesFilter && matchesSearch
        }
    }

    var body: some View {
        NavigationStack {
            List {
                // Readiness gate progress header
                Section {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .firstTextBaseline) {
                            Text("\(Int((store.priceReadinessRatio * 100).rounded()))%")
                                .font(.system(size: 32, weight: .bold, design: .rounded).monospacedDigit())
                            Text("\(store.pricedIngredientCount) of \(store.activeIngredients.count) ready")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Spacer()
                            if store.isReadyToPlan {
                                SubtleTag(text: "Ready", tint: FoodMoodTheme.ink)
                            }
                        }

                        ProgressView(value: min(1.0, store.priceReadinessRatio / FoodMoodTheme.minimumPriceReadinessRatio))
                            .tint(FoodMoodTheme.ink)
                            .scaleEffect(x: 1, y: 0.75, anchor: .center)

                        if store.isReadyToPlan {
                            Text("80%+ ready — FoodMood can now plan with your real kitchen profile.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        } else {
                            Text("Price or mark at home \(store.remainingPricesToUnlockPlan) more items (or remove ones you don't eat).")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 6)
                    .listRowInsets(EdgeInsets(top: 4, leading: 20, bottom: 8, trailing: 20))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                }

                // Filter
                Section {
                    Picker("Filter", selection: $filter) {
                        ForEach(PriceFilter.allCases) { item in
                            Text(item.rawValue).tag(item)
                        }
                    }
                    .pickerStyle(.segmented)
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                }

                if filteredIngredients.isEmpty {
                    Section {
                        Text(emptyMessage)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .padding(.vertical, 10)
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                    }
                } else {
                    let regularItems = (filter == .all)
                        ? filteredIngredients.filter { !$0.isMinorSeasoning }
                        : filteredIngredients
                    let pantryItems = (filter == .all)
                        ? filteredIngredients.filter(\.isMinorSeasoning)
                        : []
                    let grouped = Dictionary(grouping: regularItems, by: \.category)
                    ForEach(IngredientCategory.allCases) { category in
                        if let items = grouped[category], !items.isEmpty {
                            Section(category.title) {
                                ForEach(items) { ing in
                                    ingredientRow(ing)
                                }
                            }
                        }
                    }

                    if !pantryItems.isEmpty {
                        let pantryExpanded = showLongLastingPantry || !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        Section {
                            Button {
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    showLongLastingPantry.toggle()
                                }
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Long-Lasting Pantry (\(pantryItems.count))")
                                            .font(.footnote.weight(.semibold))
                                            .foregroundStyle(.secondary)
                                        Text("Salt, Maggi, sugar & spices · lasts 2–3 months")
                                            .font(.caption2)
                                            .foregroundStyle(.tertiary)
                                    }
                                    Spacer()
                                    Image(systemName: pantryExpanded ? "chevron.up" : "chevron.down")
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(.tertiary)
                                }
                            }
                            .buttonStyle(.plain)
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)

                            if pantryExpanded {
                                ForEach(pantryItems) { ing in
                                    ingredientRow(ing)
                                }
                            }
                        }
                    }
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .background(FoodMoodTheme.canvas)
            .navigationTitle("Kitchen")
            .navigationBarTitleDisplayMode(embeddedInTab ? .large : .inline)
            .searchable(text: $searchText, prompt: "Search rice, garri, oats...")
            .toolbar {
                if !embeddedInTab {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { dismiss() }
                    }
                } else if store.isReadyToPlan && store.activePlan == nil {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Create Plan") {
                            showNewPlan = true
                        }
                        .fontWeight(.semibold)
                    }
                }
            }
            .sheet(isPresented: $showNewPlan) {
                PlanWizardView()
            }
            .sheet(item: $editingIngredient) { ing in
                editorSheet(for: ing)
            }
        }
    }

    private func ingredientRow(_ ing: Ingredient) -> some View {
        Button {
            if ing.isExcluded {
                store.toggleIngredientExcluded(ing.id)
            } else {
                openEditor(for: ing)
            }
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(ing.name)
                        .font(.body)
                        .foregroundStyle(ing.isExcluded ? .secondary : .primary)
                    Text(rowSubtitle(for: ing))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if ing.isExcluded {
                    Text("Add back")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.primary)
                } else if ing.inPantry {
                    SubtleTag(text: "At home", tint: FoodMoodTheme.ink)
                } else if let p = ing.unitPriceNaira, p > 0 {
                    Text(NairaFormat.string(from: p))
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .foregroundStyle(.primary)
                } else if ing.isMinorSeasoning {
                    Text("Pantry")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.tertiary)
                } else {
                    Text("Set")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.tertiary)
                }
            }
            .padding(.vertical, 3)
        }
        .listRowBackground(Color.clear)
        .swipeActions(edge: .leading, allowsFullSwipe: true) {
            if !ing.isExcluded {
                Button {
                    store.toggleIngredientPantry(ing.id)
                } label: {
                    Label(ing.inPantry ? "Need" : "At Home", systemImage: ing.inPantry ? "basket" : "house")
                }
                .tint(Color(.systemGray))
            }
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: ing.isExcluded ? nil : .destructive) {
                store.toggleIngredientExcluded(ing.id)
            } label: {
                Label(ing.isExcluded ? "Add Back" : "Remove", systemImage: ing.isExcluded ? "arrow.uturn.backward" : "minus.circle")
            }
            .tint(ing.isExcluded ? Color(.systemGray) : FoodMoodTheme.shortfallAlert)
        }
    }

    private func rowSubtitle(for ing: Ingredient) -> String {
        if ing.inPantry {
            if let q = ing.pantryQuantity, q > 0 {
                return "\(ing.marketUnit.display(for: q)) at home"
            }
            return "per \(ing.marketUnit.singular) · at home"
        }
        if let upm = ing.unitsPerMeal, upm > 0 {
            let count = Int(upm.rounded())
            return count == 1
                ? "per \(ing.marketUnit.singular) · used at once"
                : "per \(ing.marketUnit.singular) · \(count) per meal"
        }
        if let mpu = ing.mealsPerUnit, mpu > 1 {
            return "per \(ing.marketUnit.singular) · lasts \(mpu) meals"
        }
        return "per \(ing.marketUnit.singular)"
    }

    private func openEditor(for ing: Ingredient) {
        editingIngredient = ing
    }

    private func editorSheet(for ing: Ingredient) -> some View {
        IngredientEditorSheet(ingredient: ing)
    }

    private var emptyMessage: String {
        switch filter {
        case .all: return "No matching ingredients."
        case .missing: return "Everything active is priced or already at home."
        case .home: return "Swipe right on any item you already have at home."
        case .removed: return "Swipe left on items you don't eat (like oats or semo) to remove them."
        }
    }
}

/// Shared Kitchen ingredient editor used by both Kitchen (`PricesView`) and `MealDetailView`.
struct IngredientEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: FoodMoodStore

    let ingredient: Ingredient

    enum UsageMode: String, CaseIterable, Identifiable {
        case atOnce = "At once"
        case multiplePerMeal = "2+ / meal"
        case lastsMeals = "Lasts many"
        var id: String { rawValue }
    }

    @State private var priceDraft = ""
    @State private var selectedUnit: MarketUnit = .kg
    @State private var itemsPerCarton: Int = 40
    @State private var usageMode: UsageMode = .atOnce
    @State private var unitsPerMealDraft: Int = 2
    @State private var mealsPerUnitDraft: Int = 2
    @State private var showCountCalc = false
    @State private var calcItemsInside: Int = 30
    @State private var calcUsedPerMeal: Int = 2
    @State private var inPantryDraft = false
    @State private var pantryQtyDraft = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Already have at home", isOn: $inPantryDraft)
                        .tint(FoodMoodTheme.toggleTint)

                    if inPantryDraft {
                        HStack {
                            Text("Amount on hand")
                            Spacer()
                            TextField("Plenty", text: $pantryQtyDraft)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                                .frame(width: 90)
                            Text(selectedUnit.plural)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                } footer: {
                    Text(
                        inPantryDraft
                        ? "Leave blank for plenty, or enter how much you have (e.g. 0.5) so Market only asks you to buy the difference."
                        : "Turn on if you already have this at home so you don't need to price or buy it."
                    )
                }

                if !inPantryDraft {
                    Section("How you buy \(ingredient.name)") {
                        if ingredient.marketUnit.hasSelectableBuyingUnit {
                            Picker("Buying unit", selection: $selectedUnit) {
                                ForEach(ingredient.marketUnit.compatibleBuyingUnits()) { unit in
                                    Text(unit.singular.capitalized).tag(unit)
                                }
                            }
                            .onChange(of: selectedUnit) { oldUnit, newUnit in
                                if let parsed = NairaFormat.parse(priceDraft), parsed > 0 {
                                    let ratio = MarketUnit.convert(1.0, from: newUnit, to: oldUnit, itemsPerCarton: itemsPerCarton)
                                    priceDraft = NairaFormat.editableString(from: Decimal((parsed.doubleValue * ratio).rounded()))
                                }
                            }
                        } else {
                            LabeledContent("Buying unit", value: ingredient.marketUnit.singular.capitalized)
                        }

                        if selectedUnit == .carton {
                            Stepper("Items in 1 carton: \(itemsPerCarton)", value: $itemsPerCarton, in: 2...120)
                        }

                        HStack {
                            Text("₦").foregroundStyle(.secondary)
                            TextField("Price per \(selectedUnit.singular)", text: $priceDraft)
                                .nairaFormatted($priceDraft)
                        }
                    }

                    Section {
                        Picker("Usage", selection: $usageMode) {
                            ForEach(UsageMode.allCases) { mode in
                                Text(mode.rawValue).tag(mode)
                            }
                        }
                        .pickerStyle(.segmented)

                        switch usageMode {
                        case .atOnce:
                            Text("1 \(selectedUnit.singular) is finished in 1 meal.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)

                        case .multiplePerMeal:
                            Stepper(value: $unitsPerMealDraft, in: 2...20) {
                                Text("Use \(unitsPerMealDraft) \(selectedUnit.plural) per meal")
                                    .font(.subheadline)
                            }

                        case .lastsMeals:
                            Stepper(value: $mealsPerUnitDraft, in: 2...60) {
                                Text("1 \(selectedUnit.singular) lasts \(mealsPerUnitDraft) meals")
                                    .font(.subheadline)
                            }

                            DisclosureGroup("Calculate from count (e.g. 30 ÷ 2)", isExpanded: $showCountCalc) {
                                Stepper("Items inside: \(calcItemsInside)", value: $calcItemsInside, in: 2...120)
                                    .font(.subheadline)
                                    .onChange(of: calcItemsInside) { _, _ in applyCountCalc() }
                                Stepper("Used per meal: \(calcUsedPerMeal)", value: $calcUsedPerMeal, in: 1...20)
                                    .font(.subheadline)
                                    .onChange(of: calcUsedPerMeal) { _, _ in applyCountCalc() }
                            }
                            .font(.caption.weight(.medium))
                            .tint(.secondary)
                            .onChange(of: showCountCalc) { _, isExpanded in
                                if isExpanded { applyCountCalc() }
                            }
                        }

                        if let perMeal = previewCostPerMeal {
                            Text("≈ \(NairaFormat.string(from: perMeal)) per meal")
                                .font(.caption.weight(.semibold).monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    } header: {
                        Text("How you use 1 \(selectedUnit.singular)")
                    } footer: {
                        Text(usageFooter)
                    }
                }

                Section {
                    if !inPantryDraft && ingredient.hasPrice {
                        Button("Clear price") {
                            store.updateIngredientPrice(ingredientID: ingredient.id, price: nil)
                            dismiss()
                        }
                    }
                    Button("Remove from my meals", role: .destructive) {
                        store.toggleIngredientExcluded(ingredient.id)
                        dismiss()
                    }
                } footer: {
                    Text(
                        ingredient.isOptionalFlavoring
                        ? "This is an optional flavoring — removing it simply skips it in recipes without blocking meals."
                        : "Removed items won't be suggested in meal plans until you add them back under Removed."
                    )
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(ingredient.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let parsedPantryQty = Double(pantryQtyDraft.replacingOccurrences(of: ",", with: ".").trimmingCharacters(in: .whitespacesAndNewlines))
                        if inPantryDraft != ingredient.inPantry || parsedPantryQty != ingredient.pantryQuantity {
                            store.updateIngredientPantry(
                                ingredientID: ingredient.id,
                                inPantry: inPantryDraft,
                                quantity: inPantryDraft ? parsedPantryQty : nil
                            )
                        }
                        if !inPantryDraft {
                            let cartonValue = selectedUnit == .carton ? itemsPerCarton : nil
                            if selectedUnit != ingredient.marketUnit || (selectedUnit == .carton && itemsPerCarton != ingredient.itemsPerCarton) {
                                store.updateIngredientUnit(ingredientID: ingredient.id, newUnit: selectedUnit, itemsPerCarton: cartonValue)
                            }
                            switch usageMode {
                            case .atOnce:
                                store.updateIngredientUnitsPerMeal(ingredientID: ingredient.id, unitsPerMeal: 1)
                            case .multiplePerMeal:
                                store.updateIngredientUnitsPerMeal(ingredientID: ingredient.id, unitsPerMeal: Double(unitsPerMealDraft))
                            case .lastsMeals:
                                store.updateIngredientMealsPerUnit(ingredientID: ingredient.id, mealsPerUnit: mealsPerUnitDraft)
                            }
                            let parsed = NairaFormat.parse(priceDraft)
                            if parsed != nil || ingredient.hasPrice {
                                store.updateIngredientPrice(ingredientID: ingredient.id, price: parsed)
                            }
                        }
                        dismiss()
                    }
                }
            }
            .onAppear {
                loadInitialState()
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func loadInitialState() {
        selectedUnit = ingredient.marketUnit
        itemsPerCarton = ingredient.itemsPerCarton ?? 40
        inPantryDraft = ingredient.inPantry
        if let q = ingredient.pantryQuantity, q > 0 {
            pantryQtyDraft = q.truncatingRemainder(dividingBy: 1) == 0 ? "\(Int(q))" : String(format: "%.1f", q)
        } else {
            pantryQtyDraft = ""
        }
        priceDraft = NairaFormat.editableString(from: ingredient.unitPriceNaira)

        if let upm = ingredient.unitsPerMeal, upm > 1.01 {
            usageMode = .multiplePerMeal
            unitsPerMealDraft = max(2, Int(upm.rounded()))
            mealsPerUnitDraft = 2
        } else if let mpu = ingredient.mealsPerUnit, mpu > 1 {
            usageMode = .lastsMeals
            mealsPerUnitDraft = max(2, mpu)
            unitsPerMealDraft = 2
        } else if ingredient.unitsPerMeal == 1 || ingredient.mealsPerUnit == 1 {
            usageMode = .atOnce
            unitsPerMealDraft = 2
            mealsPerUnitDraft = 2
        } else if ingredient.marketUnit.isDryMeasure || ingredient.marketUnit == .carton || ingredient.marketUnit == .crate || ingredient.marketUnit == .bottle || ingredient.marketUnit == .tuber {
            usageMode = .lastsMeals
            mealsPerUnitDraft = defaultMealsEstimate(for: ingredient.marketUnit)
            unitsPerMealDraft = 2
        } else {
            usageMode = .atOnce
            unitsPerMealDraft = 2
            mealsPerUnitDraft = 2
        }

        showCountCalc = false
        calcItemsInside = ingredient.itemsPerCarton ?? (ingredient.marketUnit == .crate ? 30 : 24)
        calcUsedPerMeal = 2
    }

    private func defaultMealsEstimate(for unit: MarketUnit) -> Int {
        switch unit {
        case .crate: return 15
        case .carton: return 12
        case .paintBucket: return 10
        case .congo: return 4
        case .bottle: return 10
        case .tuber: return 2
        default: return 2
        }
    }

    private var previewCostPerMeal: Decimal? {
        guard let unitPrice = NairaFormat.parse(priceDraft), unitPrice > 0 else { return nil }
        switch usageMode {
        case .atOnce:
            return unitPrice
        case .multiplePerMeal:
            return Decimal((unitPrice.doubleValue * Double(unitsPerMealDraft)).rounded())
        case .lastsMeals:
            return Decimal((unitPrice.doubleValue / Double(max(2, mealsPerUnitDraft))).rounded())
        }
    }

    private var usageFooter: String {
        switch usageMode {
        case .atOnce:
            return "Great for bread, chicken, tomato paste, or small plantain bunches finished in one sitting."
        case .multiplePerMeal:
            return "Great for items like ogi (2 wraps) or milk (2 sachets) where you use more than one per meal."
        case .lastsMeals:
            return "Great for rice (10 meals), spaghetti (2 meals), yam (2 meals), egg crates (30 ÷ 2 = 15), or Indomie cartons."
        }
    }

    private func applyCountCalc() {
        let computed = max(2, Int((Double(calcItemsInside) / Double(max(1, calcUsedPerMeal))).rounded(.down)))
        mealsPerUnitDraft = computed
        if selectedUnit == .carton {
            itemsPerCarton = calcItemsInside
        }
    }
}
