import SwiftUI

@main
struct FoodMoodApp: App {
    @StateObject private var store = FoodMoodStore()

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environmentObject(store)
        }
    }
}
