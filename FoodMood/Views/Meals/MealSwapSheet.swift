import SwiftUI

struct MealSwapSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: FoodMoodStore

    let target: PlannedMeal
    let plan: BudgetPlan

    @State private var searchText = ""

    private var alternatives: [Meal] {
        let base = MealPlannerEngine.alternativeMeals(
            for: target,
            input: plan.input,
            catalog: store.meals,
            ingredients: store.ingredients
        )
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return base }
        return base.filter { $0.name.localizedCaseInsensitiveContains(q) || $0.category.title.localizedCaseInsensitiveContains(q) }
    }

    var body: some View {
        NavigationStack {
            List(alternatives) { meal in
                let costInfo = meal.estimatedCost(for: plan.input.householdSize, ingredientsByID: store.ingredientsByID)
                Button {
                    store.swapMeal(plannedMealID: target.id, to: meal.id)
                    dismiss()
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(meal.name)
                                .font(.body.weight(.medium))
                                .foregroundStyle(.primary)
                            Text("\(meal.category.title) · \(meal.totalMinutes) min")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if costInfo.missingIngredientIDs.isEmpty {
                            Text(NairaFormat.string(from: costInfo.knownCost))
                                .font(.footnote.weight(.semibold).monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .listStyle(.plain)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Swap \(target.slot.title)")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, prompt: "Search meals")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}
