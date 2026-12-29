import XCTest
@testable import FoodMood

final class GroceryAggregatorTests: XCTestCase {

    func testPlantainScalingMatchesExactMealCount() {
        let catalog = NigerianCatalogSeed.meals
        let ingredients = NigerianCatalogSeed.ingredients
        let now = Date()

        // 0 plantain meals => plantain must NOT appear at all.
        let zeroMeals = [
            PlannedMeal(dayIndex: 0, date: now, slot: .morning, mealID: "cornflakes_milk")
        ]
        let zeroLines = GroceryAggregator.aggregate(
            plannedMeals: zeroMeals,
            householdSize: 1,
            catalog: catalog,
            ingredients: ingredients
        )
        XCTAssertNil(zeroLines.first { $0.ingredientID == "plantain" })

        // 1 main plantain_and_egg meal (1.0 bunch) => 1 bunch.
        let oneMeal = [
            PlannedMeal(dayIndex: 0, date: now, slot: .morning, mealID: "plantain_and_egg")
        ]
        let oneLines = GroceryAggregator.aggregate(
            plannedMeals: oneMeal,
            householdSize: 1,
            catalog: catalog,
            ingredients: ingredients
        )
        XCTAssertEqual(oneLines.first { $0.ingredientID == "plantain" }?.roundedQuantity, 1.0)

        // 2 main plantain_and_egg meals (2.0 bunches) => 2 bunches.
        let twoMeals = (0..<2).map {
            PlannedMeal(dayIndex: $0, date: now, slot: .morning, mealID: "plantain_and_egg")
        }
        let twoLines = GroceryAggregator.aggregate(
            plannedMeals: twoMeals,
            householdSize: 1,
            catalog: catalog,
            ingredients: ingredients
        )
        XCTAssertEqual(twoLines.first { $0.ingredientID == "plantain" }?.roundedQuantity, 2.0)

        // 2 side plantain meals (0.5 * 2 = 1.0 bunch) => 1 bunch.
        let twoSides = (0..<2).map {
            PlannedMeal(dayIndex: $0, date: now, slot: .afternoon, mealID: "beans_and_plantain")
        }
        let sideLines = GroceryAggregator.aggregate(
            plannedMeals: twoSides,
            householdSize: 1,
            catalog: catalog,
            ingredients: ingredients
        )
        XCTAssertEqual(sideLines.first { $0.ingredientID == "plantain" }?.roundedQuantity, 1.0)
    }

    func testPantryExclusionAndExportTextAreHonest() {
        var rice = Ingredient(id: "rice", name: "Parboiled Rice", category: .grainsAndStaples, marketUnit: .derica, unitPriceNaira: 3000)
        let oil = Ingredient(id: "palm_oil", name: "Palm Oil", category: .oilsAndSeasonings, marketUnit: .bottle, unitPriceNaira: nil)
        rice.lastPriceUpdatedAt = Date()

        let meal = Meal(
            id: "test_meal",
            name: "Test Rice",
            summary: "Test",
            category: .rice,
            allowedSlots: [.afternoon],
            minimumTier: .conservative,
            ingredients: [
                RecipeItem(ingredientID: "rice", marketQuantityPerServing: 1.0, kitchenQuantityPerServing: 1, kitchenUnit: "derica"),
                RecipeItem(ingredientID: "palm_oil", marketQuantityPerServing: 0.5, kitchenQuantityPerServing: 1, kitchenUnit: "tbsp")
            ]
        )

        let planned = [PlannedMeal(dayIndex: 0, date: Date(), slot: .afternoon, mealID: "test_meal")]
        let previous = [
            GroceryLine(
                ingredientID: "rice",
                ingredientName: "Parboiled Rice",
                category: .grainsAndStaples,
                marketUnit: .derica,
                rawQuantity: 1,
                roundedQuantity: 1,
                unitPriceNaira: 3000,
                haveAtHome: true,
                isBought: false,
                actualPaidNaira: nil,
                mealCount: 1
            )
        ]

        let aggregated = GroceryAggregator.aggregate(
            plannedMeals: planned,
            householdSize: 1,
            catalog: [meal],
            ingredients: [rice, oil],
            previousLines: previous
        )
        let summary = GroceryAggregator.summarize(aggregated)
        XCTAssertEqual(summary.pantrySavedTotal, Decimal(3000))
        XCTAssertEqual(summary.unpricedActiveCount, 1)

        let plan = BudgetPlan(
            input: PlanInput(title: "Test Plan", totalBudgetNaira: 20000, durationDays: 7),
            plannedMeals: planned,
            groceryLines: aggregated,
            totalBillsDeduction: 0
        )
        let exported = GroceryAggregator.exportText(plan: plan)
        XCTAssertTrue(exported.contains("Price not set"))
        XCTAssertFalse(exported.contains("Parboiled Rice —"))
    }

    func testLongLastingPantrySeasoningsAndSugarDefaultOutOfToBuyList() {
        let ingredients = NigerianCatalogSeed.ingredients
        let meals = [
            PlannedMeal(dayIndex: 0, date: Date(), slot: .morning, mealID: "bread_and_tea_milk"),
            PlannedMeal(dayIndex: 0, date: Date(), slot: .night, mealID: "rice_and_stew_egg")
        ]
        let lines = GroceryAggregator.aggregate(
            plannedMeals: meals,
            householdSize: 1,
            catalog: NigerianCatalogSeed.meals,
            ingredients: ingredients
        )
        for pantryID in ["salt", "maggi", "sugar"] {
            if let line = lines.first(where: { $0.ingredientID == pantryID }) {
                XCTAssertTrue(line.haveAtHome, "\(pantryID) should default to pantry check (not active To Buy)")
            }
        }
        // Core consumable like bread stays in To Buy.
        XCTAssertEqual(lines.first { $0.ingredientID == "bread" }?.haveAtHome, false)
    }

    func testScheduledPotCountedOnceAndStockUpVsFreshCashSplit() {
        var ingredients = NigerianCatalogSeed.ingredients
        for idx in ingredients.indices {
            switch ingredients[idx].id {
            case "chicken": ingredients[idx].unitPriceNaira = 3000
            case "tomatoes": ingredients[idx].unitPriceNaira = 250
            case "ata_rodo": ingredients[idx].unitPriceNaira = 250
            case "tomato_paste": ingredients[idx].unitPriceNaira = 200
            case "rice": ingredients[idx].unitPriceNaira = 1500
            case "yam": ingredients[idx].unitPriceNaira = 2000
            default: break
            }
        }

        let stewTemplate = NigerianCatalogSeed.batchPots.first { $0.id == "pot_chicken_stew" }!
        let pot = ScheduledPot(
            id: "pot_1",
            templateID: stewTemplate.id,
            kind: .stew,
            name: stewTemplate.name,
            startDayIndex: 0,
            durationDays: 5,
            ingredients: stewTemplate.ingredients
        )
        let meals = [
            PlannedMeal(dayIndex: 0, date: Date(), slot: .night, mealID: "rice_and_stew_egg", potID: "pot_1"),
            PlannedMeal(dayIndex: 2, date: Date(), slot: .night, mealID: "yam_and_stew", potID: "pot_1"),
            PlannedMeal(dayIndex: 4, date: Date(), slot: .night, mealID: "rice_and_stew_egg", potID: "pot_1")
        ]

        let lines = GroceryAggregator.aggregate(
            plannedMeals: meals,
            householdSize: 1,
            catalog: NigerianCatalogSeed.meals,
            ingredients: ingredients,
            scheduledPots: [pot]
        )

        // Chicken Stew pot is counted ONCE (1 kg chicken, 2 wraps tomatoes) — never 3x!
        XCTAssertEqual(lines.first { $0.ingredientID == "chicken" }?.roundedQuantity, 1.0)
        XCTAssertEqual(lines.first { $0.ingredientID == "tomatoes" }?.roundedQuantity, 2.0)
        // Base items (rice, yam) from paired meals ARE still counted.
        XCTAssertNotNil(lines.first { $0.ingredientID == "rice" })
        XCTAssertNotNil(lines.first { $0.ingredientID == "yam" })

        // Verify Stock-Up (rice, yam, tomato_paste) vs Fresh (chicken, tomatoes, ata_rodo) split sums to remainingEstimatedToBuy.
        let summary = GroceryAggregator.summarize(lines)
        XCTAssertGreaterThan(summary.remainingStockUpToBuy, 0)
        XCTAssertGreaterThan(summary.remainingFreshToBuy, 0)
        XCTAssertEqual(summary.remainingStockUpToBuy + summary.remainingFreshToBuy, summary.remainingEstimatedToBuy)
    }

    func testFreeSlotsExcludedFromGroceryList() {
        let meals = [
            PlannedMeal(dayIndex: 0, date: Date(), slot: .morning, mealID: "bread_and_tea_milk", isFree: true),
            PlannedMeal(dayIndex: 0, date: Date(), slot: .night, mealID: "yam_and_stew")
        ]
        let lines = GroceryAggregator.aggregate(
            plannedMeals: meals,
            householdSize: 1,
            catalog: NigerianCatalogSeed.meals,
            ingredients: NigerianCatalogSeed.ingredients
        )
        XCTAssertNil(lines.first { $0.ingredientID == "bread" })
        XCTAssertNotNil(lines.first { $0.ingredientID == "yam" })
    }

    func testPartialPantryQuantitySubtractsFromMarketToBuy() {
        var ingredients = NigerianCatalogSeed.ingredients
        if let idx = ingredients.firstIndex(where: { $0.id == "bread" }) {
            ingredients[idx].inPantry = true
            ingredients[idx].pantryQuantity = 1.0
            ingredients[idx].unitsPerMeal = 1.0
            ingredients[idx].unitPriceNaira = 800
        }
        if let idx = ingredients.firstIndex(where: { $0.id == "yam" }) {
            ingredients[idx].inPantry = true
            ingredients[idx].pantryQuantity = 3.0
            ingredients[idx].unitsPerMeal = 1.0
            ingredients[idx].unitPriceNaira = 2000
        }

        // 3 bread meals needed, 1 loaf at home -> Market should ask to buy 2 loaves (₦1,600).
        // 1 yam meal needed, 3 tubers at home -> Market should mark yam as haveAtHome (₦0).
        let meals = [
            PlannedMeal(dayIndex: 0, date: Date(), slot: .morning, mealID: "bread_and_tea_milk"),
            PlannedMeal(dayIndex: 1, date: Date(), slot: .morning, mealID: "bread_and_tea_milk"),
            PlannedMeal(dayIndex: 2, date: Date(), slot: .morning, mealID: "bread_and_tea_milk"),
            PlannedMeal(dayIndex: 0, date: Date(), slot: .night, mealID: "yam_and_stew")
        ]

        let lines = GroceryAggregator.aggregate(
            plannedMeals: meals,
            householdSize: 1,
            catalog: NigerianCatalogSeed.meals,
            ingredients: ingredients
        )

        let breadLine = lines.first { $0.ingredientID == "bread" }
        XCTAssertEqual(breadLine?.haveAtHome, false)
        XCTAssertEqual(breadLine?.roundedQuantity, 2.0)
        XCTAssertEqual(breadLine?.estimatedLineTotal, 1600)

        let yamLine = lines.first { $0.ingredientID == "yam" }
        XCTAssertEqual(yamLine?.haveAtHome, true)
    }
}
