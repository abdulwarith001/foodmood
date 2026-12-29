import Foundation

// MARK: - Structured AI Extraction Models

struct GroqBillUpdate: Codable, Equatable, Identifiable {
    var id: String { "\(name)_\(frequency)" }
    var name: String
    var category: String?
    var amountNaira: Double
    var frequency: String
}

struct GroqPriceUpdate: Codable, Equatable, Identifiable {
    var id: String { ingredientID }
    var ingredientID: String
    var priceNaira: Double
    var unit: String?
}

struct GroqParsedSetup: Codable, Equatable {
    var totalBudgetNaira: Double?
    var durationDays: Int?
    var householdSize: Int?
    var spendMode: String?
    var eatOutCostNaira: Double?
    var preferQuickOrBuyOutAfternoon: Bool?
    var excludedIngredientIDs: [String]?
    var bills: [GroqBillUpdate]?
    var prices: [GroqPriceUpdate]?
    var summary: String?
}

struct GroqScheduledPot: Codable, Equatable, Identifiable {
    var id: String
    var templateID: String
    var startDayIndex: Int
    var durationDays: Int
}

struct GroqPlannedSlot: Codable, Equatable, Identifiable {
    var id: String { "\(dayIndex)_\(slot)_\(mealID ?? "eat_out")" }
    var dayIndex: Int
    var slot: String
    var mealID: String?
    var isEatOut: Bool?
    var potID: String?
    var reason: String?
}

struct GroqCuratedSchedule: Codable, Equatable {
    var notes: String?
    var pots: [GroqScheduledPot]?
    var slots: [GroqPlannedSlot]
}

enum GroqError: LocalizedError {
    case missingAPIKey
    case invalidEndpoint
    case httpError(statusCode: Int, message: String)
    case emptyResponse
    case invalidJSON(String)

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "Add your free Groq API key in Settings first."
        case .invalidEndpoint:
            return "Invalid Groq endpoint URL."
        case .httpError(let code, let message):
            return "Groq returned HTTP \(code): \(message)"
        case .emptyResponse:
            return "Groq returned an empty response."
        case .invalidJSON(let detail):
            return "Could not read AI response as JSON: \(detail)"
        }
    }
}

/// Pure URLSession client for Groq's free-tier OpenAI-compatible chat completions API.
/// Stores the API key strictly in iOS Keychain (never hardcoded or committed).
enum GroqService {
    static let apiKeyAccount = "groq_api_key"
    static let modelDefaultsKey = "foodmood_groq_model"
    static let defaultModel = "openai/gpt-oss-120b"
    private static let retiredDefaultModels: Set<String> = ["llama-3.3-70b-versatile"]
    private static let endpoint = "https://api.groq.com/openai/v1/chat/completions"
    private static let modelsEndpoint = "https://api.groq.com/openai/v1/models"

    static var savedAPIKey: String? {
        let key = KeychainHelper.read(account: apiKeyAccount)?.trimmingCharacters(in: .whitespacesAndNewlines)
        return (key?.isEmpty == false) ? key : nil
    }

    static var savedModel: String {
        let stored = UserDefaults.standard.string(forKey: modelDefaultsKey)?.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let stored, !stored.isEmpty, !retiredDefaultModels.contains(stored) else {
            return defaultModel
        }
        return stored
    }

    static func saveSettings(apiKey: String, model: String) {
        let cleanKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleanKey.isEmpty {
            KeychainHelper.delete(account: apiKeyAccount)
        } else {
            _ = KeychainHelper.save(cleanKey, account: apiKeyAccount)
        }
        let cleanModel = model.trimmingCharacters(in: .whitespacesAndNewlines)
        UserDefaults.standard.set(cleanModel.isEmpty ? defaultModel : cleanModel, forKey: modelDefaultsKey)
    }

    /// Fetches live model IDs available to the provided (or saved) Groq API key.
    static func fetchAvailableModels(apiKey: String? = nil) async throws -> [String] {
        let rawKey = (apiKey ?? savedAPIKey)?.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let key = rawKey, !key.isEmpty else {
            throw GroqError.missingAPIKey
        }
        guard let url = URL(string: modelsEndpoint) else {
            throw GroqError.invalidEndpoint
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 15
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw GroqError.emptyResponse
        }
        guard (200...299).contains(http.statusCode) else {
            let errText = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw GroqError.httpError(statusCode: http.statusCode, message: String(errText.prefix(240)))
        }

        struct ModelsEnvelope: Decodable {
            struct ModelItem: Decodable {
                let id: String
            }
            let data: [ModelItem]
        }

        do {
            let envelope = try JSONDecoder().decode(ModelsEnvelope.self, from: data)
            let ids = envelope.data.map(\.id).sorted()
            guard !ids.isEmpty else {
                throw GroqError.emptyResponse
            }
            return ids
        } catch let error as GroqError {
            throw error
        } catch {
            throw GroqError.invalidJSON(error.localizedDescription)
        }
    }

    private struct ChatCompletionEnvelope: Decodable {
        struct Choice: Decodable {
            struct Message: Decodable {
                let content: String?
            }
            let message: Message
        }
        let choices: [Choice]
    }

    private static func sendJSONCompletion<T: Decodable>(
        systemPrompt: String,
        userPrompt: String,
        temperature: Double,
        maxCompletionTokens: Int,
        timeout: TimeInterval,
        onRetryWait: (@MainActor (String) -> Void)? = nil
    ) async throws -> T {
        guard let apiKey = savedAPIKey else {
            throw GroqError.missingAPIKey
        }
        guard let url = URL(string: endpoint) else {
            throw GroqError.invalidEndpoint
        }

        let model = savedModel
        var body: [String: Any] = [
            "model": model,
            "temperature": temperature,
            "max_completion_tokens": maxCompletionTokens,
            "response_format": ["type": "json_object"],
            "messages": [
                ["role": "system", "content": systemPrompt],
                ["role": "user", "content": userPrompt]
            ]
        ]

        // gpt-oss reasoning models default to medium effort and can exhaust completion tokens
        // on hidden chain-of-thought before emitting JSON unless kept concise.
        if model.hasPrefix("openai/gpt-oss") {
            body["reasoning_effort"] = "low"
        }

        let payloadData = try JSONSerialization.data(withJSONObject: body)
        let maxAttempts = 3

        for attempt in 1...maxAttempts {
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.timeoutInterval = timeout
            request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = payloadData

            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                throw GroqError.emptyResponse
            }

            if http.statusCode == 429 && attempt < maxAttempts {
                let retryHeader = http.value(forHTTPHeaderField: "Retry-After").flatMap(Double.init)
                let waitSeconds = max(2.0, min(15.0, (retryHeader ?? 3.0) + 0.5))
                if let onRetryWait {
                    await onRetryWait("Pausing \(Int(waitSeconds.rounded()))s for Groq rate limit...")
                }
                try await Task.sleep(nanoseconds: UInt64(waitSeconds * 1_000_000_000))
                continue
            }

            guard (200...299).contains(http.statusCode) else {
                let errText = String(data: data, encoding: .utf8) ?? "Unknown error"
                throw GroqError.httpError(statusCode: http.statusCode, message: String(errText.prefix(320)))
            }

            let envelope = try JSONDecoder().decode(ChatCompletionEnvelope.self, from: data)
            guard let content = envelope.choices.first?.message.content,
                  !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  let jsonData = content.data(using: .utf8) else {
                throw GroqError.emptyResponse
            }

            do {
                return try JSONDecoder().decode(T.self, from: jsonData)
            } catch {
                throw GroqError.invalidJSON(error.localizedDescription)
            }
        }

        throw GroqError.emptyResponse
    }

    static func parseNaturalInput(
        _ userText: String,
        ingredients: [Ingredient]
    ) async throws -> GroqParsedSetup {
        let ingredientIndex = ingredients.map { "\($0.id) (\($0.name), unit:\($0.marketUnit.rawValue))" }.joined(separator: ", ")
        let systemPrompt = """
        You parse Nigerian grocery budgets, market prices, bills, and meal preferences into strict JSON.
        NEVER invent prices or bills the user did NOT mention. Leave unmentioned fields null or empty.
        Valid ingredient IDs: \(ingredientIndex).
        Valid unit strings: kg, derica, congo, paintBucket, cup, bottle, sachet, crate, tuber, bunch, wrap, piece, loaf, tin, pack.
        Valid spendMode values: conservative, balanced, lavish.
        Valid bill category values: fuel, cookingGas, electricity, data, transport, rentOrOther.
        Valid bill frequency values: daily, weekly, biweekly, monthly, oneOff.
        Return ONLY a JSON object with keys:
        {
          "totalBudgetNaira": number|null,
          "durationDays": integer|null,
          "householdSize": integer|null,
          "spendMode": "conservative"|"balanced"|"lavish"|null,
          "eatOutCostNaira": number|null,
          "preferQuickOrBuyOutAfternoon": boolean|null,
          "excludedIngredientIDs": [string],
          "bills": [{"name": string, "category": string, "amountNaira": number, "frequency": string}],
          "prices": [{"ingredientID": string, "priceNaira": number, "unit": string|null}],
          "summary": string
        }
        """

        return try await sendJSONCompletion(
            systemPrompt: systemPrompt,
            userPrompt: userText,
            temperature: 0.1,
            maxCompletionTokens: 4096,
            timeout: 30
        )
    }

    /// Asks Groq to curate realistic Nigerian meals using ONLY valid catalog `mealID`s.
    /// Caps a single AI generation at 14 days to keep JSON reliable; Swift validates every ID & does all math.
    static func curateMealPlan(
        moodRequest: String,
        input: PlanInput,
        foodBudgetNaira: Decimal,
        catalog: [Meal],
        ingredients: [Ingredient],
        calendar: Calendar = .current
    ) async throws -> (schedule: GroqCuratedSchedule, curatedDays: Int) {
        let curatedDays = min(max(1, input.durationDays), 14)
        let ingredientsByID = Dictionary(uniqueKeysWithValues: ingredients.map { ($0.id, $0) })

        let eligibleMeals = catalog.filter { meal in
            guard input.enabledCategories.contains(meal.category) else { return false }
            return !meal.isBlocked(by: input.excludedIngredientIDs)
        }
        guard !eligibleMeals.isEmpty else {
            throw GroqError.invalidJSON("No eligible meals remain after your exclusions.")
        }

        let catalogSummary = eligibleMeals.map { meal -> String in
            let cost = meal.estimatedCost(for: input.householdSize, ingredientsByID: ingredientsByID, excludedIngredientIDs: input.excludedIngredientIDs)
            let costText = cost.knownCost > 0 ? "₦\(Int(cost.knownCost.doubleValue.rounded()))" : "unpriced"
            let slotsText = MealSlot.allCases.filter { meal.allowedSlots.contains($0) }.map(\.rawValue).joined(separator: "/")
            return "\(meal.id) | \(meal.name) | \(meal.category.rawValue) | \(meal.cookingEffort.rawValue) \(meal.totalMinutes)m | slots:\(slotsText) | est:\(costText)"
        }.joined(separator: "\n")

        let startOfDay = calendar.startOfDay(for: input.startDate)
        let dayLines = (0..<curatedDays).compactMap { idx -> String? in
            guard let date = calendar.date(byAdding: .day, value: idx, to: startOfDay) else { return nil }
            let slots = input.activeSlots(for: date, calendar: calendar).map(\.rawValue).joined(separator: ",")
            let weekday = date.formatted(.dateTime.weekday(.abbreviated))
            return "dayIndex \(idx) (\(weekday)): slots [\(slots)]"
        }.joined(separator: "\n")

        let eatOutLine: String
        if let eo = input.eatOutCostNaira, eo > 0 {
            eatOutLine = "Eating out costs \(NairaFormat.string(from: eo)) per person per meal. Mark isEatOut=true when buying outside beats cooking solo or fits a busy afternoon."
        } else {
            eatOutLine = "No eating-out budget provided; only mark isEatOut=true if the user asks to buy outside."
        }

        let systemPrompt = """
        You are a practical Nigerian meal planner.
        Pick realistic day-by-day meals using ONLY the exact mealID values listed below.
        Rules:
        - NEVER invent a mealID not in the catalog.
        - Avoid heavy 40+ min pots (effort=heavy) in the afternoon slot when preferQuickOrBuyOutAfternoon is true.
        - Vary dishes across days; reuse batch-friendly pots sensibly without boring repeats.
        - Respect the user's real food budget (\(NairaFormat.string(from: foodBudgetNaira)) for \(input.durationDays) days, household=\(input.householdSize), mode=\(input.spendMode.rawValue)).
        - \(eatOutLine)
        - Keep each `reason` under 8 words.

        Catalog:
        \(catalogSummary)

        Days to schedule:
        \(dayLines)

        Return ONLY a JSON object:
        {
          "notes": string,
          "slots": [
            {"dayIndex": integer, "slot": "morning"|"afternoon"|"night", "mealID": string, "isEatOut": boolean, "reason": string}
          ]
        }
        """

        let userPrompt = moodRequest.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "Create a realistic, varied Nigerian meal schedule matching my budget and preferences."
            : moodRequest

        let schedule: GroqCuratedSchedule = try await sendJSONCompletion(
            systemPrompt: systemPrompt,
            userPrompt: userPrompt,
            temperature: 0.4,
            maxCompletionTokens: 8192,
            timeout: 60
        )
        return (schedule, curatedDays)
    }

    /// Full guided planner powered by Groq AI using the 5-step Taste Profile, Daily Rhythm, Stew/Soup Pots, and Favorites.
    /// For plans > 15 days (e.g. 30 days), performs 2 sequential calls (Days 1–15 + Days 16–30) so every single day is unique.
    static func generateGuidedPlan(
        input: PlanInput,
        tasteProfile: UserTasteProfile,
        foodBudgetNaira: Decimal,
        catalog: [Meal],
        ingredients: [Ingredient],
        batchPots: [BatchPotTemplate] = NigerianCatalogSeed.batchPots,
        calendar: Calendar = .current,
        onProgress: (@MainActor (String) -> Void)? = nil
    ) async throws -> (slots: [GroqPlannedSlot], pots: [ScheduledPot], notes: String?) {
        let ingredientsByID = Dictionary(uniqueKeysWithValues: ingredients.map { ($0.id, $0) })
        let potTemplatesByID = Dictionary(uniqueKeysWithValues: batchPots.map { ($0.id, $0) })

        let stockedIngredients = ingredients.filter { $0.inPantry && !$0.isExcluded }
        let stockedIDs = Set(stockedIngredients.map(\.id))

        let eligibleMeals = catalog.filter { meal in
            guard input.enabledCategories.contains(meal.category) else { return false }
            guard !tasteProfile.dislikedMealIDs.contains(meal.id) else { return false }
            guard !meal.isBlocked(by: input.excludedIngredientIDs) else { return false }
            if input.pantryMode == .strictlyStockOnly {
                // Every core (non-optional, non-minor-seasoning) ingredient must be on hand at home.
                let requiredCore = meal.ingredients.filter {
                    !Ingredient.optionalFlavoringIDs.contains($0.ingredientID)
                        && !Ingredient.minorSeasoningIDs.contains($0.ingredientID)
                }
                guard !requiredCore.isEmpty else { return false }
                return requiredCore.allSatisfy { stockedIDs.contains($0.ingredientID) }
            }
            return true
        }
        guard !eligibleMeals.isEmpty else {
            if input.pantryMode == .strictlyStockOnly {
                throw GroqError.invalidJSON("None of the catalog meals can be cooked strictly from your selected items yet. Add a couple more staples/proteins or switch to 'Mix with Extras'.")
            }
            throw GroqError.invalidJSON("No eligible meals remain after your Kitchen exclusions and dislikes.")
        }

        let eligiblePots = batchPots.filter { pot in
            let blocked = pot.ingredients.contains { item in
                input.excludedIngredientIDs.contains(item.ingredientID)
                    && !Ingredient.optionalFlavoringIDs.contains(item.ingredientID)
            }
            if blocked { return false }
            if input.pantryMode == .strictlyStockOnly {
                let requiredCore = pot.ingredients.filter {
                    !Ingredient.optionalFlavoringIDs.contains($0.ingredientID)
                        && !Ingredient.minorSeasoningIDs.contains($0.ingredientID)
                }
                return requiredCore.allSatisfy { stockedIDs.contains($0.ingredientID) }
            }
            return true
        }

        let pantrySection: String = {
            guard input.pantryMode != .budget else { return "" }
            let stockList = stockedIngredients
                .filter { !Ingredient.minorSeasoningIDs.contains($0.id) }
                .sorted { $0.name < $1.name }
                .map { ing -> String in
                    if let qty = ing.pantryQuantity, qty > 0 {
                        var detail = "\(ing.name): \(ing.marketUnit.display(for: qty))"
                        if let mpu = ing.mealsPerUnit, mpu > 1 {
                            let estMeals = max(1, Int((qty * Double(mpu)).rounded()))
                            detail += " (≈ \(estMeals) meals)"
                        } else if let upm = ing.unitsPerMeal, upm > 0 {
                            let estMeals = max(1, Int((qty / upm).rounded()))
                            detail += " (≈ \(estMeals) meals)"
                        }
                        return detail
                    }
                    return "\(ing.name): plenty"
                }
                .joined(separator: ", ")

            switch input.pantryMode {
            case .strictlyStockOnly:
                return """
                - PANTRY MODE: STRICTLY WHAT I HAVE (₦0 Market). Plan ONLY meals from the filtered catalog using the user's on-hand items below, and do NOT exceed the available meal counts for limited items:
                  On hand: \(stockList.isEmpty ? "basic pantry" : stockList)
                """
            case .useStockAndMix:
                return """
                - PANTRY MODE: USE WHAT I HAVE + MIX WITH EXTRAS. Prioritize dishes that use up the user's on-hand items below first, while mixing in other catalog dishes for variety (Market will only buy the top-up difference):
                  On hand: \(stockList.isEmpty ? "none specified" : stockList)
                """
            case .budget:
                return ""
            }
        }()

        let catalogSummary = eligibleMeals.map { meal -> String in
            let cost = meal.estimatedCost(
                for: input.householdSize,
                ingredientsByID: ingredientsByID,
                excludedIngredientIDs: input.excludedIngredientIDs
            )
            let costText = cost.knownCost > 0 ? "₦\(Int(cost.knownCost.doubleValue.rounded()))" : "-"
            let slotsText = MealSlot.allCases.filter { meal.allowedSlots.contains($0) }.map { String($0.rawValue.prefix(1)) }.joined()
            let favFlag = tasteProfile.favoriteMealIDs.contains(meal.id) ? "*" : ""
            return "\(meal.id)|\(meal.category.rawValue)|\(meal.cookingEffort.rawValue)\(meal.totalMinutes)m|\(slotsText)|\(costText)\(favFlag)"
        }.joined(separator: "\n")

        let potCatalogSummary = eligiblePots.map { pot in
            "\(pot.id) | \(pot.kind.rawValue) | \(pot.name)"
        }.joined(separator: "\n")

        let potInstructions: String = {
            var lines: [String] = []
            lines.append("- CRITICAL POT RULE: Schedule AT MOST 2–3 total pots per 15-day half, and NEVER overlap two pots on the same days (finish one pot before starting the next).")
            if tasteProfile.cookStew {
                lines.append("- Stew pot: YES (protein=\(tasteProfile.stewProtein.title), lasts \(tasteProfile.stewDaysPerPot) days). Use that same stew potID across its active days with different bases (rice, yam, beans, plantain).")
            } else {
                lines.append("- Stew pot: NO (do not schedule stew pots).")
            }
            if tasteProfile.cookSoup {
                let choices = tasteProfile.soupChoices.map(\.title).sorted().joined(separator: ", ")
                lines.append("- Soup pot: YES (preferred=\(choices), lasts \(tasteProfile.soupDaysPerPot) days). When a soup pot is active (e.g. Days 1–4), use that SAME potID on 2–3 nights within those days (rotating Swallows and White Rice & Soup) before starting a new pot.")
            } else {
                lines.append("- Soup pot: NO (do not schedule soup pots).")
            }
            return lines.joined(separator: "\n")
        }()

        let rhythmSummary = """
        - Weekday mornings: \(tasteProfile.quickWeekdayMornings ? "Prefer easy breakfasts (≤30m) and rotate widely across different morning dishes — NEVER repeat the same morning meal more than 2 days in a row or 4 times in 15 days!" : "Any breakfast is fine — rotate widely, never >2 days in a row.")
        - Afternoons: \(tasteProfile.preferQuickOrBuyOutAfternoon ? "Quick or Eat Out (avoid heavy 40m+ cooking)" : "Cooking is fine")
        - Weekend treat nights (Fri–Sun): \(tasteProfile.weekendTreatNights ? "YES — pick richer/fun dishes on Fri–Sun nights" : "Normal")
        """

        let eatOutLine: String
        if let eo = input.eatOutCostNaira, eo > 0 {
            eatOutLine = "Eating out costs \(NairaFormat.string(from: eo)) per person per meal. Mark isEatOut=true for busy afternoons or whenever buying outside makes better sense."
        } else {
            eatOutLine = "No eating-out allowance set; only set isEatOut=true if the user note asks for it."
        }

        let startOfDay = calendar.startOfDay(for: input.startDate)
        let totalDays = max(1, input.durationDays)
        let chunks: [Range<Int>] = totalDays > 15 ? [0..<15, 15..<totalDays] : [0..<totalDays]

        var allSlots: [GroqPlannedSlot] = []
        var allPots: [ScheduledPot] = []
        var allNotes: [String] = []
        var priorHalfSummary = ""

        for (chunkIdx, range) in chunks.enumerated() {
            let startHuman = range.lowerBound + 1
            let endHuman = range.upperBound
            if let onProgress {
                await onProgress("Planning days \(startHuman)–\(endHuman) with Groq AI...")
            }

            let dayLines = range.compactMap { idx -> String? in
                guard let date = calendar.date(byAdding: .day, value: idx, to: startOfDay) else { return nil }
                let slots = input.activeSlots(for: date, calendar: calendar).map(\.rawValue).joined(separator: ",")
                let weekday = date.formatted(.dateTime.weekday(.abbreviated))
                let isWeekend = calendar.isDateInWeekend(date) ? "WEEKEND" : "WEEKDAY"
                return "dayIndex \(idx) (\(weekday), \(isWeekend)): slots [\(slots)]"
            }.joined(separator: "\n")

            let priorNote = priorHalfSummary.isEmpty
                ? ""
                : "\nPrevious days already scheduled (rotate fresh dishes & pots so Days \(startHuman)–\(endHuman) feel distinct):\n\(priorHalfSummary)\n"

            let systemPrompt = """
            You are an expert Nigerian meal planner designing a personalized, realistic schedule.
            Use ONLY exact `mealID` values from Meal Catalog and exact `templateID` values from Batch Pot Catalog.
            Rules:
            - PRIORITY #1 (USER SPECIAL PREFERENCES): If the user's message gives special instructions (e.g. heavy cooked food for breakfast, carrying morning rice/beans over to afternoon, garri in the afternoon, Eat Out for dinner), OBEY THE USER'S INSTRUCTIONS FIRST and relax any conflicting default rhythm, `slots(m/a/n)` hint, or variety guideline below. NEVER refuse or output an error string — always return valid JSON.
            - NEVER invent a mealID or templateID.
            - Schedule EVERY active slot for EVERY dayIndex listed below.
            - Default variety guidelines (relax only where the user's note asks for something specific):
              * Keep meals varied across Rice, Swallow, Pasta/Noodles, Yam/Potato, Beans, Bread/Ogi, and Eat Out without boring multi-day repetition.
              * Include `*` (favorite) meals naturally across the schedule.
            - Catalog format: `mealID|category|effortMinutes|typicalSlots(m/a/n)|estCost(*=favorite)`. Note: `typicalSlots` is a hint only — any dish may be scheduled in any slot when the user's note calls for it.
            - Default Daily Rhythm (unless overridden by user note):
            \(rhythmSummary)
            - Batch Pots (Stew & Soup):
            \(potInstructions)
            \(pantrySection)
            - Budget: \(NairaFormat.string(from: foodBudgetNaira)) for \(totalDays) days, household=\(input.householdSize), style=\(input.spendMode.rawValue).
            - \(eatOutLine)
            - Keep each `reason` under 7 words.
            \(priorNote)
            Batch Pot Catalog:
            \(potCatalogSummary)

            Meal Catalog:
            \(catalogSummary)

            Days to schedule:
            \(dayLines)

            Return ONLY a JSON object:
            {
              "notes": string,
              "pots": [
                {"id": "pot_\(chunkIdx + 1)_1", "templateID": string, "startDayIndex": integer, "durationDays": integer}
              ],
              "slots": [
                {"dayIndex": integer, "slot": "morning"|"afternoon"|"night", "mealID": string, "isEatOut": boolean, "potID": string|null, "reason": string}
              ]
            }
            """

            let trimmedMood = tasteProfile.moodNote.trimmingCharacters(in: .whitespacesAndNewlines)
            let userPrompt = trimmedMood.isEmpty
                ? "Create a delicious, balanced Nigerian schedule for days \(startHuman)–\(endHuman) matching my taste profile and stew/soup pot preferences."
                : "Special preferences: \(trimmedMood). Plan days \(startHuman)–\(endHuman) matching my taste profile and pots."

            let response: GroqCuratedSchedule = try await sendJSONCompletion(
                systemPrompt: systemPrompt,
                userPrompt: userPrompt,
                temperature: 0.6,
                maxCompletionTokens: 8192,
                timeout: 75,
                onRetryWait: onProgress
            )

            // Namespace pot IDs per chunk so Days 1–15 and Days 16–30 never collide.
            let potTemplatesByLowerID = Dictionary(uniqueKeysWithValues: batchPots.map { ($0.id.lowercased(), $0) })
            let potTemplatesByLowerName = Dictionary(uniqueKeysWithValues: batchPots.map { ($0.name.lowercased(), $0) })
            let mealsByLowerID = Dictionary(uniqueKeysWithValues: eligibleMeals.map { ($0.id.lowercased(), $0.id) })
            let mealsByLowerName = Dictionary(uniqueKeysWithValues: eligibleMeals.map { ($0.name.lowercased(), $0.id) })

            // Detect 1-based dayIndex responses from Groq (e.g. 1...15 instead of 0...14) and normalize.
            let rawSlots = response.slots
            let isOneBased = !rawSlots.isEmpty
                && rawSlots.allSatisfy { $0.dayIndex >= range.lowerBound + 1 && $0.dayIndex <= range.upperBound }
            let dayOffset = isOneBased ? -1 : 0

            var potIDMap: [String: String] = [:]
            var chunkPots: [ScheduledPot] = []
            for (pIdx, rawPot) in (response.pots ?? []).enumerated() {
                let key = rawPot.templateID.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                guard let template = potTemplatesByLowerID[key] ?? potTemplatesByLowerName[key] else { continue }
                let safeID = "pot_c\(chunkIdx + 1)_\(pIdx + 1)"
                potIDMap[rawPot.id] = safeID
                let adjustedStart = rawPot.startDayIndex + dayOffset
                let clampedStart = max(range.lowerBound, min(range.upperBound - 1, adjustedStart))
                let defaultDays = template.kind == .stew ? tasteProfile.stewDaysPerPot : tasteProfile.soupDaysPerPot
                let clampedDuration = max(2, min(7, rawPot.durationDays > 0 ? rawPot.durationDays : defaultDays))
                chunkPots.append(
                    ScheduledPot(
                        id: safeID,
                        templateID: template.id,
                        kind: template.kind,
                        name: template.name,
                        startDayIndex: clampedStart,
                        durationDays: clampedDuration,
                        ingredients: template.ingredients
                    )
                )
            }

            let mappedSlots = rawSlots.compactMap { raw -> GroqPlannedSlot? in
                let adjustedDay = raw.dayIndex + dayOffset
                guard range.contains(adjustedDay) else { return nil }
                var copy = raw
                copy.dayIndex = adjustedDay
                if copy.isEatOut == true {
                    copy.mealID = "eat_out"
                    copy.potID = nil
                    return copy
                }
                let rawID = (raw.mealID ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                guard let resolvedID = mealsByLowerID[rawID] ?? mealsByLowerName[rawID] else {
                    return nil
                }
                copy.mealID = resolvedID
                if let oldPot = raw.potID {
                    copy.potID = potIDMap[oldPot]
                }
                return copy
            }

            let expectedSlotCount = range.reduce(0) { acc, idx in
                guard let date = calendar.date(byAdding: .day, value: idx, to: startOfDay) else { return acc }
                return acc + input.activeSlots(for: date, calendar: calendar).count
            }
            let minRequired = max(1, Int((Double(expectedSlotCount) * 0.70).rounded(.down)))
            guard mappedSlots.count >= minRequired else {
                let sample = rawSlots.prefix(2).map { "d\($0.dayIndex):\($0.slot)=\($0.mealID ?? "nil")" }.joined(separator: ", ")
                throw GroqError.invalidJSON("Groq returned \(mappedSlots.count)/\(expectedSlotCount) valid meals for days \(startHuman)–\(endHuman) (\(sample.isEmpty ? "empty" : sample)). Please try again.")
            }

            let usedPotIDs = Set(mappedSlots.compactMap(\.potID))
            allPots.append(contentsOf: chunkPots.filter { usedPotIDs.contains($0.id) })
            allSlots.append(contentsOf: mappedSlots)
            if let note = response.notes, !note.isEmpty {
                allNotes.append(note)
            }

            // Summarize chunk 1 for chunk 2 so Days 16–30 rotate fresh dishes and pots.
            if chunks.count > 1 && chunkIdx == 0 {
                let potNames = allPots.map(\.name).joined(separator: ", ")
                let cookedIDs = mappedSlots.compactMap { $0.isEatOut == true ? nil : $0.mealID }
                let topMeals = Dictionary(grouping: cookedIDs, by: { $0 })
                    .sorted { $0.value.count > $1.value.count }
                    .prefix(8)
                    .map { "\($0.key) (\($0.value.count)x)" }
                    .joined(separator: ", ")
                priorHalfSummary = "Pots cooked in Days 1–15: \(potNames.isEmpty ? "none" : potNames). Most used meals: \(topMeals)."
            }
        }

        return (allSlots, allPots, allNotes.isEmpty ? nil : allNotes.joined(separator: " "))
    }

    // MARK: - Single-Day Refresh with Groq

    static func regenerateSingleDay(
        dayIndex: Int,
        plan: BudgetPlan,
        tasteProfile: UserTasteProfile,
        catalog: [Meal],
        ingredients: [Ingredient],
        calendar: Calendar = .current
    ) async throws -> [GroqPlannedSlot] {
        let byID = Dictionary(uniqueKeysWithValues: ingredients.map { ($0.id, $0) })
        let excluded = plan.input.excludedIngredientIDs
        let disliked = tasteProfile.dislikedMealIDs
        let favorites = tasteProfile.favoriteMealIDs

        let eligibleMeals = catalog.filter { meal in
            !meal.isBlocked(by: excluded) && !disliked.contains(meal.id)
        }
        guard !eligibleMeals.isEmpty else {
            throw GroqError.invalidJSON("No eligible meals available for this day.")
        }

        let catalogSummary = eligibleMeals.map { meal in
            let slots = MealSlot.allCases.filter { meal.allowedSlots.contains($0) }.map { String($0.rawValue.prefix(1)) }.joined()
            let cost = meal.estimatedCost(
                for: plan.input.householdSize,
                ingredientsByID: byID,
                excludedIngredientIDs: excluded
            ).knownCost
            let costTag = cost > 0 ? "\(Int(cost.doubleValue.rounded()))" : "?"
            let favTag = favorites.contains(meal.id) ? "*" : ""
            return "\(meal.id)|\(meal.category.rawValue)|\(meal.totalMinutes)m|\(slots)|\(costTag)\(favTag)"
        }.joined(separator: "\n")

        let currentDayMeals = plan.plannedMeals.filter { $0.dayIndex == dayIndex && !$0.isFree }
        let slotsToFill = currentDayMeals.map(\.slot)
        guard !slotsToFill.isEmpty else { return [] }

        let avoidMealIDs = Set(
            plan.plannedMeals
                .filter { abs($0.dayIndex - dayIndex) <= 1 && !$0.isFree && !$0.isEatOut }
                .map(\.mealID)
        )
        let activePots = plan.scheduledPots.filter { $0.covers(dayIndex: dayIndex) }
        let potLine: String = activePots.isEmpty
            ? "No active stew/soup pot on this day."
            : "Active pot(s) on this day: " + activePots.map { "\($0.id)=\($0.name) (\($0.kind.rawValue))" }.joined(separator: ", ") + ". If you pick a meal that uses this pot, set potID to its id."

        let date = calendar.date(byAdding: .day, value: dayIndex, to: calendar.startOfDay(for: plan.input.startDate)) ?? Date()
        let dayLabel = date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
        let slotsCSV = slotsToFill.map(\.rawValue).joined(separator: ",")

        let systemPrompt = """
        You are an expert Nigerian meal planner refreshing ONE single day (\(dayLabel), dayIndex=\(dayIndex)).
        Use ONLY exact `mealID` values from Meal Catalog.
        Rules:
        - PRIORITY #1: Follow the user's special note first even if it overrides typical slot hints (`m/a/n`). Never refuse — always return valid JSON.
        - Fill ONLY these slots: [\(slotsCSV)].
        - AVOID repeating these recent/neighbor meals unless the user's note asks to carry a dish over: \(avoidMealIDs.sorted().joined(separator: ", ")).
        - \(potLine)
        - Catalog format: `mealID|category|effortMinutes|typicalSlots(m/a/n)|estCost(*=favorite)`.
        - Keep each `reason` under 6 words.

        Meal Catalog:
        \(catalogSummary)

        Return ONLY a JSON object:
        {
          "slots": [
            {"dayIndex": \(dayIndex), "slot": "morning"|"afternoon"|"night", "mealID": string, "isEatOut": boolean, "potID": string|null, "reason": string}
          ]
        }
        """

        let mood = tasteProfile.moodNote.trimmingCharacters(in: .whitespacesAndNewlines)
        let userPrompt = mood.isEmpty
            ? "Give me a fresh, appetizing set of Nigerian meals for \(dayLabel) different from what was there."
            : "Special note: \(mood). Refresh \(dayLabel) with fresh Nigerian meals."

        let response: GroqCuratedSchedule = try await sendJSONCompletion(
            systemPrompt: systemPrompt,
            userPrompt: userPrompt,
            temperature: 0.75,
            maxCompletionTokens: 2048,
            timeout: 45
        )

        let mealsByLowerID = Dictionary(uniqueKeysWithValues: eligibleMeals.map { ($0.id.lowercased(), $0.id) })
        let mealsByLowerName = Dictionary(uniqueKeysWithValues: eligibleMeals.map { ($0.name.lowercased(), $0.id) })
        let activePotIDs = Set(activePots.map(\.id))

        let mapped = response.slots.compactMap { raw -> GroqPlannedSlot? in
            var copy = raw
            copy.dayIndex = dayIndex
            if copy.isEatOut == true {
                copy.mealID = "eat_out"
                copy.potID = nil
                return copy
            }
            let key = (raw.mealID ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard let resolved = mealsByLowerID[key] ?? mealsByLowerName[key] else { return nil }
            copy.mealID = resolved
            if let p = raw.potID, !activePotIDs.contains(p) {
                copy.potID = nil
            }
            return copy
        }

        guard !mapped.isEmpty else {
            throw GroqError.invalidJSON("Groq couldn't return valid meals for this day. Please try again.")
        }
        return mapped
    }
}
