import SwiftUI

/// Browse the book by category (or all / favorites), with name search.
/// Locked Pro recipes are visible but route to the paywall when tapped.
struct RecipeListView: View {
    @EnvironmentObject private var store: StoreManager
    @EnvironmentObject private var recipeStore: RecipeStore
    @EnvironmentObject private var userData: UserDataStore

    @State private var filter: Filter = .all
    @State private var searchText = ""
    @State private var showingPaywall = false

    private enum Filter: Hashable {
        case all
        case favorites
        case category(RecipeCategory)
    }

    var body: some View {
        NavigationStack {
            Group {
                if let error = recipeStore.loadErrorMessage {
                    ContentUnavailableView {
                        Label(error, systemImage: "exclamationmark.triangle")
                    } description: {
                        Text("Recipes could not be loaded.")
                    }
                } else {
                    List {
                        filterSection
                        ForEach(groupedRecipes, id: \.title) { group in
                            Section {
                                ForEach(group.recipes) { recipe in
                                    recipeLink(recipe)
                                }
                            } header: {
                                Text(group.title)
                            }
                        }
                        if visibleRecipes.isEmpty {
                            Text("No recipes found.")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("Recipes")
            .navigationDestination(for: Recipe.self) { selected in
                RecipeDetailView(recipe: selected)
            }
            .searchable(text: $searchText, prompt: "Search recipes")
            .sheet(isPresented: $showingPaywall) { PaywallView() }
        }
    }

    private var filterSection: some View {
        Section {
            Picker("Category", selection: $filter) {
                Text("All").tag(Filter.all)
                Text("Favorites").tag(Filter.favorites)
                ForEach(RecipeCategory.allCases) { category in
                    Text(category.label).tag(Filter.category(category))
                }
            }
            .pickerStyle(.menu)
        }
    }

    private func recipeLink(_ recipe: Recipe) -> some View {
        Group {
            if UnlockLimits.canAccess(recipe: recipe, isPro: store.isPro) {
                NavigationLink(value: recipe) {
                    RecipeRow(recipe: recipe)
                }
            } else {
                Button {
                    showingPaywall = true
                } label: {
                    RecipeRow(recipe: recipe)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var visibleRecipes: [Recipe] {
        let base: [Recipe]
        switch filter {
        case .all:
            base = recipeStore.recipes
        case .favorites:
            base = recipeStore.recipes.filter { userData.isFavorite($0) }
        case .category(let category):
            base = recipeStore.recipes(in: category)
        }
        guard !searchText.isEmpty else { return base }
        return base.filter {
            $0.nameEn.localizedCaseInsensitiveContains(searchText)
                || $0.nameJa.localizedCaseInsensitiveContains(searchText)
        }
    }

    /// When browsing "All", group rows under category headers; otherwise
    /// a single unlabeled group (the picker already says which it is).
    private var groupedRecipes: [(title: String, recipes: [Recipe])] {
        switch filter {
        case .all:
            return RecipeCategory.allCases.compactMap { category in
                let items = visibleRecipes.filter { $0.category == category.rawValue }
                return items.isEmpty ? nil : (title: category.label, recipes: items)
            }
        case .favorites, .category:
            return visibleRecipes.isEmpty ? [] : [(title: "", recipes: visibleRecipes)]
        }
    }
}
