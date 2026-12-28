import SwiftUI

enum AppTab: Hashable {
    case plan
    case market
    case prices
    case meals
}

struct RootTabView: View {
    @EnvironmentObject private var store: FoodMoodStore
    @State private var selectedTab: AppTab = .plan

    var body: some View {
        TabView(selection: $selectedTab) {
            PlanView(selectedTab: $selectedTab)
                .tabItem {
                    Image(systemName: "calendar")
                        .accessibilityLabel("Plan")
                }
                .tag(AppTab.plan)

            MarketView()
                .tabItem {
                    Image(systemName: "checklist")
                        .accessibilityLabel("Market")
                }
                .tag(AppTab.market)

            PricesView(embeddedInTab: true, selectedTab: $selectedTab)
                .tabItem {
                    Image(systemName: "refrigerator")
                        .accessibilityLabel("Kitchen")
                }
                .tag(AppTab.prices)

            CatalogSheetView(embeddedInTab: true)
                .tabItem {
                    Image(systemName: "fork.knife")
                        .accessibilityLabel("Meals")
                }
                .tag(AppTab.meals)
        }
        .tint(FoodMoodTheme.ink)
    }
}
