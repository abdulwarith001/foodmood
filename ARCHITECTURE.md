# ARCHITECTURE.md — FoodMood

**FoodMood** is a pure-Swift, zero-dependency, local-first iOS 17+ grocery planning, meal discovery, and recurring-bill budgeting app tailored for the Nigerian context.

## Design Principles
1. **Zero dependencies & 100% offline v1:** Built purely with SwiftUI and Foundation.
2. **Honest math, zero fabricated prices:** All seeded ingredients start unpriced (`unitPriceNaira == nil`). The `BudgetEngine` never invents prices; it surfaces exact unpriced counts until you enter real local market rates.
3. **Meal-driven grocery scaling:** `GroceryAggregator` computes quantities strictly from the meals present on the active plan, rounded to realistic Nigerian market units (`derica`, `congo`, `paint bucket`, `bunch`, `tuber`, `crate`, `bottle`, `sachet`, `wrap`, `kg`, `piece`).
4. **AI-ready v2 seam:** `PlanInput` is a single `Codable` struct so an optional conversational AI parser can populate it in v2 without modifying the deterministic engines or views.

## Layer Map
- `FoodMood/Models/`
  - `CurrencyFormatting.swift` — explicit `₦` formatting & parsing, practical fractions (`½`, `⅓`, `1½`)
  - `BudgetModels.swift` — `SpendMode`, `BillItem`, `BillFrequency`, `VarietyPreference`, `PlanInput`
  - `CatalogModels.swift` — `MarketUnit`, `Ingredient`, `Meal`, `RecipeItem` (dual market + kitchen measures)
  - `PlanModels.swift` — `PlannedMeal`, `GroceryLine`, `TruthCheckResult`, `BudgetPlan`
- `FoodMood/Data/`
  - `NigerianCatalogSeed.swift` — curated Nigerian ingredients and dishes with offline step-by-step instructions and zero fake prices
- `FoodMood/Services/`
  - `FoodMoodStore.swift` — atomic `Codable` JSON store (`Application Support/FoodMood/store.json`), catalog merging, plan history, price book propagation
  - `BudgetEngine.swift` — bill proration, spendable food budget, honest `TruthCheckResult` + suggestions
  - `MealPlannerEngine.swift` — deterministic seeded generator with variety cooldowns, batch-cook groups, pantry-anchor reuse, and real-price weighting
  - `GroceryAggregator.swift` — plan-strict aggregation, pantry exclusion, live totals, plain-text WhatsApp share export
- `FoodMood/Views/`
  - `RootTabView.swift` — 4-tab layout (`Plan`, `Meals`, `Market`, `Bills`)
  - `Plan/` — dashboard, 5-step guided wizard, `TruthCheckCard`, `PlanHistoryView`
  - `Meals/` — schedule + catalog view, `MealDetailView` (kitchen quantities, cooking steps, YouTube search + saved tutorial URL), `MealSwapSheet`, `QuickPriceSheet`, `AddEditMealSheet`
  - `Market/` — market-run checklist, pantry toggle, actual paid editor, WhatsApp `ShareLink`
  - `Bills/` — recurring bill CRUD, period proration, paid/due checklist
