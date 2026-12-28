import SwiftUI

struct PlanHistoryView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: FoodMoodStore

    var body: some View {
        NavigationStack {
            List {
                ForEach(store.plans) { plan in
                    Button {
                        store.activatePlan(plan.id)
                        dismiss()
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(plan.displayTitle)
                                    .font(.body.weight(.medium))
                                    .foregroundStyle(.primary)
                                Text("\(plan.input.durationDays) days · \(plan.input.spendMode.title) · \(NairaFormat.string(from: plan.spendableFoodBudget))")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if plan.id == store.activePlanID {
                                Image(systemName: "checkmark")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(FoodMoodTheme.ink)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) {
                            store.deletePlan(plan.id)
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                        .tint(FoodMoodTheme.shortfallAlert)
                    }
                }
            }
            .listStyle(.plain)
            .navigationTitle("Past Plans")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
