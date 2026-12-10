import SwiftUI

struct PaywallView: View {
    @EnvironmentObject private var store: StoreManager
    @Environment(\.dismiss) private var dismiss

    /// When shown as the Pro tab, there is no Close button and no
    /// NavigationStack of its own (the tab provides one).
    var isTab = false

    private let features: [(icon: String, text: String)] = [
        ("book.pages.fill", String(localized: "All 100 recipes")),
        ("chart.bar.fill", String(localized: "Nutrition info for every recipe")),
        ("note.text", String(localized: "Unlimited recipe memos"))
    ]

    var body: some View {
        if isTab {
            content
        } else {
            NavigationStack {
                content
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Close") { dismiss() }
                        }
                    }
            }
            .onChange(of: store.isPro) { _, isPro in
                if isPro { dismiss() }
            }
        }
    }

    private var content: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text("BlendBook Pro")
                        .font(.title2.bold())
                    Text("One-time purchase. No subscription, ever.")
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }
            Section("Everything in Pro") {
                ForEach(features, id: \.text) { feature in
                    Label(feature.text, systemImage: feature.icon)
                }
            }
            Section {
                Button {
                    Task { await store.purchase() }
                } label: {
                    HStack {
                        Text("Unlock Pro")
                        Spacer()
                        Text(store.product?.displayPrice ?? "$4.99")
                            .bold()
                    }
                }
                Button("Restore Purchase") {
                    Task { await store.restorePurchases() }
                }
                if let message = store.purchaseMessage {
                    Text(message)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
            }
            Section {
                Text("30 recipes, ingredient search and the shopping list stay free. Pro unlocks the full book.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Pro")
    }
}
