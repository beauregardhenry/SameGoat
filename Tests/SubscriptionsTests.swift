import XCTest
@testable import SameGoat

private final class FakeStore: EntitlementSource, @unchecked Sendable {
    var entitlements: [Entitlement] = []
    var synced = false
    func current() async -> [Entitlement] { entitlements }
    func sync() async throws { synced = true }
}

/// Reading what the App Store says and passing an active subscription on to the family.
@MainActor
final class SubscriptionsTests: XCTestCase {
    private let id = Subscriptions.productID

    func testTheLatestUnrefundedEndDateWins() {
        let soon = Date().addingTimeInterval(1_000), later = Date().addingTimeInterval(9_000)
        let end = Subscriptions.latestEnd(of: [
            Entitlement(productID: id, expires: soon, revoked: false),
            Entitlement(productID: id, expires: later.addingTimeInterval(5_000), revoked: true),
            Entitlement(productID: "something.else", expires: later.addingTimeInterval(9_000), revoked: false),
            Entitlement(productID: id, expires: later, revoked: false),
        ])
        XCTAssertEqual(end, later)
        XCTAssertNil(Subscriptions.latestEnd(of: []))
    }

    func testAnActiveSubscriptionIsHandedOnAndNoneIsNot() async {
        let store = FakeStore()
        let subscriptions = Subscriptions(source: store)
        var handed: [Date] = []
        subscriptions.onActive = { handed.append($0) }

        await subscriptions.refresh()
        XCTAssertNil(subscriptions.activeUntil)
        XCTAssertTrue(handed.isEmpty)

        let end = Date().addingTimeInterval(86_400 * 30)
        store.entitlements = [Entitlement(productID: id, expires: end, revoked: false)]
        try? await subscriptions.restore()
        XCTAssertTrue(store.synced)
        XCTAssertEqual(subscriptions.activeUntil, end)
        XCTAssertEqual(handed, [end])
    }

    func testStartingChecksRightAwayAndOnlyOnce() async throws {
        let store = FakeStore()
        let end = Date().addingTimeInterval(86_400 * 365)
        store.entitlements = [Entitlement(productID: id, expires: end, revoked: false)]
        let subscriptions = Subscriptions(source: store)
        var handed = 0
        subscriptions.onActive = { _ in handed += 1 }
        subscriptions.start()
        subscriptions.start()
        for _ in 0..<50 where subscriptions.activeUntil == nil { try await Task.sleep(for: .milliseconds(20)) }
        XCTAssertEqual(subscriptions.activeUntil, end)
        XCTAssertEqual(handed, 1, "a second start doesn't check again")
    }

    func testTheAppStoreSourceReportsNothingOutsideTheStore() async {
        // Unit tests run without an App Store account or StoreKit test session.
        let found = await AppStoreEntitlements().current()
        XCTAssertTrue(found.isEmpty)
    }
}
