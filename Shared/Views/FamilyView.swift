import SwiftUI
import CoreData
import UserNotifications

struct FamilyView: View {
    let household: Household
    @ObservedObject var me: Member
    @EnvironmentObject private var identity: Identity
    @EnvironmentObject private var box: PersistenceBox
    @EnvironmentObject private var service: HouseholdService
    @EnvironmentObject private var sharedDevice: SharedDevice
    @FetchRequest private var members: FetchedResults<Member>
    @State private var showingAdd = false
    @State private var notificationsEnabled = false
    @State private var editingCode = false
    @State private var newCode = ""
    @State private var error: String?

    init(household: Household, me: Member) {
        self.household = household
        self.me = me
        _members = FetchRequest(
            sortDescriptors: [NSSortDescriptor(keyPath: \Member.name, ascending: true)],
            predicate: NSPredicate(format: "household == %@", household),
            animation: .default)
    }

    private var sortedMembers: [Member] {
        members.sorted(by: Member.inFamilyOrder)
    }

    private func move(from source: IndexSet, to destination: Int) {
        var ordered = sortedMembers
        ordered.move(fromOffsets: source, toOffset: destination)
        do { try service.reorderMembers(ordered, by: me) } catch { self.error = error.localizedDescription }
    }

    var body: some View {
        List {
            Section {
                ForEach(sortedMembers) { member in
                    NavigationLink(value: member) { MemberRow(member: member, isMe: member == me) }
                }
                .onMove(perform: me.isParent ? move : nil)
            } header: {
                Text("People")
            } footer: {
                if me.isParent, members.count > 1 {
                    #if os(iOS)
                    Text("Touch and hold a person, then drag to change the order.")
                    #else
                    Text("Drag a person to change the order.")
                    #endif
                }
            }

            if me.isParent {
                Section {
                    LabeledContent("Household", value: household.displayName)
                    SubscriptionRow(household: household, me: me)
                    if let code = household.parentCode {
                        LabeledContent("Parent code") {
                            HStack {
                                Text(code).font(.body.monospacedDigit()).textSelection(.enabled)
                                Button("Change") { newCode = ""; editingCode = true }
                                    .buttonStyle(.borderless)
                            }
                        }
                    }
                    #if !LOCAL_ONLY
                    if box.persistence.isOwner(of: household) {
                        InviteButton(household: household)
                    } else {
                        Text("Only the person who created the household can send invitations.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    #endif
                } header: {
                    Text("Household")
                } footer: {
                    Text("To bring someone in: add them with the + button, then send an invitation. They pick their profile when they join. Share the parent code only with other parents.")
                }
            }

            Section(me.isParent ? "Family settings" : "You") {
                if household.has(.mood) {
                    NavigationLink { FamilyMoodView(household: household, me: me) } label: {
                        Label("Family mood", systemImage: "face.smiling")
                    }
                }
                NavigationLink { RecapView(household: household, me: me) } label: {
                    Label(me.isParent ? "Weekly recap" : "Your week", systemImage: "chart.bar")
                }
                if me.isParent {
                    NavigationLink { FeaturesView(household: household, me: me) } label: {
                        LabeledContent {
                            Text("\(household.features.count) of \(Feature.allCases.count) on")
                        } label: {
                            Label("Features", systemImage: "switch.2")
                        }
                    }
                    NavigationLink { EffortSettingsView(household: household, me: me) } label: {
                        LabeledContent {
                            Text("\(household.effortRate) per 5 min")
                        } label: {
                            Label("Points for effort", systemImage: "stopwatch")
                        }
                    }
                    NavigationLink { PauseSettingsView(household: household, me: me) } label: {
                        LabeledContent {
                            Text(household.upcomingPause() != nil ? "On" : "Off")
                        } label: {
                            Label("Vacation pause", systemImage: "beach.umbrella")
                        }
                    }
                    NavigationLink { AllowanceSettingsView(household: household, me: me) } label: {
                        LabeledContent {
                            Text(household.allowanceOn ? "On" : "Off")
                        } label: {
                            Label("Allowance", systemImage: "dollarsign.circle")
                        }
                    }
                }
            }

            if me.isParent {
                Section {
                    Toggle("Shared family device", isOn: Binding(
                        get: { sharedDevice.isEnabled },
                        set: { $0 ? sharedDevice.enable(as: me) : (sharedDevice.isEnabled = false) }))
                } footer: {
                    Text("For a device the whole family uses, like a kitchen iPad. Everyone taps their own profile to start, parents enter the parent code, and it goes back to the profile list whenever the app is closed.")
                }
            }

            Section("This device") {
                #if LOCAL_ONLY
                Label("Local test build: data stays on this device.", systemImage: "internaldrive")
                Menu("Switch user") {
                    ForEach(sortedMembers.filter(\.isClaimed)) { member in
                        Button("\(member.displayEmoji) \(member.displayName)") { identity.actAs(member) }
                    }
                }
                #else
                Label("Synced with iCloud", systemImage: "icloud")
                #endif
                if notificationsEnabled {
                    Label("Notifications on", systemImage: "bell.fill")
                } else {
                    Button("Turn on notifications", systemImage: "bell") {
                        Task {
                            notificationsEnabled = await AppEnvironment.shared.notifier.requestAuthorization()
                            AppEnvironment.shared.syncNotifications()
                        }
                    }
                }
            }
        }
        .navigationTitle("Family")
        .navigationDestination(for: Member.self) { MemberDetailView(member: $0, me: me) }
        .toolbar {
            if me.isParent {
                ToolbarItem(placement: .primaryAction) {
                    Button { showingAdd = true } label: { Label("Add Person", systemImage: "plus") }
                }
            }
        }
        .sheet(isPresented: $showingAdd) { MemberEditorView(household: household, me: me, member: nil) }
        .alert("New parent code", isPresented: $editingCode) {
            SecureField("4 to 8 digits", text: $newCode).parentCodeEntry()
            Button("Save") { saveCode() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Parents use this code to join the household and to open their profile on a shared device.")
        }
        .errorAlert($error)
        .task {
            let settings = await UNUserNotificationCenter.current().notificationSettings()
            notificationsEnabled = settings.authorizationStatus == .authorized
        }
    }
}

extension FamilyView {
    private func saveCode() {
        do { try service.setParentCode(newCode, for: household, by: me) } catch { self.error = error.localizedDescription }
        newCode = ""
    }
}

struct MemberRow: View {
    @ObservedObject var member: Member
    let isMe: Bool

    var body: some View {
        HStack(spacing: 12) {
            Avatar(member: member)
            VStack(alignment: .leading, spacing: 2) {
                Text(isMe ? "\(member.displayName) (you)" : "\(member.displayName)").font(.headline)
                HStack(spacing: 6) {
                    Text(member.role.title)
                    if !member.isClaimed { StatusChip(text: "Not joined yet", color: .orange) }
                    if !member.isParent, case let streak = member.streak(), streak > 0 {
                        Text("🔥 \(streak)").accessibilityLabel("\(streak)-day streak")
                    }
                }
                .font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer()
            if !member.isParent { PointsBadge(points: member.balance) }
        }
    }
}

struct MemberDetailView: View {
    @ObservedObject var member: Member
    let me: Member
    @EnvironmentObject private var service: HouseholdService
    @Environment(\.dismiss) private var dismiss
    @State private var showingEdit = false
    @State private var showingBonus = false
    @State private var showingPayout = false
    @State private var confirmingRemove = false
    @State private var error: String?

    var body: some View {
        List {
            Section {
                HStack(spacing: 14) {
                    Avatar(member: member, size: 56)
                    VStack(alignment: .leading) {
                        Text(member.displayName).font(.title2.bold())
                        Text(member.role.title).foregroundStyle(.secondary)
                    }
                    Spacer()
                    if !member.isParent {
                        VStack(alignment: .trailing) {
                            Text("\(member.balance)")
                                .font(.system(.largeTitle, design: .rounded, weight: .heavy))
                                .foregroundStyle(Theme.accent)
                            Text("points").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }

            if !member.isParent {
                Section("Badges") { BadgeShelf(badges: Badges.all(for: member)) }
            }

            if !member.isParent && me.isParent {
                Section {
                    Button("Give bonus points", systemImage: "star.circle.fill") { showingBonus = true }
                    if member.household?.allowanceOn == true {
                        Button("Pay out", systemImage: "banknote") { showingPayout = true }
                            .disabled(member.available <= 0)
                    }
                }
            }

            if !member.isParent {
                Section("Points history") {
                    if member.entryList.isEmpty {
                        Text("No points yet.").foregroundStyle(.secondary)
                    }
                    ForEach(member.entryList) { entry in
                        HStack {
                            Image(systemName: entry.kind.icon)
                                .foregroundStyle(entry.kind.color)
                            VStack(alignment: .leading) {
                                Text(entry.reason ?? "")
                                if let date = entry.date {
                                    Text(date.formatted(date: .abbreviated, time: .omitted))
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                            }
                            Spacer()
                            Text(entry.amount > 0 ? "+\(entry.amount)" : "\(entry.amount)")
                                .font(.body.monospacedDigit().weight(.semibold))
                                .foregroundStyle(entry.amount >= 0 ? Color.green : Color.secondary)
                        }
                    }
                }
            }

            if me.isParent {
                Section {
                    Button("Edit", systemImage: "pencil") { showingEdit = true }
                    if member != me {
                        if member.isClaimed {
                            Button("Reset sign-in", systemImage: "person.crop.circle.badge.xmark") {
                                do { try service.resetSignIn(of: member, by: me) } catch { self.error = error.localizedDescription }
                            }
                        }
                        Button("Remove from household", systemImage: "trash", role: .destructive) { confirmingRemove = true }
                    }
                } footer: {
                    if member != me { Text("Reset sign-in lets someone else pick this profile, for example after changing Apple ID.") }
                }
            }
        }
        .navigationTitle(member.displayName)
        .sheet(isPresented: $showingBonus) { BonusSheet(kid: member, me: me) }
        .sheet(isPresented: $showingPayout) { PayoutSheet(kid: member, me: me) }
        .sheet(isPresented: $showingEdit) {
            if let household = member.household { MemberEditorView(household: household, me: me, member: member) }
        }
        .confirmationDialog("Remove \(member.displayName)?", isPresented: $confirmingRemove, titleVisibility: .visible) {
            Button("Remove and delete their chores and points", role: .destructive) {
                do {
                    try service.removeMember(member, by: me)
                    dismiss()
                } catch { self.error = error.localizedDescription }
            }
        }
        .errorAlert($error)
    }
}

struct MemberEditorView: View {
    let household: Household
    let me: Member
    let member: Member?
    @EnvironmentObject private var service: HouseholdService
    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var role: Role
    @State private var emoji: String
    @State private var bigPicture: Bool
    @State private var error: String?

    init(household: Household, me: Member, member: Member?) {
        self.household = household
        self.me = me
        self.member = member
        _name = State(initialValue: member?.name ?? "")
        _role = State(initialValue: member?.role ?? .kid)
        _emoji = State(initialValue: member?.displayEmoji ?? Theme.kidEmojis[household.memberList.count % Theme.kidEmojis.count])
        _bigPicture = State(initialValue: member?.bigPicture ?? false)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name", text: $name)
                    Picker("Role", selection: $role) {
                        ForEach(Role.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                }
                Section("Avatar") {
                    EmojiPicker(selection: $emoji, options: role == .parent ? Theme.parentChoices : Theme.kidEmojis)
                }
                if role == .kid {
                    Section {
                        Toggle("Big picture view", isOn: $bigPicture)
                    } footer: {
                        Text("Big picture tiles instead of a list, for little ones who can't read much yet.")
                    }
                }
                Section {
                    Text(role == .parent
                         ? "Parents assign chores, approve completed work and manage rewards."
                         : "Kids get chores, mark them done, and earn points once a parent approves.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            .formStyle(.grouped)
            .navigationTitle(member == nil ? "Add Person" : "Edit Person")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        do {
                            let saved = try member.map {
                                try service.updateMember($0, name: name, role: role, emoji: emoji, by: me)
                                return $0
                            } ?? service.addMember(name: name, role: role, emoji: emoji, to: household, by: me)
                            if role == .kid, saved.bigPicture != bigPicture {
                                try service.setBigPicture(bigPicture, for: saved, by: me)
                            }
                            dismiss()
                        } catch { self.error = error.localizedDescription }
                    }
                    .disabled(name.trimmed.isEmpty)
                }
            }
            .errorAlert($error)
        }
        .sheetFrame(height: 460)
    }
}

private extension EntryKind {
    var icon: String {
        switch self {
        case .chore: "checkmark.circle.fill"
        case .redemption: "gift.fill"
        case .bonus: "star.circle.fill"
        case .payout: "banknote.fill"
        }
    }
    var color: Color {
        switch self {
        case .chore: .green
        case .redemption: Theme.accent
        case .bonus: .orange
        case .payout: .teal
        }
    }
}

/// A parent gives points for something that wasn't a chore.
struct BonusSheet: View {
    let kid: Member
    let me: Member
    @EnvironmentObject private var service: HouseholdService
    @Environment(\.dismiss) private var dismiss
    @State private var points = 5
    @State private var reason = ""
    @State private var error: String?

    private static let ideas: [String] = [
        String(localized: "Great attitude"), String(localized: "Helped out without asking"),
        String(localized: "Kind to a sibling"), String(localized: "Extra effort"),
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Text("Points")
                        Spacer()
                        Text("\(points)").monospacedDigit()
                        Stepper("Points", value: $points, in: HouseholdService.bonusRange).labelsHidden()
                    }
                }
                Section {
                    TextField("What for?", text: $reason)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            ForEach(Self.ideas, id: \.self) { idea in
                                Button { reason = idea } label: { Text(verbatim: idea) }
                                    .buttonStyle(.bordered)
                                    .tint(reason == idea ? Theme.accent : .secondary)
                            }
                        }
                    }
                } footer: {
                    Text("\(kid.displayName) gets a notification with the reason.")
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Bonus for \(kid.displayName)")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Give \(points)") {
                        do {
                            try service.giveBonus(points, reason: reason, to: kid, by: me)
                            dismiss()
                        } catch { self.error = error.localizedDescription }
                    }
                }
            }
            .errorAlert($error)
        }
        .sheetFrame(height: 380)
        .presentationDetents([.medium])
    }
}
