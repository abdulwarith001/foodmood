import Foundation

// MARK: - Spending Mode

enum SpendMode: String, Codable, CaseIterable, Identifiable {
    case conservative
    case balanced
    case lavish

    var id: String { rawValue }

    var title: String {
        switch self {
        case .conservative: return "Conservative"
        case .balanced: return "Balanced"
        case .lavish: return "Lavish"
        }
    }

    var subtitle: String {
        switch self {
        case .conservative:
            return "Stretch every Naira — more staples, eggs, fish & batch cooks."
        case .balanced:
            return "Everyday comfort — steady variety without overspending."
        case .lavish:
            return "Treat yourself — richer proteins, plantain, dairy & snacks."
        }
    }

    var systemImage: String {
        switch self {
        case .conservative: return "shield.checkered"
        case .balanced: return "scalemass"
        case .lavish: return "sparkles"
        }
    }

    /// Relative tier ranking used by the deterministic planner.
    var tierRank: Int {
        switch self {
        case .conservative: return 0
        case .balanced: return 1
        case .lavish: return 2
        }
    }
}

// MARK: - Duration Presets

enum PlanDurationPreset: Int, CaseIterable, Identifiable {
    case oneWeek = 7
    case twoWeeks = 14
    case oneMonth = 30

    var id: Int { rawValue }

    var label: String {
        switch self {
        case .oneWeek: return "1 Week"
        case .twoWeeks: return "2 Weeks"
        case .oneMonth: return "1 Month"
        }
    }
}

// MARK: - Bills & Non-Food Expenses

enum BillCategory: String, Codable, CaseIterable, Identifiable {
    case fuel
    case cookingGas
    case electricity
    case data
    case transport
    case rentOrOther

    var id: String { rawValue }

    var title: String {
        switch self {
        case .fuel: return "Fuel"
        case .cookingGas: return "Cooking Gas"
        case .electricity: return "Electricity"
        case .data: return "Data & Airtime"
        case .transport: return "Transport"
        case .rentOrOther: return "Other Bill"
        }
    }

    var systemImage: String {
        switch self {
        case .fuel: return "fuelpump"
        case .cookingGas: return "flame"
        case .electricity: return "bolt"
        case .data: return "wifi"
        case .transport: return "bus"
        case .rentOrOther: return "receipt"
        }
    }
}

enum BillFrequency: String, Codable, CaseIterable, Identifiable {
    case daily
    case weekly
    case biweekly
    case monthly
    case oneOff

    var id: String { rawValue }

    var title: String {
        switch self {
        case .daily: return "Daily"
        case .weekly: return "Weekly"
        case .biweekly: return "Every 2 Weeks"
        case .monthly: return "Monthly"
        case .oneOff: return "One-Off (This Plan)"
        }
    }

    /// Computes how many times this bill occurs during a plan of `durationDays`.
    func occurrences(in durationDays: Int) -> Double {
        let days = Double(max(durationDays, 1))
        switch self {
        case .daily: return days
        case .weekly: return days / 7.0
        case .biweekly: return days / 14.0
        case .monthly: return days / 30.0
        case .oneOff: return 1.0
        }
    }
}

struct BillItem: Identifiable, Codable, Equatable {
    var id: UUID
    var name: String
    var category: BillCategory
    var amountNaira: Decimal
    var frequency: BillFrequency
    var isEnabled: Bool
    var isPaid: Bool
    var notes: String

    init(
        id: UUID = UUID(),
        name: String,
        category: BillCategory,
        amountNaira: Decimal,
        frequency: BillFrequency,
        isEnabled: Bool = true,
        isPaid: Bool = false,
        notes: String = ""
    ) {
        self.id = id
        self.name = name
        self.category = category
        self.amountNaira = amountNaira
        self.frequency = frequency
        self.isEnabled = isEnabled
        self.isPaid = isPaid
        self.notes = notes
    }

    /// Prorated cost of this bill over a given plan window.
    func proratedCost(forDays days: Int) -> Decimal {
        guard isEnabled else { return 0 }
        let value = amountNaira.doubleValue * frequency.occurrences(in: days)
        return Decimal(value.rounded())
    }
}

// MARK: - Meal Variety Preference

enum VarietyPreference: String, Codable, CaseIterable, Identifiable {
    case simple
    case mixed
    case adventurous

    var id: String { rawValue }

    var title: String {
        switch self {
        case .simple: return "Keep it Simple"
        case .mixed: return "Good Mix"
        case .adventurous: return "Surprise Me"
        }
    }

    var subtitle: String {
        switch self {
        case .simple: return "More batch-cooking & fewer ingredients to buy."
        case .mixed: return "Balanced variety across the week without waste."
        case .adventurous: return "Maximum variety — surface combos you rarely cook."
        }
    }

    /// Minimum number of slots before the exact same meal can reappear.
    var cooldownDays: Int {
        switch self {
        case .simple: return 2
        case .mixed: return 4
        case .adventurous: return 7
        }
    }
}

// MARK: - Guided Taste Profile & Batch Pot Preferences

enum FamilyFrequency: String, Codable, CaseIterable, Identifiable {
    case often
    case sometimes
    case rarely

    var id: String { rawValue }

    var title: String {
        switch self {
        case .often: return "Often"
        case .sometimes: return "Sometimes"
        case .rarely: return "Rarely"
        }
    }
}

enum StewProteinChoice: String, Codable, CaseIterable, Identifiable {
    case chicken
    case fish
    case egg
    case surprise

    var id: String { rawValue }

    var title: String {
        switch self {
        case .chicken: return "Chicken"
        case .fish: return "Titus Fish"
        case .egg: return "Boiled Egg"
        case .surprise: return "Surprise me"
        }
    }
}

enum SoupChoice: String, Codable, CaseIterable, Identifiable {
    case egusi
    case efoRiro
    case okra
    case surprise

    var id: String { rawValue }

    var title: String {
        switch self {
        case .egusi: return "Egusi"
        case .efoRiro: return "Efo Riro"
        case .okra: return "Okra"
        case .surprise: return "Surprise me"
        }
    }
}

/// Persisted user rhythm, pot strategy, food-family weights, and favorites for guided Groq planning.
struct UserTasteProfile: Codable, Equatable {
    var weekdaySlots: Set<MealSlot>
    var weekendSlots: Set<MealSlot>
    var quickWeekdayMornings: Bool
    var preferQuickOrBuyOutAfternoon: Bool
    var weekendTreatNights: Bool

    var cookStew: Bool
    var stewProtein: StewProteinChoice
    var stewDaysPerPot: Int

    var cookSoup: Bool
    var soupChoices: Set<SoupChoice>
    var soupDaysPerPot: Int

    /// Keyed by `MealCategory.rawValue`.
    var familyFrequencies: [String: FamilyFrequency]
    var favoriteMealIDs: Set<String>
    var dislikedMealIDs: Set<String>
    var moodNote: String

    init(
        weekdaySlots: Set<MealSlot> = [.morning, .night],
        weekendSlots: Set<MealSlot> = Set(MealSlot.allCases),
        quickWeekdayMornings: Bool = true,
        preferQuickOrBuyOutAfternoon: Bool = true,
        weekendTreatNights: Bool = true,
        cookStew: Bool = true,
        stewProtein: StewProteinChoice = .chicken,
        stewDaysPerPot: Int = 5,
        cookSoup: Bool = true,
        soupChoices: Set<SoupChoice> = [.egusi, .efoRiro],
        soupDaysPerPot: Int = 5,
        familyFrequencies: [String: FamilyFrequency] = [
            MealCategory.rice.rawValue: .often,
            MealCategory.beans.rawValue: .rarely,
            MealCategory.swallow.rawValue: .sometimes,
            MealCategory.pastaAndNoodles.rawValue: .sometimes,
            MealCategory.yamAndPotato.rawValue: .sometimes,
            MealCategory.plantain.rawValue: .sometimes,
            MealCategory.breadAndBreakfast.rawValue: .sometimes
        ],
        favoriteMealIDs: Set<String> = [],
        dislikedMealIDs: Set<String> = [],
        moodNote: String = ""
    ) {
        self.weekdaySlots = weekdaySlots
        self.weekendSlots = weekendSlots
        self.quickWeekdayMornings = quickWeekdayMornings
        self.preferQuickOrBuyOutAfternoon = preferQuickOrBuyOutAfternoon
        self.weekendTreatNights = weekendTreatNights
        self.cookStew = cookStew
        self.stewProtein = stewProtein
        self.stewDaysPerPot = max(2, stewDaysPerPot)
        self.cookSoup = cookSoup
        self.soupChoices = soupChoices.isEmpty ? [.surprise] : soupChoices
        self.soupDaysPerPot = max(2, soupDaysPerPot)
        self.familyFrequencies = familyFrequencies
        self.favoriteMealIDs = favoriteMealIDs
        self.dislikedMealIDs = dislikedMealIDs
        self.moodNote = moodNote
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let def = UserTasteProfile()
        weekdaySlots = try c.decodeIfPresent(Set<MealSlot>.self, forKey: .weekdaySlots) ?? def.weekdaySlots
        weekendSlots = try c.decodeIfPresent(Set<MealSlot>.self, forKey: .weekendSlots) ?? def.weekendSlots
        quickWeekdayMornings = try c.decodeIfPresent(Bool.self, forKey: .quickWeekdayMornings) ?? def.quickWeekdayMornings
        preferQuickOrBuyOutAfternoon = try c.decodeIfPresent(Bool.self, forKey: .preferQuickOrBuyOutAfternoon) ?? def.preferQuickOrBuyOutAfternoon
        weekendTreatNights = try c.decodeIfPresent(Bool.self, forKey: .weekendTreatNights) ?? def.weekendTreatNights
        cookStew = try c.decodeIfPresent(Bool.self, forKey: .cookStew) ?? def.cookStew
        stewProtein = try c.decodeIfPresent(StewProteinChoice.self, forKey: .stewProtein) ?? def.stewProtein
        stewDaysPerPot = max(2, try c.decodeIfPresent(Int.self, forKey: .stewDaysPerPot) ?? def.stewDaysPerPot)
        cookSoup = try c.decodeIfPresent(Bool.self, forKey: .cookSoup) ?? def.cookSoup
        soupChoices = try c.decodeIfPresent(Set<SoupChoice>.self, forKey: .soupChoices) ?? def.soupChoices
        soupDaysPerPot = max(2, try c.decodeIfPresent(Int.self, forKey: .soupDaysPerPot) ?? def.soupDaysPerPot)
        familyFrequencies = try c.decodeIfPresent([String: FamilyFrequency].self, forKey: .familyFrequencies) ?? def.familyFrequencies
        favoriteMealIDs = try c.decodeIfPresent(Set<String>.self, forKey: .favoriteMealIDs) ?? []
        dislikedMealIDs = try c.decodeIfPresent(Set<String>.self, forKey: .dislikedMealIDs) ?? []
        moodNote = try c.decodeIfPresent(String.self, forKey: .moodNote) ?? ""
    }

    func frequency(for category: MealCategory) -> FamilyFrequency {
        familyFrequencies[category.rawValue] ?? .sometimes
    }

    mutating func setFrequency(_ freq: FamilyFrequency, for category: MealCategory) {
        familyFrequencies[category.rawValue] = freq
    }
}

// MARK: - Pantry Planning Mode

enum PantryPlanMode: String, Codable, CaseIterable, Identifiable {
    case budget
    case useStockAndMix
    case strictlyStockOnly

    var id: String { rawValue }

    var title: String {
        switch self {
        case .budget: return "Budget Plan"
        case .useStockAndMix: return "Mix with Extras"
        case .strictlyStockOnly: return "Strictly What I Have"
        }
    }
}

// MARK: - Plan Input (Single Codable seam for v1 Wizard & optional v2 AI parser)

struct PlanInput: Codable, Equatable {
    var title: String
    var totalBudgetNaira: Decimal
    var durationDays: Int
    var startDate: Date
    var householdSize: Int
    var spendMode: SpendMode
    var varietyPreference: VarietyPreference
    var useBatchCooking: Bool
    var weekdaySlots: Set<MealSlot>
    var weekendSlots: Set<MealSlot>
    var enabledCategories: Set<MealCategory>
    var excludedIngredientIDs: Set<String>
    var includedBillIDs: Set<UUID>
    /// Typical cost of buying 1 meal outside (e.g., ₦1,000 for swallow/rice at a local spot). `nil` disables auto Eat-Out.
    var eatOutCostNaira: Decimal?
    /// Prefer quick / no-cook meals or eating out in the afternoon instead of heavy 40-min cooking.
    var preferQuickOrBuyOutAfternoon: Bool
    /// Whether this plan is a standard budget plan, mixes on-hand stock with extras, or stays strictly on pantry stock.
    var pantryMode: PantryPlanMode

    init(
        title: String = "",
        totalBudgetNaira: Decimal = 50000,
        durationDays: Int = 30,
        startDate: Date = Date(),
        householdSize: Int = 1,
        spendMode: SpendMode = .balanced,
        varietyPreference: VarietyPreference = .mixed,
        useBatchCooking: Bool = true,
        weekdaySlots: Set<MealSlot> = Set(MealSlot.allCases),
        weekendSlots: Set<MealSlot> = Set(MealSlot.allCases),
        enabledCategories: Set<MealCategory> = Set(MealCategory.allCases),
        excludedIngredientIDs: Set<String> = [],
        includedBillIDs: Set<UUID> = [],
        eatOutCostNaira: Decimal? = nil,
        preferQuickOrBuyOutAfternoon: Bool = true,
        pantryMode: PantryPlanMode = .budget
    ) {
        self.title = title
        self.totalBudgetNaira = totalBudgetNaira
        self.durationDays = max(1, durationDays)
        self.startDate = startDate
        self.householdSize = max(1, householdSize)
        self.spendMode = spendMode
        self.varietyPreference = varietyPreference
        self.useBatchCooking = useBatchCooking
        self.weekdaySlots = weekdaySlots
        self.weekendSlots = weekendSlots
        self.enabledCategories = enabledCategories
        self.excludedIngredientIDs = excludedIngredientIDs
        self.includedBillIDs = includedBillIDs
        self.eatOutCostNaira = eatOutCostNaira
        self.preferQuickOrBuyOutAfternoon = preferQuickOrBuyOutAfternoon
        self.pantryMode = pantryMode
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        title = try c.decodeIfPresent(String.self, forKey: .title) ?? ""
        totalBudgetNaira = try c.decodeIfPresent(Decimal.self, forKey: .totalBudgetNaira) ?? 50000
        durationDays = max(1, try c.decodeIfPresent(Int.self, forKey: .durationDays) ?? 30)
        startDate = try c.decodeIfPresent(Date.self, forKey: .startDate) ?? Date()
        householdSize = max(1, try c.decodeIfPresent(Int.self, forKey: .householdSize) ?? 1)
        spendMode = try c.decodeIfPresent(SpendMode.self, forKey: .spendMode) ?? .balanced
        varietyPreference = try c.decodeIfPresent(VarietyPreference.self, forKey: .varietyPreference) ?? .mixed
        useBatchCooking = try c.decodeIfPresent(Bool.self, forKey: .useBatchCooking) ?? true
        weekdaySlots = try c.decodeIfPresent(Set<MealSlot>.self, forKey: .weekdaySlots) ?? Set(MealSlot.allCases)
        weekendSlots = try c.decodeIfPresent(Set<MealSlot>.self, forKey: .weekendSlots) ?? Set(MealSlot.allCases)
        enabledCategories = try c.decodeIfPresent(Set<MealCategory>.self, forKey: .enabledCategories) ?? Set(MealCategory.allCases)
        excludedIngredientIDs = try c.decodeIfPresent(Set<String>.self, forKey: .excludedIngredientIDs) ?? []
        includedBillIDs = try c.decodeIfPresent(Set<UUID>.self, forKey: .includedBillIDs) ?? []
        eatOutCostNaira = try c.decodeIfPresent(Decimal.self, forKey: .eatOutCostNaira)
        preferQuickOrBuyOutAfternoon = try c.decodeIfPresent(Bool.self, forKey: .preferQuickOrBuyOutAfternoon) ?? true
        pantryMode = try c.decodeIfPresent(PantryPlanMode.self, forKey: .pantryMode) ?? .budget
    }

    func activeSlots(for date: Date, calendar: Calendar = .current) -> [MealSlot] {
        let isWeekend = calendar.isDateInWeekend(date)
        let selected = isWeekend ? weekendSlots : weekdaySlots
        return MealSlot.allCases.filter { selected.contains($0) }
    }
}
