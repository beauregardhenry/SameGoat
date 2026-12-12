import Foundation

// The yearly subscription: whether the family has one, and recording a purchase.
extension HouseholdService {
    /// How long after the subscription's end date the family keeps going. The paying parent's
    /// device writes the new date when the subscription renews, so this covers a parent who
    /// doesn't open the app for a while after renewing.
    static let subscriptionGrace: TimeInterval = 14 * 24 * 60 * 60

    /// True when the family can add and finish chores.
    func isSubscribed(_ household: Household, now: Date = Date()) -> Bool {
        guard subscriptionRequired else { return true }
        guard let until = household.subscribedUntil else { return false }
        return until.addingTimeInterval(Self.subscriptionGrace) > now
    }

    /// Stops an action that needs the subscription when the family doesn't have one.
    func requireSubscription(_ household: Household?, now: Date = Date()) throws {
        guard let household, !isSubscribed(household, now: now) else { return }
        throw ServiceError.subscriptionNeeded
    }

    /// Records a subscription this device's Apple ID holds, so the whole family sees it.
    /// A later date already recorded (another parent's subscription, say) is kept.
    func recordSubscription(until date: Date, for household: Household) throws {
        if let current = household.subscribedUntil, current >= date { return }
        household.subscribedUntil = date
        try save()
    }
}
