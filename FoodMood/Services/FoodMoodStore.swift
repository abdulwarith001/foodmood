import Foundation
import SwiftUI

/// Persisted root snapshot stored atomically as JSON (mirrors Clippy's ClipStore pattern).
struct FoodMoodSnapshot: Codable {
    var schemaVersion: Int = 2
    var ingredients: [Ingredient]
    var meals: [Meal]
    var bills: [BillItem]
    var activePlanID: UUID?
    var plans: [BudgetPlan]
    var tasteProfile: UserTasteProfile

    init(
        schemaVersion: Int = 2,
        ingredients: [Ingredient],
        meals: [Meal],
        bills: [BillItem],
        activePlanID: UUID? = nil,
        plans: [BudgetPlan] = [],
        tasteProfile: UserTasteProfile = UserTasteProfile()
    ) {
        self.schemaVersion = schemaVersion
        self.ingredients = ingredients
        self.meals = meals
        self.bills = bills
        self.activePlanID = activePlanID
        self.plans = plans
        self.tasteProfile = tasteProfile
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion = try c.decodeIfPresent(Int.self, forKey: .schemaVersion) ?? 1
        ingredients = try c.decodeIfPresent([Ingredient].self, forKey: .ingredients) ?? []
        meals = try c.decodeIfPresent([Meal].self, forKey: .meals) ?? []
        bills = try c.decodeIfPresent([BillItem].self, forKey: .bills) ?? []
        activePlanID = try c.decodeIfPresent(UUID.self, forKey: .activePlanID)
        plans = try c.decodeIfPresent([BudgetPlan].self, forKey: .plans) ?? []
        tasteProfile = try c.decodeIfPresent(UserTasteProfile.self, forKey: .tasteProfile) ?? UserTasteProfile()
    }
}

@MainActor
final class FoodMoodStore: ObservableObject {
    @Published private(set) var ingredients: [Ingredient]
    @Published private(set) var meals: [Meal]
    @Published private(set) var bills: [BillItem]
    @Published private(set) var plans: [BudgetPlan]
    @Published private(set) var activePlanID: UUID?
    @Published private(set) var tasteProfile: UserTasteProfile
    @Published var lastPersistenceError: String?

    private let fileURL: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    init(fileURL: URL? = nil) {
        let resolvedURL = fileURL ?? Self.defaultStoreURL()
        self.fileURL = resolvedURL

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        self.encoder = encoder

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        self.decoder = decoder

        // Start cleanly from curated Nigerian seed (all prices nil, zero fabricated data).
        var loadedIngredients = NigerianCatalogSeed.ingredients
        var loadedMeals = NigerianCatalogSeed.meals
        var loadedBills: [BillItem] = []
        var loadedPlans: [BudgetPlan] = []
        var loadedActiveID: UUID?
        var loadedTasteProfile = UserTasteProfile()
        var loadError: String?

        if FileManager.default.fileExists(atPath: resolvedURL.path) {
            do {
                let data = try Data(contentsOf: resolvedURL)
                let snapshot = try decoder.decode(FoodMoodSnapshot.self, from: data)
                loadedIngredients = Self.mergeIngredients(seed: NigerianCatalogSeed.ingredients, saved: snapshot.ingredients)
                loadedMeals = Self.mergeMeals(seed: NigerianCatalogSeed.meals, saved: snapshot.meals)
                loadedBills = snapshot.bills
                loadedPlans = snapshot.plans
                loadedActiveID = snapshot.activePlanID
                loadedTasteProfile = snapshot.tasteProfile
            } catch {
                loadError = "Could not load saved data: \(error.localizedDescription)"
            }
        }

        self.ingredients = loadedIngredients
        self.meals = loadedMeals
        self.bills = loadedBills
        self.plans = loadedPlans
        self.activePlanID = loadedActiveID
        self.tasteProfile = loadedTasteProfile
        self.lastPersistenceError = loadError
    }

    func updateTasteProfile(_ profile: UserTasteProfile) {
        tasteProfile = profile
        persist()
    }

    // MARK: - Computed Helpers

    var activePlan: BudgetPlan? {
        guard let id = activePlanID else { return plans.first }
        return plans.first { $0.id == id }
    }

    var ingredientsByID: [String: Ingredient] {
        Dictionary(uniqueKeysWithValues: ingredients.map { ($0.id, $0) })
    }

    var mealsByID: [String: Meal] {
        Dictionary(uniqueKeysWithValues: meals.map { ($0.id, $0) })
    }

    var activeTruthCheck: TruthCheckResult? {
        guard let plan = activePlan else { return nil }
        let deduction = BudgetEngine.totalBillsDeduction(
            bills: bills,
            includedBillIDs: plan.input.includedBillIDs,
            durationDays: plan.input.durationDays
        )
        return BudgetEngine.truthCheck(
            input: plan.input,
            groceryLines: plan.groceryLines,
            billsDeduction: deduction,
            eatOutAllowance: plan.totalEatOutAllowance
        )
    }

    var activeIngredients: [Ingredient] {
        ingredients.filter { !$0.isExcluded }
    }

    var excludedIngredientIDs: Set<String> {
        Set(ingredients.filter(\.isExcluded).map(\.id))
    }

    var pricedIngredientCount: Int {
        activeIngredients.filter(\.isReadyForPlanning).count
    }

    var priceReadinessRatio: Double {
        let active = activeIngredients
        guard !active.isEmpty else { return 0 }
        return Double(pricedIngredientCount) / Double(active.count)
    }

    var minimumRequiredPricedCount: Int {
        Int(ceil(Double(activeIngredients.count) * FoodMoodTheme.minimumPriceReadinessRatio))
    }

    /// True once the user has handled (priced OR marked already at home) at least 80% of active items.
    var isReadyToPlan: Bool {
        !activeIngredients.isEmpty && pricedIngredientCount >= minimumRequiredPricedCount
    }

    var remainingPricesToUnlockPlan: Int {
        max(0, minimumRequiredPricedCount - pricedIngredientCount)
    }

    var recentMealIDs: Set<String> {
        guard let previous = plans.dropFirst().first else { return [] }
        return Set(previous.plannedMeals.map(\.mealID))
    }

    // MARK: - Plan Lifecycle

    @discardableResult
    func createAndActivatePlan(from input: PlanInput, seed: UInt64 = UInt64.random(in: 1...UInt64.max)) -> BudgetPlan {
        var effectiveInput = input
        effectiveInput.excludedIngredientIDs.formUnion(excludedIngredientIDs)
        let deduction = BudgetEngine.totalBillsDeduction(
            bills: bills,
            includedBillIDs: effectiveInput.includedBillIDs,
            durationDays: effectiveInput.durationDays
        )
        let foodBudget = BudgetEngine.spendableFoodBudget(
            totalBudget: effectiveInput.totalBudgetNaira,
            billsDeduction: deduction
        )
        let scheduled = MealPlannerEngine.generatePlan(
            input: effectiveInput,
            catalog: meals,
            ingredients: ingredients,
            foodBudgetNaira: foodBudget,
            recentMealIDs: recentMealIDs,
            seed: seed
        )
        let lines = GroceryAggregator.aggregate(
            plannedMeals: scheduled,
            householdSize: effectiveInput.householdSize,
            catalog: meals,
            ingredients: ingredients,
            excludedIngredientIDs: effectiveInput.excludedIngredientIDs
        )
        let plan = BudgetPlan(
            input: effectiveInput,
            plannedMeals: scheduled,
            groceryLines: lines,
            totalBillsDeduction: deduction
        )
        plans.insert(plan, at: 0)
        activePlanID = plan.id
        persist()
        return plan
    }

    /// Applies a Groq-curated meal schedule & optional scheduled Stew/Soup pots after strictly validating EVERY `mealID`.
    /// When `replacingPlanID` is provided, updates that plan in place instead of creating a duplicate in Past Plans.
    @discardableResult
    func applyGroqCuratedPlan(
        input: PlanInput,
        curatedSlots: [GroqPlannedSlot],
        curatedDays: Int,
        scheduledPots: [ScheduledPot] = [],
        replacingPlanID: UUID? = nil,
        calendar: Calendar = .current
    ) -> BudgetPlan {
        var effectiveInput = input
        effectiveInput.excludedIngredientIDs.formUnion(excludedIngredientIDs)
        let validMeals = mealsByID
        let validPotIDs = Set(scheduledPots.map(\.id))
        let startOfDay = calendar.startOfDay(for: effectiveInput.startDate)
        let cycleLength = max(1, curatedDays)

        var templateByDaySlot: [String: GroqPlannedSlot] = [:]
        for item in curatedSlots {
            let isValidEatOut = item.isEatOut == true
            let isValidMeal = item.mealID.flatMap { validMeals[$0] } != nil
            guard isValidEatOut || isValidMeal else { continue }
            guard let slot = MealSlot(rawValue: item.slot.lowercased()),
                  item.dayIndex >= 0, item.dayIndex < cycleLength else { continue }
            templateByDaySlot["\(item.dayIndex)_\(slot.rawValue)"] = item
        }

        let deduction = BudgetEngine.totalBillsDeduction(
            bills: bills,
            includedBillIDs: effectiveInput.includedBillIDs,
            durationDays: effectiveInput.durationDays
        )
        let foodBudget = BudgetEngine.spendableFoodBudget(
            totalBudget: effectiveInput.totalBudgetNaira,
            billsDeduction: deduction
        )
        let allowedCatalog = meals.filter { !tasteProfile.dislikedMealIDs.contains($0.id) }
        let fallbackSchedule = MealPlannerEngine.generatePlan(
            input: effectiveInput,
            catalog: allowedCatalog.isEmpty ? meals : allowedCatalog,
            ingredients: ingredients,
            foodBudgetNaira: foodBudget
        )
        let fallbackByKey = Dictionary(uniqueKeysWithValues: fallbackSchedule.map { ("\($0.dayIndex)_\($0.slot.rawValue)", $0) })

        var finalSchedule: [PlannedMeal] = []
        for dayIndex in 0..<effectiveInput.durationDays {
            guard let date = calendar.date(byAdding: .day, value: dayIndex, to: startOfDay) else { continue }
            let templateDay = dayIndex % cycleLength
            for slot in effectiveInput.activeSlots(for: date, calendar: calendar) {
                if let aiSlot = templateByDaySlot["\(templateDay)_\(slot.rawValue)"] {
                    let isEatOut = aiSlot.isEatOut ?? false
                    if isEatOut {
                        let eatOutCost: Decimal? = {
                            guard let perPerson = effectiveInput.eatOutCostNaira, perPerson > 0 else { return nil }
                            return Decimal((perPerson.doubleValue * Double(effectiveInput.householdSize)).rounded())
                        }()
                        finalSchedule.append(
                            PlannedMeal(
                                dayIndex: dayIndex,
                                date: date,
                                slot: slot,
                                mealID: aiSlot.mealID ?? "eat_out",
                                isLocked: false,
                                batchNote: aiSlot.reason,
                                isEatOut: true,
                                eatOutCostNaira: eatOutCost,
                                potID: nil
                            )
                        )
                    } else if let mid = aiSlot.mealID,
                              let candidateMeal = validMeals[mid],
                              !candidateMeal.isBlocked(by: effectiveInput.excludedIngredientIDs) {
                        let linkedPotID: String? = {
                            guard let pid = aiSlot.potID, validPotIDs.contains(pid) else { return nil }
                            return pid
                        }()
                        finalSchedule.append(
                            PlannedMeal(
                                dayIndex: dayIndex,
                                date: date,
                                slot: slot,
                                mealID: mid,
                                isLocked: false,
                                batchNote: aiSlot.reason,
                                isEatOut: false,
                                eatOutCostNaira: nil,
                                potID: linkedPotID
                            )
                        )
                    } else if let fb = fallbackByKey["\(dayIndex)_\(slot.rawValue)"] {
                        finalSchedule.append(fb)
                    }
                } else if let fb = fallbackByKey["\(dayIndex)_\(slot.rawValue)"] {
                    finalSchedule.append(fb)
                }
            }
        }

        let lines = GroceryAggregator.aggregate(
            plannedMeals: finalSchedule,
            householdSize: effectiveInput.householdSize,
            catalog: meals,
            ingredients: ingredients,
            excludedIngredientIDs: effectiveInput.excludedIngredientIDs,
            scheduledPots: scheduledPots
        )
        if let replaceID = replacingPlanID, let idx = plans.firstIndex(where: { $0.id == replaceID }) {
            plans[idx].input = effectiveInput
            plans[idx].plannedMeals = finalSchedule
            plans[idx].scheduledPots = scheduledPots
            plans[idx].groceryLines = lines
            plans[idx].totalBillsDeduction = deduction
            plans[idx].updatedAt = Date()
            activePlanID = replaceID
            persist()
            return plans[idx]
        }

        let plan = BudgetPlan(
            input: effectiveInput,
            plannedMeals: finalSchedule,
            scheduledPots: scheduledPots,
            groceryLines: lines,
            totalBillsDeduction: deduction
        )
        plans.insert(plan, at: 0)
        activePlanID = plan.id
        persist()
        return plan
    }

    func activatePlan(_ id: UUID) {
        guard plans.contains(where: { $0.id == id }) else { return }
        activePlanID = id
        persist()
    }

    func deletePlan(_ id: UUID) {
        plans.removeAll { $0.id == id }
        if activePlanID == id {
            activePlanID = plans.first?.id
        }
        persist()
    }

    func regenerateActivePlan(keepLocked: Bool = true) {
        mutateActivePlan { plan in
            plan.input.excludedIngredientIDs.formUnion(excludedIngredientIDs)
            let deduction = BudgetEngine.totalBillsDeduction(
                bills: bills,
                includedBillIDs: plan.input.includedBillIDs,
                durationDays: plan.input.durationDays
            )
            let foodBudget = BudgetEngine.spendableFoodBudget(
                totalBudget: plan.input.totalBudgetNaira,
                billsDeduction: deduction
            )
            let locked = keepLocked ? plan.plannedMeals.filter(\.isLocked) : []
            let scheduled = MealPlannerEngine.generatePlan(
                input: plan.input,
                catalog: meals,
                ingredients: ingredients,
                foodBudgetNaira: foodBudget,
                recentMealIDs: recentMealIDs,
                existingLockedMeals: locked
            )
            plan.plannedMeals = scheduled
            plan.groceryLines = GroceryAggregator.aggregate(
                plannedMeals: scheduled,
                householdSize: plan.input.householdSize,
                catalog: meals,
                ingredients: ingredients,
                previousLines: plan.groceryLines,
                excludedIngredientIDs: plan.input.excludedIngredientIDs
            )
            plan.totalBillsDeduction = deduction
        }
    }

    func applyTruthCheckSuggestion(_ action: TruthCheckSuggestion.ActionKind) {
        mutateActivePlan { plan in
            let deduction = BudgetEngine.totalBillsDeduction(
                bills: bills,
                includedBillIDs: plan.input.includedBillIDs,
                durationDays: plan.input.durationDays
            )
            switch action {
            case .switchMode(let mode):
                plan.input.spendMode = mode
                let foodBudget = BudgetEngine.spendableFoodBudget(totalBudget: plan.input.totalBudgetNaira, billsDeduction: deduction)
                plan.plannedMeals = MealPlannerEngine.generatePlan(
                    input: plan.input,
                    catalog: meals,
                    ingredients: ingredients,
                    foodBudgetNaira: foodBudget,
                    existingLockedMeals: plan.plannedMeals.filter(\.isLocked)
                )
            case .shortenDuration(let days):
                plan.input.durationDays = max(1, days)
                let newDeduction = BudgetEngine.totalBillsDeduction(
                    bills: bills,
                    includedBillIDs: plan.input.includedBillIDs,
                    durationDays: plan.input.durationDays
                )
                let foodBudget = BudgetEngine.spendableFoodBudget(totalBudget: plan.input.totalBudgetNaira, billsDeduction: newDeduction)
                plan.plannedMeals = MealPlannerEngine.generatePlan(
                    input: plan.input,
                    catalog: meals,
                    ingredients: ingredients,
                    foodBudgetNaira: foodBudget,
                    existingLockedMeals: plan.plannedMeals.filter { $0.isLocked && $0.dayIndex < days }
                )
                plan.totalBillsDeduction = newDeduction
            case .skipAfternoonWeekdays:
                plan.input.weekdaySlots.remove(.afternoon)
                let foodBudget = BudgetEngine.spendableFoodBudget(totalBudget: plan.input.totalBudgetNaira, billsDeduction: deduction)
                plan.plannedMeals = MealPlannerEngine.generatePlan(
                    input: plan.input,
                    catalog: meals,
                    ingredients: ingredients,
                    foodBudgetNaira: foodBudget,
                    existingLockedMeals: plan.plannedMeals.filter(\.isLocked)
                )
            case .increaseBudget(let amount):
                plan.input.totalBudgetNaira += amount
            case .priceUnpricedItems:
                return
            }

            plan.groceryLines = GroceryAggregator.aggregate(
                plannedMeals: plan.plannedMeals,
                householdSize: plan.input.householdSize,
                catalog: meals,
                ingredients: ingredients,
                previousLines: plan.groceryLines,
                excludedIngredientIDs: plan.input.excludedIngredientIDs,
                scheduledPots: plan.scheduledPots
            )
        }
    }

    // MARK: - Meal Mutations

    func swapMeal(plannedMealID: UUID, to newMealID: String) {
        mutateActivePlan { plan in
            guard let idx = plan.plannedMeals.firstIndex(where: { $0.id == plannedMealID }) else { return }
            plan.plannedMeals[idx].mealID = newMealID
            plan.plannedMeals[idx].isFree = false
            plan.plannedMeals[idx].isEatOut = false
            plan.plannedMeals[idx].eatOutCostNaira = nil
            plan.plannedMeals[idx].batchNote = nil
            plan.groceryLines = GroceryAggregator.aggregate(
                plannedMeals: plan.plannedMeals,
                householdSize: plan.input.householdSize,
                catalog: meals,
                ingredients: ingredients,
                previousLines: plan.groceryLines,
                excludedIngredientIDs: plan.input.excludedIngredientIDs,
                scheduledPots: plan.scheduledPots
            )
        }
    }

    func toggleLock(plannedMealID: UUID) {
        mutateActivePlan { plan in
            guard let idx = plan.plannedMeals.firstIndex(where: { $0.id == plannedMealID }) else { return }
            plan.plannedMeals[idx].isLocked.toggle()
        }
    }

    /// Marks a scheduled meal as cooked / eaten (or unmarks it).
    func toggleMealCompleted(plannedMealID: UUID) {
        mutateActivePlan { plan in
            guard let idx = plan.plannedMeals.firstIndex(where: { $0.id == plannedMealID }) else { return }
            plan.plannedMeals[idx].isCompleted.toggle()
        }
    }

    /// Pushes a meal to the same slot tomorrow (swapping with tomorrow's slot if one exists).
    func pushMealToTomorrow(plannedMealID: UUID) {
        mutateActivePlan { plan in
            guard let idx = plan.plannedMeals.firstIndex(where: { $0.id == plannedMealID }) else { return }
            let current = plan.plannedMeals[idx]
            let nextDay = current.dayIndex + 1
            guard nextDay < plan.input.durationDays else { return }

            if let tomorrowIdx = plan.plannedMeals.firstIndex(where: { $0.dayIndex == nextDay && $0.slot == current.slot }) {
                let tomorrow = plan.plannedMeals[tomorrowIdx]
                plan.plannedMeals[tomorrowIdx].mealID = current.mealID
                plan.plannedMeals[tomorrowIdx].isEatOut = current.isEatOut
                plan.plannedMeals[tomorrowIdx].eatOutCostNaira = current.eatOutCostNaira
                plan.plannedMeals[tomorrowIdx].isFree = current.isFree
                plan.plannedMeals[tomorrowIdx].batchNote = current.batchNote
                plan.plannedMeals[tomorrowIdx].potID = current.potID
                plan.plannedMeals[tomorrowIdx].isCompleted = false

                plan.plannedMeals[idx].mealID = tomorrow.mealID
                plan.plannedMeals[idx].isEatOut = tomorrow.isEatOut
                plan.plannedMeals[idx].eatOutCostNaira = tomorrow.eatOutCostNaira
                plan.plannedMeals[idx].isFree = tomorrow.isFree
                plan.plannedMeals[idx].batchNote = tomorrow.batchNote
                plan.plannedMeals[idx].potID = tomorrow.potID
                plan.plannedMeals[idx].isCompleted = false
            } else {
                // Tomorrow didn't have this slot — mark today free and add tomorrow's slot.
                let nextDate = Calendar.current.date(byAdding: .day, value: 1, to: current.date) ?? current.date
                var moved = current
                moved.id = UUID()
                moved.dayIndex = nextDay
                moved.date = nextDate
                moved.isCompleted = false
                plan.plannedMeals.append(moved)
                plan.plannedMeals[idx].isFree = true
                plan.plannedMeals[idx].isEatOut = false
                plan.plannedMeals[idx].eatOutCostNaira = nil
                plan.plannedMeals[idx].potID = nil
                plan.plannedMeals[idx].isCompleted = false
            }

            plan.groceryLines = GroceryAggregator.aggregate(
                plannedMeals: plan.plannedMeals,
                householdSize: plan.input.householdSize,
                catalog: meals,
                ingredients: ingredients,
                previousLines: plan.groceryLines,
                excludedIngredientIDs: plan.input.excludedIngredientIDs,
                scheduledPots: plan.scheduledPots
            )
        }
    }

    /// Replaces all slots for a single day with Groq's refreshed picks and recalculates Market.
    func replaceSingleDay(dayIndex: Int, slots: [GroqPlannedSlot]) {
        mutateActivePlan { plan in
            let validMealsByID = mealsByID
            let validPotIDs = Set(plan.scheduledPots.map(\.id))
            let eatOutCost: Decimal? = plan.input.eatOutCostNaira.map {
                Decimal(($0.doubleValue * Double(plan.input.householdSize)).rounded())
            }

            for raw in slots {
                guard let mealSlot = MealSlot(rawValue: raw.slot.lowercased()),
                      let idx = plan.plannedMeals.firstIndex(where: { $0.dayIndex == dayIndex && $0.slot == mealSlot })
                else { continue }

                if raw.isEatOut == true {
                    plan.plannedMeals[idx].mealID = "eat_out"
                    plan.plannedMeals[idx].isEatOut = true
                    plan.plannedMeals[idx].eatOutCostNaira = eatOutCost
                    plan.plannedMeals[idx].isFree = false
                    plan.plannedMeals[idx].potID = nil
                    plan.plannedMeals[idx].batchNote = raw.reason
                    plan.plannedMeals[idx].isCompleted = false
                } else if let mID = raw.mealID, validMealsByID[mID] != nil {
                    plan.plannedMeals[idx].mealID = mID
                    plan.plannedMeals[idx].isEatOut = false
                    plan.plannedMeals[idx].eatOutCostNaira = nil
                    plan.plannedMeals[idx].isFree = false
                    plan.plannedMeals[idx].potID = raw.potID.flatMap { validPotIDs.contains($0) ? $0 : nil }
                    plan.plannedMeals[idx].batchNote = raw.reason
                    plan.plannedMeals[idx].isCompleted = false
                }
            }

            plan.groceryLines = GroceryAggregator.aggregate(
                plannedMeals: plan.plannedMeals,
                householdSize: plan.input.householdSize,
                catalog: meals,
                ingredients: ingredients,
                previousLines: plan.groceryLines,
                excludedIngredientIDs: plan.input.excludedIngredientIDs,
                scheduledPots: plan.scheduledPots
            )
        }
    }

    /// Swaps a scheduled Stew or Soup pot to another template of the same kind and refreshes Market.
    func swapScheduledPot(potID: String, to template: BatchPotTemplate) {
        mutateActivePlan { plan in
            guard let idx = plan.scheduledPots.firstIndex(where: { $0.id == potID }) else { return }
            plan.scheduledPots[idx].templateID = template.id
            plan.scheduledPots[idx].kind = template.kind
            plan.scheduledPots[idx].name = template.name
            plan.scheduledPots[idx].ingredients = template.ingredients

            plan.groceryLines = GroceryAggregator.aggregate(
                plannedMeals: plan.plannedMeals,
                householdSize: plan.input.householdSize,
                catalog: meals,
                ingredients: ingredients,
                previousLines: plan.groceryLines,
                excludedIngredientIDs: plan.input.excludedIngredientIDs,
                scheduledPots: plan.scheduledPots
            )
        }
    }

    /// Marks an `At home` ingredient as ran out so it immediately moves into Market's To Buy list.
    func markIngredientRanOut(ingredientID: String) {
        if let idx = ingredients.firstIndex(where: { $0.id == ingredientID }) {
            ingredients[idx].inPantry = false
            ingredients[idx].pantryQuantity = nil
        }
        mutateActivePlan { plan in
            if let gIdx = plan.groceryLines.firstIndex(where: { $0.ingredientID == ingredientID }) {
                plan.groceryLines[gIdx].haveAtHome = false
                plan.groceryLines[gIdx].isBought = false
            }
            plan.groceryLines = GroceryAggregator.aggregate(
                plannedMeals: plan.plannedMeals,
                householdSize: plan.input.householdSize,
                catalog: meals,
                ingredients: ingredients,
                previousLines: plan.groceryLines,
                excludedIngredientIDs: plan.input.excludedIngredientIDs,
                scheduledPots: plan.scheduledPots
            )
        }
        persist()
    }

    /// Reorders meal slots within a single day (e.g. dragging Morning down to Night)
    /// while preserving each row's `UUID` identity for a smooth native drop animation.
    func reorderSlotsOnDay(dayIndex: Int, from source: IndexSet, to destination: Int) {
        mutateActivePlan { plan in
            let slotOrder: [MealSlot] = [.morning, .afternoon, .night]
            let indices = plan.plannedMeals.indices
                .filter { plan.plannedMeals[$0].dayIndex == dayIndex }
                .sorted { a, b in
                    let ai = slotOrder.firstIndex(of: plan.plannedMeals[a].slot) ?? 0
                    let bi = slotOrder.firstIndex(of: plan.plannedMeals[b].slot) ?? 0
                    return ai < bi
                }
            guard indices.count > 1 else { return }

            let chronologicalSlots = indices.map { plan.plannedMeals[$0].slot }
            var reordered = indices.map { plan.plannedMeals[$0] }
            reordered.move(fromOffsets: source, toOffset: destination)

            for (pos, planIdx) in indices.enumerated() {
                var item = reordered[pos]
                let newSlot = chronologicalSlots[pos]
                if item.slot != newSlot {
                    item.slot = newSlot
                    item.isLocked = true
                }
                plan.plannedMeals[planIdx] = item
            }
        }
    }

    /// Switches a single scheduled slot between "Cook at Home" and "Eat Out" (recalculating Market list live).
    func toggleMealEatOut(plannedMealID: UUID) {
        mutateActivePlan { plan in
            guard let idx = plan.plannedMeals.firstIndex(where: { $0.id == plannedMealID }) else { return }
            plan.plannedMeals[idx].isFree = false
            plan.plannedMeals[idx].isEatOut.toggle()
            if plan.plannedMeals[idx].isEatOut {
                let perPerson = plan.input.eatOutCostNaira ?? 0
                plan.plannedMeals[idx].eatOutCostNaira = perPerson > 0
                    ? Decimal((perPerson.doubleValue * Double(plan.input.householdSize)).rounded())
                    : nil
                plan.plannedMeals[idx].batchNote = "Buying outside"
            } else {
                plan.plannedMeals[idx].eatOutCostNaira = nil
                plan.plannedMeals[idx].batchNote = nil
            }
            plan.groceryLines = GroceryAggregator.aggregate(
                plannedMeals: plan.plannedMeals,
                householdSize: plan.input.householdSize,
                catalog: meals,
                ingredients: ingredients,
                previousLines: plan.groceryLines,
                excludedIngredientIDs: plan.input.excludedIngredientIDs,
                scheduledPots: plan.scheduledPots
            )
        }
    }

    /// Leaves a single scheduled slot completely free (₦0 — excluded from Market & Eat-Out), or restores it.
    func toggleMealFree(plannedMealID: UUID) {
        mutateActivePlan { plan in
            guard let idx = plan.plannedMeals.firstIndex(where: { $0.id == plannedMealID }) else { return }
            plan.plannedMeals[idx].isFree.toggle()
            if plan.plannedMeals[idx].isFree {
                plan.plannedMeals[idx].isEatOut = false
                plan.plannedMeals[idx].eatOutCostNaira = nil
                plan.plannedMeals[idx].potID = nil
                plan.plannedMeals[idx].batchNote = nil
            }
            plan.groceryLines = GroceryAggregator.aggregate(
                plannedMeals: plan.plannedMeals,
                householdSize: plan.input.householdSize,
                catalog: meals,
                ingredients: ingredients,
                previousLines: plan.groceryLines,
                excludedIngredientIDs: plan.input.excludedIngredientIDs,
                scheduledPots: plan.scheduledPots
            )
        }
    }

    // MARK: - Market & Price Book Mutations

    func updateIngredientPrice(ingredientID: String, price: Decimal?) {
        let normalizedPrice: Decimal? = (price ?? 0) > 0 ? price : nil
        if let idx = ingredients.firstIndex(where: { $0.id == ingredientID }) {
            ingredients[idx].unitPriceNaira = normalizedPrice
            ingredients[idx].priceSource = normalizedPrice != nil ? .user : .none
            ingredients[idx].lastPriceUpdatedAt = normalizedPrice != nil ? Date() : nil
        }

        // Propagate updated local rate to the active plan's grocery line immediately.
        if let planIdx = activePlanIndex() {
            if let lineIdx = plans[planIdx].groceryLines.firstIndex(where: { $0.ingredientID == ingredientID }) {
                plans[planIdx].groceryLines[lineIdx].unitPriceNaira = normalizedPrice
            }
            plans[planIdx].updatedAt = Date()
        }
        persist()
    }

    /// Switches how the user buys a dry or packaged staple (e.g., rice derica -> kg, noodles pack -> carton of 40)
    /// and recalculates all active grocery quantities automatically.
    func updateIngredientUnit(ingredientID: String, newUnit: MarketUnit, itemsPerCarton: Int? = nil) {
        guard let idx = ingredients.firstIndex(where: { $0.id == ingredientID }) else { return }
        let oldUnit = ingredients[idx].marketUnit
        let effectiveCartonCount = itemsPerCarton ?? ingredients[idx].itemsPerCarton ?? (newUnit == .carton ? 40 : nil)
        let cartonChanged = itemsPerCarton != nil && itemsPerCarton != ingredients[idx].itemsPerCarton
        guard oldUnit != newUnit || cartonChanged else { return }

        ingredients[idx].marketUnit = newUnit
        if newUnit == .carton {
            ingredients[idx].itemsPerCarton = max(1, effectiveCartonCount ?? 40)
        } else if let itemsPerCarton {
            ingredients[idx].itemsPerCarton = max(1, itemsPerCarton)
        }

        // Scale existing price only when unit actually changes.
        if oldUnit != newUnit, let oldPrice = ingredients[idx].unitPriceNaira, oldPrice > 0 {
            let oldUnitsPerNew = MarketUnit.convert(1.0, from: newUnit, to: oldUnit, itemsPerCarton: effectiveCartonCount)
            ingredients[idx].unitPriceNaira = Decimal((oldPrice.doubleValue * oldUnitsPerNew).rounded())
        }

        mutateActivePlan { plan in
            plan.groceryLines = GroceryAggregator.aggregate(
                plannedMeals: plan.plannedMeals,
                householdSize: plan.input.householdSize,
                catalog: meals,
                ingredients: ingredients,
                previousLines: plan.groceryLines,
                excludedIngredientIDs: plan.input.excludedIngredientIDs,
                scheduledPots: plan.scheduledPots
            )
        }
        persist()
    }

    /// Sets how many single-person meals 1 `marketUnit` lasts (e.g., 1 = use whole wrap at once, 2 = lasts 2 meals).
    func updateIngredientMealsPerUnit(ingredientID: String, mealsPerUnit: Int?) {
        guard let idx = ingredients.firstIndex(where: { $0.id == ingredientID }) else { return }
        let normalized = (mealsPerUnit ?? 0) > 0 ? mealsPerUnit : nil
        guard ingredients[idx].mealsPerUnit != normalized || ingredients[idx].unitsPerMeal != nil else { return }
        ingredients[idx].mealsPerUnit = normalized
        ingredients[idx].unitsPerMeal = nil

        mutateActivePlan { plan in
            plan.groceryLines = GroceryAggregator.aggregate(
                plannedMeals: plan.plannedMeals,
                householdSize: plan.input.householdSize,
                catalog: meals,
                ingredients: ingredients,
                previousLines: plan.groceryLines,
                excludedIngredientIDs: plan.input.excludedIngredientIDs,
                scheduledPots: plan.scheduledPots
            )
        }
        persist()
    }

    /// Sets how many `marketUnit`s are consumed in 1 meal (e.g., 2 wraps of ogi per meal, 1 loaf of bread per meal).
    func updateIngredientUnitsPerMeal(ingredientID: String, unitsPerMeal: Double?) {
        guard let idx = ingredients.firstIndex(where: { $0.id == ingredientID }) else { return }
        let normalized = (unitsPerMeal ?? 0) > 0 ? unitsPerMeal : nil
        guard ingredients[idx].unitsPerMeal != normalized || ingredients[idx].mealsPerUnit != nil else { return }
        ingredients[idx].unitsPerMeal = normalized
        ingredients[idx].mealsPerUnit = nil

        mutateActivePlan { plan in
            plan.groceryLines = GroceryAggregator.aggregate(
                plannedMeals: plan.plannedMeals,
                householdSize: plan.input.householdSize,
                catalog: meals,
                ingredients: ingredients,
                previousLines: plan.groceryLines,
                excludedIngredientIDs: plan.input.excludedIngredientIDs,
                scheduledPots: plan.scheduledPots
            )
        }
        persist()
    }

    /// Toggles whether the user already owns this ingredient at home.
    func toggleIngredientPantry(_ ingredientID: String) {
        guard let idx = ingredients.firstIndex(where: { $0.id == ingredientID }) else { return }
        let nextState = !ingredients[idx].inPantry
        updateIngredientPantry(
            ingredientID: ingredientID,
            inPantry: nextState,
            quantity: nextState ? ingredients[idx].pantryQuantity : nil
        )
    }

    /// Sets whether an ingredient is at home and an optional exact amount on hand (`nil` = plenty).
    func updateIngredientPantry(ingredientID: String, inPantry: Bool, quantity: Double?) {
        guard let idx = ingredients.firstIndex(where: { $0.id == ingredientID }) else { return }
        ingredients[idx].inPantry = inPantry
        if inPantry, let quantity, quantity > 0 {
            ingredients[idx].pantryQuantity = quantity
        } else {
            ingredients[idx].pantryQuantity = nil
        }

        if let pIdx = activePlanIndex() {
            if let lineIdx = plans[pIdx].groceryLines.firstIndex(where: { $0.ingredientID == ingredientID }) {
                plans[pIdx].groceryLines[lineIdx].haveAtHome = inPantry && (ingredients[idx].pantryQuantity == nil)
                if inPantry {
                    plans[pIdx].groceryLines[lineIdx].isBought = false
                }
            }
            plans[pIdx].groceryLines = GroceryAggregator.aggregate(
                plannedMeals: plans[pIdx].plannedMeals,
                householdSize: plans[pIdx].input.householdSize,
                catalog: meals,
                ingredients: ingredients,
                previousLines: plans[pIdx].groceryLines,
                excludedIngredientIDs: plans[pIdx].input.excludedIngredientIDs,
                scheduledPots: plans[pIdx].scheduledPots
            )
            plans[pIdx].updatedAt = Date()
        }
        persist()
    }

    /// Removes an ingredient you don't eat/use (or restores it later).
    /// Removed items shrink the 80% readiness target and are blocked from all meal suggestions.
    func toggleIngredientExcluded(_ ingredientID: String) {
        guard let idx = ingredients.firstIndex(where: { $0.id == ingredientID }) else { return }
        ingredients[idx].isExcluded.toggle()
        if ingredients[idx].isExcluded {
            ingredients[idx].inPantry = false
        }
        let excludedNow = ingredients[idx].isExcluded

        if let pIdx = activePlanIndex() {
            if excludedNow {
                plans[pIdx].input.excludedIngredientIDs.insert(ingredientID)
            } else {
                plans[pIdx].input.excludedIngredientIDs.remove(ingredientID)
            }
            plans[pIdx].groceryLines = GroceryAggregator.aggregate(
                plannedMeals: plans[pIdx].plannedMeals,
                householdSize: plans[pIdx].input.householdSize,
                catalog: meals,
                ingredients: ingredients,
                previousLines: plans[pIdx].groceryLines,
                excludedIngredientIDs: plans[pIdx].input.excludedIngredientIDs,
                scheduledPots: plans[pIdx].scheduledPots
            )
            plans[pIdx].updatedAt = Date()
        }
        persist()
    }

    func toggleHaveAtHome(ingredientID: String) {
        mutateActivePlan { plan in
            guard let idx = plan.groceryLines.firstIndex(where: { $0.ingredientID == ingredientID }) else { return }
            plan.groceryLines[idx].haveAtHome.toggle()
            if plan.groceryLines[idx].haveAtHome {
                plan.groceryLines[idx].isBought = false
            }
        }
    }

    func toggleBought(ingredientID: String) {
        mutateActivePlan { plan in
            guard let idx = plan.groceryLines.firstIndex(where: { $0.ingredientID == ingredientID }) else { return }
            plan.groceryLines[idx].isBought.toggle()
            if plan.groceryLines[idx].isBought {
                plan.groceryLines[idx].haveAtHome = false
            }
        }
    }

    func updateActualPaid(ingredientID: String, actualAmount: Decimal?) {
        mutateActivePlan { plan in
            guard let idx = plan.groceryLines.firstIndex(where: { $0.ingredientID == ingredientID }) else { return }
            plan.groceryLines[idx].actualPaidNaira = (actualAmount ?? 0) > 0 ? actualAmount : nil
            if let actual = plan.groceryLines[idx].actualPaidNaira, actual > 0 {
                plan.groceryLines[idx].isBought = true
                plan.groceryLines[idx].haveAtHome = false
            }
        }
    }

    func updateLoggedTripSpend(_ amount: Decimal?) {
        mutateActivePlan { plan in
            if let amount, amount > 0 {
                plan.loggedActualTripSpend = amount
            } else {
                plan.loggedActualTripSpend = nil
            }
        }
    }

    // MARK: - Catalog Customization

    func addIngredient(_ ingredient: Ingredient) {
        ingredients.append(ingredient)
        persist()
    }

    func addMeal(_ meal: Meal) {
        meals.append(meal)
        persist()
    }

    func updateMeal(_ meal: Meal) {
        guard let idx = meals.firstIndex(where: { $0.id == meal.id }) else { return }
        meals[idx] = meal
        mutateActivePlan { plan in
            plan.groceryLines = GroceryAggregator.aggregate(
                plannedMeals: plan.plannedMeals,
                householdSize: plan.input.householdSize,
                catalog: meals,
                ingredients: ingredients,
                previousLines: plan.groceryLines,
                excludedIngredientIDs: plan.input.excludedIngredientIDs,
                scheduledPots: plan.scheduledPots
            )
        }
    }

    func updateMealTutorialURL(mealID: String, urlString: String?) {
        guard let idx = meals.firstIndex(where: { $0.id == mealID }) else { return }
        let cleaned = urlString?.trimmingCharacters(in: .whitespacesAndNewlines)
        meals[idx].savedTutorialURL = (cleaned?.isEmpty == false) ? cleaned : nil
        persist()
    }

    // MARK: - Bills Management

    func addBill(_ bill: BillItem, includeInActivePlan: Bool = true) {
        bills.append(bill)
        if includeInActivePlan, let idx = activePlanIndex() {
            plans[idx].input.includedBillIDs.insert(bill.id)
            recalculateActiveBillsDeduction(at: idx)
        }
        persist()
    }

    func updateBill(_ bill: BillItem) {
        guard let idx = bills.firstIndex(where: { $0.id == bill.id }) else { return }
        bills[idx] = bill
        if let pIdx = activePlanIndex() {
            recalculateActiveBillsDeduction(at: pIdx)
        }
        persist()
    }

    func toggleBillPaid(_ billID: UUID) {
        guard let idx = bills.firstIndex(where: { $0.id == billID }) else { return }
        bills[idx].isPaid.toggle()
        persist()
    }

    func deleteBill(_ billID: UUID) {
        bills.removeAll { $0.id == billID }
        for i in plans.indices {
            plans[i].input.includedBillIDs.remove(billID)
        }
        if let pIdx = activePlanIndex() {
            recalculateActiveBillsDeduction(at: pIdx)
        }
        persist()
    }

    // MARK: - Backup Export & Import

    func exportJSONData() throws -> Data {
        let snapshot = FoodMoodSnapshot(
            ingredients: ingredients,
            meals: meals,
            bills: bills,
            activePlanID: activePlanID,
            plans: plans,
            tasteProfile: tasteProfile
        )
        return try encoder.encode(snapshot)
    }

    func importJSONData(_ data: Data) throws {
        let snapshot = try decoder.decode(FoodMoodSnapshot.self, from: data)
        ingredients = Self.mergeIngredients(seed: NigerianCatalogSeed.ingredients, saved: snapshot.ingredients)
        meals = Self.mergeMeals(seed: NigerianCatalogSeed.meals, saved: snapshot.meals)
        bills = snapshot.bills
        plans = snapshot.plans
        activePlanID = snapshot.activePlanID ?? snapshot.plans.first?.id
        tasteProfile = snapshot.tasteProfile
        persist()
    }

    // MARK: - Internal Helpers

    private func activePlanIndex() -> Int? {
        guard let id = activePlanID else { return plans.isEmpty ? nil : 0 }
        return plans.firstIndex { $0.id == id }
    }

    private func mutateActivePlan(_ transform: (inout BudgetPlan) -> Void) {
        guard let idx = activePlanIndex() else { return }
        transform(&plans[idx])
        plans[idx].updatedAt = Date()
        persist()
    }

    private func recalculateActiveBillsDeduction(at index: Int) {
        plans[index].totalBillsDeduction = BudgetEngine.totalBillsDeduction(
            bills: bills,
            includedBillIDs: plans[index].input.includedBillIDs,
            durationDays: plans[index].input.durationDays
        )
        plans[index].updatedAt = Date()
    }

    private func persist() {
        let snapshot = FoodMoodSnapshot(
            ingredients: ingredients,
            meals: meals,
            bills: bills,
            activePlanID: activePlanID,
            plans: plans,
            tasteProfile: tasteProfile
        )
        do {
            let folder = fileURL.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let data = try encoder.encode(snapshot)
            try data.write(to: fileURL, options: .atomic)
            lastPersistenceError = nil
        } catch {
            lastPersistenceError = "Failed to save changes: \(error.localizedDescription)"
        }
    }

    private static let retiredIngredientIDs: Set<String> = ["black_eyed_beans"]

    private static func mergeIngredients(seed: [Ingredient], saved: [Ingredient]) -> [Ingredient] {
        var byID = Dictionary(uniqueKeysWithValues: saved.map { ($0.id, $0) })
        for retiredID in retiredIngredientIDs {
            byID.removeValue(forKey: retiredID)
        }
        var merged: [Ingredient] = []
        for seedItem in seed {
            if var existing = byID.removeValue(forKey: seedItem.id) {
                // Keep built-in display name updated (e.g. "Beans") while preserving all user prices/units/usage.
                if !existing.isCustom {
                    existing.name = seedItem.name
                }
                // Clear any legacy reference prices so all prices remain strictly user-entered.
                if existing.priceSource.isReference {
                    existing.unitPriceNaira = nil
                    existing.priceSource = .none
                    existing.lastPriceUpdatedAt = nil
                }
                merged.append(existing)
            } else {
                merged.append(seedItem)
            }
        }
        merged.append(contentsOf: byID.values.sorted { $0.name < $1.name })
        return merged
    }

    private static func mergeMeals(seed: [Meal], saved: [Meal]) -> [Meal] {
        var byID = Dictionary(uniqueKeysWithValues: saved.map { ($0.id, $0) })
        var merged: [Meal] = []
        for seedMeal in seed {
            if let existing = byID.removeValue(forKey: seedMeal.id) {
                if existing.isCustom {
                    merged.append(existing)
                } else {
                    // Always pull latest built-in recipe quantities while keeping any user-saved tutorial link.
                    var refreshed = seedMeal
                    refreshed.savedTutorialURL = existing.savedTutorialURL
                    merged.append(refreshed)
                }
            } else {
                merged.append(seedMeal)
            }
        }
        merged.append(contentsOf: byID.values.sorted { $0.name < $1.name })
        return merged
    }

    static func defaultStoreURL() -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        return base
            .appendingPathComponent("FoodMood", isDirectory: true)
            .appendingPathComponent("store.json")
    }
}
