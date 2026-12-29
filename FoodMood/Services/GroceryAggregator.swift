import Foundation

/// Rolls up ONLY the ingredients used by meals currently on the plan into realistic Nigerian market units.
struct GroceryAggregator {

    struct TotalsSummary: Equatable {
        var estimatedActiveTotal: Decimal
        var stockUpEstimatedTotal: Decimal
        var freshEstimatedTotal: Decimal
        var pantrySavedTotal: Decimal
        var actualSpentTotal: Decimal
        var remainingEstimatedToBuy: Decimal
        var remainingStockUpToBuy: Decimal
        var remainingFreshToBuy: Decimal
        var unpricedActiveCount: Int
        var boughtCount: Int
        var totalToBuyCount: Int
    }

    /// Aggregates recipe quantities across `plannedMeals` + `scheduledPots` scaled by `householdSize`.
    /// Each `ScheduledPot` is counted ONCE as a batch; meals linked to a `potID` only add their base ingredients.
    /// Preserves existing market-run state (`haveAtHome`, `isBought`, `actualPaidNaira`) for matching ingredients.
    static func aggregate(
        plannedMeals: [PlannedMeal],
        householdSize: Int,
        catalog: [Meal],
        ingredients: [Ingredient],
        previousLines: [GroceryLine] = [],
        excludedIngredientIDs: Set<String> = [],
        scheduledPots: [ScheduledPot] = []
    ) -> [GroceryLine] {
        let mealsByID = Dictionary(uniqueKeysWithValues: catalog.map { ($0.id, $0) })
        let ingredientsByID = Dictionary(uniqueKeysWithValues: ingredients.map { ($0.id, $0) })
        let previousByID = Dictionary(uniqueKeysWithValues: previousLines.map { ($0.ingredientID, $0) })
        let potsByID = Dictionary(uniqueKeysWithValues: scheduledPots.map { ($0.id, $0) })

        var rawTotals: [String: Double] = [:]
        var mealCounts: [String: Int] = [:]
        let servings = Double(max(1, householdSize))

        // 1. Count each scheduled Stew / Soup pot ONCE as a batch (never multiplied per meal!).
        for pot in scheduledPots {
            for item in pot.ingredients {
                if excludedIngredientIDs.contains(item.ingredientID) && Ingredient.optionalFlavoringIDs.contains(item.ingredientID) {
                    continue
                }
                guard let ingredient = ingredientsByID[item.ingredientID] else { continue }
                let potQtyInUserUnit = ingredient.convertFromBaseUnit(item.marketQuantityPerServing)
                rawTotals[item.ingredientID, default: 0] += potQtyInUserUnit * servings
                mealCounts[item.ingredientID, default: 0] += 1
            }
        }

        // 2. Count cooked meals — skip Eat-Out and Free slots; if linked to a pot, skip ingredients already covered by that pot!
        for scheduled in plannedMeals where !scheduled.isEatOut && !scheduled.isFree {
            guard let meal = mealsByID[scheduled.mealID] else { continue }
            let coveredByPot = scheduled.potID.flatMap { potsByID[$0]?.ingredientIDs } ?? []
            for item in meal.ingredients {
                if coveredByPot.contains(item.ingredientID) {
                    continue
                }
                if excludedIngredientIDs.contains(item.ingredientID) && Ingredient.optionalFlavoringIDs.contains(item.ingredientID) {
                    continue
                }
                guard let ingredient = ingredientsByID[item.ingredientID] else { continue }
                let qtyInUserUnit = ingredient.quantityPerServing(for: item.marketQuantityPerServing)
                rawTotals[item.ingredientID, default: 0] += qtyInUserUnit * servings
                mealCounts[item.ingredientID, default: 0] += 1
            }
        }

        let lines: [GroceryLine] = rawTotals.compactMap { ingredientID, rawQty in
            guard let ingredient = ingredientsByID[ingredientID], rawQty > 0 else { return nil }
            let prev = previousByID[ingredientID]

            // If user specified a finite on-hand amount (e.g. 0.5 paint rice), subtract it so Market shows only the top-up!
            let effectiveRawQty: Double
            let defaultHaveAtHome: Bool
            if ingredient.inPantry, let onHand = ingredient.pantryQuantity, onHand > 0 {
                let neededAfterStock = rawQty - onHand
                if neededAfterStock <= 0.001 {
                    effectiveRawQty = rawQty
                    defaultHaveAtHome = true
                } else {
                    effectiveRawQty = neededAfterStock
                    defaultHaveAtHome = false
                }
            } else {
                effectiveRawQty = rawQty
                defaultHaveAtHome = ingredient.inPantry || ingredient.isMinorSeasoning
            }

            let roundedQty = ingredient.marketUnit.roundForMarket(effectiveRawQty)
            let resolvedHaveAtHome: Bool = {
                if ingredient.inPantry, let onHand = ingredient.pantryQuantity, onHand > 0 {
                    return defaultHaveAtHome
                }
                return prev?.haveAtHome ?? defaultHaveAtHome
            }()

            return GroceryLine(
                ingredientID: ingredient.id,
                ingredientName: ingredient.name,
                category: ingredient.category,
                marketUnit: ingredient.marketUnit,
                rawQuantity: effectiveRawQty,
                roundedQuantity: roundedQty,
                unitPriceNaira: ingredient.unitPriceNaira,
                haveAtHome: resolvedHaveAtHome,
                isBought: prev?.isBought ?? false,
                actualPaidNaira: prev?.actualPaidNaira,
                mealCount: mealCounts[ingredientID] ?? 1
            )
        }

        return lines.sorted { a, b in
            let order = IngredientCategory.allCases
            let aIdx = order.firstIndex(of: a.category) ?? 0
            let bIdx = order.firstIndex(of: b.category) ?? 0
            if aIdx != bIdx { return aIdx < bIdx }
            return a.ingredientName < b.ingredientName
        }
    }

    static func summarize(_ lines: [GroceryLine]) -> TotalsSummary {
        var estimatedActive = 0.0
        var stockUpEstimated = 0.0
        var freshEstimated = 0.0
        var pantrySaved = 0.0
        var actualSpent = 0.0
        var remainingToBuy = 0.0
        var remainingStockUp = 0.0
        var remainingFresh = 0.0
        var unpricedActive = 0
        var boughtCount = 0
        var toBuyCount = 0

        for line in lines {
            let lineEst = line.estimatedLineTotal?.doubleValue ?? 0
            if line.haveAtHome {
                pantrySaved += lineEst
                continue
            }
            toBuyCount += 1
            if line.needsPrice {
                unpricedActive += 1
            } else {
                estimatedActive += lineEst
                if line.isPerishable {
                    freshEstimated += lineEst
                } else {
                    stockUpEstimated += lineEst
                }
            }

            if line.isBought {
                boughtCount += 1
                actualSpent += line.effectiveSpend.doubleValue
            } else if !line.needsPrice {
                remainingToBuy += lineEst
                if line.isPerishable {
                    remainingFresh += lineEst
                } else {
                    remainingStockUp += lineEst
                }
            }
        }

        return TotalsSummary(
            estimatedActiveTotal: Decimal(estimatedActive.rounded()),
            stockUpEstimatedTotal: Decimal(stockUpEstimated.rounded()),
            freshEstimatedTotal: Decimal(freshEstimated.rounded()),
            pantrySavedTotal: Decimal(pantrySaved.rounded()),
            actualSpentTotal: Decimal(actualSpent.rounded()),
            remainingEstimatedToBuy: Decimal(remainingToBuy.rounded()),
            remainingStockUpToBuy: Decimal(remainingStockUp.rounded()),
            remainingFreshToBuy: Decimal(remainingFresh.rounded()),
            unpricedActiveCount: unpricedActive,
            boughtCount: boughtCount,
            totalToBuyCount: toBuyCount
        )
    }

    /// Plain-text shopping list formatted cleanly for WhatsApp / SMS sharing.
    static func exportText(plan: BudgetPlan) -> String {
        var out: [String] = []
        out.append("FoodMood Market List — \(plan.displayTitle)")
        out.append("Duration: \(plan.input.durationDays) days • Household: \(plan.input.householdSize) • Mode: \(plan.input.spendMode.title)")
        out.append("Food Budget: \(NairaFormat.string(from: plan.spendableFoodBudget))")
        out.append("")

        let toBuy = plan.groceryLines.filter { !$0.haveAtHome }
        let grouped = Dictionary(grouping: toBuy, by: \.category)

        for category in IngredientCategory.allCases {
            guard let items = grouped[category], !items.isEmpty else { continue }
            out.append("— \(category.title) —")
            for item in items {
                let mark = item.isBought ? "[x]" : "[ ]"
                let qty = item.marketUnit.display(for: item.roundedQuantity)
                let priceText: String
                if let est = item.estimatedLineTotal {
                    priceText = NairaFormat.string(from: est)
                } else {
                    priceText = "Price not set"
                }
                out.append("\(mark) \(item.ingredientName) — \(qty) (\(priceText))")
            }
            out.append("")
        }

        let summary = summarize(plan.groceryLines)
        if summary.unpricedActiveCount > 0 {
            out.append("Known total: \(NairaFormat.string(from: summary.estimatedActiveTotal)) (\(summary.unpricedActiveCount) items unpriced)")
        } else {
            out.append("Estimated total: \(NairaFormat.string(from: summary.estimatedActiveTotal))")
        }
        if summary.pantrySavedTotal > 0 {
            out.append("Saved from pantry: \(NairaFormat.string(from: summary.pantrySavedTotal))")
        }
        return out.joined(separator: "\n")
    }
}
