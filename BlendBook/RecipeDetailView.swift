import SwiftUI

/// Full recipe: ingredients, steps, nutrition (Pro), personal memo and
/// "add all to shopping list". Everything comes from the bundled book
/// and local storage — nothing is fetched.
struct RecipeDetailView: View {
    let recipe: Recipe

    @EnvironmentObject private var store: StoreManager
    @EnvironmentObject private var userData: UserDataStore

    @State private var showingPaywall = false
    @State private var addedConfirmation = false
    @State private var memoText = ""

    var body: some View {
        List {
            headerSection
            ingredientsSection
            stepsSection
            nutritionSection
            memoSection
        }
        .navigationTitle(recipe.localizedName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    userData.toggleFavorite(recipe)
                } label: {
                    Image(systemName: userData.isFavorite(recipe) ? "star.fill" : "star")
                        .foregroundStyle(userData.isFavorite(recipe) ? Color.yellow : Color.primary)
                }
                .accessibilityLabel("Favorites")
            }
        }
        .sheet(isPresented: $showingPaywall) { PaywallView() }
        .onAppear { memoText = userData.memo(for: recipe) }
        .alert("Added to your shopping list.", isPresented: $addedConfirmation) {
            Button("OK", role: .cancel) {}
        }
    }

    // MARK: Sections

    private var headerSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 6) {
                Text(recipe.localizedName)
                    .font(.title3.bold())
                HStack(spacing: 12) {
                    Label(String(localized: "Prep time: \(recipe.prepMinutes) min"), systemImage: "clock")
                    Label(String(localized: "Serves \(recipe.servings)"), systemImage: "person")
                    Label(recipe.seasonLabel, systemImage: "calendar")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                if !recipe.tags.isEmpty {
                    Text(recipe.tags.map { "#\($0)" }.joined(separator: " "))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 2)
        }
    }

    private var ingredientsSection: some View {
        Section("Ingredients") {
            ForEach(recipe.ingredients, id: \.nameEn) { ingredient in
                HStack {
                    Text(ingredient.localizedName)
                    Spacer()
                    Text(ingredient.amount)
                        .foregroundStyle(.secondary)
                }
            }
            Button {
                userData.addToShoppingList(recipe)
                addedConfirmation = true
            } label: {
                Label("Add All to Shopping List", systemImage: "cart.badge.plus")
            }
        }
    }

    private var stepsSection: some View {
        Section("Steps") {
            ForEach(Array(recipe.localizedSteps.enumerated()), id: \.offset) { index, step in
                HStack(alignment: .top, spacing: 10) {
                    Text("\(index + 1)")
                        .font(.subheadline.bold())
                        .foregroundStyle(.green)
                        .frame(width: 20)
                    Text(step)
                }
            }
        }
    }

    @ViewBuilder
    private var nutritionSection: some View {
        Section("Nutrition (per serving)") {
            if UnlockLimits.canViewNutrition(isPro: store.isPro) {
                nutritionRow("Calories", value: "\(recipe.nutrition.caloriesKcal) kcal")
                nutritionRow("Protein", value: String(format: "%.1f g", recipe.nutrition.proteinG))
                nutritionRow("Fiber", value: String(format: "%.1f g", recipe.nutrition.fiberG))
                nutritionRow("Vitamin C", value: "\(recipe.nutrition.vitaminCMg) mg")
            } else {
                Button {
                    showingPaywall = true
                } label: {
                    HStack {
                        Image(systemName: "lock.fill")
                            .foregroundStyle(.secondary)
                        Text("Nutrition is a Pro feature.")
                        Spacer()
                        Text("Unlock with BlendBook Pro")
                            .foregroundStyle(.green)
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func nutritionRow(_ label: LocalizedStringKey, value: String) -> some View {
        HStack {
            Text(label)
            Spacer()
            Text(value)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var memoSection: some View {
        Section("My Memo") {
            if UnlockLimits.canEditMemo(recipe: recipe, userData: userData, isPro: store.isPro) {
                TextEditor(text: $memoText)
                    .frame(minHeight: 80)
                    .onChange(of: memoText) { _, newValue in
                        userData.setMemo(newValue, for: recipe)
                    }
                Text("Write your tweaks, swaps and notes…")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Button {
                    showingPaywall = true
                } label: {
                    HStack {
                        Image(systemName: "lock.fill")
                            .foregroundStyle(.secondary)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Memo limit reached")
                            Text("Free memos cover up to 3 recipes. Pro removes the limit.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }
}
