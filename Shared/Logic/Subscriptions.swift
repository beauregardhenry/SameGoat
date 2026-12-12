import Foundation
import StoreKit

/// One subscription this device's Apple ID holds, as the App Store reports it.
struct Entitlement: Equatable {
    var productID: String
    var expires: Date?
    var revoked: Bool
}

/// Where entitlements come from: the App Store in the app, a fake in tests.
protocol EntitlementSource {
    func current() async -> [Entitlement]
    func sync() async throws
}

/// Reads the App Store's verified entitlements for this Apple ID.
struct AppStoreEntitlements: EntitlementSource {
    func current() async -> [Entitlement] {
        var found: [Entitlement] = []
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result else { continue }
            found.append(Entitlement(productID: transaction.productID, expires: transaction.expirationDate,
                                     revoked: transaction.revocationDate != nil))
        }
        return found
    }

    func sync() async throws { try await AppStore.sync() }
}

/// The yearly subscription as this device sees it. When this Apple ID has an active one, it is
/// handed to `onActive`, which records it on the family so everyone else in it sees it too.
@MainActor
final class Subscriptions: ObservableObject {
    static let productID = "com.samegoat.SameGoat.yearly"

    /// When this Apple ID's subscription (or free trial) ends; nil without one.
    @Published private(set) var activeUntil: Date?
    var onActive: ((Date) -> Void)?
    private let source: EntitlementSource
    private var updates: Task<Void, Never>?

    init(source: EntitlementSource = AppStoreEntitlements()) {
        self.source = source
    }

    /// Picks the latest end date of the yearly subscription, ignoring refunded ones.
    static func latestEnd(of entitlements: [Entitlement]) -> Date? {
        entitlements
            .filter { $0.productID == productID && !$0.revoked }
            .compactMap(\.expires)
            .max()
    }

    /// Checks now, then again whenever the App Store reports a renewal, refund or purchase.
    func start() {
        guard updates == nil else { return }
        updates = Task { [weak self] in
            await self?.refresh()
            for await result in Transaction.updates {
                if case .verified(let transaction) = result { await transaction.finish() }
                await self?.refresh()
            }
        }
    }

    func refresh() async {
        activeUntil = Self.latestEnd(of: await source.current())
        if let activeUntil { onActive?(activeUntil) }
    }

    /// "Restore Purchases": asks the App Store for this Apple ID's purchases again.
    func restore() async throws {
        try await source.sync()
        await refresh()
    }
}
