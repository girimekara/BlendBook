import SwiftUI

@main
struct BlendBookApp: App {
    @StateObject private var store = StoreManager()
    @StateObject private var recipeStore = RecipeStore()
    @StateObject private var userData = UserDataStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .environmentObject(recipeStore)
                .environmentObject(userData)
        }
    }
}
