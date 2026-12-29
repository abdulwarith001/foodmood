import Foundation

// MARK: - Local Nigerian Market Units

enum MarketUnit: String, Codable, CaseIterable, Identifiable {
    case derica
    case congo
    case paintBucket
    case bottle
    case sachet
    case crate
    case tuber
    case bunch
    case wrap
    case kg
    case piece
    case loaf
    case tin
    case pack
    case custardBucket
    case cup
    case carton

    var id: String { rawValue }

    var singular: String {
        switch self {
        case .derica: return "derica"
        case .congo: return "congo"
        case .paintBucket: return "paint bucket"
        case .bottle: return "bottle"
        case .sachet: return "sachet"
        case .crate: return "crate"
        case .tuber: return "tuber"
        case .bunch: return "bunch"
        case .wrap: return "wrap"
        case .kg: return "kg"
        case .piece: return "piece"
        case .loaf: return "loaf"
        case .tin: return "tin"
        case .pack: return "pack"
        case .custardBucket: return "custard bucket"
        case .cup: return "cup"
        case .carton: return "carton"
        }
    }

    var plural: String {
        switch self {
        case .derica: return "dericas"
        case .congo: return "congos"
        case .paintBucket: return "paint buckets"
        case .bottle: return "bottles"
        case .sachet: return "sachets"
        case .crate: return "crates"
        case .tuber: return "tubers"
        case .bunch: return "bunches"
        case .wrap: return "wraps"
        case .kg: return "kg"
        case .piece: return "pieces"
        case .loaf: return "loaves"
        case .tin: return "tins"
        case .pack: return "packs"
        case .custardBucket: return "custard buckets"
        case .cup: return "cups"
        case .carton: return "cartons"
        }
    }

    /// Whether Nigerian markets commonly sell half measures (e.g., ½ derica, 1½ congo).
    var allowsHalfStep: Bool {
        switch self {
        case .derica, .congo, .paintBucket, .kg, .custardBucket, .cup:
            return true
        case .bottle, .sachet, .crate, .tuber, .bunch, .wrap, .piece, .loaf, .tin, .pack, .carton:
            return false
        }
    }

    func display(for quantity: Double) -> String {
        let formattedQty = QuantityFormat.string(from: quantity)
        let label = quantity <= 1.0 ? singular : plural
        return "\(formattedQty) \(label)"
    }

    /// Rounds raw aggregated market quantities according to realistic Nigerian buying increments.
    func roundForMarket(_ raw: Double) -> Double {
        guard raw > 0 else { return 0 }
        if allowsHalfStep {
            return ceil(raw * 2.0) / 2.0
        }
        return ceil(raw)
    }

    /// Units that can be swapped interchangeably for dry grains/flours/staples.
    static let dryMeasureUnits: [MarketUnit] = [.kg, .derica, .congo, .paintBucket, .cup]

    /// Units that can be swapped interchangeably for packaged goods (e.g., spaghetti piece/pack, Indomie carton).
    static let packagedUnits: [MarketUnit] = [.piece, .pack, .carton]

    var isDryMeasure: Bool {
        Self.dryMeasureUnits.contains(self)
    }

    var isPackagedMeasure: Bool {
        Self.packagedUnits.contains(self) || self == .sachet || self == .tin
    }

    var hasSelectableBuyingUnit: Bool {
        isDryMeasure || isPackagedMeasure
    }

    /// Approximate weight in kg for 1 unit of common Nigerian dry staples (documented baseline).
    /// - 1 derica ≈ 0.85 kg (rice/beans/garri average)
    /// - 1 congo (SW Nigeria) ≈ 1.7 kg (≈ 2 dericas)
    /// - 1 paint bucket ≈ 3.83 kg (≈ 4.5 dericas, user-aligned 4–5 dericas)
    /// - 1 cup ≈ 0.21 kg (≈ 0.25 derica)
    var approximateKgFactor: Double? {
        switch self {
        case .kg: return 1.0
        case .derica: return 0.85
        case .congo: return 1.70
        case .paintBucket: return 3.825
        case .cup: return 0.2125
        default: return nil
        }
    }

    /// Converts a quantity between compatible units (dry measures OR packaged piece/pack/carton).
    static func convert(_ value: Double, from source: MarketUnit, to target: MarketUnit, itemsPerCarton: Int? = nil) -> Double {
        if source == target { return value }
        if let fromKg = source.approximateKgFactor,
           let toKg = target.approximateKgFactor,
           toKg > 0 {
            return (value * fromKg) / toKg
        }
        let singleUnits: Set<MarketUnit> = [.piece, .pack, .sachet, .tin]
        let countPerCarton = Double(max(1, itemsPerCarton ?? 40))
        if singleUnits.contains(source) && singleUnits.contains(target) {
            return value
        }
        if singleUnits.contains(source) && target == .carton {
            return value / countPerCarton
        }
        if source == .carton && singleUnits.contains(target) {
            return value * countPerCarton
        }
        return value
    }

    func compatibleBuyingUnits() -> [MarketUnit] {
        if isDryMeasure { return Self.dryMeasureUnits }
        if isPackagedMeasure { return Self.packagedUnits }
        return [self]
    }
}

// MARK: - Price Source

enum PriceSource: Codable, Equatable {
    case none
    case user
    case reference(label: String, asOf: String)

    var shortLabel: String {
        switch self {
        case .none: return "Unpriced"
        case .user: return "You"
        case .reference(let label, let asOf): return "Ref · \(label) (\(asOf))"
        }
    }

    var isReference: Bool {
        if case .reference = self { return true }
        return false
    }

    var isUser: Bool {
        if case .user = self { return true }
        return false
    }
}

// MARK: - Ingredients

enum IngredientCategory: String, Codable, CaseIterable, Identifiable {
    case grainsAndStaples
    case tubersAndPlantain
    case proteins
    case oilsAndSeasonings
    case freshProduce
    case dairyAndBreakfast
    case snacksAndDrinks

    var id: String { rawValue }

    var title: String {
        switch self {
        case .grainsAndStaples: return "Grains & Staples"
        case .tubersAndPlantain: return "Tubers & Plantain"
        case .proteins: return "Proteins"
        case .oilsAndSeasonings: return "Oils & Seasonings"
        case .freshProduce: return "Fresh Produce & Pepper Mix"
        case .dairyAndBreakfast: return "Dairy & Breakfast"
        case .snacksAndDrinks: return "Snacks & Pantry"
        }
    }

    var systemImage: String {
        switch self {
        case .grainsAndStaples: return "takeoutbag.and.cup.and.straw"
        case .tubersAndPlantain: return "leaf"
        case .proteins: return "fish"
        case .oilsAndSeasonings: return "drop"
        case .freshProduce: return "carrot"
        case .dairyAndBreakfast: return "cup.and.saucer"
        case .snacksAndDrinks: return "birthday.cake"
        }
    }
}

struct Ingredient: Identifiable, Codable, Equatable {
    var id: String
    var name: String
    var category: IngredientCategory
    /// Current buying unit chosen by the user (e.g., kg for rice, paint bucket for garri).
    var marketUnit: MarketUnit
    /// Seed/recipe canonical unit used to convert meal recipe quantities accurately when the user switches `marketUnit`.
    var baseRecipeUnit: MarketUnit
    /// Price per 1 `marketUnit` in Naira. `nil` means unpriced.
    var unitPriceNaira: Decimal?
    var priceSource: PriceSource
    var lastPriceUpdatedAt: Date?
    /// True when the user already has this item at home (automatically starts as "at home" on new plans).
    var inPantry: Bool
    /// Optional exact amount on hand in `marketUnit` (e.g. `0.5` paint bucket, `1` pack, `10` eggs).
    /// When `nil` and `inPantry == true`, treated as "plenty" (covers the whole plan).
    var pantryQuantity: Double?
    /// True when the user doesn't eat/use this item (hidden from active Prices and blocked from meal suggestions).
    var isExcluded: Bool
    /// Optional pack/piece count inside 1 carton (e.g., 40 for standard Indomie carton, 20 for spaghetti).
    var itemsPerCarton: Int?
    /// Optional user override for how many single-person meals 1 `marketUnit` lasts (e.g., 1 = use whole wrap at once, 2 = lasts 2 meals).
    var mealsPerUnit: Int?
    /// Optional user override for how many `marketUnit`s are used in 1 single-person meal (e.g., 2 wraps of ogi per meal).
    var unitsPerMeal: Double?
    var isCustom: Bool

    init(
        id: String,
        name: String,
        category: IngredientCategory,
        marketUnit: MarketUnit,
        baseRecipeUnit: MarketUnit? = nil,
        unitPriceNaira: Decimal? = nil,
        priceSource: PriceSource? = nil,
        lastPriceUpdatedAt: Date? = nil,
        inPantry: Bool = false,
        pantryQuantity: Double? = nil,
        isExcluded: Bool = false,
        itemsPerCarton: Int? = nil,
        mealsPerUnit: Int? = nil,
        unitsPerMeal: Double? = nil,
        isCustom: Bool = false
    ) {
        self.id = id
        self.name = name
        self.category = category
        self.marketUnit = marketUnit
        self.baseRecipeUnit = baseRecipeUnit ?? marketUnit
        self.unitPriceNaira = unitPriceNaira
        if let priceSource {
            self.priceSource = priceSource
        } else {
            self.priceSource = (unitPriceNaira ?? 0) > 0 ? .user : .none
        }
        self.lastPriceUpdatedAt = lastPriceUpdatedAt
        self.inPantry = inPantry
        self.pantryQuantity = pantryQuantity
        self.isExcluded = isExcluded
        self.itemsPerCarton = itemsPerCarton
        self.mealsPerUnit = mealsPerUnit
        self.unitsPerMeal = unitsPerMeal
        self.isCustom = isCustom
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        category = try c.decode(IngredientCategory.self, forKey: .category)
        marketUnit = try c.decode(MarketUnit.self, forKey: .marketUnit)
        baseRecipeUnit = try c.decodeIfPresent(MarketUnit.self, forKey: .baseRecipeUnit) ?? marketUnit
        unitPriceNaira = try c.decodeIfPresent(Decimal.self, forKey: .unitPriceNaira)
        if let decodedSource = try c.decodeIfPresent(PriceSource.self, forKey: .priceSource) {
            priceSource = decodedSource
        } else {
            priceSource = (unitPriceNaira ?? 0) > 0 ? .user : .none
        }
        lastPriceUpdatedAt = try c.decodeIfPresent(Date.self, forKey: .lastPriceUpdatedAt)
        inPantry = try c.decodeIfPresent(Bool.self, forKey: .inPantry) ?? false
        pantryQuantity = try c.decodeIfPresent(Double.self, forKey: .pantryQuantity)
        isExcluded = try c.decodeIfPresent(Bool.self, forKey: .isExcluded) ?? false
        itemsPerCarton = try c.decodeIfPresent(Int.self, forKey: .itemsPerCarton)
        mealsPerUnit = try c.decodeIfPresent(Int.self, forKey: .mealsPerUnit)
        unitsPerMeal = try c.decodeIfPresent(Double.self, forKey: .unitsPerMeal)
        isCustom = try c.decodeIfPresent(Bool.self, forKey: .isCustom) ?? false
    }

    /// Long-lasting pantry/seasoning essentials (2–3+ months) that shouldn't clutter
    /// meal cost estimates, the 80% readiness gate, or your monthly To-Buy total by default.
    static let minorSeasoningIDs: Set<String> = [
        "salt", "maggi", "curry", "thyme", "dry_pepper", "baking_powder", "pepper_soup_spice", "iru", "sugar"
    ]

    /// Optional flavorings/aromatics: removing them in Kitchen skips them in recipes & Market
    /// instead of banning the whole meal (unlike core items such as oats, semo, or beef).
    static let optionalFlavoringIDs: Set<String> = [
        "crayfish", "tatashe", "iru", "ginger_garlic", "green_pepper",
        "curry", "thyme", "dry_pepper", "maggi", "salt", "sugar"
    ]

    /// Perishable fresh items typically bought every few days rather than stocked up on Day 1.
    static let perishableIDs: Set<String> = [
        "bread", "plantain", "tomatoes", "ata_rodo", "onions", "efo_leaf", "okra",
        "ewedu_leaf", "pap_ogi", "titus_fish", "chicken", "beef", "banana",
        "carrot", "green_pepper", "tatashe"
    ]

    var isMinorSeasoning: Bool {
        Self.minorSeasoningIDs.contains(id)
    }

    var isOptionalFlavoring: Bool {
        Self.optionalFlavoringIDs.contains(id)
    }

    var isPerishable: Bool {
        Self.perishableIDs.contains(id)
    }

    var hasPrice: Bool {
        guard let price = unitPriceNaira else { return false }
        return price > 0
    }

    /// True when handled for planning (priced, already at home, or a minor seasoning).
    var isReadyForPlanning: Bool {
        hasPrice || inPantry || isMinorSeasoning
    }

    /// Converts a recipe's `marketQuantityPerServing` (stored in `baseRecipeUnit`) to the user's chosen `marketUnit`.
    func convertFromBaseUnit(_ quantityInBaseUnit: Double) -> Double {
        MarketUnit.convert(quantityInBaseUnit, from: baseRecipeUnit, to: marketUnit, itemsPerCarton: itemsPerCarton)
    }

    /// Returns per-serving consumption in `marketUnit`, honoring `unitsPerMeal` (e.g. 2 ogi) or `mealsPerUnit` (e.g. 1 carton lasts 12 meals).
    func quantityPerServing(for baseRecipeQuantity: Double) -> Double {
        if let units = unitsPerMeal, units > 0 {
            return units
        }
        if let meals = mealsPerUnit, meals > 0 {
            return 1.0 / Double(meals)
        }
        return convertFromBaseUnit(baseRecipeQuantity)
    }
}

enum PotKind: String, Codable, CaseIterable, Identifiable {
    case stew
    case soup

    var id: String { rawValue }

    var title: String {
        switch self {
        case .stew: return "Stew Pot"
        case .soup: return "Soup Pot"
        }
    }
}

/// Reusable 1-pot Nigerian stew or soup batch recipe counted ONCE on Market when scheduled.
struct BatchPotTemplate: Identifiable, Codable, Equatable {
    var id: String
    var kind: PotKind
    var name: String
    var ingredients: [RecipeItem]
}

// MARK: - Meals

enum MealSlot: String, Codable, CaseIterable, Identifiable {
    case morning
    case afternoon
    case night

    var id: String { rawValue }

    var title: String {
        switch self {
        case .morning: return "Morning"
        case .afternoon: return "Afternoon"
        case .night: return "Night"
        }
    }

    var systemImage: String {
        switch self {
        case .morning: return "sunrise"
        case .afternoon: return "sun.max"
        case .night: return "moon.stars"
        }
    }
}

enum MealCategory: String, Codable, CaseIterable, Identifiable {
    case rice
    case beans
    case swallow
    case yamAndPotato
    case plantain
    case pastaAndNoodles
    case breadAndBreakfast
    case garriAndLight

    var id: String { rawValue }

    var title: String {
        switch self {
        case .rice: return "Rice Dishes"
        case .beans: return "Beans & Legumes"
        case .swallow: return "Swallows & Soups"
        case .yamAndPotato: return "Yam & Potato"
        case .plantain: return "Plantain Combos"
        case .pastaAndNoodles: return "Pasta & Noodles"
        case .breadAndBreakfast: return "Bread, Tea & Breakfast"
        case .garriAndLight: return "Garri & Light Meals"
        }
    }

    var systemImage: String {
        switch self {
        case .rice: return "fork.knife"
        case .beans: return "circle.grid.2x2"
        case .swallow: return "bowl"
        case .yamAndPotato: return "square.grid.2x2"
        case .plantain: return "leaf.fill"
        case .pastaAndNoodles: return "flame.fill"
        case .breadAndBreakfast: return "cup.and.saucer.fill"
        case .garriAndLight: return "takeoutbag"
        }
    }
}

/// Ingredient usage inside a single serving of a meal.
struct RecipeItem: Codable, Equatable, Identifiable {
    var id: String { ingredientID }
    var ingredientID: String
    /// Quantity consumed per 1 person per serving, expressed in the ingredient's `marketUnit`.
    var marketQuantityPerServing: Double
    /// Human-friendly kitchen quantity per 1 person (e.g., 2 for "2 seasoning cubes").
    var kitchenQuantityPerServing: Double
    /// Human-friendly unit label in the kitchen (e.g., "seasoning cube", "tbsp", "pinch", "medium bulb").
    var kitchenUnit: String
    var kitchenNote: String?

    init(
        ingredientID: String,
        marketQuantityPerServing: Double,
        kitchenQuantityPerServing: Double,
        kitchenUnit: String,
        kitchenNote: String? = nil
    ) {
        self.ingredientID = ingredientID
        self.marketQuantityPerServing = marketQuantityPerServing
        self.kitchenQuantityPerServing = kitchenQuantityPerServing
        self.kitchenUnit = kitchenUnit
        self.kitchenNote = kitchenNote
    }

    /// Formats the kitchen-friendly cooking line scaled to `servings`.
    func formattedKitchenAmount(servings: Int) -> String {
        let scaled = kitchenQuantityPerServing * Double(max(1, servings))
        let numberText = QuantityFormat.cookingNumber(scaled)
        let suffix: String
        if let note = kitchenNote, !note.isEmpty {
            suffix = "\(kitchenUnit) (\(note))"
        } else {
            suffix = kitchenUnit
        }
        return "\(numberText) \(suffix)".trimmingCharacters(in: .whitespaces)
    }
}

enum CookingEffort: String, Codable, CaseIterable {
    case noCook
    case quick
    case normal
    case heavy

    var title: String {
        switch self {
        case .noCook: return "No cook"
        case .quick: return "Quick"
        case .normal: return "Standard"
        case .heavy: return "Heavy pot"
        }
    }
}

struct Meal: Identifiable, Codable, Equatable {
    var id: String
    var name: String
    var summary: String
    var category: MealCategory
    var allowedSlots: Set<MealSlot>
    /// Lowest spend mode where this meal naturally fits.
    var minimumTier: SpendMode
    /// Optional shared cooking batch key (e.g., "tomatoStew", "egusiSoup") so one pot serves multiple meals.
    var batchGroup: String?
    var prepMinutes: Int
    var cookMinutes: Int
    var ingredients: [RecipeItem]
    var steps: [String]
    /// Optional verified tutorial URL saved by the user.
    var savedTutorialURL: String?
    var isCustom: Bool

    init(
        id: String,
        name: String,
        summary: String,
        category: MealCategory,
        allowedSlots: Set<MealSlot>,
        minimumTier: SpendMode,
        batchGroup: String? = nil,
        prepMinutes: Int = 15,
        cookMinutes: Int = 30,
        ingredients: [RecipeItem],
        steps: [String] = [],
        savedTutorialURL: String? = nil,
        isCustom: Bool = false
    ) {
        self.id = id
        self.name = name
        self.summary = summary
        self.category = category
        self.allowedSlots = allowedSlots
        self.minimumTier = minimumTier
        self.batchGroup = batchGroup
        self.prepMinutes = prepMinutes
        self.cookMinutes = cookMinutes
        self.ingredients = ingredients
        self.steps = steps
        self.savedTutorialURL = savedTutorialURL
        self.isCustom = isCustom
    }

    var totalMinutes: Int { prepMinutes + cookMinutes }

    /// Derived cooking effort used to avoid scheduling heavy pots for casual afternoon slots.
    var cookingEffort: CookingEffort {
        if cookMinutes == 0 { return .noCook }
        if totalMinutes <= 26 { return .quick }
        if totalMinutes <= 36 { return .normal }
        return .heavy
    }

    /// Stricter dish-family key so related dishes (e.g., Akara & Pap + Bread & Akara, or all Beans dishes)
    /// don't repeat back-to-back or twice in the same day.
    var varietyGroup: String {
        if id.contains("akara") { return "akara" }
        if id == "moi_moi_and_pap" || category == .beans { return "beans" }
        if id.contains("jollof") && category == .rice { return "jollof_rice" }
        if category == .rice { return "rice" }
        if category == .plantain { return "plantain" }
        if category == .yamAndPotato { return "yam_potato" }
        if id.contains("noodles") { return "noodles" }
        if id.contains("spaghetti") { return "spaghetti" }
        if id.contains("garri") { return "garri" }
        if category == .swallow { return "swallow" }
        return id
    }

    /// Always-working YouTube search URL (avoids hardcoded or guessed video IDs).
    var youtubeSearchURL: URL? {
        var components = URLComponents(string: "https://www.youtube.com/results")
        components?.queryItems = [
            URLQueryItem(name: "search_query", value: "how to cook \(name) nigerian recipe")
        ]
        return components?.url
    }

    var userTutorialURL: URL? {
        guard let raw = savedTutorialURL?.trimmingCharacters(in: .whitespacesAndNewlines),
              !raw.isEmpty,
              let url = URL(string: raw),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https" else {
            return nil
        }
        return url
    }

    /// True only when the meal relies on a core (non-optional) excluded ingredient.
    func isBlocked(by excludedIngredientIDs: Set<String>) -> Bool {
        ingredients.contains { item in
            excludedIngredientIDs.contains(item.ingredientID)
                && !Ingredient.optionalFlavoringIDs.contains(item.ingredientID)
        }
    }

    /// Computes meal cost for `householdSize` if ALL its active ingredients are priced; otherwise returns known total + missing IDs.
    func estimatedCost(
        for householdSize: Int,
        ingredientsByID: [String: Ingredient],
        excludedIngredientIDs: Set<String> = []
    ) -> (knownCost: Decimal, missingIngredientIDs: [String]) {
        var total: Double = 0
        var missing: [String] = []
        let servings = Double(max(1, householdSize))

        for item in ingredients {
            if excludedIngredientIDs.contains(item.ingredientID) && Ingredient.optionalFlavoringIDs.contains(item.ingredientID) {
                continue
            }
            guard let ingredient = ingredientsByID[item.ingredientID] else {
                missing.append(item.ingredientID)
                continue
            }
            if ingredient.inPantry {
                // Items already at home do not add to meal cost.
                continue
            }
            if ingredient.isMinorSeasoning && !ingredient.hasPrice {
                // Don't block meal cost estimates over unpriced salt/maggi/spices.
                continue
            }
            guard let price = ingredient.unitPriceNaira,
                  price > 0 else {
                missing.append(item.ingredientID)
                continue
            }
            total += ingredient.quantityPerServing(for: item.marketQuantityPerServing) * servings * price.doubleValue
        }
        return (Decimal(total.rounded()), missing)
    }
}
