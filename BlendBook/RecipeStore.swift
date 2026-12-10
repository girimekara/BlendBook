import Foundation

/// Loads the bundled recipe book (`recipes.json`, 100 original recipes)
/// from the app bundle at launch. Fully offline: no network calls exist
/// anywhere in the app, so the book can never "stop working" the way the
/// original app did when its remote content died.
@MainActor
final class RecipeStore: ObservableObject {
    @Published private(set) var recipes: [Recipe] = []
    @Published private(set) var loadErrorMessage: String?

    /// The fixed ingredient vocabulary (65 words) used for reverse lookup,
    /// sorted alphabetically by English name. Values: (english, japanese).
    private(set) var vocabulary: [(en: String, ja: String)] = []

    /// English ingredient name -> Japanese name, for display in lists.
    private var japaneseNames: [String: String] = [:]

    init() {
        load()
    }

    func load() {
        guard let url = Bundle.main.url(forResource: "recipes", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([Recipe].self, from: data),
              !decoded.isEmpty else {
            loadErrorMessage = String(localized: "Recipes could not be loaded.")
            recipes = []
            return
        }
        recipes = decoded

        var seen: [String: String] = [:]
        for recipe in decoded {
            for ingredient in recipe.ingredients where seen[ingredient.nameEn] == nil {
                seen[ingredient.nameEn] = ingredient.nameJa
            }
        }
        japaneseNames = seen
        vocabulary = seen
            .map { (en: $0.key, ja: $0.value) }
            .sorted { $0.en.localizedCaseInsensitiveCompare($1.en) == .orderedAscending }
    }

    func localizedIngredientName(_ nameEn: String) -> String {
        L10n.isJapanese ? (japaneseNames[nameEn] ?? nameEn) : nameEn
    }

    func recipes(in category: RecipeCategory) -> [Recipe] {
        recipes.filter { $0.category == category.rawValue }
    }

    func recipe(id: String) -> Recipe? {
        recipes.first { $0.id == id }
    }

    /// Reverse lookup: every recipe that uses at least one selected
    /// ingredient, ranked by fewest missing ingredients (recipes you can
    /// make right now come first). Runs entirely on the bundled data, so
    /// it always returns correct results — unlike the original's broken
    /// ingredient bar.
    func matches(selectedIngredients selected: Set<String>) -> [(recipe: Recipe, missing: [RecipeIngredient])] {
        guard !selected.isEmpty else { return [] }
        return recipes
            .compactMap { recipe -> (recipe: Recipe, missing: [RecipeIngredient])? in
                let names = Set(recipe.ingredients.map(\.nameEn))
                guard !names.isDisjoint(with: selected) else { return nil }
                let missing = recipe.ingredients.filter { !selected.contains($0.nameEn) }
                return (recipe, missing)
            }
            .sorted { a, b in
                if a.missing.count != b.missing.count { return a.missing.count < b.missing.count }
                return a.recipe.localizedName.localizedCaseInsensitiveCompare(b.recipe.localizedName) == .orderedAscending
            }
    }
}
