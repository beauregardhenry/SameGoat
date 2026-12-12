import XCTest
import CoreData
@testable import SameGoat

/// Small pieces of the model that lists and pickers lean on.
@MainActor
final class EntityDetailsTests: ServiceTestCase {
    func testEveryChoiceIsIdentifiedByItsName() {
        XCTAssertEqual(Role.allCases.map(\.id), ["parent", "kid"])
        XCTAssertEqual(Feature.allCases.map(\.id), Feature.allCases.map(\.rawValue))
        XCTAssertEqual(TimeOfDay.allCases.map(\.id), ["morning", "afternoon", "evening"])
    }

    func testEachTimeOfDayHasItsOwnIcon() {
        XCTAssertEqual(TimeOfDay.allCases.map(\.icon), ["sunrise", "sun.max", "moon.stars"])
    }

    func testSpoonsStayWithinTheScale() throws {
        let chore = try assign()
        chore.spoons = 9
        XCTAssertEqual(chore.spoons, Spoons.range.upperBound)
        chore.spoons = -2
        XCTAssertEqual(chore.spoonsRaw, 0, "out of range falls back to the chore's difficulty")
    }

    func testAnUntitledProjectStillHasAName() {
        let project = Project(context: household.managedObjectContext!)
        XCTAssertEqual(project.displayTitle, "Project")
        XCTAssertEqual(project.displayEmoji, "📋")
    }
}
