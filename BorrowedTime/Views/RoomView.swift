import SwiftUI

/// Screen 1: the room. Room name, "Room time left", one big clock, a slim track, one human detail,
/// then what is mine. The most relevant action sits at the bottom, under the thumb.
struct RoomView: View {
    @Environment(RoomStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    enum Sheet: Identifiable, Equatable {
        case beg(UUID)
        case ask
        case demo
        case rooms
        case info
        case logUsage
        case blockPreview(TrackedApp)

        var id: String {
            switch self {
            case let .beg(id): return "beg-\(id)"
            case .ask: return "ask"
            case .demo: return "demo"
            case .rooms: return "rooms"
            case .info: return "info"
            case .logUsage: return "log"
            case let .blockPreview(app): return "preview-\(app.rawValue)"
            }
        }
    }

    @State private var sheet: Sheet?
    @State private var confirmingEmergency = false
    @State private var errorMessage: String?
    @State private var emergencyClaimed = 0

    var body: some View {
        NavigationStack {
            Group {
                if let room = store.state {
                    roomContent(room)
                } else {
                    WaitingForHostView(onOpenRooms: { sheet = .rooms })
                }
            }
            .background(Theme.paper.ignoresSafeArea())
            .toolbar { toolbar }
            .navigationBarTitleDisplayMode(.inline)
        }
        .sheet(item: $sheet) { sheet in
            sheetContent(sheet)
        }
        .confirmationDialog("Spend today's emergency?", isPresented: $confirmingEmergency, titleVisibility: .visible) {
            Button("Spend emergency for 10 min") { claimEmergency() }
            Button("Not now", role: .cancel) {}
        } message: {
            Text("You get 10 minutes for yourself, no vote. You only get one a day.")
        }
        .alert("That didn't work", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
        .sensoryFeedback(.success, trigger: store.grantNotice?.id) { _, new in new != nil }
        .sensoryFeedback(.impact(weight: .medium), trigger: emergencyClaimed)
    }

    // MARK: - Content

    @ViewBuilder
    private func roomContent(_ room: RoomState) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                if case let .guest(status) = store.link, status != .connected {
                    ConnectionBanner(status: status)
                        .padding(.bottom, Theme.Space.l)
                }
                if case let .online(status) = store.link, status != .live {
                    OnlineBanner(status: status)
                        .padding(.bottom, Theme.Space.l)
                }

                RoomHeader(room: room, link: store.link)
                    .padding(.bottom, Theme.Space.xl)

                RoomClock(minutes: room.sharedMinutes, fraction: room.fractionRemaining)
                    .padding(.bottom, Theme.Space.m)

                DetailLine(room: room)
                    .padding(.bottom, Theme.Space.xl)

                VStack(spacing: Theme.Space.m) {
                    if let notice = store.grantNotice {
                        GrantCard(notice: notice, personalMinutes: store.myPersonalMinutes) {
                            withAnimation(motionAware(reduceMotion)) { store.acknowledgeGrant() }
                        }
                        .transition(reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity))
                    } else if store.myPersonalMinutes > 0 {
                        WalletRow(minutes: store.myPersonalMinutes, source: personalSource(room))
                            .transition(.opacity)
                    }

                    AppPreviewTiles(blocked: store.isBlocked,
                                    personalMinutes: store.myPersonalMinutes,
                                    sharedMinutes: room.sharedMinutes) { app in
                        sheet = .blockPreview(app)
                    }

                    if let mine = store.myPendingBeg {
                        MyAskRow(beg: mine, image: store.image(for: mine.photoID)) {
                            sheet = .beg(mine.id)
                        }
                    }

                    if !store.begsForMe.isEmpty {
                        AsksList(begs: store.begsForMe, room: room, store: store) { beg in
                            sheet = .beg(beg.id)
                        }
                    }
                }
                .animation(motionAware(reduceMotion), value: store.grantNotice)
                .animation(motionAware(reduceMotion), value: store.myPersonalMinutes)
            }
            .padding(.horizontal, Theme.Space.edge)
            .padding(.top, Theme.Space.s)
            .padding(.bottom, Theme.Space.xl)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            ActionBar(primary: primaryAction(room),
                      showEmergency: store.isBlocked && store.emergencyAvailable && store.myPersonalMinutes == 0,
                      canAct: store.canAct,
                      onEmergency: { confirmingEmergency = true })
        }
    }

    private func personalSource(_ room: RoomState) -> String {
        // Name where today's personal minutes came from, newest first.
        let approvals = room.begs.compactMap { beg -> String? in
            guard beg.requesterID == store.meID, case let .approved(by, _) = beg.status else { return nil }
            return room.nickname(by)
        }
        let usedEmergency = !(room.emergencyAvailable(for: store.meID))
        var sources = approvals.map { "from \($0)" }
        if usedEmergency { sources.append("emergency") }
        return sources.isEmpty ? "Yours only" : sources.joined(separator: " · ")
    }

    private func primaryAction(_ room: RoomState) -> ActionBar.Primary {
        if let beg = store.begsForMe.first {
            let name = room.nickname(beg.requesterID)
            return .button("See \(name)'s ask") { sheet = .beg(beg.id) }
        }
        if store.myPendingBeg != nil {
            return .status("Waiting for a yes")
        }
        if store.isBlocked {
            return .button("Ask for time") { sheet = .ask }
        }
        return .quiet("Ask for time") { sheet = .ask }
    }

    private func claimEmergency() {
        Task {
            do {
                try await store.claimEmergency()
                emergencyClaimed += 1
                AccessibilityNotification.Announcement("Emergency spent. You have 10 minutes.").post()
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    // MARK: - Toolbar & sheets

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Menu {
                if store.state != nil {
                    Button { sheet = .info } label: { Label("Room and members", systemImage: "person.2") }
                }
                if store.mode != .demo, store.state != nil {
                    Button { sheet = .logUsage } label: { Label("Log app time", systemImage: "timer") }
                }
                Button { sheet = .rooms } label: { Label("Play with friends", systemImage: "wifi") }
                if store.mode == .demo {
                    Divider()
                    Button { sheet = .demo } label: { Label("Demo Controls", systemImage: "slider.horizontal.3") }
                }
            } label: {
                Image(systemName: "ellipsis.circle")
                    .font(.title3)
                    .frame(minWidth: 44, minHeight: 44)
            }
            .accessibilityLabel("Room menu")
        }
    }

    @ViewBuilder
    private func sheetContent(_ sheet: Sheet) -> some View {
        switch sheet {
        case let .beg(id):
            BegView(begID: id)
                .environment(store)
        case .ask:
            AskView()
                .environment(store)
        case .demo:
            DemoControlsView()
                .environment(store)
        case .rooms:
            FriendsView()
                .environment(store)
        case .info:
            RoomInfoView()
                .environment(store)
        case .logUsage:
            LogUsageView()
                .environment(store)
        case let .blockPreview(app):
            BlockPreviewView(app: app)
                .environment(store)
        }
    }
}

// MARK: - Header

struct RoomHeader: View {
    let room: RoomState
    let link: RoomStore.Link

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.xs) {
            Text(room.name)
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(Theme.ink)
                .accessibilityAddTraits(.isHeader)
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private var subtitle: String {
        let people = room.members.count == 1 ? "1 person" : "\(room.members.count) people"
        switch link {
        case .demo:
            return "\(people) · demo room"
        case let .hosting(advertising, online):
            if !advertising { return "\(people) · starting room…" }
            return "\(people) · code \(room.code) · \(online) online"
        case .guest:
            return "\(people) · code \(room.code)"
        case .online:
            return "\(people) · code \(room.code)"
        }
    }
}

// MARK: - Detail line

/// One human detail under the clock, with when it happened.
struct DetailLine: View {
    @Environment(RoomStore.self) private var store
    let room: RoomState

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { _ in
            if let event = room.events.last {
                (Text(room.sentence(for: event)).foregroundStyle(Theme.ink)
                 + Text("  " + Clock.relative(event.at, now: store.now)).foregroundStyle(.secondary))
                    .font(.body)
                    .fixedSize(horizontal: false, vertical: true)
                    .contentTransition(.opacity)
                    .id(event.id)
            }
        }
    }
}

// MARK: - Action bar

struct ActionBar: View {
    enum Primary {
        case button(String, () -> Void)
        case quiet(String, () -> Void)
        case status(String)
    }

    let primary: Primary
    let showEmergency: Bool
    let canAct: Bool
    let onEmergency: () -> Void

    var body: some View {
        VStack(spacing: Theme.Space.s) {
            switch primary {
            case let .button(title, action):
                Button(title, action: action).buttonStyle(PrimaryButtonStyle())
            case let .quiet(title, action):
                Button(title, action: action).buttonStyle(SecondaryButtonStyle())
            case let .status(text):
                Label {
                    Text(text)
                } icon: {
                    WaitingGlyph()
                }
                .font(.headline)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, minHeight: 54)
            }
            if showEmergency {
                Button(action: onEmergency) {
                    Text("Use today's emergency · 10 min")
                }
                .buttonStyle(SecondaryButtonStyle())
                .accessibilityHint("Spends your one emergency for today.")
            }
        }
        .disabled(!canAct)
        .padding(.horizontal, Theme.Space.edge)
        .padding(.top, Theme.Space.m)
        .padding(.bottom, Theme.Space.s)
        .background(.bar)
    }
}

// MARK: - Waiting

/// Shown on a joining phone before the host has sent the room.
struct WaitingForHostView: View {
    @Environment(RoomStore.self) private var store
    let onOpenRooms: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.l) {
            Spacer(minLength: Theme.Space.xl)
            if case let .guest(status) = store.link {
                ConnectionBanner(status: status)
                Text("Keep the host's phone on the same Wi-Fi with Borrowed Time open. The room appears here as soon as it answers.")
                    .font(.body)
                    .foregroundStyle(.secondary)
            }
            if case let .online(status) = store.link {
                OnlineBanner(status: status)
            }
            Button("Back to the demo room") { store.leaveRoom() }
                .buttonStyle(SecondaryButtonStyle())
            Spacer()
        }
        .padding(.horizontal, Theme.Space.edge)
    }
}

/// An hourglass that breathes on iOS 18 and sits still on iOS 17 or with Reduce Motion.
struct WaitingGlyph: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if #available(iOS 18.0, *) {
            Image(systemName: "hourglass").symbolEffect(.breathe, isActive: !reduceMotion)
        } else {
            Image(systemName: "hourglass")
        }
    }
}
