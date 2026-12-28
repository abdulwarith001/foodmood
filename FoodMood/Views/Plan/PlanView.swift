import SwiftUI

struct PlanView: View {
    @EnvironmentObject private var store: FoodMoodStore
    @Binding var selectedTab: AppTab

    @State private var selectedDayIndex: Int = 0
    @State private var showNewPlan = false
    @State private var showEditPlan = false
    @State private var showHistory = false
    @State private var showBills = false
    @State private var showFullSchedule = false
    @State private var showDayPicker = false
    @State private var showTruthSheet = false
    @State private var showSettings = false
    @State private var showDeleteConfirm = false
    @State private var isRefreshingDay = false
    @State private var regenerateError: String?
    @State private var swapTarget: PlannedMeal?
    @State private var inspectedPot: ScheduledPot?

    var body: some View {
        NavigationStack {
            Group {
                if !store.isReadyToPlan && store.activePlan == nil {
                    priceReadinessOnboarding
                } else if let plan = store.activePlan {
                    activePlanView(plan)
                } else {
                    readyToCreateView
                }
            }
            .background(FoodMoodTheme.canvas)
            .navigationTitle("Plan")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 14) {
                        Menu {
                            if store.activePlan != nil {
                                Button {
                                    showEditPlan = true
                                } label: {
                                    Label("Edit Plan", systemImage: "slider.horizontal.3")
                                }
                                .disabled(isRefreshingDay)
                            }
                            Button {
                                showBills = true
                            } label: {
                                Label("Bills (\(store.bills.count))", systemImage: "bolt")
                            }
                            if !store.plans.isEmpty {
                                Button {
                                    showHistory = true
                                } label: {
                                    Label("Past Plans", systemImage: "clock")
                                }
                            }
                            Button {
                                showSettings = true
                            } label: {
                                Label("Settings", systemImage: "gearshape")
                            }
                            if store.activePlan != nil {
                                Divider()
                                Button(role: .destructive) {
                                    showDeleteConfirm = true
                                } label: {
                                    Label("Delete Plan", systemImage: "trash")
                                }
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                        }

                        if store.isReadyToPlan {
                            Button {
                                showNewPlan = true
                            } label: {
                                Image(systemName: "plus")
                            }
                            .accessibilityLabel("New Plan")
                        }
                    }
                }
            }
            .sheet(isPresented: $showNewPlan) {
                PlanWizardView()
            }
            .sheet(isPresented: $showEditPlan) {
                if let plan = store.activePlan {
                    PlanWizardView(editingPlan: plan)
                }
            }
            .sheet(isPresented: $showHistory) {
                PlanHistoryView()
            }
            .sheet(isPresented: $showBills) {
                BillsView(presentedInSheet: true)
            }
            .sheet(isPresented: $showFullSchedule) {
                if let plan = store.activePlan {
                    FullScheduleSheet(
                        plan: plan,
                        todayDayIndex: currentTodayIndex(for: plan),
                        onSwap: { swapTarget = $0 },
                        onInspectPot: { inspectedPot = $0 }
                    )
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsSheet()
            }
            .sheet(item: $inspectedPot) { pot in
                if let plan = store.activePlan {
                    PotDetailSheet(pot: pot, householdSize: plan.input.householdSize)
                }
            }
            .sheet(isPresented: $showTruthSheet) {
                if let truth = store.activeTruthCheck, let plan = store.activePlan {
                    let summary = GroceryAggregator.summarize(plan.groceryLines)
                    TruthCheckSheet(
                        result: truth,
                        stockUpAmount: summary.remainingStockUpToBuy,
                        freshAmount: summary.remainingFreshToBuy,
                        eatOutAmount: plan.totalEatOutAllowance,
                        onEditPlan: { showEditPlan = true },
                        onManageBills: { showBills = true },
                        onOpenKitchen: { selectedTab = .prices }
                    )
                }
            }
            .sheet(isPresented: $showDayPicker) {
                if let plan = store.activePlan {
                    DayPickerSheet(
                        plan: plan,
                        selectedDayIndex: $selectedDayIndex,
                        todayDayIndex: currentTodayIndex(for: plan)
                    )
                }
            }
            .sheet(item: $swapTarget) { target in
                if let plan = store.activePlan {
                    MealSwapSheet(target: target, plan: plan)
                }
            }
            .alert(
                "Could not refresh day",
                isPresented: Binding(
                    get: { regenerateError != nil },
                    set: { if !$0 { regenerateError = nil } }
                )
            ) {
                Button("Open Settings") {
                    regenerateError = nil
                    showSettings = true
                }
                Button("OK", role: .cancel) { regenerateError = nil }
            } message: {
                Text(regenerateError ?? "")
            }
            .alert("Delete current plan?", isPresented: $showDeleteConfirm) {
                Button("Delete Plan", role: .destructive) {
                    if let id = store.activePlan?.id {
                        store.deletePlan(id)
                        syncInitialDayIndex()
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Your saved bills, custom meals, and market prices will stay safe.")
            }
            .onAppear {
                syncInitialDayIndex()
            }
            .onChange(of: store.activePlanID) { _, _ in
                syncInitialDayIndex()
            }
        }
    }

    // MARK: - 80% Price Readiness Gate

    private var priceReadinessOnboarding: some View {
        VStack(alignment: .leading, spacing: 24) {
            Spacer()

            VStack(alignment: .leading, spacing: 10) {
                Text("STEP 1 OF 2")
                    .font(.caption2.weight(.semibold))
                    .tracking(0.8)
                    .foregroundStyle(.secondary)

                Text("Set up your kitchen first.")
                    .font(.largeTitle.weight(.bold))
                    .tracking(-0.6)

                Text("FoodMood won't guess what rice, yam, or bread costs. Enter at least 80% of items (and your buying unit like kg or paint bucket) so your plan matches reality.")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("\(store.pricedIngredientCount) of \(store.ingredients.count) priced")
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                    Spacer()
                    Text("\(Int((store.priceReadinessRatio * 100).rounded()))% / 80%")
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                ProgressView(value: min(1.0, store.priceReadinessRatio / FoodMoodTheme.minimumPriceReadinessRatio))
                    .tint(FoodMoodTheme.ink)
            }

            VStack(spacing: 10) {
                PrimaryInkButton(title: "Set Up Kitchen", systemImage: "refrigerator") {
                    selectedTab = .prices
                }
            }

            Spacer()
            Spacer()
        }
        .padding(.horizontal, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var readyToCreateView: some View {
        VStack(alignment: .leading, spacing: 24) {
            Spacer()

            VStack(alignment: .leading, spacing: 10) {
                Text("READY")
                    .font(.caption2.weight(.semibold))
                    .tracking(0.8)
                    .foregroundStyle(.secondary)

                Text("Build a plan on your real prices.")
                    .font(.largeTitle.weight(.bold))
                    .tracking(-0.6)

                Text("\(store.pricedIngredientCount) of \(store.ingredients.count) items are priced. Set your budget, bills, and eating-out cost to generate your schedule.")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            PrimaryInkButton(title: "Create a Plan", systemImage: "plus") {
                showNewPlan = true
            }

            Spacer()
            Spacer()
        }
        .padding(.horizontal, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Active Plan (Crisp Monochrome)

    private func activePlanView(_ plan: BudgetPlan) -> some View {
        let days = plan.mealsByDay
        let clampedDay = days.first(where: { $0.dayIndex == selectedDayIndex }) ?? days.first

        return ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                budgetHeader(plan)

                if !store.isReadyToPlan {
                    Button {
                        selectedTab = .prices
                    } label: {
                        HStack {
                            Text("\(store.remainingPricesToUnlockPlan) more items needed in Kitchen to reach 80%")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(FoodMoodTheme.subtleSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 20)
                }

                if let day = clampedDay {
                    activeDateBar(day: day, totalDays: days.count)

                    let activePots = plan.scheduledPots.filter { $0.covers(dayIndex: day.dayIndex) }
                    if !activePots.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            ForEach(activePots) { pot in
                                let potCost = pot.estimatedCost(
                                    householdSize: plan.input.householdSize,
                                    ingredientsByID: store.ingredientsByID,
                                    excludedIngredientIDs: store.excludedIngredientIDs
                                )
                                Button {
                                    inspectedPot = pot
                                } label: {
                                    HStack(spacing: 8) {
                                        Image(systemName: "flame")
                                            .font(.caption2.weight(.semibold))
                                            .foregroundStyle(.secondary)
                                        Text("Active \(pot.kind == .stew ? "stew" : "soup"): \(pot.name)")
                                            .font(.caption.weight(.medium))
                                            .foregroundStyle(.primary)
                                        Spacer()
                                        if potCost > 0 {
                                            Text("≈ \(NairaFormat.string(from: potCost))")
                                                .font(.caption2.weight(.medium).monospacedDigit())
                                                .foregroundStyle(.secondary)
                                        }
                                        Text("D\(pot.startDayIndex + 1)–\(pot.endDayIndex + 1)")
                                            .font(.caption2)
                                            .foregroundStyle(.tertiary)
                                        Image(systemName: "chevron.right")
                                            .font(.system(size: 9, weight: .semibold))
                                            .foregroundStyle(.tertiary)
                                    }
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 9)
                                    .background(FoodMoodTheme.subtleSurface)
                                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 20)
                    }

                    dayMealsList(day: day, plan: plan)
                }
            }
            .padding(.top, 6)
            .padding(.bottom, 32)
        }
    }

    private func budgetHeader(_ plan: BudgetPlan) -> some View {
        let deduction = BudgetEngine.totalBillsDeduction(
            bills: store.bills,
            includedBillIDs: plan.input.includedBillIDs,
            durationDays: plan.input.durationDays
        )
        let foodBudget = BudgetEngine.spendableFoodBudget(
            totalBudget: plan.input.totalBudgetNaira,
            billsDeduction: deduction
        )

        return VStack(alignment: .leading, spacing: 6) {
            Text(plan.displayTitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Text(NairaFormat.string(from: foodBudget))
                .font(.system(size: 40, weight: .bold, design: .rounded).monospacedDigit())
                .tracking(-0.8)

            Button {
                showTruthSheet = true
            } label: {
                HStack(spacing: 6) {
                    Circle()
                        .fill(statusDotColor)
                        .frame(width: 7, height: 7)
                    Text("Budget Check")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(.secondary)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.tertiary)
                }
            }
            .buttonStyle(.plain)
            .padding(.top, 2)
        }
        .padding(.horizontal, 20)
    }

    private func activeDateBar(day: DayPlan, totalDays: Int) -> some View {
        HStack(spacing: 10) {
            HStack(spacing: 4) {
                Button {
                    withAnimation(.easeInOut(duration: 0.16)) {
                        selectedDayIndex = max(0, day.dayIndex - 1)
                    }
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(day.dayIndex > 0 ? Color.primary : Color(.quaternaryLabel))
                        .frame(width: 28, height: 28)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(day.dayIndex == 0)

                Button {
                    showDayPicker = true
                } label: {
                    HStack(spacing: 5) {
                        Text(day.date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(FoodMoodTheme.subtleSurface)
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)

                Button {
                    withAnimation(.easeInOut(duration: 0.16)) {
                        selectedDayIndex = min(totalDays - 1, day.dayIndex + 1)
                    }
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(day.dayIndex < totalDays - 1 ? Color.primary : Color(.quaternaryLabel))
                        .frame(width: 28, height: 28)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(day.dayIndex >= totalDays - 1)
            }
            .sensoryFeedback(.selection, trigger: selectedDayIndex)

            Spacer()

            Button {
                Task { await refreshSingleDayWithGroq(dayIndex: day.dayIndex) }
            } label: {
                if isRefreshingDay {
                    ProgressView()
                        .scaleEffect(0.75)
                } else {
                    Image(systemName: "sparkles")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(.secondary)
                        .frame(width: 28, height: 28)
                        .contentShape(Rectangle())
                }
            }
            .buttonStyle(.plain)
            .disabled(isRefreshingDay)
            .accessibilityLabel("Refresh day with Groq")

            Button {
                showFullSchedule = true
            } label: {
                HStack(spacing: 3) {
                    Text("All days")
                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .semibold))
                }
                .font(.footnote.weight(.medium))
                .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 20)
    }

    private func dayMealsList(day: DayPlan, plan: BudgetPlan) -> some View {
        let potsByID = Dictionary(uniqueKeysWithValues: plan.scheduledPots.map { ($0.id, $0) })
        return VStack(alignment: .leading, spacing: 0) {
            HairlineDivider(leadingInset: 20)

            ForEach(day.meals) { scheduled in
                if scheduled.isFree {
                    freeSlotRow(scheduled: scheduled, durationDays: plan.input.durationDays)
                } else if scheduled.isEatOut {
                    eatOutRow(scheduled: scheduled, durationDays: plan.input.durationDays)
                } else if let meal = store.mealsByID[scheduled.mealID] {
                    cookedMealRow(
                        scheduled: scheduled,
                        meal: meal,
                        householdSize: plan.input.householdSize,
                        durationDays: plan.input.durationDays,
                        linkedPot: scheduled.potID.flatMap { potsByID[$0] }
                    )
                } else {
                    freeSlotRow(scheduled: scheduled, durationDays: plan.input.durationDays)
                }
            }
        }
    }

    private func freeSlotRow(scheduled: PlannedMeal, durationDays: Int) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(scheduled.slot.title.uppercased())
                        .font(.caption2.weight(.semibold))
                        .tracking(0.7)
                        .foregroundStyle(.secondary)

                    Text("Free")
                        .font(.body.weight(.medium))
                        .foregroundStyle(.secondary)

                    Text("No meal planned · ₦0")
                        .font(.footnote)
                        .foregroundStyle(.tertiary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 16)

                slotMenu(for: scheduled, durationDays: durationDays)
            }
            .padding(.horizontal, 20)

            HairlineDivider(leadingInset: 20)
        }
    }

    private func eatOutRow(scheduled: PlannedMeal, durationDays: Int) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(scheduled.slot.title.uppercased())
                            .font(.caption2.weight(.semibold))
                            .tracking(0.7)
                            .foregroundStyle(.secondary)
                        if scheduled.isCompleted {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Text("Eat out")
                        .font(.body.weight(.medium))
                        .strikethrough(scheduled.isCompleted)
                        .foregroundStyle(scheduled.isCompleted ? .secondary : .primary)

                    Text(scheduled.eatOutCostNaira.map { NairaFormat.string(from: $0) } ?? "Budgeted outside")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 16)

                slotMenu(for: scheduled, durationDays: durationDays)
            }
            .padding(.horizontal, 20)

            HairlineDivider(leadingInset: 20)
        }
    }

    private func cookedMealRow(
        scheduled: PlannedMeal,
        meal: Meal,
        householdSize: Int,
        durationDays: Int,
        linkedPot: ScheduledPot?
    ) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                NavigationLink {
                    MealDetailView(meal: meal, householdSize: householdSize)
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Text(scheduled.slot.title.uppercased())
                                .font(.caption2.weight(.semibold))
                                .tracking(0.7)
                                .foregroundStyle(.secondary)
                            if scheduled.isCompleted {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }

                        Text(meal.name)
                            .font(.body.weight(.medium))
                            .strikethrough(scheduled.isCompleted)
                            .foregroundStyle(scheduled.isCompleted ? .secondary : .primary)
                            .multilineTextAlignment(.leading)

                        Text(mealSubtitle(scheduled: scheduled, meal: meal, householdSize: householdSize, linkedPot: linkedPot))
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 16)
                }
                .buttonStyle(.plain)

                slotMenu(for: scheduled, durationDays: durationDays)
            }
            .padding(.horizontal, 20)

            HairlineDivider(leadingInset: 20)
        }
    }

    private func slotMenu(for scheduled: PlannedMeal, durationDays: Int) -> some View {
        Menu {
            if !scheduled.isFree {
                Button {
                    store.toggleMealCompleted(plannedMealID: scheduled.id)
                } label: {
                    Label(
                        scheduled.isCompleted ? "Mark Not Eaten" : "Ate This",
                        systemImage: scheduled.isCompleted ? "arrow.uturn.backward" : "checkmark.circle"
                    )
                }
            }
            if scheduled.dayIndex + 1 < durationDays && !scheduled.isFree {
                Button {
                    store.pushMealToTomorrow(plannedMealID: scheduled.id)
                } label: {
                    Label("Push to Tomorrow", systemImage: "arrow.right.to.line")
                }
            }
            Button {
                store.toggleMealFree(plannedMealID: scheduled.id)
            } label: {
                Label(
                    scheduled.isFree ? "Restore Meal" : "Leave Free (₦0)",
                    systemImage: scheduled.isFree ? "arrow.uturn.backward" : "minus.circle"
                )
            }
            Button {
                store.toggleMealEatOut(plannedMealID: scheduled.id)
            } label: {
                Label(
                    scheduled.isEatOut ? "Cook at Home Instead" : "Eat Out Instead",
                    systemImage: scheduled.isEatOut ? "flame" : "bag"
                )
            }
            Button {
                swapTarget = scheduled
            } label: {
                Label("Swap Meal", systemImage: "arrow.triangle.2.circlepath")
            }
        } label: {
            Image(systemName: "ellipsis")
                .font(.subheadline)
                .foregroundStyle(.tertiary)
                .frame(width: 32, height: 32)
                .contentShape(Rectangle())
        }
    }

    private func mealSubtitle(scheduled: PlannedMeal, meal: Meal, householdSize: Int, linkedPot: ScheduledPot?) -> String {
        if scheduled.isEatOut {
            return scheduled.batchNote ?? "Not added to Market list"
        }
        let estCost = estimatedSlotCost(meal: meal, householdSize: householdSize, linkedPot: linkedPot)
        var parts: [String] = ["\(meal.totalMinutes) min"]
        if estCost > 0 {
            parts.append(linkedPot != nil ? "≈ \(NairaFormat.string(from: estCost)) base" : "≈ \(NairaFormat.string(from: estCost))")
        }
        if let batchNote = scheduled.batchNote, !batchNote.isEmpty {
            parts.append(batchNote)
        }
        return parts.joined(separator: " · ")
    }

    private func estimatedSlotCost(meal: Meal, householdSize: Int, linkedPot: ScheduledPot?) -> Decimal {
        let excluded = store.excludedIngredientIDs.union(linkedPot?.ingredientIDs ?? [])
        return meal.estimatedCost(
            for: householdSize,
            ingredientsByID: store.ingredientsByID,
            excludedIngredientIDs: excluded
        ).knownCost
    }

    private var statusDotColor: Color {
        guard let truth = store.activeTruthCheck else { return .secondary }
        switch truth.status {
        case .incompletePrices: return .secondary
        case .comfortable: return Color(red: 0.20, green: 0.78, blue: 0.35)
        case .tight: return FoodMoodTheme.tightWarning
        case .shortfall: return FoodMoodTheme.shortfallAlert
        }
    }

    @MainActor
    private func refreshSingleDayWithGroq(dayIndex: Int) async {
        guard let plan = store.activePlan else { return }
        isRefreshingDay = true
        regenerateError = nil
        do {
            let slots = try await GroqService.regenerateSingleDay(
                dayIndex: dayIndex,
                plan: plan,
                tasteProfile: store.tasteProfile,
                catalog: store.meals,
                ingredients: store.ingredients
            )
            store.replaceSingleDay(dayIndex: dayIndex, slots: slots)
        } catch {
            regenerateError = error.localizedDescription
        }
        isRefreshingDay = false
    }

    private func currentTodayIndex(for plan: BudgetPlan) -> Int {
        let cal = Calendar.current
        let start = cal.startOfDay(for: plan.input.startDate)
        let today = cal.startOfDay(for: Date())
        let delta = cal.dateComponents([.day], from: start, to: today).day ?? 0
        return max(0, min(plan.input.durationDays - 1, delta))
    }

    private func syncInitialDayIndex() {
        guard let plan = store.activePlan else {
            selectedDayIndex = 0
            return
        }
        let cal = Calendar.current
        let start = cal.startOfDay(for: plan.input.startDate)
        let today = cal.startOfDay(for: Date())
        let delta = cal.dateComponents([.day], from: start, to: today).day ?? 0
        selectedDayIndex = max(0, min(plan.input.durationDays - 1, delta))
    }
}

/// Clean scrollable overview showing EVERY day in the active plan at once.
struct FullScheduleSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: FoodMoodStore

    let plan: BudgetPlan
    let todayDayIndex: Int
    let onSwap: (PlannedMeal) -> Void
    let onInspectPot: (ScheduledPot) -> Void

    private var livePlan: BudgetPlan {
        store.plans.first { $0.id == plan.id } ?? plan
    }

    var body: some View {
        let potsByID = Dictionary(uniqueKeysWithValues: livePlan.scheduledPots.map { ($0.id, $0) })
        NavigationStack {
            ScrollViewReader { proxy in
                List {
                    ForEach(livePlan.mealsByDay) { day in
                        let dayPots = livePlan.scheduledPots.filter { $0.covers(dayIndex: day.dayIndex) }
                        Section {
                            ForEach(day.meals) { scheduled in
                                if scheduled.isFree {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(scheduled.slot.title.uppercased())
                                                .font(.caption2.weight(.semibold))
                                                .foregroundStyle(.tertiary)
                                            Text("Free")
                                                .font(.body.weight(.medium))
                                                .foregroundStyle(.secondary)
                                            Text("No meal planned · ₦0")
                                                .font(.caption)
                                                .foregroundStyle(.tertiary)
                                        }
                                        Spacer()
                                        rowMenu(scheduled)
                                    }
                                    .padding(.vertical, 2)
                                } else if scheduled.isEatOut {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(scheduled.slot.title.uppercased())
                                                .font(.caption2.weight(.semibold))
                                                .foregroundStyle(.tertiary)
                                            Text("Eat out")
                                                .font(.body.weight(.medium))
                                                .strikethrough(scheduled.isCompleted)
                                                .foregroundStyle(scheduled.isCompleted ? .secondary : .primary)
                                            if let cost = scheduled.eatOutCostNaira {
                                                Text(NairaFormat.string(from: cost))
                                                    .font(.caption)
                                                    .foregroundStyle(.secondary)
                                            }
                                        }
                                        Spacer()
                                        rowMenu(scheduled)
                                    }
                                    .padding(.vertical, 2)
                                } else if let meal = store.mealsByID[scheduled.mealID] {
                                    let linkedPot = scheduled.potID.flatMap { potsByID[$0] }
                                    let excluded = store.excludedIngredientIDs.union(linkedPot?.ingredientIDs ?? [])
                                    let est = meal.estimatedCost(
                                        for: livePlan.input.householdSize,
                                        ingredientsByID: store.ingredientsByID,
                                        excludedIngredientIDs: excluded
                                    ).knownCost
                                    HStack {
                                        NavigationLink {
                                            MealDetailView(meal: meal, householdSize: livePlan.input.householdSize)
                                        } label: {
                                            VStack(alignment: .leading, spacing: 2) {
                                                HStack(spacing: 5) {
                                                    Text(scheduled.slot.title.uppercased())
                                                        .font(.caption2.weight(.semibold))
                                                        .foregroundStyle(.tertiary)
                                                    if scheduled.isCompleted {
                                                        Image(systemName: "checkmark.circle.fill")
                                                            .font(.caption2)
                                                            .foregroundStyle(.secondary)
                                                    }
                                                }
                                                Text(meal.name)
                                                    .font(.body.weight(.medium))
                                                    .strikethrough(scheduled.isCompleted)
                                                    .foregroundStyle(scheduled.isCompleted ? .secondary : .primary)
                                                HStack(spacing: 6) {
                                                    if est > 0 {
                                                        Text(linkedPot != nil ? "≈ \(NairaFormat.string(from: est)) base" : "≈ \(NairaFormat.string(from: est))")
                                                            .font(.caption.monospacedDigit())
                                                            .foregroundStyle(.secondary)
                                                    }
                                                    if let note = scheduled.batchNote, !note.isEmpty {
                                                        Text(est > 0 ? "· \(note)" : note)
                                                            .font(.caption)
                                                            .foregroundStyle(.secondary)
                                                    }
                                                }
                                            }
                                        }
                                        rowMenu(scheduled)
                                    }
                                    .padding(.vertical, 2)
                                }
                            }
                            .onMove { source, destination in
                                store.reorderSlotsOnDay(dayIndex: day.dayIndex, from: source, to: destination)
                            }
                        } header: {
                            HStack(spacing: 8) {
                                Text("Day \(day.dayIndex + 1) · \(day.date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()))")
                                Spacer()
                                if let pot = dayPots.first {
                                    Button {
                                        dismiss()
                                        onInspectPot(pot)
                                    } label: {
                                        HStack(spacing: 3) {
                                            Image(systemName: "flame")
                                                .font(.caption2)
                                            Text(pot.name)
                                                .font(.caption2.weight(.medium))
                                        }
                                        .foregroundStyle(.secondary)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .id(day.dayIndex)
                    }
                }
                .listStyle(.plain)
                .background(FoodMoodTheme.canvas)
                .navigationTitle("All \(livePlan.input.durationDays) Days")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Today") {
                            withAnimation(.easeInOut(duration: 0.25)) {
                                proxy.scrollTo(todayDayIndex, anchor: .top)
                            }
                        }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { dismiss() }
                    }
                }
                .onAppear {
                    if todayDayIndex > 0 {
                        DispatchQueue.main.async {
                            proxy.scrollTo(todayDayIndex, anchor: .top)
                        }
                    }
                }
            }
        }
    }

    private func rowMenu(_ scheduled: PlannedMeal) -> some View {
        Menu {
            if !scheduled.isFree {
                Button {
                    store.toggleMealCompleted(plannedMealID: scheduled.id)
                } label: {
                    Label(scheduled.isCompleted ? "Mark Not Eaten" : "Ate This", systemImage: scheduled.isCompleted ? "arrow.uturn.backward" : "checkmark.circle")
                }
            }
            if scheduled.dayIndex + 1 < livePlan.input.durationDays && !scheduled.isFree {
                Button {
                    store.pushMealToTomorrow(plannedMealID: scheduled.id)
                } label: {
                    Label("Push to Tomorrow", systemImage: "arrow.right.to.line")
                }
            }
            Button {
                store.toggleMealFree(plannedMealID: scheduled.id)
            } label: {
                Label(scheduled.isFree ? "Restore Meal" : "Leave Free (₦0)", systemImage: scheduled.isFree ? "arrow.uturn.backward" : "minus.circle")
            }
            Button {
                store.toggleMealEatOut(plannedMealID: scheduled.id)
            } label: {
                Label(scheduled.isEatOut ? "Cook at Home" : "Eat Out", systemImage: scheduled.isEatOut ? "flame" : "bag")
            }
            Button {
                dismiss()
                onSwap(scheduled)
            } label: {
                Label("Swap Meal", systemImage: "arrow.triangle.2.circlepath")
            }
        } label: {
            Image(systemName: "ellipsis")
                .font(.subheadline)
                .foregroundStyle(.tertiary)
                .frame(width: 28, height: 28)
        }
        .buttonStyle(.plain)
    }
}

/// Clean date picker sheet to jump directly to any day in the active plan.
struct DayPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    let plan: BudgetPlan
    @Binding var selectedDayIndex: Int
    let todayDayIndex: Int

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                List {
                    ForEach(plan.mealsByDay) { day in
                        let isSelected = day.dayIndex == selectedDayIndex
                        let isToday = day.dayIndex == todayDayIndex
                        let pot = plan.scheduledPots.first { $0.covers(dayIndex: day.dayIndex) }
                        Button {
                            selectedDayIndex = day.dayIndex
                            dismiss()
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack(spacing: 6) {
                                        Text(day.date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()))
                                            .font(.subheadline.weight(isSelected ? .semibold : .regular))
                                            .foregroundStyle(.primary)
                                        if isToday {
                                            Text("Today")
                                                .font(.caption2.weight(.semibold))
                                                .foregroundStyle(FoodMoodTheme.inkOnAccent)
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(FoodMoodTheme.ink)
                                                .clipShape(Capsule())
                                        }
                                    }
                                    HStack(spacing: 6) {
                                        Text("Day \(day.dayIndex + 1)")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                        if let pot {
                                            Text("· \(pot.name)")
                                                .font(.caption)
                                                .foregroundStyle(.tertiary)
                                        }
                                    }
                                }
                                Spacer()
                                if isSelected {
                                    Image(systemName: "checkmark")
                                        .font(.footnote.weight(.semibold))
                                        .foregroundStyle(FoodMoodTheme.ink)
                                }
                            }
                            .padding(.vertical, 2)
                        }
                        .id(day.dayIndex)
                    }
                }
                .listStyle(.plain)
                .navigationTitle("Select Date")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Today") {
                            selectedDayIndex = todayDayIndex
                            dismiss()
                        }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { dismiss() }
                    }
                }
                .onAppear {
                    DispatchQueue.main.async {
                        proxy.scrollTo(selectedDayIndex, anchor: .center)
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

/// Detail & swap sheet when tapping an active Stew or Soup pot banner.
struct PotDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: FoodMoodStore

    let pot: ScheduledPot
    let householdSize: Int

    private var livePot: ScheduledPot {
        store.activePlan?.scheduledPots.first(where: { $0.id == pot.id }) ?? pot
    }

    private var alternativeTemplates: [BatchPotTemplate] {
        NigerianCatalogSeed.batchPots.filter { $0.kind == livePot.kind && $0.id != livePot.templateID }
    }

    var body: some View {
        let totalCost = livePot.estimatedCost(
            householdSize: householdSize,
            ingredientsByID: store.ingredientsByID,
            excludedIngredientIDs: store.excludedIngredientIDs
        )
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(livePot.kind == .stew ? "STEW POT" : "SOUP POT")
                            .font(.caption2.weight(.semibold))
                            .tracking(0.6)
                            .foregroundStyle(.secondary)
                        Text(livePot.name)
                            .font(.title2.weight(.bold))
                        HStack(spacing: 8) {
                            Text("Days \(livePot.startDayIndex + 1)–\(livePot.endDayIndex + 1)")
                            if totalCost > 0 {
                                Text("·")
                                Text("≈ \(NairaFormat.string(from: totalCost)) total pot")
                                    .fontWeight(.semibold)
                                    .foregroundStyle(.primary)
                            }
                        }
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 6)
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                }

                Section("Pot Ingredients (Counted Once on Market)") {
                    ForEach(livePot.ingredients) { item in
                        if let ing = store.ingredientsByID[item.ingredientID] {
                            let scale = max(1.0, Double(householdSize))
                            let qty = ing.quantityPerServing(for: item.marketQuantityPerServing) * scale
                            let qtyText = ing.marketUnit.display(for: qty)
                            let isSkipped = store.excludedIngredientIDs.contains(ing.id) && ing.isOptionalFlavoring
                            HStack {
                                Text(ing.name)
                                    .strikethrough(isSkipped)
                                    .foregroundStyle(isSkipped ? .secondary : .primary)
                                Spacer()
                                if ing.inPantry {
                                    Text("at home")
                                        .font(.caption)
                                        .foregroundStyle(.tertiary)
                                } else if ing.isMinorSeasoning {
                                    Text("pantry")
                                        .font(.caption)
                                        .foregroundStyle(.tertiary)
                                } else if let price = ing.unitPriceNaira, price > 0, !isSkipped {
                                    let cost = Decimal((qty * price.doubleValue).rounded())
                                    Text("\(qtyText) · \(NairaFormat.string(from: cost))")
                                        .font(.footnote.monospacedDigit())
                                        .foregroundStyle(.secondary)
                                } else {
                                    Text(qtyText)
                                        .font(.footnote)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }

                if !alternativeTemplates.isEmpty {
                    Section("Swap This \(livePot.kind == .stew ? "Stew" : "Soup") Pot") {
                        ForEach(alternativeTemplates) { template in
                            Button {
                                store.swapScheduledPot(potID: livePot.id, to: template)
                                dismiss()
                            } label: {
                                HStack {
                                    Text(template.name)
                                        .foregroundStyle(.primary)
                                    Spacer()
                                    Text("Use instead")
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Batch Pot")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
