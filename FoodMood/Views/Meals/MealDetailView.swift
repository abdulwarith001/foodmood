import SwiftUI

/// Clean, editorial recipe view with zero box clutter.
struct MealDetailView: View {
    @EnvironmentObject private var store: FoodMoodStore
    let meal: Meal
    @State var householdSize: Int

    @State private var showTutorialEditor = false
    @State private var tutorialURLDraft = ""
    @State private var showMealEditor = false
    @State private var editingPriceIngredient: Ingredient?

    private var liveMeal: Meal {
        store.mealsByID[meal.id] ?? meal
    }

    var body: some View {
        let costInfo = liveMeal.estimatedCost(
            for: householdSize,
            ingredientsByID: store.ingredientsByID,
            excludedIngredientIDs: store.excludedIngredientIDs
        )
        let perServing = householdSize > 0
            ? Decimal((costInfo.knownCost.doubleValue / Double(householdSize)).rounded())
            : costInfo.knownCost

        List {
            // Header
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text(liveMeal.name)
                        .font(.title2.weight(.bold))
                        .tracking(-0.3)

                    Text(liveMeal.summary)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    HStack(spacing: 12) {
                        Text("\(liveMeal.totalMinutes) min")
                        Text("·")
                        Text(liveMeal.category.title)
                        Text("·")
                        Text(liveMeal.minimumTier.title)
                    }
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.top, 2)

                    if costInfo.knownCost > 0 {
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text("≈ \(NairaFormat.string(from: perServing))")
                                .font(.title3.weight(.bold).monospacedDigit())
                                .foregroundStyle(.primary)
                            Text(householdSize == 1 ? "per meal" : "per person · \(NairaFormat.string(from: costInfo.knownCost)) total")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.top, 4)

                        if !costInfo.missingIngredientIDs.isEmpty {
                            Text("Based on priced items (\(costInfo.missingIngredientIDs.count) core \(costInfo.missingIngredientIDs.count == 1 ? "item" : "items") still unpriced; salt & spices excluded)")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                    } else {
                        Text("Add prices in Kitchen to see estimated cost (salt & spices excluded).")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                            .padding(.top, 4)
                    }
                }
                .padding(.top, 8)
                .padding(.bottom, 12)
                .listRowInsets(EdgeInsets(top: 0, leading: 20, bottom: 0, trailing: 20))
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
            }

            // Servings
            Section {
                Stepper(
                    "For \(householdSize) \(householdSize == 1 ? "person" : "people")",
                    value: $householdSize,
                    in: 1...12
                )
                .font(.subheadline.weight(.medium))
                .padding(.vertical, 10)
                .padding(.horizontal, 14)
                .background(FoodMoodTheme.subtleSurface)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .padding(.bottom, 14)
                .listRowInsets(EdgeInsets(top: 4, leading: 20, bottom: 4, trailing: 20))
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
            }

            // Ingredients
            Section {
                Text("INGREDIENTS")
                    .font(.caption2.weight(.semibold))
                    .tracking(0.6)
                    .foregroundStyle(.secondary)
                    .padding(.top, 4)
                    .padding(.bottom, 4)
                    .listRowInsets(EdgeInsets(top: 0, leading: 20, bottom: 0, trailing: 20))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)

                ForEach(liveMeal.ingredients) { item in
                    if let ing = store.ingredientsByID[item.ingredientID] {
                        let isSkippedOptional = store.excludedIngredientIDs.contains(ing.id) && ing.isOptionalFlavoring
                        HStack(alignment: .firstTextBaseline, spacing: 12) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(ing.name)
                                    .font(.subheadline)
                                    .strikethrough(isSkippedOptional)
                                    .foregroundStyle(isSkippedOptional ? .secondary : .primary)
                                if isSkippedOptional {
                                    Text("Skipped (removed in Kitchen)")
                                        .font(.caption2)
                                        .foregroundStyle(.tertiary)
                                }
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                Text(formattedAmount(for: item, ingredient: ing))
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(isSkippedOptional ? .secondary : .primary)
                                if !isSkippedOptional {
                                    Button {
                                        editingPriceIngredient = ing
                                    } label: {
                                        if ing.inPantry {
                                            Text("at home")
                                                .font(.caption2)
                                                .foregroundStyle(.tertiary)
                                        } else if let p = ing.unitPriceNaira, p > 0 {
                                            let itemCost = lineCost(for: item, ingredient: ing)
                                            Text("\(NairaFormat.string(from: itemCost)) · \(NairaFormat.string(from: p))/\(ing.marketUnit.singular)")
                                                .font(.caption2.monospacedDigit())
                                                .foregroundStyle(.secondary)
                                        } else if ing.isMinorSeasoning {
                                            Text("pantry")
                                                .font(.caption2)
                                                .foregroundStyle(.tertiary)
                                        } else {
                                            Text("add price")
                                                .font(.caption2)
                                                .foregroundStyle(Color.primary)
                                        }
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .padding(.vertical, 6)
                        .listRowInsets(EdgeInsets(top: 5, leading: 20, bottom: 5, trailing: 20))
                        .listRowBackground(Color.clear)
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            if liveMeal.ingredients.count > 1 {
                                Button(role: .destructive) {
                                    withAnimation(.easeInOut(duration: 0.2)) {
                                        removeIngredient(item.ingredientID)
                                    }
                                } label: {
                                    Label("Remove", systemImage: "minus.circle")
                                }
                                .tint(FoodMoodTheme.shortfallAlert)
                            }
                        }
                    }
                }
            }

            // Steps
            Section {
                VStack(alignment: .leading, spacing: 14) {
                    Text("STEPS")
                        .font(.caption2.weight(.semibold))
                        .tracking(0.6)
                        .foregroundStyle(.secondary)

                    if liveMeal.steps.isEmpty {
                        Text("No cooking steps yet — tap Edit to add yours.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(Array(liveMeal.steps.enumerated()), id: \.offset) { idx, stepText in
                            HStack(alignment: .top, spacing: 12) {
                                Text("\(idx + 1)")
                                    .font(.footnote.weight(.bold).monospacedDigit())
                                    .foregroundStyle(FoodMoodTheme.ink)
                                    .frame(width: 20, alignment: .leading)
                                Text(stepText)
                                    .font(.subheadline)
                                    .foregroundStyle(.primary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                }
                .padding(.top, 20)
                .padding(.bottom, 12)
                .listRowInsets(EdgeInsets(top: 0, leading: 20, bottom: 0, trailing: 20))
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
            }

            // Video links (understated)
            Section {
                VStack(alignment: .leading, spacing: 10) {
                    Text("TUTORIAL")
                        .font(.caption2.weight(.semibold))
                        .tracking(0.6)
                        .foregroundStyle(.secondary)

                    if let savedURL = liveMeal.userTutorialURL {
                        Link(destination: savedURL) {
                            Label("Open Saved Video", systemImage: "play.circle.fill")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(FoodMoodTheme.inkOnAccent)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(FoodMoodTheme.ink)
                                .clipShape(Capsule())
                        }
                    }

                    if let searchURL = liveMeal.youtubeSearchURL {
                        Link(destination: searchURL) {
                            HStack {
                                Image(systemName: "play.rectangle")
                                Text("Search on YouTube")
                                Spacer()
                                Image(systemName: "arrow.up.right")
                                    .font(.caption)
                                    .foregroundStyle(.tertiary)
                            }
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.primary)
                            .padding(.vertical, 10)
                        }
                    }

                    Button {
                        tutorialURLDraft = liveMeal.savedTutorialURL ?? ""
                        showTutorialEditor = true
                    } label: {
                        Text(liveMeal.userTutorialURL == nil ? "Save a video link" : "Edit saved link")
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.top, 12)
                .padding(.bottom, 24)
                .listRowInsets(EdgeInsets(top: 0, leading: 20, bottom: 0, trailing: 20))
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(FoodMoodTheme.canvas)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Edit") { showMealEditor = true }
            }
        }
        .sheet(isPresented: $showMealEditor) {
            AddEditMealSheet(existing: liveMeal) { store.updateMeal($0) }
        }
        .alert("Save Video Link", isPresented: $showTutorialEditor) {
            TextField("https://youtube.com/watch?v=...", text: $tutorialURLDraft)
                .keyboardType(.URL)
                .textInputAutocapitalization(.never)
            Button("Cancel", role: .cancel) {}
            Button("Save") {
                store.updateMealTutorialURL(mealID: liveMeal.id, urlString: tutorialURLDraft)
            }
        }
        .sheet(item: $editingPriceIngredient) { ing in
            IngredientEditorSheet(ingredient: ing)
        }
    }

    private func formattedAmount(for item: RecipeItem, ingredient: Ingredient) -> String {
        let hasCustomUsage = (ingredient.unitsPerMeal ?? 0) > 0 || (ingredient.mealsPerUnit ?? 0) > 0
        guard hasCustomUsage else {
            return item.formattedKitchenAmount(servings: householdSize)
        }
        let qty = ingredient.quantityPerServing(for: item.marketQuantityPerServing) * Double(max(1, householdSize))
        if abs(qty - 0.5) < 0.01 { return "½ \(ingredient.marketUnit.singular)" }
        if abs(qty - 1.0 / 3.0) < 0.01 { return "⅓ \(ingredient.marketUnit.singular)" }
        if abs(qty - 0.25) < 0.01 { return "¼ \(ingredient.marketUnit.singular)" }
        if let mpu = ingredient.mealsPerUnit, mpu > 4, householdSize == 1 {
            return "1/\(mpu) \(ingredient.marketUnit.singular)"
        }
        return ingredient.marketUnit.display(for: qty)
    }

    private func lineCost(for item: RecipeItem, ingredient: Ingredient) -> Decimal {
        guard let price = ingredient.unitPriceNaira, price > 0 else { return 0 }
        let qty = ingredient.quantityPerServing(for: item.marketQuantityPerServing) * Double(max(1, householdSize))
        return Decimal((qty * price.doubleValue).rounded())
    }

    private func removeIngredient(_ ingredientID: String) {
        var updated = liveMeal
        guard updated.ingredients.count > 1 else { return }
        updated.ingredients.removeAll { $0.ingredientID == ingredientID }
        updated.isCustom = true
        store.updateMeal(updated)
    }
}
