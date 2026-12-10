import Foundation

/// One accumulated shopping-list entry, keyed by the English ingredient
/// name (the fixed vocabulary). Amounts are aggregated per distinct
/// amount string: adding the same recipe twice turns
/// "1 cup (240 ml)" into "1 cup (240 ml) ×2" instead of two lines.
struct ShoppingItem: Codable, Identifiable, Hashable {
    var ingredientKey: String // name_en
    var amountCounts: [String: Int] // amount string -> times needed
    var isChecked: Bool

    var id: String { ingredientKey }

    var sortedAmounts: [(amount: String, count: Int)] {
        amountCounts
            .map { (amount: $0.key, count: $0.value) }
            .sorted { $0.amount < $1.amount }
    }
}

private struct PersistedUserData: Codable {
    var favorites: [String] = []
    var memos: [String: String] = [:]
    var shopping: [ShoppingItem] = []
}

/// Local-only user data: favorites, per-recipe memos and the shopping
/// list. Stored as JSON in UserDefaults — no server, no account.
@MainActor
final class UserDataStore: ObservableObject {
    @Published private(set) var favorites: Set<String> = []
    @Published private(set) var memos: [String: String] = [:]
    @Published private(set) var shoppingItems: [ShoppingItem] = []

    private let storageKey = "blendbook.userdata.v1"

    init() {
        load()
    }

    // MARK: Favorites

    func isFavorite(_ recipe: Recipe) -> Bool {
        favorites.contains(recipe.id)
    }

    func toggleFavorite(_ recipe: Recipe) {
        if favorites.contains(recipe.id) {
            favorites.remove(recipe.id)
        } else {
            favorites.insert(recipe.id)
        }
        save()
    }

    // MARK: Memos

    func memo(for recipe: Recipe) -> String {
        memos[recipe.id] ?? ""
    }

    /// Number of recipes that currently hold a non-empty memo.
    /// Drives the free-tier memo limit (`UnlockLimits.memoRecipeLimit`).
    var memoRecipeCount: Int {
        memos.values.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }.count
    }

    func hasMemo(_ recipe: Recipe) -> Bool {
        !memo(for: recipe).trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    func setMemo(_ text: String, for recipe: Recipe) {
        if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            memos.removeValue(forKey: recipe.id)
        } else {
            memos[recipe.id] = text
        }
        save()
    }

    // MARK: Shopping list

    /// Adds every ingredient of a recipe to the shopping list, merging
    /// amounts with anything already on the list (accumulation across
    /// recipes is the fix for the original app's non-accumulating list).
    func addToShoppingList(_ recipe: Recipe) {
        for ingredient in recipe.ingredients {
            if let index = shoppingItems.firstIndex(where: { $0.ingredientKey == ingredient.nameEn }) {
                shoppingItems[index].amountCounts[ingredient.amount, default: 0] += 1
                shoppingItems[index].isChecked = false
            } else {
                shoppingItems.append(ShoppingItem(
                    ingredientKey: ingredient.nameEn,
                    amountCounts: [ingredient.amount: 1],
                    isChecked: false
                ))
            }
        }
        save()
    }

    func toggleChecked(_ item: ShoppingItem) {
        guard let index = shoppingItems.firstIndex(where: { $0.ingredientKey == item.ingredientKey }) else { return }
        shoppingItems[index].isChecked.toggle()
        save()
    }

    func removeShoppingItem(_ item: ShoppingItem) {
        shoppingItems.removeAll { $0.ingredientKey == item.ingredientKey }
        save()
    }

    func clearChecked() {
        shoppingItems.removeAll { $0.isChecked }
        save()
    }

    func clearShoppingList() {
        shoppingItems = []
        save()
    }

    // MARK: Persistence

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode(PersistedUserData.self, from: data) else {
            return
        }
        favorites = Set(decoded.favorites)
        memos = decoded.memos
        shoppingItems = decoded.shopping
    }

    private func save() {
        let snapshot = PersistedUserData(
            favorites: Array(favorites),
            memos: memos,
            shopping: shoppingItems
        )
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        UserDefaults.standard.set(data, forKey: storageKey)
    }
}
