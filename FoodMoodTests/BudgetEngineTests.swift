import XCTest
@testable import FoodMood

final class BudgetEngineTests: XCTestCase {

    func testProratesRecurringBillsAcrossPlanDuration() {
        let fuel = BillItem(name: "Fuel", category: .fuel, amountNaira: 7000, frequency: .weekly)
        let gas = BillItem(name: "Gas", category: .cookingGas, amountNaira: 12000, frequency: .monthly)
        let data = BillItem(name: "Data", category: .data, amountNaira: 5000, frequency: .oneOff)
        let disabled = BillItem(name: "Disabled", category: .transport, amountNaira: 9000, frequency: .weekly, isEnabled: false)

        let total30 = BudgetEngine.totalBillsDeduction(
            bills: [fuel, gas, data, disabled],
            includedBillIDs: [fuel.id, gas.id, data.id, disabled.id],
            durationDays: 30
        )
        // Fuel: 7000 * (30/7) = 30000; Gas: 12000; Data: 5000; Disabled: 0 => 47000
        XCTAssertEqual(total30, Decimal(47000))

        let total7 = BudgetEngine.totalBillsDeduction(
            bills: [fuel, gas],
            includedBillIDs: [fuel.id, gas.id],
            durationDays: 7
        )
        // Fuel: 7000; Gas: 12000 * (7/30) = 2800 => 9800
        XCTAssertEqual(total7, Decimal(9800))
    }

    func testTruthCheckFlagsIncompletePricesWithoutFabricatingNumbers() {
        let input = PlanInput(totalBudgetNaira: 50000, durationDays: 30)
        let unpricedLine = GroceryLine(
            ingredientID: "plantain",
            ingredientName: "Ripe Plantain",
            category: .tubersAndPlantain,
            marketUnit: .bunch,
            rawQuantity: 1.0,
            roundedQuantity: 1.0,
            unitPriceNaira: nil,
            haveAtHome: false,
            isBought: false,
            actualPaidNaira: nil,
            mealCount: 3
        )
        let pricedLine = GroceryLine(
            ingredientID: "rice",
            ingredientName: "Parboiled Rice",
            category: .grainsAndStaples,
            marketUnit: .derica,
            rawQuantity: 2.0,
            roundedQuantity: 2.0,
            unitPriceNaira: 3000,
            haveAtHome: false,
            isBought: false,
            actualPaidNaira: nil,
            mealCount: 8
        )

        let result = BudgetEngine.truthCheck(
            input: input,
            groceryLines: [unpricedLine, pricedLine],
            billsDeduction: 10000
        )

        guard case .incompletePrices(let priced, let total, let unpricedIDs, let knownCost) = result.status else {
            return XCTFail("Expected .incompletePrices, got \(result.status)")
        }
        XCTAssertEqual(priced, 1)
        XCTAssertEqual(total, 2)
        XCTAssertEqual(unpricedIDs, ["plantain"])
        XCTAssertEqual(knownCost, Decimal(6000))
        XCTAssertEqual(result.foodBudget, Decimal(40000))
    }

    func testTruthCheckReportsShortfallWithConcreteSuggestions() {
        let input = PlanInput(totalBudgetNaira: 50000, durationDays: 30, spendMode: .lavish)
        let line = GroceryLine(
            ingredientID: "rice",
            ingredientName: "Parboiled Rice",
            category: .grainsAndStaples,
            marketUnit: .derica,
            rawQuantity: 10,
            roundedQuantity: 10,
            unitPriceNaira: 5000,
            haveAtHome: false,
            isBought: false,
            actualPaidNaira: nil,
            mealCount: 20
        )

        let result = BudgetEngine.truthCheck(input: input, groceryLines: [line], billsDeduction: 20000)

        guard case .shortfall(let estimated, let foodBudget, let shortfall) = result.status else {
            return XCTFail("Expected .shortfall, got \(result.status)")
        }
        XCTAssertEqual(estimated, Decimal(50000))
        XCTAssertEqual(foodBudget, Decimal(30000))
        XCTAssertEqual(shortfall, Decimal(20000))
        XCTAssertTrue(result.suggestions.contains { $0.action == .switchMode(.conservative) })
        XCTAssertTrue(result.suggestions.contains { if case .shortenDuration(let d) = $0.action { return d == 18 }; return false })
    }

    func testTruthCheckDetectsTightAndComfortableBudgets() {
        let input = PlanInput(totalBudgetNaira: 40000, durationDays: 14)
        let tightLine = GroceryLine(
            ingredientID: "beans",
            ingredientName: "Beans",
            category: .grainsAndStaples,
            marketUnit: .derica,
            rawQuantity: 10,
            roundedQuantity: 10,
            unitPriceNaira: 3800,
            haveAtHome: false,
            isBought: false,
            actualPaidNaira: nil,
            mealCount: 10
        )
        let tightResult = BudgetEngine.truthCheck(input: input, groceryLines: [tightLine], billsDeduction: 0)
        guard case .tight = tightResult.status else {
            return XCTFail("Expected .tight, got \(tightResult.status)")
        }

        let comfyLine = GroceryLine(
            ingredientID: "beans",
            ingredientName: "Beans",
            category: .grainsAndStaples,
            marketUnit: .derica,
            rawQuantity: 5,
            roundedQuantity: 5,
            unitPriceNaira: 3800,
            haveAtHome: false,
            isBought: false,
            actualPaidNaira: nil,
            mealCount: 5
        )
        let comfyResult = BudgetEngine.truthCheck(input: input, groceryLines: [comfyLine], billsDeduction: 0)
        guard case .comfortable = comfyResult.status else {
            return XCTFail("Expected .comfortable, got \(comfyResult.status)")
        }
    }
}
