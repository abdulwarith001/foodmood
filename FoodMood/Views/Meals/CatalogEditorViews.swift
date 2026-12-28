import SwiftUI

struct QuickPriceSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: FoodMoodStore

    let filterIngredientIDs: Set<String>?
    let title: String

    @State private var drafts: [String: String] = [:]
    @State private var searchText = ""

    private var items: [Ingredient] {
        store.ingredients
            .filter { ing in
                let matchesFilter = filterIngredientIDs == nil || filterIngredientIDs?.contains(ing.id) == true
                let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
                let matchesSearch = q.isEmpty || ing.name.localizedCaseInsensitiveContains(q)
                return matchesFilter && matchesSearch
            }
            .sorted { a, b in
                if a.hasPrice != b.hasPrice { return !a.hasPrice }
                return a.name < b.name
            }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(items) { ing in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(ing.name)
                                .font(.body)
                            Text("per \(ing.marketUnit.singular)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        HStack(spacing: 4) {
                            Text("₦")
                                .font(.subheadline)
                                .foregroundStyle(.tertiary)
                            TextField(
                                "—",
                                text: Binding(
                                    get: {
                                        if let existing = drafts[ing.id] { return existing }
                                        return NairaFormat.editableString(from: ing.unitPriceNaira)
                                    },
                                    set: { drafts[ing.id] = NairaFormat.formatInput($0) }
                                )
                            )
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .font(.body.weight(.medium).monospacedDigit())
                            .frame(width: 90)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .listStyle(.plain)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, prompt: "Search")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        for (id, raw) in drafts {
                            store.updateIngredientPrice(ingredientID: id, price: NairaFormat.parse(raw))
                        }
                        dismiss()
                    }
                }
            }
        }
    }
}

struct AddEditMealSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: FoodMoodStore

    let existing: Meal?
    let onSave: (Meal) -> Void

    @State private var name = ""
    @State private var summary = ""
    @State private var category: MealCategory = .rice
    @State private var minimumTier: SpendMode = .balanced
    @State private var allowedSlots: Set<MealSlot> = [.afternoon, .night]
    @State private var prepMinutes = 15
    @State private var cookMinutes = 25
    @State private var stepsText = ""
    @State private var tutorialURL = ""
    @State private var selectedIngredients: [RecipeItem] = []
    @State private var showIngredientPicker = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Meal name", text: $name)
                    TextField("Short note", text: $summary)
                    Picker("Family", selection: $category) {
                        ForEach(MealCategory.allCases) { cat in
                            Text(cat.title).tag(cat)
                        }
                    }
                    Picker("Tier", selection: $minimumTier) {
                        ForEach(SpendMode.allCases) { mode in
                            Text(mode.title).tag(mode)
                        }
                    }
                }

                Section("When") {
                    ForEach(MealSlot.allCases) { slot in
                        Toggle(slot.title, isOn: Binding(
                            get: { allowedSlots.contains(slot) },
                            set: { on in
                                if on { allowedSlots.insert(slot) }
                                else if allowedSlots.count > 1 { allowedSlots.remove(slot) }
                            }
                        ))
                        .tint(FoodMoodTheme.toggleTint)
                    }
                    Stepper("Prep \(prepMinutes)m", value: $prepMinutes, in: 0...180, step: 5)
                    Stepper("Cook \(cookMinutes)m", value: $cookMinutes, in: 0...240, step: 5)
                }

                Section("Ingredients (per person)") {
                    ForEach($selectedIngredients) { $item in
                        let ing = store.ingredientsByID[item.ingredientID]
                        HStack {
                            Text(ing?.name ?? item.ingredientID)
                                .font(.subheadline)
                            Spacer()
                            TextField("Qty", value: $item.kitchenQuantityPerServing, format: .number)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                                .frame(width: 48)
                            TextField("unit", text: $item.kitchenUnit)
                                .frame(width: 72)
                        }
                    }
                    .onDelete { selectedIngredients.remove(atOffsets: $0) }

                    Button("Add ingredient") { showIngredientPicker = true }
                }

                Section("Steps (one per line)") {
                    TextEditor(text: $stepsText)
                        .frame(minHeight: 110)
                }

                Section("Video link (optional)") {
                    TextField("https://youtube.com/watch?v=...", text: $tutorialURL)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(existing == nil ? "New Meal" : "Edit Meal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let cleanSteps = stepsText
                            .components(separatedBy: .newlines)
                            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                            .filter { !$0.isEmpty }
                        let meal = Meal(
                            id: existing?.id ?? "custom_\(UUID().uuidString.prefix(8))",
                            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
                            summary: summary.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Custom saved meal." : summary.trimmingCharacters(in: .whitespacesAndNewlines),
                            category: category,
                            allowedSlots: allowedSlots,
                            minimumTier: minimumTier,
                            batchGroup: existing?.batchGroup,
                            prepMinutes: prepMinutes,
                            cookMinutes: cookMinutes,
                            ingredients: selectedIngredients,
                            steps: cleanSteps,
                            savedTutorialURL: tutorialURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : tutorialURL.trimmingCharacters(in: .whitespacesAndNewlines),
                            isCustom: true
                        )
                        onSave(meal)
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear {
                if let existing {
                    name = existing.name
                    summary = existing.summary
                    category = existing.category
                    minimumTier = existing.minimumTier
                    allowedSlots = existing.allowedSlots
                    prepMinutes = existing.prepMinutes
                    cookMinutes = existing.cookMinutes
                    stepsText = existing.steps.joined(separator: "\n")
                    tutorialURL = existing.savedTutorialURL ?? ""
                    selectedIngredients = existing.ingredients
                }
            }
            .sheet(isPresented: $showIngredientPicker) {
                NavigationStack {
                    List(store.ingredients.sorted { $0.name < $1.name }) { ing in
                        Button {
                            if !selectedIngredients.contains(where: { $0.ingredientID == ing.id }) {
                                selectedIngredients.append(
                                    RecipeItem(
                                        ingredientID: ing.id,
                                        marketQuantityPerServing: ing.marketUnit.allowsHalfStep ? 0.25 : 0.2,
                                        kitchenQuantityPerServing: 1,
                                        kitchenUnit: ing.marketUnit.singular
                                    )
                                )
                            }
                            showIngredientPicker = false
                        } label: {
                            HStack {
                                Text(ing.name).foregroundStyle(.primary)
                                Spacer()
                                Text(ing.marketUnit.singular)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .listStyle(.plain)
                    .navigationTitle("Add Ingredient")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Close") { showIngredientPicker = false }
                        }
                    }
                }
            }
        }
    }
}
