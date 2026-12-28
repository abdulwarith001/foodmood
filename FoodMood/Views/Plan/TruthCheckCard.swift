import SwiftUI

/// Calm, breathable Budget Check sheet showing the full cash breakdown without overwriting Groq plans.
struct TruthCheckSheet: View {
    @Environment(\.dismiss) private var dismiss
    let result: TruthCheckResult
    let stockUpAmount: Decimal
    let freshAmount: Decimal
    let eatOutAmount: Decimal
    let onEditPlan: () -> Void
    let onManageBills: () -> Void
    let onOpenKitchen: () -> Void

    private var accent: Color {
        switch result.status {
        case .incompletePrices: return .secondary
        case .comfortable: return FoodMoodTheme.ink
        case .tight: return FoodMoodTheme.tightWarning
        case .shortfall: return FoodMoodTheme.shortfallAlert
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(result.headline)
                            .font(.title2.weight(.semibold))
                            .foregroundStyle(.primary)

                        Text(summaryLine)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    VStack(spacing: 0) {
                        figureRow("Total Cash", NairaFormat.string(from: result.totalBudget))
                        HairlineDivider()
                        figureRow("Bills Deducted", "-\(NairaFormat.string(from: result.billsDeduction))", color: .secondary)
                        HairlineDivider()
                        figureRow("Food Budget", NairaFormat.string(from: result.foodBudget), bold: true)

                        if stockUpAmount > 0 || freshAmount > 0 || eatOutAmount > 0 {
                            HairlineDivider()
                            figureRow("Stock-Up Now (Bulk)", NairaFormat.string(from: stockUpAmount), color: .secondary)
                            HairlineDivider()
                            figureRow("Keep at Hand (Fresh)", NairaFormat.string(from: freshAmount), color: .secondary)
                            if eatOutAmount > 0 {
                                HairlineDivider()
                                figureRow("Eat Out Reserve", NairaFormat.string(from: eatOutAmount), color: .secondary)
                            }
                        }

                        if let est = estimatedAmount {
                            HairlineDivider()
                            figureRow(
                                isIncomplete ? "Known Total So Far" : "Estimated Plan Total",
                                NairaFormat.string(from: est),
                                color: accent,
                                bold: !isIncomplete
                            )
                        }
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Text("ACTIONS")
                            .font(.caption2.weight(.semibold))
                            .tracking(0.6)
                            .foregroundStyle(.secondary)

                        actionRow(
                            title: "Edit Plan & Regenerate",
                            detail: "Adjust budget, duration, pots, or taste profile with Groq AI",
                            systemImage: "slider.horizontal.3"
                        ) {
                            dismiss()
                            onEditPlan()
                        }
                        HairlineDivider(leadingInset: 36)

                        actionRow(
                            title: "Manage Bills",
                            detail: "Add or edit fuel, cooking gas, light, and data bills",
                            systemImage: "bolt"
                        ) {
                            dismiss()
                            onManageBills()
                        }

                        if isIncomplete {
                            HairlineDivider(leadingInset: 36)
                            actionRow(
                                title: "Price Missing Items in Kitchen",
                                detail: "Finish setting local prices for an exact check",
                                systemImage: "refrigerator"
                            ) {
                                dismiss()
                                onOpenKitchen()
                            }
                        }
                    }
                }
                .padding(20)
            }
            .background(FoodMoodTheme.canvas)
            .navigationTitle("Budget Check")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func actionRow(title: String, detail: String, systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: systemImage)
                    .font(.body)
                    .foregroundStyle(.primary)
                    .frame(width: 24)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.vertical, 12)
        }
        .buttonStyle(.plain)
    }

    private var isIncomplete: Bool {
        if case .incompletePrices = result.status { return true }
        return false
    }

    private var estimatedAmount: Decimal? {
        switch result.status {
        case .incompletePrices(_, _, _, let known): return known > 0 ? known : nil
        case .comfortable(let est, _, _): return est
        case .tight(let est, _, _): return est
        case .shortfall(let est, _, _): return est
        }
    }

    private var summaryLine: String {
        switch result.status {
        case .incompletePrices(let priced, let total, _, _):
            return "\(priced) of \(total) items have your local price. Add prices as you shop for an exact check."
        case .comfortable(_, _, let surplus):
            return "You have \(NairaFormat.string(from: surplus)) left as a cushion."
        case .tight(_, _, let surplus):
            return "Only \(NairaFormat.string(from: surplus)) buffer left — small price swings could push you over."
        case .shortfall(_, _, let shortfall):
            return "Based on your market prices, this menu is \(NairaFormat.string(from: shortfall)) over your food budget."
        }
    }

    private func figureRow(_ label: String, _ value: String, color: Color = .primary, bold: Bool = false) -> some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.subheadline.weight(bold ? .semibold : .regular).monospacedDigit())
                .foregroundStyle(color)
        }
        .padding(.vertical, 12)
    }
}
