import SwiftUI

/// Screen 2 and 3: the beg, and the approval.
/// The photo owns the screen; below it the friend's name, their excuse, and one button that says exactly
/// what happens. On approval the "10 min" in the button settles into the receipt "Maya got 10 min".
struct BegView: View {
    let begID: UUID

    @Environment(RoomStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var settle

    enum Phase: Equatable {
        case idle
        case sending
        /// I approved it and the host confirmed.
        case receipt
        /// Someone else approved first (or before I opened it).
        case alreadyCovered(by: String)
        case failed(String)
    }

    @State private var phase: Phase = .idle
    @State private var successCount = 0
    @State private var errorCount = 0

    var body: some View {
        NavigationStack {
            Group {
                if let room = store.state, let beg = room.begs.first(where: { $0.id == begID }) {
                    content(room: room, beg: beg)
                } else {
                    ContentUnavailableView("This ask is gone", systemImage: "clock.badge.xmark",
                                           description: Text("Asks expire at midnight."))
                }
            }
            .background(Theme.paper.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    // The photo runs under this control, so it sits on material.
                    Button { dismiss() } label: {
                        Text("Done")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.ink)
                            .padding(.horizontal, 14)
                            .frame(minHeight: 34)
                            .background(.regularMaterial, in: Capsule())
                    }
                    .frame(minHeight: 44)
                }
            }
            .toolbarBackground(.hidden, for: .navigationBar)
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDragIndicator(.visible)
        .sensoryFeedback(.success, trigger: successCount)
        .sensoryFeedback(.error, trigger: errorCount)
    }

    // MARK: - Layout

    private func content(room: RoomState, beg: Beg) -> some View {
        let name = room.nickname(beg.requesterID)
        let isMine = beg.requesterID == store.meID
        return ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                photo(beg)
                    .padding(.bottom, Theme.Space.l)

                VStack(alignment: .leading, spacing: Theme.Space.m) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(isMine ? "You" : name)
                            .font(.title2.weight(.bold))
                            .foregroundStyle(Theme.ink)
                        Spacer()
                        Text(Clock.relative(beg.createdAt, now: store.now))
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    Text(beg.excuse)
                        .font(.title3)
                        .foregroundStyle(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityLabel("\(name) says: \(beg.excuse)")
                }
                .padding(.horizontal, Theme.Space.edge)
                .padding(.bottom, Theme.Space.xl)
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            actionArea(room: room, beg: beg, name: name, isMine: isMine)
                .padding(.horizontal, Theme.Space.edge)
                .padding(.top, Theme.Space.m)
                .padding(.bottom, Theme.Space.s)
                .background(.bar)
        }
        .onAppear { syncPhase(room: room, beg: beg) }
        .onChange(of: beg.status) { _, _ in syncPhase(room: room, beg: beg) }
    }

    private func photo(_ beg: Beg) -> some View {
        Group {
            if let image = store.image(for: beg.photoID) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Theme.rule.overlay(ProgressView("Photo on its way"))
            }
        }
        .containerRelativeFrame(.vertical) { height, _ in height * 0.58 }
        .frame(maxWidth: .infinity)
        .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: Theme.Radius.photo,
                                          bottomTrailingRadius: Theme.Radius.photo, style: .continuous))
        .ignoresSafeArea(edges: .top)
        .accessibilityLabel("Photo from the ask")
        .accessibilityAddTraits(.isImage)
    }

    // MARK: - The button and the receipt

    @ViewBuilder
    private func actionArea(room: RoomState, beg: Beg, name: String, isMine: Bool) -> some View {
        let minutesToken = Text("\(beg.minutes) min")
        if isMine {
            mineStatus(room: room, beg: beg)
        } else {
            switch phase {
            case .idle, .sending, .failed:
                VStack(spacing: Theme.Space.s) {
                    if case let .failed(message) = phase {
                        Text(message)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    Button {
                        approve(beg: beg, name: name, room: room)
                    } label: {
                        // The minutes token stays on screen through "Sending…" so it can settle into the receipt.
                        HStack(spacing: 5) {
                            if phase == .sending {
                                ProgressView().tint(.white).padding(.trailing, 4)
                                Text("Sending")
                            } else {
                                Text("Give \(name)")
                            }
                            minutesToken
                                .monospacedDigit()
                                .matchedGeometryEffect(id: reduceMotion ? "minutes-button" : "minutes", in: settle)
                        }
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(phase == .sending || !store.canAct)
                    .accessibilityLabel("Give \(name) \(beg.minutes) minutes")
                    .accessibilityHint("Goes to \(name) only. Doesn't cost you or refill the room.")

                    Text("Goes to \(name) only. Doesn't cost you or refill the room.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .transition(.opacity)

            case .receipt:
                receipt(name: name, minutesToken: minutesToken, room: room,
                        footnote: "Room still \(Clock.hm(room.sharedMinutes)). Didn't cost you anything.")

            case let .alreadyCovered(by):
                receipt(name: name, minutesToken: minutesToken, room: room,
                        footnote: "\(by) got there first. Room still \(Clock.hm(room.sharedMinutes)).")
            }
        }
    }

    private func receipt(name: String, minutesToken: Text, room: RoomState, footnote: String) -> some View {
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(Theme.accent)
                    .accessibilityHidden(true)
                Text("\(name) got")
                minutesToken
                    .monospacedDigit()
                    .foregroundStyle(Theme.accent)
                    // With Reduce Motion the ids differ, so the token crossfades instead of travelling.
                    .matchedGeometryEffect(id: reduceMotion ? "minutes-receipt" : "minutes", in: settle)
            }
            .font(.title2.weight(.bold))
            .foregroundStyle(Theme.ink)
            Text(footnote)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: 54, alignment: .leading)
        .padding(.vertical, Theme.Space.xs)
        .accessibilityElement(children: .combine)
        .transition(.opacity)
    }

    @ViewBuilder
    private func mineStatus(room: RoomState, beg: Beg) -> some View {
        switch beg.status {
        case .pending:
            Label("Waiting for a yes. Anyone else in the room can approve.", systemImage: "hourglass")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, minHeight: 54, alignment: .leading)
        case let .approved(by, _):
            Label("\(room.nickname(by)) gave you \(beg.minutes) min", systemImage: "checkmark.circle.fill")
                .font(.headline)
                .foregroundStyle(Theme.ink)
                .frame(maxWidth: .infinity, minHeight: 54, alignment: .leading)
        case .expired:
            Label("Expired at midnight", systemImage: "moon")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, minHeight: 54, alignment: .leading)
        }
    }

    // MARK: - Actions

    private func syncPhase(room: RoomState, beg: Beg) {
        guard phase != .receipt, phase != .sending else { return }
        if case let .approved(by, _) = beg.status, by != store.meID {
            phase = .alreadyCovered(by: room.nickname(by))
        }
    }

    private func approve(beg: Beg, name: String, room: RoomState) {
        withAnimation(.easeInOut(duration: 0.15)) { phase = .sending }
        Task {
            do {
                try await store.approve(beg)
                // Receipt only after the host confirmed: no take-backs.
                withAnimation(reduceMotion ? .easeInOut(duration: 0.25) : Theme.settle) { phase = .receipt }
                successCount += 1
                AccessibilityNotification.Announcement(
                    "\(name) got \(beg.minutes) minutes. Room time is still \(Clock.spoken(store.state?.sharedMinutes ?? 0))."
                ).post()
            } catch let error as RoomError where error == .alreadyApproved {
                let winner = store.state?.begs.first(where: { $0.id == beg.id }).flatMap { b -> String? in
                    if case let .approved(by, _) = b.status { return store.state?.nickname(by) }
                    return nil
                } ?? "Someone"
                withAnimation(.easeInOut(duration: 0.25)) { phase = .alreadyCovered(by: winner) }
                AccessibilityNotification.Announcement("\(winner) got there first. \(name) got \(beg.minutes) minutes.").post()
            } catch let error as GuestError {
                if case let .refused(reason) = error, reason == RoomError.alreadyApproved.errorDescription {
                    let winner = winnerName(beg) ?? "Someone"
                    withAnimation(.easeInOut(duration: 0.25)) { phase = .alreadyCovered(by: winner) }
                    AccessibilityNotification.Announcement("\(winner) got there first.").post()
                } else {
                    errorCount += 1
                    withAnimation(.easeInOut(duration: 0.2)) { phase = .failed(error.localizedDescription) }
                    AccessibilityNotification.Announcement(error.localizedDescription).post()
                }
            } catch {
                errorCount += 1
                withAnimation(.easeInOut(duration: 0.2)) { phase = .failed(error.localizedDescription) }
                AccessibilityNotification.Announcement(error.localizedDescription).post()
            }
        }
    }

    private func winnerName(_ beg: Beg) -> String? {
        guard let current = store.state?.begs.first(where: { $0.id == beg.id }),
              case let .approved(by, _) = current.status else { return nil }
        return store.state?.nickname(by)
    }
}
