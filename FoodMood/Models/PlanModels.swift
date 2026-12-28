import Foundation

// MARK: - Scheduled Batch Pots (Stew / Soup counted once on Market)

struct ScheduledPot: Identifiable, Codable, Equatable {
    var id: String
    var templateID: String
    var kind: PotKind
    var name: String
    var startDayIndex: Int
    var durationDays: Int
    var ingredients: [RecipeItem]

    var endDayIndex: Int {
        startDayIndex + max(1, durationDays) - 1
    }

    var ingredientIDs: Set<String> {
        Set(ingredients.map(\.ingredientID))
    }

    func covers(dayIndex: Int) -> Bool {
        dayIndex >= startDayIndex && dayIndex <= endDayIndex
    }

    /// Estimated total cost to cook this stew/soup pot based on user-entered Kitchen prices.
    func estimatedCost(
        householdSize: Int,
        ingredientsByID: [String: Ingredient],
        excludedIngredientIDs: Set<String> = []
    ) -> Decimal {
        let scale = max(1.0, Double(householdSize))
        var total = 0.0
        for item in ingredients {
            guard let ing = ingredientsByID[item.ingredientID] else { continue }
            if ing.inPantry || ing.isMinorSeasoning { continue }
            if excludedIngredientIDs.contains(ing.id) && ing.isOptionalFlavoring { continue }
            guard let price = ing.unitPriceNaira, price > 0 else { continue }
            let rawUnits = ing.quantityPerServing(for: item.marketQuantityPerServing) * scale
            total += rawUnits * price.doubleValue
        }
        return Decimal(total.rounded())
    }
}

// MARK: - Daily Plan & Scheduled Meals

struct PlannedMeal: Identifiable, Codable, Equatable {
    var id: UUID
    var dayIndex: Int
    var date: Date
    var slot: MealSlot
    var mealID: String
    var isLocked: Bool
    var batchNote: String?
    /// True when FoodMood recommends buying this meal outside instead of cooking (excluded from Market list!).
    var isEatOut: Bool
    /// Reserved allowance for buying this meal outside (scaled by householdSize).
    var eatOutCostNaira: Decimal?
    /// Optional ID of a `ScheduledPot` (e.g. Chicken Stew or Egusi Soup) this meal pairs with.
    /// When set, pot ingredients are counted once on Market and this meal only adds its base (rice, yam, eba, etc.).
    var potID: String?
    /// True when the user explicitly leaves this slot free (no meal planned, ₦0 cost, excluded from Market & Eat-Out).
    var isFree: Bool
    /// True when the user marks this meal as cooked / eaten.
    var isCompleted: Bool

    init(
        id: UUID = UUID(),
        dayIndex: Int,
        date: Date,
        slot: MealSlot,
        mealID: String,
        isLocked: Bool = false,
        batchNote: String? = nil,
        isEatOut: Bool = false,
        eatOutCostNaira: Decimal? = nil,
        potID: String? = nil,
        isFree: Bool = false,
        isCompleted: Bool = false
    ) {
        self.id = id
        self.dayIndex = dayIndex
        self.date = date
        self.slot = slot
        self.mealID = mealID
        self.isLocked = isLocked
        self.batchNote = batchNote
        self.isEatOut = isEatOut
        self.eatOutCostNaira = eatOutCostNaira
        self.potID = potID
        self.isFree = isFree
        self.isCompleted = isCompleted
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        dayIndex = try c.decode(Int.self, forKey: .dayIndex)
        date = try c.decode(Date.self, forKey: .date)
        slot = try c.decode(MealSlot.self, forKey: .slot)
        mealID = try c.decode(String.self, forKey: .mealID)
        isLocked = try c.decodeIfPresent(Bool.self, forKey: .isLocked) ?? false
        batchNote = try c.decodeIfPresent(String.self, forKey: .batchNote)
        isEatOut = try c.decodeIfPresent(Bool.self, forKey: .isEatOut) ?? false
        eatOutCostNaira = try c.decodeIfPresent(Decimal.self, forKey: .eatOutCostNaira)
        potID = try c.decodeIfPresent(String.self, forKey: .potID)
        isFree = try c.decodeIfPresent(Bool.self, forKey: .isFree) ?? false
        isCompleted = try c.decodeIfPresent(Bool.self, forKey: .isCompleted) ?? false
    }
}

struct DayPlan: Identifiable, Equatable {
    var id: Int { dayIndex }
    var dayIndex: Int
    var date: Date
    var meals: [PlannedMeal]
}

// MARK: - Aggregated Grocery Line

struct GroceryLine: Identifiable, Codable, Equatable {
    var id: String { ingredientID }
    var ingredientID: String
    var ingredientName: String
    var category: IngredientCategory
    var marketUnit: MarketUnit
    var rawQuantity: Double
    var roundedQuantity: Double
    /// Snapshot of unit price at aggregation time (updated whenever user edits price).
    var unitPriceNaira: Decimal?
    var haveAtHome: Bool
    var isBought: Bool
    /// Optional actual amount the user paid in the market for this line.
    var actualPaidNaira: Decimal?
    var mealCount: Int

    var estimatedLineTotal: Decimal? {
        guard let unitPriceNaira, unitPriceNaira > 0 else { return nil }
        return Decimal((roundedQuantity * unitPriceNaira.doubleValue).rounded())
    }

    var effectiveSpend: Decimal {
        if haveAtHome { return 0 }
        if let actualPaidNaira { return actualPaidNaira }
        if isBought, let est = estimatedLineTotal { return est }
        return 0
    }

    var needsPrice: Bool {
        guard !haveAtHome else { return false }
        guard let unitPriceNaira else { return true }
        return unitPriceNaira <= 0
    }

    /// True for fresh perishables meant to be bought as you go (Keep Cash) instead of Day-1 bulk stock-up.
    var isPerishable: Bool {
        Ingredient.perishableIDs.contains(ingredientID)
    }
}

// MARK: - Truth Check

enum TruthCheckStatus: Equatable {
    case incompletePrices(pricedCount: Int, totalCount: Int, unpricedIDs: [String], knownCost: Decimal)
    case comfortable(estimatedCost: Decimal, foodBudget: Decimal, surplus: Decimal)
    case tight(estimatedCost: Decimal, foodBudget: Decimal, surplus: Decimal)
    case shortfall(estimatedCost: Decimal, foodBudget: Decimal, shortfall: Decimal)
}

struct TruthCheckSuggestion: Identifiable, Equatable {
    enum ActionKind: Equatable {
        case shortenDuration(days: Int)
        case switchMode(SpendMode)
        case skipAfternoonWeekdays
        case increaseBudget(byAmount: Decimal)
        case priceUnpricedItems
    }

    var id: String
    var title: String
    var detail: String
    var systemImage: String
    var action: ActionKind
}

struct TruthCheckResult: Equatable {
    var status: TruthCheckStatus
    var totalBudget: Decimal
    var billsDeduction: Decimal
    var foodBudget: Decimal
    var suggestions: [TruthCheckSuggestion]

    var headline: String {
        switch status {
        case .incompletePrices(let priced, let total, _, _):
            let missing = max(0, total - priced)
            return "\(missing) \(missing == 1 ? "item needs" : "items need") your market price"
        case .comfortable:
            return "This plan fits your budget comfortably"
        case .tight:
            return "This plan fits, but the margin is tight"
        case .shortfall:
            return "Honest check: this money won't be enough"
        }
    }
}

// MARK: - Saved Budget Plan

struct BudgetPlan: Identifiable, Codable, Equatable {
    var id: UUID
    var createdAt: Date
    var updatedAt: Date
    var input: PlanInput
    var plannedMeals: [PlannedMeal]
    var scheduledPots: [ScheduledPot]
    var groceryLines: [GroceryLine]
    var totalBillsDeduction: Decimal
    /// Optional single real market-trip total entered when skipping item-by-item pricing.
    var loggedActualTripSpend: Decimal?

    init(
        id: UUID = UUID(),
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        input: PlanInput,
        plannedMeals: [PlannedMeal],
        scheduledPots: [ScheduledPot] = [],
        groceryLines: [GroceryLine],
        totalBillsDeduction: Decimal,
        loggedActualTripSpend: Decimal? = nil
    ) {
        self.id = id
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.input = input
        self.plannedMeals = plannedMeals
        self.scheduledPots = scheduledPots
        self.groceryLines = groceryLines
        self.totalBillsDeduction = totalBillsDeduction
        self.loggedActualTripSpend = loggedActualTripSpend
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        createdAt = try c.decode(Date.self, forKey: .createdAt)
        updatedAt = try c.decode(Date.self, forKey: .updatedAt)
        input = try c.decode(PlanInput.self, forKey: .input)
        plannedMeals = try c.decode([PlannedMeal].self, forKey: .plannedMeals)
        scheduledPots = try c.decodeIfPresent([ScheduledPot].self, forKey: .scheduledPots) ?? []
        groceryLines = try c.decode([GroceryLine].self, forKey: .groceryLines)
        totalBillsDeduction = try c.decode(Decimal.self, forKey: .totalBillsDeduction)
        loggedActualTripSpend = try c.decodeIfPresent(Decimal.self, forKey: .loggedActualTripSpend)
    }

    var displayTitle: String {
        let trimmed = input.title.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed }
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        let start = formatter.string(from: input.startDate)
        return "\(input.durationDays)-Day Plan · \(start)"
    }

    var spendableFoodBudget: Decimal {
        let raw = input.totalBudgetNaira.doubleValue - totalBillsDeduction.doubleValue
        return Decimal(max(0, raw.rounded()))
    }

    /// Total cash reserved for meals scheduled as "Buy Outside" (not on the Market list).
    var totalEatOutAllowance: Decimal {
        let total = plannedMeals
            .filter(\.isEatOut)
            .reduce(0.0) { $0 + ($1.eatOutCostNaira?.doubleValue ?? 0) }
        return Decimal(total.rounded())
    }

    /// Food budget available strictly for groceries after deducting bills and Eat-Out meals.
    var groceryBudget: Decimal {
        let raw = spendableFoodBudget.doubleValue - totalEatOutAllowance.doubleValue
        return Decimal(max(0, raw.rounded()))
    }

    var mealsByDay: [DayPlan] {
        let grouped = Dictionary(grouping: plannedMeals, by: \.dayIndex)
        return grouped.keys.sorted().map { idx in
            let dayMeals = (grouped[idx] ?? []).sorted { a, b in
                let order: [MealSlot] = [.morning, .afternoon, .night]
                return (order.firstIndex(of: a.slot) ?? 0) < (order.firstIndex(of: b.slot) ?? 0)
            }
            let date = dayMeals.first?.date ?? Calendar.current.date(byAdding: .day, value: idx, to: input.startDate) ?? input.startDate
            return DayPlan(dayIndex: idx, date: date, meals: dayMeals)
        }
    }
}
