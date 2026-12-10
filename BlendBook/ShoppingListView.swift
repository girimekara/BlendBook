import SwiftUI

/// The shopping list: ingredients added from recipes accumulate here
/// (same ingredient from two recipes merges, amounts tally up) and are
/// grouped by grocery category, with a purchased check-off per item.
struct ShoppingListView: View {
    @EnvironmentObject private var recipeStore: RecipeStore
    @EnvironmentObject private var userData: UserDataStore

    var body: some View {
        NavigationStack {
            Group {
                if userData.shoppingItems.isEmpty {
                    ContentUnavailableView(
                        "Your shopping list is empty.",
                        systemImage: "cart",
                        description: Text("Add ingredients from any recipe to build your list.")
                    )
                } else {
                    List {
                        ForEach(groupedItems, id: \.category) { group in
                            Section {
                                ForEach(group.items) { item in
                                    itemRow(item)
                                }
                            } header: {
                                Text(group.category.label)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Shopping List")
            .toolbar {
                if !userData.shoppingItems.isEmpty {
                    ToolbarItem(placement: .topBarTrailing) {
                        Menu {
                            Button("Clear Checked") { userData.clearChecked() }
                            Button("Clear All", role: .destructive) { userData.clearShoppingList() }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                        }
                    }
                }
            }
        }
    }

    private var groupedItems: [(category: ShoppingCategory, items: [ShoppingItem])] {
        let grouped = Dictionary(grouping: userData.shoppingItems) {
            IngredientCatalog.shoppingCategory(forIngredient: $0.ingredientKey)
        }
        return grouped
            .map { (category: $0.key, items: $0.value.sorted {
                recipeStore.localizedIngredientName($0.ingredientKey)
                    .localizedCaseInsensitiveCompare(recipeStore.localizedIngredientName($1.ingredientKey)) == .orderedAscending
            }) }
            .sorted { $0.category.sortIndex < $1.category.sortIndex }
    }

    private func itemRow(_ item: ShoppingItem) -> some View {
        HStack(spacing: 10) {
            Button {
                userData.toggleChecked(item)
            } label: {
                Image(systemName: item.isChecked ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(item.isChecked ? Color.green : Color.secondary)
            }
            .buttonStyle(.plain)
            VStack(alignment: .leading, spacing: 2) {
                Text(recipeStore.localizedIngredientName(item.ingredientKey))
                    .strikethrough(item.isChecked)
                    .foregroundStyle(item.isChecked ? Color.secondary : Color.primary)
                ForEach(item.sortedAmounts, id: \.amount) { entry in
                    Text(entry.count > 1 ? "\(entry.amount) ×\(entry.count)" : entry.amount)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .swipeActions(edge: .trailing) {
            Button(role: .destructive) {
                userData.removeShoppingItem(item)
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }
}
