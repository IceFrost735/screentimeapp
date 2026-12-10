import SwiftUI

/// What TikTok or Instagram would show on this phone. The prototype blocks nothing, so it says
/// "Block preview" at the top. A release build would show a real Screen Time shield instead.
struct BlockPreviewView: View {
    let app: TrackedApp
    @Environment(RoomStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let blocked = store.isBlocked
        VStack(spacing: 0) {
            HStack {
                Text("Block preview")
                    .font(.footnote.weight(.semibold))
                    .textCase(.uppercase)
                    .tracking(1)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Theme.ink.opacity(0.07), in: Capsule())
                Spacer()
                Button("Close") { dismiss() }
                    .fontWeight(.semibold)
                    .frame(minHeight: 44)
            }
            .padding(.horizontal, Theme.Space.edge)
            .padding(.top, Theme.Space.m)

            Spacer(minLength: Theme.Space.xl)

            VStack(spacing: Theme.Space.l) {
                ZStack(alignment: .bottomTrailing) {
                    AppGlyph(app: app, size: 96)
                    Image(systemName: blocked ? "lock.circle.fill" : "lock.open.fill")
                        .font(.system(size: 34))
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(Color.white, blocked ? Theme.ink : Theme.accent)
                        .offset(x: 12, y: 12)
                        .contentTransition(.symbolEffect(.replace))
                        .accessibilityHidden(true)
                }

                VStack(spacing: Theme.Space.s) {
                    Text(blocked ? "\(app.displayName) is blocked" : "\(app.displayName) is open")
                        .font(.title.weight(.bold))
                        .foregroundStyle(Theme.ink)
                        .multilineTextAlignment(.center)
                    Text(detail)
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.horizontal, Theme.Space.xl)
            .accessibilityElement(children: .combine)

            Spacer(minLength: Theme.Space.xl)

            Button("Back to Borrowed Time") { dismiss() }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.horizontal, Theme.Space.edge)
                .padding(.bottom, Theme.Space.m)
        }
        .background(Theme.paper.ignoresSafeArea())
        .presentationDragIndicator(.visible)
    }

    private var detail: String {
        let room = store.state?.sharedMinutes ?? 0
        let mine = store.myPersonalMinutes
        if store.isBlocked {
            return "Room time is out and you have no minutes of your own. Borrowed Time still works."
        }
        if room > 0 && mine > 0 {
            return "Room has \(Clock.hm(room)). You also have \(mine) min of your own."
        }
        if room > 0 {
            return "Running on room time: \(Clock.hm(room)) left for everyone."
        }
        return "Running on your own \(mine) min. The room is still at 0:00."
    }
}
