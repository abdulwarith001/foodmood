import Foundation

/// Deterministic seeded PRNG for reproducible tests and fresh shuffles in the UI.
struct SeededRandomGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        self.state = seed == 0 ? 0x9E3779B97F4A7C15 : seed
    }

    mutating func next() -> UInt64 {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return state
    }
}

/// Pure deterministic meal-plan generator that creates varied Nigerian menus,
/// respects exclusions/slots/modes, groups batch cooks, and minimizes food waste.
struct MealPlannerEngine {

    static func generatePlan(
        input: PlanInput,
        catalog: [Meal],
        ingredients: [Ingredient],
        foodBudgetNaira: Decimal? = nil,
        recentMealIDs: Set<String> = [],
        existingLockedMeals: [PlannedMeal] = [],
        seed: UInt64 = UInt64.random(in: 1...UInt64.max),
        calendar: Calendar = .current
    ) -> [PlannedMeal] {
        var rng = SeededRandomGenerator(seed: seed)
        let ingredientsByID = Dictionary(uniqueKeysWithValues: ingredients.map { ($0.id, $0) })

        // Filter catalog by user boundaries (food families + core exclusions; optional flavorings are skipped).
        let boundaryFiltered = catalog.filter { meal in
            guard input.enabledCategories.contains(meal.category) else { return false }
            return !meal.isBlocked(by: input.excludedIngredientIDs)
        }
        guard !boundaryFiltered.isEmpty else { return [] }

        let lockedByKey = Dictionary(
            uniqueKeysWithValues: existingLockedMeals.filter(\.isLocked).map { ("\($0.dayIndex)_\($0.slot.rawValue)", $0) }
        )

        var schedule: [PlannedMeal] = []
        var lastDayUsedByMeal: [String: Int] = [:]
        var lastDayUsedByGroup: [String: Int] = [:]
        var lastGroupBySlot: [MealSlot: (day: Int, group: String)] = [:]
        var lastSlotDayByGroup: [String: Int] = [:]
        var groupsUsedToday: Set<String> = []
        var lastCategoryUsed: MealCategory?
        var weeklyAnchorIngredients: Set<String> = []
        var activeBatchGroups: [String: (firstDay: Int, usesLeft: Int)] = [:]

        let startOfDay = calendar.startOfDay(for: input.startDate)

        // Precompute realistic target cost per scheduled meal for real budget-gating.
        var totalSlots = 0
        for dayIndex in 0..<input.durationDays {
            if let date = calendar.date(byAdding: .day, value: dayIndex, to: startOfDay) {
                totalSlots += input.activeSlots(for: date, calendar: calendar).count
            }
        }
        let targetCostPerMeal: Double? = {
            guard let budget = foodBudgetNaira, budget > 0, totalSlots > 0 else { return nil }
            return budget.doubleValue / Double(totalSlots)
        }()

        for dayIndex in 0..<input.durationDays {
            guard let date = calendar.date(byAdding: .day, value: dayIndex, to: startOfDay) else { continue }
            groupsUsedToday.removeAll()
            // Reset perishable anchor memory at the start of each new week.
            if dayIndex % 7 == 0 {
                weeklyAnchorIngredients.removeAll()
            }

            // Realistic batch-cook expiration:
            // - Beans pot: max 1 day (cook at night -> eat next morning, never 24–72h later!)
            // - Stews & soups (tomato stew, egusi, efo riro, ogbono, okra, ewedu): up to 3 days.
            activeBatchGroups = activeBatchGroups.filter { group, info in
                let maxAge = (group == "beansPot") ? 1 : 3
                return info.usesLeft > 0 && (dayIndex - info.firstDay) <= maxAge
            }

            let activeSlots = input.activeSlots(for: date, calendar: calendar)
            for slot in activeSlots {
                let lockKey = "\(dayIndex)_\(slot.rawValue)"
                if let locked = lockedByKey[lockKey] {
                    schedule.append(locked)
                    if let meal = catalog.first(where: { $0.id == locked.mealID }) {
                        lastDayUsedByMeal[meal.id] = dayIndex
                        lastDayUsedByGroup[meal.varietyGroup] = dayIndex
                        lastGroupBySlot[slot] = (dayIndex, meal.varietyGroup)
                        lastSlotDayByGroup["\(slot.rawValue)_\(meal.varietyGroup)"] = dayIndex
                        groupsUsedToday.insert(meal.varietyGroup)
                        lastCategoryUsed = meal.category
                        registerAnchors(from: meal, into: &weeklyAnchorIngredients)
                    }
                    continue
                }

                let slotEligible = boundaryFiltered.filter { $0.allowedSlots.contains(slot) }
                // Only hard-restrict by tier when we have NO budget figure yet.
                // When we know real prices & budget, let budget-gating decide affordability so Conservative
                // with a generous budget still enjoys fun, varied dishes!
                let tierEligible = boundaryFiltered.filter {
                    $0.allowedSlots.contains(slot) && $0.minimumTier.tierRank <= input.spendMode.tierRank
                }
                var baseCandidates: [Meal] = {
                    if targetCostPerMeal != nil {
                        return !slotEligible.isEmpty ? slotEligible : boundaryFiltered
                    }
                    return !tierEligible.isEmpty ? tierEligible : (!slotEligible.isEmpty ? slotEligible : boundaryFiltered)
                }()

                // Realistic afternoon rule: skip heavy 40–55 min pots for casual afternoon slots.
                if slot == .afternoon && input.preferQuickOrBuyOutAfternoon {
                    let lightOrQuick = baseCandidates.filter { $0.cookingEffort != .heavy }
                    if !lightOrQuick.isEmpty {
                        baseCandidates = lightOrQuick
                    }
                }

                // Enforce variety guardrails:
                // - Never repeat same varietyGroup on the same day.
                // - Avoid repeating same varietyGroup in the same slot within 4 days!
                let noSameDayDuplicate = baseCandidates.filter { !groupsUsedToday.contains($0.varietyGroup) }
                let poolAfterDay = !noSameDayDuplicate.isEmpty ? noSameDayDuplicate : baseCandidates
                let noRecentSameSlot = poolAfterDay.filter { meal in
                    guard let lastDay = lastSlotDayByGroup["\(slot.rawValue)_\(meal.varietyGroup)"] else { return true }
                    return (dayIndex - lastDay) >= 4
                }
                let noConsecutiveSameSlot = poolAfterDay.filter { meal in
                    guard let prev = lastGroupBySlot[slot], (dayIndex - prev.day) <= 1 else { return true }
                    return meal.varietyGroup != prev.group
                }
                let varietyFiltered = !noRecentSameSlot.isEmpty
                    ? noRecentSameSlot
                    : (!noConsecutiveSameSlot.isEmpty ? noConsecutiveSameSlot : poolAfterDay)

                // Budget-gate meals using real known costs when a food budget is provided.
                let candidates: [Meal] = {
                    guard let target = targetCostPerMeal else { return varietyFiltered }
                    let ceiling = target * 1.25
                    let affordable = varietyFiltered.filter { meal in
                        let costInfo = meal.estimatedCost(for: input.householdSize, ingredientsByID: ingredientsByID, excludedIngredientIDs: input.excludedIngredientIDs)
                        return costInfo.knownCost.doubleValue <= ceiling
                    }
                    if !affordable.isEmpty {
                        return affordable
                    }
                    let sortedByKnown = varietyFiltered.sorted { a, b in
                        let ac = a.estimatedCost(for: input.householdSize, ingredientsByID: ingredientsByID, excludedIngredientIDs: input.excludedIngredientIDs).knownCost
                        let bc = b.estimatedCost(for: input.householdSize, ingredientsByID: ingredientsByID, excludedIngredientIDs: input.excludedIngredientIDs).knownCost
                        return ac < bc
                    }
                    return Array(sortedByKnown.prefix(max(2, sortedByKnown.count / 3)))
                }()

                let cooldown = input.varietyPreference.cooldownDays
                let chosen = chooseMeal(
                    from: candidates,
                    slot: slot,
                    dayIndex: dayIndex,
                    cooldownDays: cooldown,
                    spendMode: input.spendMode,
                    variety: input.varietyPreference,
                    useBatchCooking: input.useBatchCooking,
                    householdSize: input.householdSize,
                    targetCostPerMeal: targetCostPerMeal,
                    lastDayUsedByMeal: lastDayUsedByMeal,
                    lastDayUsedByGroup: lastDayUsedByGroup,
                    lastGroupBySlot: lastGroupBySlot,
                    groupsUsedToday: groupsUsedToday,
                    lastCategoryUsed: lastCategoryUsed,
                    recentPlanMealIDs: recentMealIDs,
                    weeklyAnchors: weeklyAnchorIngredients,
                    activeBatchGroups: activeBatchGroups,
                    excludedIngredientIDs: input.excludedIngredientIDs,
                    ingredientsByID: ingredientsByID,
                    rng: &rng
                )

                // Decide Cook vs. Buy Outside based on real pricing + afternoon effort.
                var isEatOut = false
                var reservedEatOutCost: Decimal?
                var batchNote: String?

                // Decide Cook vs. Buy Outside:
                // - Always allow auto Eat-Out for busy afternoon slots when `preferQuickOrBuyOutAfternoon` is ON.
                // - Only auto Eat-Out morning/night if cooking exceeds BOTH `eatOutTotal` AND your realistic `targetCostPerMeal`
                //   (so generous budgets still get fun home-cooked dinners instead of turning everything into Eat out!).
                if let eatOutPerPerson = input.eatOutCostNaira, eatOutPerPerson > 0 {
                    let eatOutTotal = Decimal((eatOutPerPerson.doubleValue * Double(input.householdSize)).rounded())
                    let cookCost = chosen.estimatedCost(for: input.householdSize, ingredientsByID: ingredientsByID, excludedIngredientIDs: input.excludedIngredientIDs)
                    let exceedsTarget = targetCostPerMeal.map { cookCost.knownCost.doubleValue > ($0 * 1.15) } ?? true
                    let cookingIsMoreExpensive = cookCost.knownCost > eatOutTotal && exceedsTarget
                    let afternoonBuyOut = (slot == .afternoon && input.preferQuickOrBuyOutAfternoon && chosen.cookingEffort != .noCook && chosen.cookingEffort != .quick)

                    if cookingIsMoreExpensive {
                        isEatOut = true
                        reservedEatOutCost = eatOutTotal
                        batchNote = "Cheaper to buy out (cook ≈ \(NairaFormat.string(from: cookCost.knownCost)))"
                    } else if afternoonBuyOut {
                        isEatOut = true
                        reservedEatOutCost = eatOutTotal
                        batchNote = "Quick buy outside"
                    }
                }

                if !isEatOut && input.useBatchCooking, let group = chosen.batchGroup {
                    if let existing = activeBatchGroups[group] {
                        // Beans pot reuse only applies next morning after cooking at night.
                        let validReuse = group != "beansPot" || (dayIndex == existing.firstDay + 1 && slot == .morning)
                        if validReuse {
                            let dayName = shortDayName(offsetFromStart: existing.firstDay, startDate: startOfDay, calendar: calendar)
                            batchNote = "Reuses \(dayName) \(batchDisplayName(for: group))"
                            activeBatchGroups[group] = (existing.firstDay, existing.usesLeft - 1)
                        }
                    } else {
                        // Only announce a beans batch cook when cooked in the evening (so next morning can reuse it).
                        if group != "beansPot" || slot == .night {
                            batchNote = "Batch cook \(batchDisplayName(for: group))"
                            let maxReuses = (group == "beansPot") ? 1 : (input.varietyPreference == .simple ? 3 : 2)
                            activeBatchGroups[group] = (dayIndex, maxReuses)
                        }
                    }
                }

                schedule.append(
                    PlannedMeal(
                        dayIndex: dayIndex,
                        date: date,
                        slot: slot,
                        mealID: chosen.id,
                        isLocked: false,
                        batchNote: batchNote,
                        isEatOut: isEatOut,
                        eatOutCostNaira: reservedEatOutCost
                    )
                )

                lastDayUsedByMeal[chosen.id] = dayIndex
                lastDayUsedByGroup[chosen.varietyGroup] = dayIndex
                lastGroupBySlot[slot] = (dayIndex, chosen.varietyGroup)
                lastSlotDayByGroup["\(slot.rawValue)_\(chosen.varietyGroup)"] = dayIndex
                groupsUsedToday.insert(chosen.varietyGroup)
                lastCategoryUsed = chosen.category
                if !isEatOut {
                    registerAnchors(from: chosen, into: &weeklyAnchorIngredients)
                }
            }
        }

        return schedule
    }

    /// Returns ranked alternative meals for swapping out a specific slot.
    static func alternativeMeals(
        for target: PlannedMeal,
        input: PlanInput,
        catalog: [Meal],
        ingredients: [Ingredient]
    ) -> [Meal] {
        let ingredientsByID = Dictionary(uniqueKeysWithValues: ingredients.map { ($0.id, $0) })

        let filtered = catalog.filter { meal in
            guard meal.id != target.mealID else { return false }
            return !meal.isBlocked(by: input.excludedIngredientIDs)
        }

        return filtered.sorted { a, b in
            let aSlotMatch = a.allowedSlots.contains(target.slot) ? 1 : 0
            let bSlotMatch = b.allowedSlots.contains(target.slot) ? 1 : 0
            if aSlotMatch != bSlotMatch { return aSlotMatch > bSlotMatch }

            let aCatMatch = input.enabledCategories.contains(a.category) ? 1 : 0
            let bCatMatch = input.enabledCategories.contains(b.category) ? 1 : 0
            if aCatMatch != bCatMatch { return aCatMatch > bCatMatch }

            let aTierFit = a.minimumTier.tierRank <= input.spendMode.tierRank ? 1 : 0
            let bTierFit = b.minimumTier.tierRank <= input.spendMode.tierRank ? 1 : 0
            if aTierFit != bTierFit { return aTierFit > bTierFit }

            // If priced, sort lower-cost first in conservative mode.
            if input.spendMode == .conservative {
                let aCost = a.estimatedCost(for: input.householdSize, ingredientsByID: ingredientsByID, excludedIngredientIDs: input.excludedIngredientIDs)
                let bCost = b.estimatedCost(for: input.householdSize, ingredientsByID: ingredientsByID, excludedIngredientIDs: input.excludedIngredientIDs)
                if aCost.missingIngredientIDs.isEmpty && bCost.missingIngredientIDs.isEmpty && aCost.knownCost != bCost.knownCost {
                    return aCost.knownCost < bCost.knownCost
                }
            }

            return a.name < b.name
        }
    }

    // MARK: - Private Scoring Helpers

    private static func chooseMeal(
        from candidates: [Meal],
        slot: MealSlot,
        dayIndex: Int,
        cooldownDays: Int,
        spendMode: SpendMode,
        variety: VarietyPreference,
        useBatchCooking: Bool,
        householdSize: Int,
        targetCostPerMeal: Double?,
        lastDayUsedByMeal: [String: Int],
        lastDayUsedByGroup: [String: Int],
        lastGroupBySlot: [MealSlot: (day: Int, group: String)],
        groupsUsedToday: Set<String>,
        lastCategoryUsed: MealCategory?,
        recentPlanMealIDs: Set<String>,
        weeklyAnchors: Set<String>,
        activeBatchGroups: [String: (firstDay: Int, usesLeft: Int)],
        excludedIngredientIDs: Set<String>,
        ingredientsByID: [String: Ingredient],
        rng: inout SeededRandomGenerator
    ) -> Meal {
        // Compute known meal costs for genuine budget weighting (works even with partial pricing!).
        let costPairs = candidates.compactMap { meal -> (String, Double)? in
            let res = meal.estimatedCost(for: householdSize, ingredientsByID: ingredientsByID, excludedIngredientIDs: excludedIngredientIDs)
            guard res.knownCost > 0 else { return nil }
            return (meal.id, res.knownCost.doubleValue)
        }
        let averageKnownCost: Double? = costPairs.isEmpty
            ? nil
            : costPairs.reduce(0.0) { $0 + $1.1 } / Double(costPairs.count)
        let knownCostByID = Dictionary(uniqueKeysWithValues: costPairs)

        // Score every candidate deterministically, then pick weighted random among top options.
        let scored = candidates.map { meal -> (Meal, Double) in
            var score = 10.0

            // 1. Cooldown against repeating the exact same meal too soon.
            if let lastDay = lastDayUsedByMeal[meal.id] {
                let gap = dayIndex - lastDay
                if gap == 0 {
                    score -= 100.0
                } else if gap < cooldownDays {
                    score -= Double(cooldownDays - gap) * 6.0
                }
            } else {
                // Boost meals not used yet in this plan for genuine discovery!
                score += (variety == .adventurous ? 8.0 : 4.5)
            }

            // 2. Hard variety guardrails against same-day & consecutive-day family repeats.
            if groupsUsedToday.contains(meal.varietyGroup) {
                score -= 80.0
            }
            if let prevSlot = lastGroupBySlot[slot], prevSlot.group == meal.varietyGroup, (dayIndex - prevSlot.day) <= 1 {
                score -= 60.0
            }
            if let lastGroupDay = lastDayUsedByGroup[meal.varietyGroup] {
                let gap = dayIndex - lastGroupDay
                if gap <= 1 {
                    score -= 10.0
                }
            }
            if let lastCat = lastCategoryUsed, meal.category == lastCat {
                score -= (variety == .simple ? 2.0 : 5.5)
            }

            // 3. Mild cross-month freshness boost against prior plan history.
            if !recentPlanMealIDs.contains(meal.id) {
                score += 2.0
            }

            // 4. Batch-cook reuse bonus (beans pot ONLY next morning after night cook!).
            if useBatchCooking, let group = meal.batchGroup, let batch = activeBatchGroups[group] {
                if group == "beansPot" {
                    if dayIndex == batch.firstDay + 1 && slot == .morning {
                        score += 5.0
                    }
                } else {
                    score += (variety == .simple ? 6.0 : 3.5)
                }
            }

            // 5. Gentle pantry-anchor affinity (capped small so it never spams one food like akara).
            let anchorHits = meal.ingredients.filter { weeklyAnchors.contains($0.ingredientID) }.count
            if anchorHits > 0 {
                score += min(Double(anchorHits) * 0.8, 1.6)
            }

            // 6. Mode & real-price weighting.
            switch spendMode {
            case .conservative:
                if meal.minimumTier == .conservative { score += 3.0 }
                if let avg = averageKnownCost, let cost = knownCostByID[meal.id], avg > 0 {
                    score += ((avg - cost) / avg) * 5.0
                }
            case .balanced:
                if meal.minimumTier == .balanced { score += 1.5 }
                if let target = targetCostPerMeal, let cost = knownCostByID[meal.id], target > 0 {
                    // Reward staying comfortably under target per-meal cost.
                    score += max(-4.0, min(3.0, ((target - cost) / target) * 3.0))
                }
            case .lavish:
                if meal.minimumTier == .lavish { score += 3.5 }
                else if meal.minimumTier == .balanced { score += 1.5 }
            }

            // Tiny deterministic jitter so two meals with equal score rotate naturally.
            let jitter = Double(rng.next() % 1000) / 1000.0 * 2.5
            score += jitter

            return (meal, score)
        }
        .sorted { $0.1 > $1.1 }

        // Select from top 3 candidates when close to preserve variety without losing rules.
        let topSlice = Array(scored.prefix(min(3, scored.count)))
        if let best = topSlice.first, topSlice.count > 1 {
            let weights = topSlice.map { max(0.25, $0.1 - best.1 + 3.5) }
            let total = weights.reduce(0, +)
            let pick = Double(rng.next() % 10_000) / 10_000.0 * total
            var running = 0.0
            for (index, weight) in weights.enumerated() {
                running += weight
                if pick <= running {
                    return topSlice[index].0
                }
            }
        }
        return scored[0].0
    }

    private static let perishableAnchors: Set<String> = [
        "plantain", "yam", "sweet_potato", "irish_potato", "bread", "banana", "efo_leaf"
    ]

    private static func registerAnchors(from meal: Meal, into anchors: inout Set<String>) {
        for item in meal.ingredients where perishableAnchors.contains(item.ingredientID) {
            anchors.insert(item.ingredientID)
        }
    }

    static func batchDisplayName(for group: String) -> String {
        switch group {
        case "tomatoStew": return "Tomato Stew"
        case "egusiSoup": return "Egusi Soup"
        case "eweduSoup": return "Ewedu"
        case "efoRiro": return "Efo Riro"
        case "ogbonoSoup": return "Ogbono Soup"
        case "okraSoup": return "Okra Soup"
        case "beansPot": return "Beans Pot"
        case "pepperSoup": return "Pepper Soup"
        default: return group
        }
    }

    private static func shortDayName(offsetFromStart: Int, startDate: Date, calendar: Calendar) -> String {
        guard let date = calendar.date(byAdding: .day, value: offsetFromStart, to: startDate) else {
            return "Day \(offsetFromStart + 1)"
        }
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE"
        return formatter.string(from: date)
    }
}
