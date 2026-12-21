import SwiftUI
import StoreKit

/// Apple's subscription screen for the yearly plan: price, free trial, Restore Purchases and the
/// terms and privacy links that App Review asks for.
struct SubscriptionView: View {
    let household: Household
    @EnvironmentObject private var subscriptions: Subscriptions
    @Environment(\.dismiss) private var dismiss

    static let termsURL = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
    static let privacyURL = URL(string: "https://software.withsasquatch.com/samegoat/privacy/")!

    var body: some View {
        SubscriptionStoreView(productIDs: [Subscriptions.productID]) {
            VStack(spacing: 12) {
                Image(systemName: "star.circle.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(Theme.accent)
                Text("Same Goat for the whole family")
                    .font(.title2.bold())
                    .multilineTextAlignment(.center)
                Text("One subscription covers everyone in \(household.displayName): every parent, every kid, every device.")
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
            }
            .padding()
        }
        .storeButton(.visible, for: .restorePurchases)
        .storeButton(.visible, for: .policies)
        .subscriptionStorePolicyDestination(url: Self.termsURL, for: .termsOfService)
        .subscriptionStorePolicyDestination(url: Self.privacyURL, for: .privacyPolicy)
        .onInAppPurchaseCompletion { _, _ in
            await subscriptions.refresh()
            if subscriptions.activeUntil != nil { dismiss() }
        }
        .sheetFrame(height: 640)
    }
}

/// A strip across the top of the main screen while the family has no subscription.
/// Parents can open the subscription screen from it; kids are told to ask a grown-up.
struct SubscriptionBanner: View {
    let household: Household
    @ObservedObject var me: Member
    @State private var showing = false

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "star.circle.fill").foregroundStyle(Theme.accent)
            Text(me.isParent
                 ? "Subscribe to keep adding and approving chores."
                 : "Ask a grown-up to subscribe so you can keep doing chores.")
                .font(.subheadline)
            Spacer(minLength: 8)
            if me.isParent {
                Button("Subscribe") { showing = true }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
        .background(.bar)
        .sheet(isPresented: $showing) {
            SubscriptionView(household: household)
        }
    }
}

/// The subscription row under Family: what the family has and where to change it.
struct SubscriptionRow: View {
    let household: Household
    @ObservedObject var me: Member
    @EnvironmentObject private var service: HouseholdService
    @EnvironmentObject private var subscriptions: Subscriptions
    @State private var showing = false
    @State private var managing = false

    var body: some View {
        rows
            #if os(iOS)
            .manageSubscriptionsSheet(isPresented: $managing)
            #endif
            .sheet(isPresented: $showing) {
                SubscriptionView(household: household)
            }
    }

    @ViewBuilder
    private var rows: some View {
        if service.subscriptionRequired {
            if let until = household.subscribedUntil, service.isSubscribed(household) {
                LabeledContent("Subscription") {
                    Text("Until \(until.formatted(date: .abbreviated, time: .omitted))")
                }
                if subscriptions.activeUntil != nil {
                    Button("Manage Subscription") { openManagement() }
                }
            } else if me.isParent {
                Button { showing = true } label: {
                    Label("Subscribe", systemImage: "star.circle")
                }
            }
        }
    }

    private func openManagement() {
        #if os(iOS)
        managing = true
        #else
        NSWorkspace.shared.open(URL(string: "https://apps.apple.com/account/subscriptions")!)
        #endif
    }
}
