import XCTest
@testable import FoodMood

final class MealPlannerEngineTests: XCTestCase {

    func testRespectsExclusionsAndEnabledSlots() {
        let input = PlanInput(
            totalBudgetNaira: 80000,
            durationDays: 14,
            startDate: Date(timeIntervalSince1970: 1_767_225_600), // fixed date
            householdSize: 1,
            spendMode: .balanced,
            varietyPreference: .mixed,
            useBatchCooking: true,
            weekdaySlots: [.morning, .night], // skip afternoon
            weekendSlots: [.morning, .afternoon, .night],
            enabledCategories: Set(MealCategory.allCases),
            excludedIngredientIDs: ["okra", "crayfish"]
        )

        let scheduled = MealPlannerEngine.generatePlan(
            input: input,
            catalog: NigerianCatalogSeed.meals,
            ingredients: NigerianCatalogSeed.ingredients,
            seed: 42
        )

        XCTAssertFalse(scheduled.isEmpty)

        let mealsByID = Dictionary(uniqueKeysWithValues: NigerianCatalogSeed.meals.map { ($0.id, $0) })
        let calendar = Calendar.current
        for item in scheduled {
            if !calendar.isDateInWeekend(item.date) {
                XCTAssertNotEqual(item.slot, .afternoon, "Weekday afternoon should be skipped")
            }
            if let meal = mealsByID[item.mealID] {
                // Core excluded item (okra) still blocks its meals.
                XCTAssertFalse(meal.ingredients.contains { $0.ingredientID == "okra" })
            }
        }
        // Optional flavoring (crayfish) may stay skipped inside recipes, but must never appear on the Market list.
        let lines = GroceryAggregator.aggregate(
            plannedMeals: scheduled,
            householdSize: input.householdSize,
            catalog: NigerianCatalogSeed.meals,
            ingredients: NigerianCatalogSeed.ingredients,
            excludedIngredientIDs: input.excludedIngredientIDs
        )
        XCTAssertFalse(lines.contains { $0.ingredientID == "crayfish" })
    }

    func testDiscoveryProducesWideVarietyForMonthPlan() {
        let input = PlanInput(
            totalBudgetNaira: 100000,
            durationDays: 30,
            spendMode: .balanced,
            varietyPreference: .adventurous
        )
        let scheduled = MealPlannerEngine.generatePlan(
            input: input,
            catalog: NigerianCatalogSeed.meals,
            ingredients: NigerianCatalogSeed.ingredients,
            seed: 99
        )
        let uniqueMealIDs = Set(scheduled.map(\.mealID))
        // Should discover far more than just rice, spaghetti, and beans!
        XCTAssertGreaterThanOrEqual(uniqueMealIDs.count, 15)
    }

    func testPreservesLockedMealsDuringRegeneration() {
        let input = PlanInput(totalBudgetNaira: 60000, durationDays: 7)
        let locked = PlannedMeal(
            dayIndex: 0,
            date: Calendar.current.startOfDay(for: input.startDate),
            slot: .morning,
            mealID: "plantain_and_egg",
            isLocked: true
        )
        let scheduled = MealPlannerEngine.generatePlan(
            input: input,
            catalog: NigerianCatalogSeed.meals,
            ingredients: NigerianCatalogSeed.ingredients,
            existingLockedMeals: [locked],
            seed: 7
        )
        XCTAssertEqual(scheduled.first(where: { $0.dayIndex == 0 && $0.slot == .morning })?.mealID, "plantain_and_egg")
    }

    func testBudgetGatingBlocksExpensiveDishesOnTightMonthlyBudget() {
        var pricedIngredients = NigerianCatalogSeed.ingredients
        let userPrices: [String: Decimal] = [
            "rice": 1500, "beans": 2200, "garri": 1000, "bread": 800, "eggs": 5000,
            "plantain": 1000, "yam": 2500, "spaghetti": 1000, "noodles": 400,
            "chicken": 6000, "beef": 7500, "titus_fish": 2000, "poundo_yam": 3500,
            "tomatoes": 500, "ata_rodo": 300, "onions": 500, "groundnut_oil": 3000,
            "palm_oil": 2500, "efo_leaf": 400, "milk": 200, "pap_ogi": 100
        ]
        for idx in pricedIngredients.indices {
            if let p = userPrices[pricedIngredients[idx].id] {
                pricedIngredients[idx].unitPriceNaira = p
                pricedIngredients[idx].priceSource = .user
            }
        }

        // ₦50,000 / 30 days / 3 meals = ~₦555 per meal — expensive beef/chicken dishes should be gated out.
        let input = PlanInput(
            totalBudgetNaira: 50000,
            durationDays: 30,
            spendMode: .balanced,
            varietyPreference: .mixed
        )
        let scheduled = MealPlannerEngine.generatePlan(
            input: input,
            catalog: NigerianCatalogSeed.meals,
            ingredients: pricedIngredients,
            foodBudgetNaira: 50000,
            seed: 2026
        )

        let priceyIDs: Set<String> = ["jollof_rice_chicken_plantain", "fried_rice", "rice_and_stew_beef", "poundo_efo_riro"]
        let pickedIDs = Set(scheduled.map(\.mealID))
        XCTAssertTrue(pickedIDs.isDisjoint(with: priceyIDs), "Tight ₦50k/month plan should not include pricey dishes: \(pickedIDs.intersection(priceyIDs))")
    }

    func testAfternoonAvoidsHeavyCookingAndSchedulesEatOutWhenCheaper() {
        var pricedIngredients = NigerianCatalogSeed.ingredients
        for idx in pricedIngredients.indices {
            pricedIngredients[idx].unitPriceNaira = 4000
        }

        let input = PlanInput(
            totalBudgetNaira: 120000,
            durationDays: 7,
            householdSize: 1,
            spendMode: .conservative,
            weekdaySlots: [.morning, .afternoon, .night],
            weekendSlots: [.morning, .afternoon, .night],
            eatOutCostNaira: 1000,
            preferQuickOrBuyOutAfternoon: true
        )

        let scheduled = MealPlannerEngine.generatePlan(
            input: input,
            catalog: NigerianCatalogSeed.meals,
            ingredients: pricedIngredients,
            foodBudgetNaira: 120000,
            seed: 55
        )
        let mealsByID = Dictionary(uniqueKeysWithValues: NigerianCatalogSeed.meals.map { ($0.id, $0) })

        for slot in scheduled where slot.slot == .afternoon {
            if let meal = mealsByID[slot.mealID], !slot.isEatOut {
                XCTAssertNotEqual(meal.cookingEffort, .heavy, "Afternoon should avoid heavy pot '\(meal.name)'")
            }
        }

        // At ₦4,000 per unit, several meals cost more to cook than ₦1,000 outside -> must schedule Eat Out.
        let eatOutMeals = scheduled.filter(\.isEatOut)
        XCTAssertFalse(eatOutMeals.isEmpty, "Expected Eat-Out meals when cooking exceeds ₦1,000")

        // Market list must EXCLUDE eat-out meals completely.
        let allCookedOnly = scheduled.filter { !$0.isEatOut }
        let aggregated = GroceryAggregator.aggregate(
            plannedMeals: scheduled,
            householdSize: 1,
            catalog: NigerianCatalogSeed.meals,
            ingredients: pricedIngredients
        )
        let expected = GroceryAggregator.aggregate(
            plannedMeals: allCookedOnly,
            householdSize: 1,
            catalog: NigerianCatalogSeed.meals,
            ingredients: pricedIngredients
        )
        XCTAssertEqual(aggregated, expected)
    }

    func testNoConsecutiveAkaraMorningsAndNoDuplicateBeansSameDay() {
        let input = PlanInput(
            totalBudgetNaira: 120000,
            durationDays: 14,
            spendMode: .conservative,
            varietyPreference: .mixed,
            useBatchCooking: true
        )
        let scheduled = MealPlannerEngine.generatePlan(
            input: input,
            catalog: NigerianCatalogSeed.meals,
            ingredients: NigerianCatalogSeed.ingredients,
            seed: 2026
        )
        let mealsByID = Dictionary(uniqueKeysWithValues: NigerianCatalogSeed.meals.map { ($0.id, $0) })

        let mornings = scheduled.filter { $0.slot == .morning }.sorted { $0.dayIndex < $1.dayIndex }
        for idx in 1..<mornings.count {
            let prev = mealsByID[mornings[idx - 1].mealID]!
            let curr = mealsByID[mornings[idx].mealID]!
            if prev.varietyGroup == "akara" {
                XCTAssertNotEqual(curr.varietyGroup, "akara", "Akara should not repeat two mornings in a row (day \(mornings[idx].dayIndex))")
            }
        }

        let byDay = Dictionary(grouping: scheduled, by: \.dayIndex)
        for (day, items) in byDay {
            let beansCount = items.compactMap { mealsByID[$0.mealID] }.filter { $0.varietyGroup == "beans" }.count
            XCTAssertLessThanOrEqual(beansCount, 1, "Day \(day) should not schedule beans twice")
        }
    }

    func testMinorSeasoningsDoNotBlockMealCostEstimate() {
        var ingredients = NigerianCatalogSeed.ingredients
        // Price only rice, tomatoes, tatashe, ata_rodo, onions, oil, paste, eggs — leave salt, maggi, curry, thyme unpriced!
        let priced: [String: Decimal] = [
            "rice": 1500, "tomatoes": 600, "tatashe": 900, "ata_rodo": 700,
            "onions": 800, "groundnut_oil": 3000, "tomato_paste": 250, "eggs": 5500
        ]
        for idx in ingredients.indices {
            if let p = priced[ingredients[idx].id] {
                ingredients[idx].unitPriceNaira = p
            }
        }
        let byID = Dictionary(uniqueKeysWithValues: ingredients.map { ($0.id, $0) })
        let meal = NigerianCatalogSeed.meals.first { $0.id == "rice_and_stew_egg" }!
        let res = meal.estimatedCost(for: 1, ingredientsByID: byID)
        XCTAssertTrue(res.knownCost > 0)
        XCTAssertTrue(res.missingIngredientIDs.isEmpty, "Unpriced salt/maggi/curry/thyme should not show as missing: \(res.missingIngredientIDs)")
    }
}
