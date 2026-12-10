import SwiftUI

/// Reverse lookup ("what can I blend with what I have?"): pick
/// ingredients from the fixed vocabulary and see the recipes that use
/// them, ranked by how few ingredients are missing. This is the fix
/// for the original app's ingredient bar, which returned "no recipes"
/// no matter what was selected.
struct IngredientSearchView: View {
    @EnvironmentObject private var store: StoreManager
    @EnvironmentObject private var recipeStore: RecipeStore

    @State private var selected: Set<String> = []
    @State private var showingPaywall = false

    private let columns = [GridItem(.adaptive(minimum: 104), spacing: 8)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    pickerSection
                    resultsSection
                }
                .padding()
            }
            .navigationTitle("Find by Ingredient")
            .navigationDestination(for: Recipe.self) { selectedRecipe in
                RecipeDetailView(recipe: selectedRecipe)
            }
            .sheet(isPresented: $showingPaywall) { PaywallView() }
        }
    }

    private var pickerSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Your Ingredients")
                    .font(.headline)
                Spacer()
                if !selected.isEmpty {
                    Text(String(localized: "Selected: \(selected.count)"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Button("Clear") { selected = [] }
                        .font(.caption)
                }
            }
            Text("Tap ingredients you have. Recipes you can make appear below.")
                .font(.caption)
                .foregroundStyle(.secondary)
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(recipeStore.vocabulary, id: \.en) { entry in
                    ingredientChip(entry)
                }
            }
        }
    }

    private func ingredientChip(_ entry: (en: String, ja: String)) -> some View {
        let isSelected = selected.contains(entry.en)
        return Button {
            if isSelected { selected.remove(entry.en) } else { selected.insert(entry.en) }
        } label: {
            Text(L10n.isJapanese ? entry.ja : entry.en)
                .font(.caption)
                .lineLimit(1)
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .frame(maxWidth: .infinity)
                .background(isSelected ? Color.green : Color.secondary.opacity(0.15))
                .foregroundStyle(isSelected ? Color.white : Color.primary)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var resultsSection: some View {
        let results = recipeStore.matches(selectedIngredients: selected)
        VStack(alignment: .leading, spacing: 10) {
            if selected.isEmpty {
                Text("Select at least one ingredient.")
                    .foregroundStyle(.secondary)
            } else if results.isEmpty {
                Text("No recipes found.")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(results, id: \.recipe.id) { result in
                    resultRow(result)
                    Divider()
                }
            }
        }
    }

    private func resultRow(_ result: (recipe: Recipe, missing: [RecipeIngredient])) -> some View {
        Group {
            if UnlockLimits.canAccess(recipe: result.recipe, isPro: store.isPro) {
                NavigationLink(value: result.recipe) {
                    resultContent(result)
                }
            } else {
                Button {
                    showingPaywall = true
                } label: {
                    resultContent(result)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func resultContent(_ result: (recipe: Recipe, missing: [RecipeIngredient])) -> some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text(result.recipe.localizedName)
                    .foregroundStyle(.primary)
                if result.missing.isEmpty {
                    Label("Ready to blend", systemImage: "checkmark.circle.fill")
                        .font(.caption)
                        .foregroundStyle(.green)
                } else {
                    Text(String(localized: "Missing: \(result.missing.map(\.localizedName).joined(separator: ", "))"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
            Spacer()
            if result.recipe.isProTier && !store.isPro {
                Image(systemName: "lock.fill")
                    .foregroundStyle(.secondary)
                    .font(.caption)
            }
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .contentShape(Rectangle())
    }
}
