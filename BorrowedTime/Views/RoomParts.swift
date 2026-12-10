import SwiftUI

// MARK: - Clock

/// "Room time left", one big steady number, and a slim track of the original four hours.
struct RoomClock: View {
    let minutes: Int
    let fraction: Double

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .largeTitle) private var clockSize: CGFloat = 96
    @State private var appeared = false

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            Text("Room time left")
                .font(.headline)
                .foregroundStyle(.secondary)

            Text(Clock.hm(minutes))
                .font(.system(size: clockSize, weight: .semibold))
                .monospacedDigit()
                .tracking(-2)
                .foregroundStyle(minutes == 0 ? Theme.ink.opacity(0.55) : Theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.4)
                .contentTransition(reduceMotion ? .opacity : .numericText(value: Double(minutes)))
                .animation(reduceMotion ? .easeInOut(duration: 0.2) : Theme.settle, value: minutes)

            Track(fraction: fraction)
                .frame(height: 6)
                .padding(.top, Theme.Space.xs)

            Text(minutes == 0 ? "Out for everyone until midnight" : "of 4:00 today")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .opacity(appeared || reduceMotion ? 1 : 0)
        .offset(y: appeared || reduceMotion ? 0 : 12)
        .onAppear {
            // The one entrance: the clock settles in once.
            withAnimation(reduceMotion ? nil : Theme.settle.delay(0.05)) { appeared = true }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Room time left")
        .accessibilityValue(minutes == 0 ? "None. Out for everyone until midnight." : "\(Clock.spoken(minutes)) of 4 hours")
    }
}

struct Track: View {
    let fraction: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.rule)
                Capsule()
                    .fill(Theme.accent)
                    .frame(width: max(fraction > 0 ? 6 : 0, proxy.size.width * fraction))
            }
        }
        .animation(reduceMotion ? nil : Theme.settle, value: fraction)
        .accessibilityHidden(true)
    }
}

// MARK: - Personal minutes

/// "Your minutes" — only appears for whoever has some. Labelled separately from the room.
struct WalletRow: View {
    let minutes: Int
    let source: String

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: Theme.Space.xs) {
                Text("Your minutes")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text(source + " · until midnight")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: Theme.Space.m)
            Text("\(minutes) min")
                .font(.title.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(Theme.accent)
                .contentTransition(.numericText(value: Double(minutes)))
        }
        .card()
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Your minutes: \(Clock.spoken(minutes)), \(source), until midnight. Room time is separate.")
    }
}

/// The wallet row carrying the news, pinned until Maya says she's seen it.
struct GrantCard: View {
    let notice: RoomStore.GrantNotice
    let personalMinutes: Int
    let onDone: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.m) {
            HStack(alignment: .firstTextBaseline) {
                Text("\(notice.approverName) gave you \(notice.minutes) min")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Theme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: Theme.Space.s)
                Image(systemName: "checkmark.circle.fill")
                    .font(.title2)
                    .foregroundStyle(Theme.accent)
                    .accessibilityHidden(true)
            }
            HStack(alignment: .firstTextBaseline) {
                Text("Your minutes")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(personalMinutes) min")
                    .font(.title.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(Theme.accent)
                    .contentTransition(.numericText(value: Double(personalMinutes)))
            }
            Text("Yours only. The room stays at 0:00 for everyone else.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Button("Got it", action: onDone)
                .buttonStyle(SecondaryButtonStyle())
        }
        .card()
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
                .strokeBorder(Theme.accent.opacity(0.5), lineWidth: 1.5)
        )
        .accessibilityElement(children: .contain)
        .onAppear {
            AccessibilityNotification.Announcement(
                "\(notice.approverName) gave you \(notice.minutes) minutes. Room time is still zero."
            ).post()
        }
    }
}

// MARK: - App previews

/// The two apps, in words as well as glyphs. Tapping opens the Block preview.
struct AppPreviewTiles: View {
    let blocked: Bool
    let personalMinutes: Int
    let sharedMinutes: Int
    let onOpen: (TrackedApp) -> Void

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Theme.Space.m) { tiles }
            VStack(spacing: Theme.Space.m) { tiles }
        }
    }

    @ViewBuilder private var tiles: some View {
        ForEach(TrackedApp.allCases) { app in
            Button { onOpen(app) } label: {
                HStack(spacing: Theme.Space.m - 4) {
                    AppGlyph(app: app)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(app.displayName)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.ink)
                            .lineLimit(1)
                        Label(blocked ? "Blocked" : "Open",
                              systemImage: blocked ? "lock.fill" : "lock.open.fill")
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(blocked ? Color.secondary : Theme.accent)
                            .contentTransition(.symbolEffect(.replace))
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                .padding(Theme.Space.m - 4)
                .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.Radius.card - 4, style: .continuous))
            }
            .buttonStyle(PressableStyle())
            .accessibilityLabel("\(app.displayName), \(blocked ? "blocked" : "open")")
            .accessibilityHint("Shows the block preview.")
        }
    }
}

// MARK: - Asks

struct MyAskRow: View {
    let beg: Beg
    let image: UIImage?
    let onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            HStack(spacing: Theme.Space.m) {
                Thumb(image: image)
                VStack(alignment: .leading, spacing: 2) {
                    Text("You asked for \(beg.minutes) min")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.ink)
                    Text("Waiting for a yes")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").foregroundStyle(.tertiary).accessibilityHidden(true)
            }
            .card()
        }
        .buttonStyle(PressableStyle())
    }
}

struct AsksList: View {
    let begs: [Beg]
    let room: RoomState
    let store: RoomStore
    let onOpen: (Beg) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            Text(begs.count == 1 ? "1 ask" : "\(begs.count) asks")
                .font(.headline)
                .foregroundStyle(.secondary)
                .padding(.top, Theme.Space.s)
                .accessibilityAddTraits(.isHeader)
            ForEach(begs) { beg in
                Button { onOpen(beg) } label: {
                    HStack(spacing: Theme.Space.m) {
                        Thumb(image: store.image(for: beg.photoID))
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(room.nickname(beg.requesterID)) wants \(beg.minutes) min")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Theme.ink)
                            Text(beg.excuse)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right").foregroundStyle(.tertiary).accessibilityHidden(true)
                    }
                    .card()
                }
                .buttonStyle(PressableStyle())
            }
        }
    }
}

struct Thumb: View {
    let image: UIImage?

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                Theme.rule.overlay(ProgressView())
            }
        }
        .frame(width: 52, height: 52)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.small, style: .continuous))
        .accessibilityHidden(true)
    }
}

// MARK: - Connection

/// What a joining phone says when it can't see the host.
struct ConnectionBanner: View {
    @Environment(RoomStore.self) private var store
    let status: GuestStatus

    var body: some View {
        HStack(alignment: .top, spacing: Theme.Space.m) {
            icon
                .font(.title3)
                .frame(width: 28)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Theme.Space.xs) {
                Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                Text(message).font(.footnote).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                if case .rejected = status {
                    HStack {
                        Button("Try again") { store.retryJoin() }
                        Text("·").foregroundStyle(.secondary)
                        Button("Leave") { store.leaveRoom() }
                    }
                    .font(.footnote.weight(.semibold))
                    .padding(.top, Theme.Space.xs)
                }
            }
            Spacer(minLength: 0)
        }
        .card()
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var icon: some View {
        switch status {
        case .searching, .connecting:
            ProgressView()
        case .hostUnavailable:
            Image(systemName: "wifi.exclamationmark").foregroundStyle(Theme.accent)
        case .rejected:
            Image(systemName: "xmark.octagon").foregroundStyle(Theme.accent)
        case .connected:
            Image(systemName: "checkmark.circle")
        }
    }

    private var title: String {
        switch status {
        case .searching: return "Looking for the room…"
        case .connecting: return "Connecting to the host…"
        case .hostUnavailable: return "Host is offline"
        case .rejected: return "Couldn't join"
        case .connected: return "Connected"
        }
    }

    private var message: String {
        switch status {
        case .searching, .connecting:
            return "Both phones need the same Wi-Fi, and the host needs Borrowed Time open."
        case .hostUnavailable:
            return "Showing the last room we saw. Ask the host to open Borrowed Time; this reconnects by itself."
        case let .rejected(reason):
            return reason
        case .connected:
            return ""
        }
    }
}

/// What an internet room says while it can't reach the server.
struct OnlineBanner: View {
    @Environment(RoomStore.self) private var store
    let status: OnlineStatus

    var body: some View {
        HStack(alignment: .top, spacing: Theme.Space.m) {
            Group {
                switch status {
                case .connecting, .live: ProgressView()
                case .offline: Image(systemName: "icloud.slash").foregroundStyle(Theme.accent)
                case .rejected: Image(systemName: "xmark.octagon").foregroundStyle(Theme.accent)
                }
            }
            .font(.title3)
            .frame(width: 28)
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Theme.Space.xs) {
                Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                Text(message).font(.footnote).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                if case .rejected = status {
                    HStack {
                        Button("Try again") { store.retryJoin() }
                        Text("·").foregroundStyle(.secondary)
                        Button("Leave") { store.leaveRoom() }
                    }
                    .font(.footnote.weight(.semibold))
                    .padding(.top, Theme.Space.xs)
                }
            }
            Spacer(minLength: 0)
        }
        .card()
        .accessibilityElement(children: .combine)
    }

    private var title: String {
        switch status {
        case .connecting: return "Connecting to the room…"
        case .live: return "Connected"
        case .offline: return "No connection"
        case .rejected: return "Couldn't join"
        }
    }

    private var message: String {
        switch status {
        case .connecting, .live: return "Internet rooms work from anywhere. This takes a second."
        case let .offline(text): return text
        case let .rejected(reason): return reason
        }
    }
}
