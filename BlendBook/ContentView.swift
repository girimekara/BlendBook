import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            RecipeListView()
                .tabItem { Label("Recipes", systemImage: "book.pages") }

            IngredientSearchView()
                .tabItem { Label("Find by Ingredient", systemImage: "magnifyingglass") }

            ShoppingListView()
                .tabItem { Label("Shopping List", systemImage: "cart") }

            ProView()
                .tabItem { Label("Pro", systemImage: "lock.open.fill") }
        }
    }
}

/// Fourth tab: shows Pro status, or the paywall content inline.
struct ProView: View {
    @EnvironmentObject private var store: StoreManager

    var body: some View {
        NavigationStack {
            if store.isPro {
                List {
                    Section {
                        Label("You're Pro", systemImage: "checkmark.seal.fill")
                            .font(.headline)
                        Text("Every recipe, nutrition info and unlimited memos are unlocked.")
                            .foregroundStyle(.secondary)
                    }
                    Section {
                        Button("Restore Purchase") {
                            Task { await store.restorePurchases() }
                        }
                        if let message = store.purchaseMessage {
                            Text(message)
                                .font(.footnote)
                                .foregroundStyle(.red)
                        }
                    }
                }
                .navigationTitle("Pro")
            } else {
                PaywallView(isTab: true)
            }
        }
    }
}

/// Shared row for a recipe in any list. Shows a lock for Pro-tier recipes
/// while the user is on the free plan.
struct RecipeRow: View {
    let recipe: Recipe
    @EnvironmentObject private var store: StoreManager
    @EnvironmentObject private var userData: UserDataStore

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: recipe.categoryKind?.systemImage ?? "cup.and.saucer.fill")
                .foregroundStyle(.green)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(recipe.localizedName)
                    .lineLimit(1)
                Text(String(localized: "Prep time: \(recipe.prepMinutes) min"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if userData.isFavorite(recipe) {
                Image(systemName: "star.fill")
                    .foregroundStyle(.yellow)
                    .font(.caption)
            }
            if recipe.isProTier && !store.isPro {
                Image(systemName: "lock.fill")
                    .foregroundStyle(.secondary)
                    .font(.caption)
            }
        }
    }
}
