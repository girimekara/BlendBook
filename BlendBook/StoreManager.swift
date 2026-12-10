import Foundation
import StoreKit

/// Free / Pro limits defined by the product spec (2026-12-04).
enum UnlockLimits {
    /// Free: the 30 free-tier recipes. Pro: all 100 recipes.
    static func canAccess(recipe: Recipe, isPro: Bool) -> Bool {
        isPro || !recipe.isProTier
    }

    /// Free: nutrition values are hidden. Pro: shown for every recipe.
    static func canViewNutrition(isPro: Bool) -> Bool { isPro }

    /// Free: memos on up to 3 recipes. Pro: unlimited (nil).
    /// (The spec grants Pro "unlimited memos"; the free cap of 3 recipes
    /// is the MVP interpretation of that contrast.)
    static func memoRecipeLimit(isPro: Bool) -> Int? { isPro ? nil : 3 }

    @MainActor
    static func canEditMemo(recipe: Recipe, userData: UserDataStore, isPro: Bool) -> Bool {
        if isPro || userData.hasMemo(recipe) { return true }
        guard let limit = memoRecipeLimit(isPro: isPro) else { return true }
        return userData.memoRecipeCount < limit
    }
}

/// StoreKit 2 manager for the one-time (non-consumable) Pro unlock, $4.99.
/// No subscription. The product must be registered in App Store Connect
/// (and in BlendBook.storekit for local testing) before purchase works.
/// Mirrors the RegisterSafe / TipMate StoreManager pattern.
@MainActor
final class StoreManager: ObservableObject {
    static let proProductID = "com.blendbook.pro.unlock"

    @Published private(set) var isPro = false
    @Published private(set) var product: Product?
    @Published var purchaseMessage: String?

    private var updatesTask: Task<Void, Never>? = nil

    init() {
        updatesTask = listenForTransactions()
        Task { await loadProduct() }
    }

    deinit {
        updatesTask?.cancel()
    }

    func loadProduct() async {
        do {
            let products = try await Product.products(for: [Self.proProductID])
            product = products.first
        } catch {
            purchaseMessage = error.localizedDescription
        }
        await refreshEntitlements()
    }

    func refreshEntitlements() async {
        var owned = false
        for await result in StoreKit.Transaction.currentEntitlements {
            if case .verified(let transaction) = result, transaction.productID == Self.proProductID {
                owned = true
            }
        }
        isPro = owned
    }

    func purchase() async {
        guard let product else {
            purchaseMessage = String(localized: "The Pro product is not available yet.")
            return
        }
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                if case .verified(let transaction) = verification {
                    await transaction.finish()
                    isPro = true
                }
            case .userCancelled, .pending:
                break
            @unknown default:
                break
            }
        } catch {
            purchaseMessage = error.localizedDescription
        }
    }

    func restorePurchases() async {
        do {
            try await AppStore.sync()
        } catch {
            purchaseMessage = error.localizedDescription
        }
        await refreshEntitlements()
    }

    private func listenForTransactions() -> Task<Void, Never> {
        Task(priority: .background) {
            for await result in StoreKit.Transaction.updates {
                if case .verified(let transaction) = result {
                    await transaction.finish()
                    await self.refreshEntitlements()
                }
            }
        }
    }
}
