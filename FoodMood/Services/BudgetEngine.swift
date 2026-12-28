import Foundation

/// Pure deterministic budget calculator and honest "Truth Check" evaluator.
struct BudgetEngine {

    static func totalBillsDeduction(
        bills: [BillItem],
        includedBillIDs: Set<UUID>,
        durationDays: Int
    ) -> Decimal {
        let total = bills
            .filter { $0.isEnabled && includedBillIDs.contains($0.id) }
            .reduce(0.0) { $0 + $1.proratedCost(forDays: durationDays).doubleValue }
        return Decimal(total.rounded())
    }

    static func spendableFoodBudget(totalBudget: Decimal, billsDeduction: Decimal) -> Decimal {
        let remaining = totalBudget.doubleValue - billsDeduction.doubleValue
        return Decimal(max(0, remaining.rounded()))
    }

    /// Evaluates whether the plan's spendable food budget truly covers groceries + Eat-Out allowance.
    /// Never fabricates prices — if needed ingredients lack user-set prices, returns `.incompletePrices`.
    static func truthCheck(
        input: PlanInput,
        groceryLines: [GroceryLine],
        billsDeduction: Decimal,
        eatOutAllowance: Decimal = 0
    ) -> TruthCheckResult {
        let totalFoodBudget = spendableFoodBudget(totalBudget: input.totalBudgetNaira, billsDeduction: billsDeduction)
        let foodBudget = Decimal(max(0, (totalFoodBudget.doubleValue - eatOutAllowance.doubleValue).rounded()))
        let activeLines = groceryLines.filter { !$0.haveAtHome }
        let unpricedLines = activeLines.filter { $0.needsPrice }
        let pricedCount = activeLines.count - unpricedLines.count

        let knownCostValue = activeLines.reduce(0.0) { acc, line in
            acc + (line.estimatedLineTotal?.doubleValue ?? 0)
        }
        let knownCost = Decimal(knownCostValue.rounded())

        if !unpricedLines.isEmpty {
            let suggestion = TruthCheckSuggestion(
                id: "price-missing",
                title: "Set \(unpricedLines.count) market \(unpricedLines.count == 1 ? "price" : "prices")",
                detail: "Add your real local prices so FoodMood can tell you honestly if \(NairaFormat.string(from: foodBudget)) will last \(input.durationDays) days.",
                systemImage: "tag",
                action: .priceUnpricedItems
            )
            return TruthCheckResult(
                status: .incompletePrices(
                    pricedCount: pricedCount,
                    totalCount: activeLines.count,
                    unpricedIDs: unpricedLines.map(\.ingredientID),
                    knownCost: knownCost
                ),
                totalBudget: input.totalBudgetNaira,
                billsDeduction: billsDeduction,
                foodBudget: foodBudget,
                suggestions: [suggestion]
            )
        }

        let estimated = knownCost
        let diff = foodBudget.doubleValue - estimated.doubleValue

        if diff < 0 {
            let shortfall = Decimal(abs(diff).rounded())
            var suggestions: [TruthCheckSuggestion] = []

            if input.spendMode != .conservative {
                suggestions.append(
                    TruthCheckSuggestion(
                        id: "switch-conservative",
                        title: "Switch to Conservative mode",
                        detail: "Prioritize budget-friendly staples, eggs, fish, and more batch cooking.",
                        systemImage: "shield.checkered",
                        action: .switchMode(.conservative)
                    )
                )
            }

            if estimated.doubleValue > 0 && input.durationDays > 3 {
                let affordableRatio = max(0, foodBudget.doubleValue) / estimated.doubleValue
                let suggestedDays = max(1, Int((Double(input.durationDays) * affordableRatio).rounded(.down)))
                if suggestedDays < input.durationDays {
                    suggestions.append(
                        TruthCheckSuggestion(
                            id: "shorten-duration",
                            title: "Shorten plan to \(suggestedDays) \(suggestedDays == 1 ? "day" : "days")",
                            detail: "Your current food budget of \(NairaFormat.string(from: foodBudget)) stretches roughly \(suggestedDays) days at these prices.",
                            systemImage: "calendar.badge.minus",
                            action: .shortenDuration(days: suggestedDays)
                        )
                    )
                }
            }

            if input.weekdaySlots.contains(.afternoon) && input.weekdaySlots.count > 1 {
                suggestions.append(
                    TruthCheckSuggestion(
                        id: "skip-afternoon",
                        title: "Skip afternoon meals on weekdays",
                        detail: "Cut weekday lunches to stretch the remaining budget across the full \(input.durationDays) days.",
                        systemImage: "sun.max.trianglebadge.exclamationmark",
                        action: .skipAfternoonWeekdays
                    )
                )
            }

            suggestions.append(
                TruthCheckSuggestion(
                    id: "increase-budget",
                    title: "Add \(NairaFormat.string(from: shortfall)) to food budget",
                    detail: "Keep this exact menu by increasing your total budget or reducing non-food bills.",
                    systemImage: "plus.circle",
                    action: .increaseBudget(byAmount: shortfall)
                )
            )

            return TruthCheckResult(
                status: .shortfall(estimatedCost: estimated, foodBudget: foodBudget, shortfall: shortfall),
                totalBudget: input.totalBudgetNaira,
                billsDeduction: billsDeduction,
                foodBudget: foodBudget,
                suggestions: suggestions
            )
        }

        let surplus = Decimal(diff.rounded())
        let isTight = foodBudget.doubleValue > 0 && (diff / foodBudget.doubleValue) <= 0.10
        let status: TruthCheckStatus = isTight
            ? .tight(estimatedCost: estimated, foodBudget: foodBudget, surplus: surplus)
            : .comfortable(estimatedCost: estimated, foodBudget: foodBudget, surplus: surplus)

        return TruthCheckResult(
            status: status,
            totalBudget: input.totalBudgetNaira,
            billsDeduction: billsDeduction,
            foodBudget: foodBudget,
            suggestions: []
        )
    }
}
