import CoreData
import Combine

/// App-wide singletons. Created at launch (not by a view) so that a background
/// launch caused by a CloudKit push can still import data and post notifications.
@MainActor
final class AppEnvironment {
    static let shared = AppEnvironment()

    let persistence: PersistenceController
    let identity = Identity()
    let service: HouseholdService
    let notifier = Notifier()
    let sharedDevice = SharedDevice()
    let celebrations = Celebrations()
    let subscriptions = Subscriptions()
    private var changeObserver: AnyCancellable?
    private var started = false

    private init() {
        #if LOCAL_ONLY
        persistence = PersistenceController(mode: .local)
        // Local builds skip the subscription unless launched with -requireSubscription, which
        // lets the subscription screen be tried with the StoreKit test file.
        service = HouseholdService(persistence: persistence, autoClaimNewMembers: true,
                                   subscriptionRequired: ProcessInfo.processInfo.arguments.contains("-requireSubscription"))
        #else
        persistence = PersistenceController(mode: .cloud)
        service = HouseholdService(persistence: persistence, subscriptionRequired: true)
        #endif
    }

    func start() {
        guard !started else { return }
        started = true
        notifier.onAction = { [weak self] action, id, note in await self?.perform(action, on: id, note: note) }
        notifier.start()
        identity.start()
        subscriptions.onActive = { [weak self] end in self?.recordSubscription(until: end) }
        subscriptions.start()
        changeObserver = NotificationCenter.default
            .publisher(for: .NSManagedObjectContextObjectsDidChange, object: persistence.viewContext)
            .debounce(for: .seconds(1), scheduler: DispatchQueue.main)
            .sink { [weak self] _ in self?.syncNotifications() }
    }

    /// The household on this device and the account owner's profile in it.
    private func currentHousehold() -> (Household, Member)? {
        guard let userID = identity.userID else { return nil }
        let request = Household.fetchRequest()
        request.fetchLimit = 1
        guard let household = (try? persistence.viewContext.fetch(request))?.first as? Household,
              let me = household.memberList.first(where: { $0.appleUserID == userID }) else { return nil }
        return (household, me)
    }

    /// This Apple ID pays for the subscription: record it on the family so everyone has it.
    private func recordSubscription(until end: Date) {
        guard let (household, _) = currentHousehold() else { return }
        try? service.recordSubscription(until: end, for: household)
    }

    func syncNotifications() {
        guard let (household, me) = currentHousehold() else { return }
        // Tidy up anything two devices both created while offline before notifying about it.
        try? service.resolveSyncDuplicates(in: household)
        // Covers a subscription bought before this family existed on the device.
        if let end = subscriptions.activeUntil { try? service.recordSubscription(until: end, for: household) }
        notifier.sync(household: household, me: me)
        WidgetSnapshot.publish(household: household, me: me)
        // Lets Siri offer "I finished the dishes" with the current chore names.
        SameGoatShortcuts.updateAppShortcutParameters()
    }

    /// For Siri and Shortcuts, which can run before any window opens.
    func intentContext() async -> (household: Household, me: Member, service: HouseholdService)? {
        start()
        if identity.userID == nil { await identity.refresh() }
        guard let (household, me) = currentHousehold() else { return nil }
        return (household, me, service)
    }

    /// A parent tapped Approve, Send back or Deny on a notification.
    private func perform(_ action: Notifier.Action, on id: UUID, note: String?) async {
        // A tap can launch the app in the background before the iCloud identity has loaded.
        if identity.userID == nil { await identity.refresh() }
        guard let (household, me) = currentHousehold() else { return }
        notifier.handle(action, on: id, note: note, household: household, me: me, service: service)
        notifier.sync(household: household, me: me)
    }
}
