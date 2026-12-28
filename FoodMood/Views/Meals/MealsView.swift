import SwiftUI

/// Clean searchable catalog browser used as the Meals tab or modal sheet.
struct CatalogSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: FoodMoodStore

    var embeddedInTab: Bool = false

    @State private var searchText = ""
    @State private var selectedCategory: MealCategory?
    @State private var showAddMeal = false

    private var filteredMeals: [Meal] {
        store.meals.filter { meal in
            let matchesCat = selectedCategory == nil || meal.category == selectedCategory
            let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
            let matchesQ = q.isEmpty || meal.name.localizedCaseInsensitiveContains(q) || meal.summary.localizedCaseInsensitiveContains(q)
            return matchesCat && matchesQ
        }
    }

    var body: some View {
        NavigationStack {
            List {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        filterChip("All", active: selectedCategory == nil) {
                            selectedCategory = nil
                        }
                        ForEach(MealCategory.allCases) { cat in
                            filterChip(cat.title, active: selectedCategory == cat) {
                                selectedCategory = (selectedCategory == cat) ? nil : cat
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 4, trailing: 16))

                ForEach(filteredMeals) { meal in
                    let household = store.activePlan?.input.householdSize ?? 1
                    let cost = meal.estimatedCost(
                        for: household,
                        ingredientsByID: store.ingredientsByID,
                        excludedIngredientIDs: store.excludedIngredientIDs
                    ).knownCost
                    NavigationLink {
                        MealDetailView(meal: meal, householdSize: household)
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(meal.name)
                                    .font(.body.weight(.medium))
                                Text("\(meal.category.title) · \(meal.totalMinutes) min")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if cost > 0 {
                                Text("≈ \(NairaFormat.string(from: cost))")
                                    .font(.footnote.weight(.medium).monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .listStyle(.plain)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Meals")
            .navigationBarTitleDisplayMode(embeddedInTab ? .large : .inline)
            .searchable(text: $searchText, prompt: "Search \(store.meals.count) Nigerian meals")
            .toolbar {
                if !embeddedInTab {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Done") { dismiss() }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAddMeal = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showAddMeal) {
                AddEditMealSheet(existing: nil) { store.addMeal($0) }
            }
        }
    }

    private func filterChip(_ title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(active ? FoodMoodTheme.ink : FoodMoodTheme.subtleSurface)
                .foregroundStyle(active ? FoodMoodTheme.inkOnAccent : .primary)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}
