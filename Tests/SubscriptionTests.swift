import XCTest
@testable import SameGoat

/// Without a subscription (or once it and its grace period run out), the family can still look
/// at everything but can't add or finish chores.
@MainActor
final class SubscriptionTests: ServiceTestCase {
    private let day: TimeInterval = 24 * 60 * 60

    override func setUp() async throws {
        try await super.setUp()
        service.subscriptionRequired = true
    }

    func testBuildsThatDontRequireItAlwaysCountAsSubscribed() {
        service.subscriptionRequired = false
        XCTAssertTrue(service.isSubscribed(household))
    }

    func testAFamilyThatNeverSubscribedCannotAddOrFinishChores() throws {
        XCTAssertFalse(service.isSubscribed(household))
        XCTAssertThrowsError(try assign()) { XCTAssertEqual($0 as? ServiceError, .subscriptionNeeded) }
    }

    func testAnActiveSubscriptionLetsEverythingWork() throws {
        try service.recordSubscription(until: Date().addingTimeInterval(300 * day), for: household)
        let chore = try assign()
        try service.markComplete(chore, by: kid, note: nil, photo: nil)
        try service.approve(chore, by: parent)
        XCTAssertEqual(chore.status, .approved)
    }

    func testTheFamilyKeepsGoingForTwoWeeksAfterTheEndDate() throws {
        let end = Date()
        try service.recordSubscription(until: end, for: household)
        XCTAssertTrue(service.isSubscribed(household, now: end.addingTimeInterval(13 * day)))
        XCTAssertFalse(service.isSubscribed(household, now: end.addingTimeInterval(15 * day)))
    }

    func testALapsedFamilyKeepsWhatItHadButCannotFinishOrApprove() throws {
        try service.recordSubscription(until: Date().addingTimeInterval(day), for: household)
        let chore = try assign()
        household.subscribedUntil = Date().addingTimeInterval(-30 * day)
        XCTAssertThrowsError(try service.markComplete(chore, by: kid, note: nil, photo: nil))
        XCTAssertEqual(chore.status, .todo)
        XCTAssertEqual(household.choreSet.count, 1, "nothing is deleted when the subscription lapses")
    }

    func testAnEarlierDateNeverReplacesALaterOne() throws {
        let later = Date().addingTimeInterval(200 * day)
        try service.recordSubscription(until: later, for: household)
        try service.recordSubscription(until: Date().addingTimeInterval(20 * day), for: household)
        XCTAssertEqual(household.subscribedUntil, later)
    }

    func testTheDemoFamilyLoadsWithoutASubscription() throws {
        let other = HouseholdService(persistence: PersistenceController(mode: .inMemory), subscriptionRequired: true)
        let demo = try other.loadDemoHousehold(userID: "demo")
        XCTAssertFalse(demo.choreSet.isEmpty)
        XCTAssertTrue(other.subscriptionRequired, "the demo puts the rule back afterwards")
    }
}
