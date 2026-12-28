import XCTest
@testable import FoodMood

@MainActor
final class FoodMoodStoreTests: XCTestCase {

    func testAtomicPersistenceRoundTripAndSeedIntegrity() throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let storeURL = tempDir.appendingPathComponent("store.json")
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let store = FoodMoodStore(fileURL: storeURL)
        // Verify seed starts with zero fabricated prices.
        XCTAssertTrue(store.ingredients.allSatisfy { $0.unitPriceNaira == nil })

        store.updateIngredientPrice(ingredientID: "plantain", price: 4500)
        store.addBill(BillItem(name: "Fuel", category: .fuel, amountNaira: 10000, frequency: .weekly))
        let plan = store.createAndActivatePlan(from: PlanInput(totalBudgetNaira: 80000, durationDays: 14), seed: 123)

        let reloaded = FoodMoodStore(fileURL: storeURL)
        XCTAssertEqual(reloaded.ingredientsByID["plantain"]?.unitPriceNaira, Decimal(4500))
        XCTAssertEqual(reloaded.bills.count, 1)
        XCTAssertEqual(reloaded.activePlan?.id, plan.id)
        XCTAssertGreaterThan(reloaded.activePlan?.groceryLines.count ?? 0, 0)
    }

    func testEverySeedMealReferencesValidIngredients() {
        let validIDs = Set(NigerianCatalogSeed.ingredients.map(\.id))
        for meal in NigerianCatalogSeed.meals {
            XCTAssertFalse(meal.allowedSlots.isEmpty, "\(meal.id) must allow at least one slot")
            XCTAssertFalse(meal.steps.isEmpty, "\(meal.id) should include offline cooking steps")
            for item in meal.ingredients {
                XCTAssertTrue(validIDs.contains(item.ingredientID), "Meal \(meal.id) references unknown ingredient '\(item.ingredientID)'")
            }
        }
    }

    func testUserPricesAndPantryZeroCostAndSingleBeansIngredient() {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let storeURL = tempDir.appendingPathComponent("store.json")
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let store = FoodMoodStore(fileURL: storeURL)
        // Only one consolidated Beans ingredient (no duplicate white beans).
        XCTAssertEqual(store.ingredientsByID["beans"]?.name, "Beans")
        XCTAssertNil(store.ingredientsByID["black_eyed_beans"])

        // User sets their own real prices & buying units
        store.updateIngredientPrice(ingredientID: "bread", price: 800)
        store.updateIngredientUnit(ingredientID: "garri", newUnit: .paintBucket)
        store.updateIngredientPrice(ingredientID: "garri", price: 1000)
        store.updateIngredientUnit(ingredientID: "rice", newUnit: .kg)
        store.updateIngredientPrice(ingredientID: "rice", price: 1500)

        XCTAssertEqual(store.ingredientsByID["bread"]?.unitPriceNaira, Decimal(800))
        XCTAssertEqual(store.ingredientsByID["garri"]?.marketUnit, .paintBucket)
        XCTAssertEqual(store.ingredientsByID["rice"]?.unitPriceNaira, Decimal(1500))

        // Marking an item as At Home must exclude it from meal cost calculations (₦0).
        store.updateIngredientPrice(ingredientID: "milk", price: 200)
        store.updateIngredientUnitsPerMeal(ingredientID: "milk", unitsPerMeal: 2)
        store.updateIngredientUnitsPerMeal(ingredientID: "bread", unitsPerMeal: 1)
        let teaMeal = store.mealsByID["bread_and_tea_milk"]!
        let costBeforePantry = teaMeal.estimatedCost(for: 1, ingredientsByID: store.ingredientsByID).knownCost
        XCTAssertEqual(costBeforePantry, Decimal(1200))

        store.toggleIngredientPantry("bread")
        let costWithBreadAtHome = teaMeal.estimatedCost(for: 1, ingredientsByID: store.ingredientsByID).knownCost
        XCTAssertEqual(costWithBreadAtHome, Decimal(400))
    }

    func testDryMeasureUnitConversionMatchesNigerianMarketEquivalents() {
        let onePaintInDerica = MarketUnit.convert(1.0, from: .paintBucket, to: .derica)
        XCTAssertEqual(onePaintInDerica, 4.5, accuracy: 0.01)

        let oneDericaInKg = MarketUnit.convert(1.0, from: .derica, to: .kg)
        XCTAssertEqual(oneDericaInKg, 0.85, accuracy: 0.01)

        // 1 kg of rice converted back to derica should be ~1.18 dericas
        let oneKgInDerica = MarketUnit.convert(1.0, from: .kg, to: .derica)
        XCTAssertEqual(oneKgInDerica, 1.176, accuracy: 0.01)
    }

    func testEightyPercentPriceReadinessGate() {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let storeURL = tempDir.appendingPathComponent("store.json")
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let store = FoodMoodStore(fileURL: storeURL)
        XCTAssertFalse(store.isReadyToPlan)
        let remainingNeeded = store.remainingPricesToUnlockPlan
        let unreadyItems = store.activeIngredients.filter { !$0.isReadyForPlanning }

        for ing in unreadyItems.prefix(remainingNeeded - 1) {
            store.updateIngredientPrice(ingredientID: ing.id, price: 1000)
        }
        XCTAssertFalse(store.isReadyToPlan)
        XCTAssertEqual(store.remainingPricesToUnlockPlan, 1)

        if let next = unreadyItems.dropFirst(remainingNeeded - 1).first {
            store.updateIngredientPrice(ingredientID: next.id, price: 1000)
        }
        XCTAssertTrue(store.isReadyToPlan)
        XCTAssertEqual(store.remainingPricesToUnlockPlan, 0)
    }

    func testApplyGroqCuratedPlanValidatesIDsAndExcludesEatOutFromMarketList() {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let storeURL = tempDir.appendingPathComponent("store.json")
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let store = FoodMoodStore(fileURL: storeURL)
        let input = PlanInput(
            totalBudgetNaira: 40000,
            durationDays: 2,
            householdSize: 1,
            weekdaySlots: [.morning, .afternoon, .night],
            weekendSlots: [.morning, .afternoon, .night],
            eatOutCostNaira: 1000
        )
        let aiSlots = [
            GroqPlannedSlot(dayIndex: 0, slot: "morning", mealID: "cornflakes_milk", isEatOut: false, reason: "Fast morning"),
            GroqPlannedSlot(dayIndex: 0, slot: "afternoon", mealID: "amala_ewedu_stew", isEatOut: true, reason: "Cheaper outside"),
            GroqPlannedSlot(dayIndex: 0, slot: "night", mealID: "fake_hallucinated_meal_id", isEatOut: false, reason: "Should be rejected")
        ]
        let plan = store.applyGroqCuratedPlan(input: input, curatedSlots: aiSlots, curatedDays: 1)

        // Valid meal kept, hallucinated ID replaced cleanly by deterministic fallback
        XCTAssertEqual(plan.plannedMeals.first(where: { $0.dayIndex == 0 && $0.slot == .morning })?.mealID, "cornflakes_milk")
        XCTAssertNotEqual(plan.plannedMeals.first(where: { $0.dayIndex == 0 && $0.slot == .night })?.mealID, "fake_hallucinated_meal_id")

        // Eat-out meal reserves ₦1,000 per day (2 days cycle = ₦2,000) and stays OUT of Market list
        XCTAssertEqual(plan.totalEatOutAllowance, Decimal(2000))
        let cookedOnlyLines = GroceryAggregator.aggregate(
            plannedMeals: plan.plannedMeals.filter { !$0.isEatOut },
            householdSize: 1,
            catalog: store.meals,
            ingredients: store.ingredients
        )
        XCTAssertEqual(plan.groceryLines, cookedOnlyLines)
    }

    func testPantryAndRemovedIngredientsShapeReadinessAndMealPlan() {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let storeURL = tempDir.appendingPathComponent("store.json")
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let store = FoodMoodStore(fileURL: storeURL)
        let initialActiveCount = store.activeIngredients.count

        // Removing oats and semo shrinks the active denominator & blocks meals using them.
        store.toggleIngredientExcluded("oats")
        store.toggleIngredientExcluded("semo")
        XCTAssertEqual(store.activeIngredients.count, initialActiveCount - 2)
        XCTAssertTrue(store.excludedIngredientIDs.contains("oats"))
        XCTAssertTrue(store.excludedIngredientIDs.contains("semo"))

        // Marking yam_flour as already at home adds 1 on top of the 8 auto-ready minor seasonings.
        let baselineReady = store.pricedIngredientCount
        store.toggleIngredientPantry("yam_flour")
        XCTAssertEqual(store.pricedIngredientCount, baselineReady + 1)

        // Generate a plan — must never include oats or semo, and yam_flour (if used) starts haveAtHome.
        let plan = store.createAndActivatePlan(from: PlanInput(totalBudgetNaira: 100000, durationDays: 14), seed: 44)
        let mealsByID = store.mealsByID
        for scheduled in plan.plannedMeals {
            if let meal = mealsByID[scheduled.mealID] {
                XCTAssertFalse(meal.ingredients.contains { $0.ingredientID == "oats" })
                XCTAssertFalse(meal.ingredients.contains { $0.ingredientID == "semo" })
            }
        }
        if let yamFlourLine = plan.groceryLines.first(where: { $0.ingredientID == "yam_flour" }) {
            XCTAssertTrue(yamFlourLine.haveAtHome)
        }

        // Restoring oats brings it back cleanly.
        store.toggleIngredientExcluded("oats")
        XCTAssertFalse(store.excludedIngredientIDs.contains("oats"))
        XCTAssertEqual(store.activeIngredients.count, initialActiveCount - 1)
    }

    func testPackagedUnitConversionsForSpaghettiAndIndomieCarton() {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let storeURL = tempDir.appendingPathComponent("store.json")
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let store = FoodMoodStore(fileURL: storeURL)
        // Spaghetti: switch pack -> piece (1:1), set ₦1,000
        store.updateIngredientUnit(ingredientID: "spaghetti", newUnit: .piece)
        store.updateIngredientPrice(ingredientID: "spaghetti", price: 1000)
        XCTAssertEqual(store.ingredientsByID["spaghetti"]?.marketUnit, .piece)
        XCTAssertEqual(store.ingredientsByID["spaghetti"]?.unitPriceNaira, Decimal(1000))

        // Instant Noodles: switch pack -> carton of 40, set ₦10,000 => 1 pack costs ₦250
        store.updateIngredientUnit(ingredientID: "noodles", newUnit: .carton, itemsPerCarton: 40)
        store.updateIngredientPrice(ingredientID: "noodles", price: 10000)
        guard let noodles = store.ingredientsByID["noodles"] else { return XCTFail("Missing noodles") }
        XCTAssertEqual(noodles.marketUnit, .carton)
        XCTAssertEqual(noodles.itemsPerCarton, 40)
        let singlePackInCartons = noodles.convertFromBaseUnit(1.0)
        XCTAssertEqual(singlePackInCartons, 0.025, accuracy: 0.0001)
        XCTAssertEqual((singlePackInCartons * noodles.unitPriceNaira!.doubleValue).rounded(), 250)
    }

    func testMealsPerUnitControlsExactWrapAndBunchQuantities() {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let storeURL = tempDir.appendingPathComponent("store.json")
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let store = FoodMoodStore(fileURL: storeURL)
        // Use 1 whole wrap of ata_rodo per meal => 2 meals require 2 wraps.
        store.updateIngredientMealsPerUnit(ingredientID: "ata_rodo", mealsPerUnit: 1)
        let twoMeals = [
            PlannedMeal(dayIndex: 0, date: Date(), slot: .morning, mealID: "plantain_and_egg"),
            PlannedMeal(dayIndex: 1, date: Date(), slot: .morning, mealID: "plantain_and_egg")
        ]
        let linesOnce = GroceryAggregator.aggregate(
            plannedMeals: twoMeals,
            householdSize: 1,
            catalog: store.meals,
            ingredients: store.ingredients
        )
        XCTAssertEqual(linesOnce.first { $0.ingredientID == "ata_rodo" }?.roundedQuantity, 2.0)

        // 1 wrap lasts 2 meals => 2 meals require 1 wrap.
        store.updateIngredientMealsPerUnit(ingredientID: "ata_rodo", mealsPerUnit: 2)
        let linesTwice = GroceryAggregator.aggregate(
            plannedMeals: twoMeals,
            householdSize: 1,
            catalog: store.meals,
            ingredients: store.ingredients
        )
        XCTAssertEqual(linesTwice.first { $0.ingredientID == "ata_rodo" }?.roundedQuantity, 1.0)

        // Ogi: 2 wraps per meal at ₦100 each => ₦200/meal, 2 meals = 4 wraps.
        store.updateIngredientPrice(ingredientID: "pap_ogi", price: 100)
        store.updateIngredientUnitsPerMeal(ingredientID: "pap_ogi", unitsPerMeal: 2)
        let papMeals = [
            PlannedMeal(dayIndex: 0, date: Date(), slot: .morning, mealID: "akara_and_pap"),
            PlannedMeal(dayIndex: 1, date: Date(), slot: .morning, mealID: "moi_moi_and_pap")
        ]
        let papLines = GroceryAggregator.aggregate(
            plannedMeals: papMeals,
            householdSize: 1,
            catalog: store.meals,
            ingredients: store.ingredients
        )
        XCTAssertEqual(papLines.first { $0.ingredientID == "pap_ogi" }?.roundedQuantity, 4.0)
        XCTAssertEqual(papLines.first { $0.ingredientID == "pap_ogi" }?.estimatedLineTotal, Decimal(400))
    }

    func testMergeMealsRefreshesBuiltInSeedQuantitiesWhilePreservingTutorialURL() {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let storeURL = tempDir.appendingPathComponent("store.json")
        defer { try? FileManager.default.removeItem(at: tempDir) }

        // Simulate an older persisted snapshot with stale plantain: 0.33 bunch on boiled_plantain_fish_stew.
        var oldMeals = NigerianCatalogSeed.meals
        if let idx = oldMeals.firstIndex(where: { $0.id == "boiled_plantain_fish_stew" }) {
            oldMeals[idx].savedTutorialURL = "https://youtube.com/watch?v=example"
            if let pIdx = oldMeals[idx].ingredients.firstIndex(where: { $0.ingredientID == "plantain" }) {
                oldMeals[idx].ingredients[pIdx].marketQuantityPerServing = 0.33
            }
        }
        let snapshot = FoodMoodSnapshot(ingredients: NigerianCatalogSeed.ingredients, meals: oldMeals, bills: [])
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        try? FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        try? encoder.encode(snapshot).write(to: storeURL)

        let reloaded = FoodMoodStore(fileURL: storeURL)
        let meal = reloaded.mealsByID["boiled_plantain_fish_stew"]
        XCTAssertEqual(meal?.ingredients.first(where: { $0.ingredientID == "plantain" })?.marketQuantityPerServing, 1.0)
        XCTAssertEqual(meal?.savedTutorialURL, "https://youtube.com/watch?v=example")
    }

    func testExcludedOptionalFlavoringsDoNotBlockMealsOrEnterMarketList() {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let storeURL = tempDir.appendingPathComponent("store.json")
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let store = FoodMoodStore(fileURL: storeURL)
        // Excluding optional flavorings must NOT ban swallows, rice, chicken, or beans dishes.
        let excluded: Set<String> = ["crayfish", "tatashe", "iru", "ginger_garlic", "green_pepper"]
        for id in excluded {
            store.toggleIngredientExcluded(id)
        }

        let eligibleMeals = store.meals.filter { !$0.isBlocked(by: store.excludedIngredientIDs) }
        XCTAssertGreaterThan(eligibleMeals.count, 50)
        XCTAssertTrue(eligibleMeals.contains { $0.id == "rice_and_stew_egg" })
        XCTAssertTrue(eligibleMeals.contains { $0.category == .swallow })

        // Core excluded items still block their meals.
        store.toggleIngredientExcluded("oats")
        XCTAssertTrue(store.meals.first { $0.ingredients.contains(where: { $0.ingredientID == "oats" }) }!.isBlocked(by: store.excludedIngredientIDs))

        // Generated plan's Market list must never include excluded optional flavorings.
        let plan = store.createAndActivatePlan(from: PlanInput(totalBudgetNaira: 150000, durationDays: 14), seed: 7)
        for id in excluded {
            XCTAssertFalse(plan.groceryLines.contains { $0.ingredientID == id }, "Excluded flavoring \(id) leaked into Market list")
        }
    }

    func testTasteProfilePersistsAcrossStoreReload() {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let storeURL = tempDir.appendingPathComponent("store.json")
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let store = FoodMoodStore(fileURL: storeURL)
        var profile = store.tasteProfile
        profile.stewProtein = .fish
        profile.stewDaysPerPot = 4
        profile.soupChoices = [.egusi, .okra]
        profile.soupDaysPerPot = 5
        profile.setFrequency(.often, for: .rice)
        profile.setFrequency(.rarely, for: .beans)
        profile.favoriteMealIDs = ["white_rice_and_egusi"]
        profile.moodNote = "More rice and fish this week"
        store.updateTasteProfile(profile)

        let reloaded = FoodMoodStore(fileURL: storeURL)
        XCTAssertEqual(reloaded.tasteProfile.stewProtein, .fish)
        XCTAssertEqual(reloaded.tasteProfile.stewDaysPerPot, 4)
        XCTAssertEqual(reloaded.tasteProfile.soupChoices, [.egusi, .okra])
        XCTAssertEqual(reloaded.tasteProfile.frequency(for: .rice), .often)
        XCTAssertEqual(reloaded.tasteProfile.frequency(for: .beans), .rarely)
        XCTAssertEqual(reloaded.tasteProfile.favoriteMealIDs, ["white_rice_and_egusi"])
        XCTAssertEqual(reloaded.tasteProfile.moodNote, "More rice and fish this week")
    }

    func testDailyControlsReorderCompletedPushRanOutAndBackupRoundTrip() throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let storeURL = tempDir.appendingPathComponent("store.json")
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let store = FoodMoodStore(fileURL: storeURL)
        store.updateIngredientPrice(ingredientID: "rice", price: 5000)
        store.toggleIngredientPantry("bread")
        XCTAssertTrue(store.ingredientsByID["bread"]?.inPantry == true)

        _ = store.createAndActivatePlan(from: PlanInput(totalBudgetNaira: 80000, durationDays: 7), seed: 11)
        guard let day0Meals = store.activePlan?.mealsByDay.first?.meals, day0Meals.count >= 2 else {
            return XCTFail("Expected at least 2 meals on Day 0")
        }

        // 1. Toggle completed ("Ate this")
        let firstID = day0Meals[0].id
        store.toggleMealCompleted(plannedMealID: firstID)
        XCTAssertTrue(store.activePlan?.plannedMeals.first { $0.id == firstID }?.isCompleted == true)

        // 2. Reorder slots on Day 0 preserves UUID identity while reassigning slots
        let secondID = day0Meals[1].id
        store.reorderSlotsOnDay(dayIndex: 0, from: IndexSet(integer: 0), to: 2)
        let afterReorder = store.activePlan!.mealsByDay[0].meals
        XCTAssertEqual(afterReorder[0].id, secondID)
        XCTAssertEqual(afterReorder[1].id, firstID)
        XCTAssertEqual(afterReorder[0].slot, .morning)

        // 3. Push meal to tomorrow swaps Day 0 and Day 1 same-slot meals
        let day0MorningMealID = store.activePlan!.mealsByDay[0].meals[0].mealID
        let day0MorningSlotID = store.activePlan!.mealsByDay[0].meals[0].id
        store.pushMealToTomorrow(plannedMealID: day0MorningSlotID)
        let day1Morning = store.activePlan!.mealsByDay[1].meals.first { $0.slot == .morning }
        XCTAssertEqual(day1Morning?.mealID, day0MorningMealID)

        // 4. Ran out flips Kitchen inPantry to false
        store.markIngredientRanOut(ingredientID: "bread")
        XCTAssertEqual(store.ingredientsByID["bread"]?.inPantry, false)

        // 5. Export & Import backup round-trip into a fresh store
        let backupData = try store.exportJSONData()
        let secondURL = tempDir.appendingPathComponent("restored.json")
        let restored = FoodMoodStore(fileURL: secondURL)
        try restored.importJSONData(backupData)
        XCTAssertEqual(restored.ingredientsByID["rice"]?.unitPriceNaira, 5000)
        XCTAssertEqual(restored.plans.count, 1)
    }
}
