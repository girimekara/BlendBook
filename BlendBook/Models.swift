import Foundation

/// One bundled recipe from `recipes.json`. All 100 recipes ship inside the
/// app and are decoded locally — no network, ever (the original app died
/// when its remote content stopped being served).
struct Recipe: Codable, Identifiable, Hashable {
    let id: String
    let nameEn: String
    let nameJa: String
    let category: String
    let tier: String
    let ingredients: [RecipeIngredient]
    let steps: [String]
    let stepsJa: [String]
    let prepMinutes: Int
    let servings: Int
    let nutrition: Nutrition
    let tags: [String]
    let season: String

    enum CodingKeys: String, CodingKey {
        case id
        case nameEn = "name_en"
        case nameJa = "name_ja"
        case category, tier, ingredients, steps
        case stepsJa = "steps_ja"
        case prepMinutes = "prep_minutes"
        case servings, nutrition, tags, season
    }

    var isProTier: Bool { tier == "pro" }
    var localizedName: String { L10n.isJapanese ? nameJa : nameEn }
    var localizedSteps: [String] { L10n.isJapanese ? stepsJa : steps }
    var categoryKind: RecipeCategory? { RecipeCategory(rawValue: category) }

    var seasonLabel: String {
        switch season {
        case "spring": return String(localized: "Spring")
        case "summer": return String(localized: "Summer")
        case "autumn": return String(localized: "Autumn")
        case "winter": return String(localized: "Winter")
        default: return String(localized: "All year")
        }
    }
}

struct RecipeIngredient: Codable, Hashable {
    let nameEn: String
    let nameJa: String
    let amount: String
    let unit: String

    enum CodingKeys: String, CodingKey {
        case nameEn = "name_en"
        case nameJa = "name_ja"
        case amount, unit
    }

    var localizedName: String { L10n.isJapanese ? nameJa : nameEn }
}

/// Per-serving nutrition estimates bundled with each recipe.
struct Nutrition: Codable, Hashable {
    let caloriesKcal: Int
    let proteinG: Double
    let fiberG: Double
    let vitaminCMg: Int

    enum CodingKeys: String, CodingKey {
        case caloriesKcal = "calories_kcal"
        case proteinG = "protein_g"
        case fiberG = "fiber_g"
        case vitaminCMg = "vitamin_c_mg"
    }
}

enum L10n {
    static var isJapanese: Bool {
        Locale.current.language.languageCode?.identifier == "ja"
    }
}

enum RecipeCategory: String, CaseIterable, Identifiable {
    case green, fruit, protein, detox, dessert

    var id: String { rawValue }

    var label: String {
        switch self {
        case .green: return String(localized: "Green")
        case .fruit: return String(localized: "Fruit")
        case .protein: return String(localized: "Protein & Breakfast")
        case .detox: return String(localized: "Detox & Vegetable")
        case .dessert: return String(localized: "Dessert")
        }
    }

    var systemImage: String {
        switch self {
        case .green: return "leaf.fill"
        case .fruit: return "apple.logo"
        case .protein: return "bolt.fill"
        case .detox: return "drop.fill"
        case .dessert: return "birthday.cake.fill"
        }
    }
}

/// Grocery-store grouping for the shopping list, keyed by the fixed
/// 65-word ingredient vocabulary used across all recipes.
enum ShoppingCategory: String, CaseIterable, Identifiable {
    case fruits
    case vegetablesGreens
    case dairyTofu
    case liquids
    case pantry
    case spicesFlavor
    case frozen
    case other

    var id: String { rawValue }

    var label: String {
        switch self {
        case .fruits: return String(localized: "Fruits")
        case .vegetablesGreens: return String(localized: "Vegetables & Greens")
        case .dairyTofu: return String(localized: "Dairy & Tofu")
        case .liquids: return String(localized: "Milks, Juices & Liquids")
        case .pantry: return String(localized: "Nuts, Seeds & Pantry")
        case .spicesFlavor: return String(localized: "Spices & Flavor")
        case .frozen: return String(localized: "Frozen")
        case .other: return String(localized: "Other")
        }
    }

    /// Sort order in the shopping list (produce first, other last).
    var sortIndex: Int {
        switch self {
        case .fruits: return 0
        case .vegetablesGreens: return 1
        case .dairyTofu: return 2
        case .liquids: return 3
        case .pantry: return 4
        case .spicesFlavor: return 5
        case .frozen: return 6
        case .other: return 7
        }
    }
}

enum IngredientCatalog {
    static func shoppingCategory(forIngredient nameEn: String) -> ShoppingCategory {
        map[nameEn] ?? .other
    }

    private static let map: [String: ShoppingCategory] = [
        // Fruits (20)
        "apple": .fruits, "green apple": .fruits, "banana": .fruits,
        "mango": .fruits, "pineapple": .fruits, "peach": .fruits,
        "pear": .fruits, "orange": .fruits, "grapefruit": .fruits,
        "kiwi": .fruits, "watermelon": .fruits, "grapes": .fruits,
        "cherries": .fruits, "strawberries": .fruits, "raspberries": .fruits,
        "blueberries": .fruits, "blackberries": .fruits,
        "mixed berries": .fruits, "papaya": .fruits, "avocado": .fruits,
        // Vegetables & greens (8)
        "spinach": .vegetablesGreens, "kale": .vegetablesGreens,
        "Swiss chard": .vegetablesGreens, "romaine lettuce": .vegetablesGreens,
        "cucumber": .vegetablesGreens, "celery": .vegetablesGreens,
        "carrot": .vegetablesGreens, "beets": .vegetablesGreens,
        // Dairy & tofu (3)
        "Greek yogurt": .dairyTofu, "cottage cheese": .dairyTofu,
        "silken tofu": .dairyTofu,
        // Milks, juices & liquids (10)
        "almond milk": .liquids, "oat milk": .liquids, "soy milk": .liquids,
        "whole milk": .liquids, "coconut milk": .liquids,
        "coconut water": .liquids, "orange juice": .liquids,
        "lemon juice": .liquids, "lime juice": .liquids, "water": .liquids,
        // Nuts, seeds & pantry (16)
        "almond butter": .pantry, "peanut butter": .pantry,
        "cashew butter": .pantry, "hazelnut butter": .pantry,
        "chia seeds": .pantry, "flaxseed": .pantry, "hemp seeds": .pantry,
        "pumpkin seeds": .pantry, "rolled oats": .pantry,
        "vanilla protein powder": .pantry, "cocoa powder": .pantry,
        "matcha powder": .pantry, "coconut flakes": .pantry,
        "pitted dates": .pantry, "honey": .pantry, "maple syrup": .pantry,
        // Spices & flavor (6)
        "cinnamon": .spicesFlavor, "turmeric": .spicesFlavor,
        "vanilla extract": .spicesFlavor, "fresh ginger": .spicesFlavor,
        "mint leaves": .spicesFlavor, "parsley": .spicesFlavor,
        // Frozen (2)
        "frozen banana": .frozen, "ice cubes": .frozen
    ]
}
