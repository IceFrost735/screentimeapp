import SwiftUI

/// Create or join a room on this Wi-Fi, or go back to the demo.
struct FriendsView: View {
    @Environment(RoomStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    enum Tab: String, CaseIterable, Identifiable {
        case join = "Join a room"
        case host = "Host a room"
        var id: String { rawValue }
    }

    @State private var tab: Tab = .join
    @State private var code = ""
    @State private var nickname = ""
    @State private var roomName = ""
    @State private var confirmingSwitch = false
    @FocusState private var focused: Field?

    enum Field { case code, nickname, roomName }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Mode", selection: $tab) {
                        ForEach(Tab.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                }

                if tab == .join {
                    Section {
                        TextField("Room code", text: $code)
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                            .font(.title3.monospaced())
                            .focused($focused, equals: .code)
                            .submitLabel(.next)
                            .onSubmit { focused = .nickname }
                            .onChange(of: code) { _, new in
                                let cleaned = String(new.uppercased().filter { $0.isLetter || $0.isNumber }.prefix(5))
                                if cleaned != new { code = cleaned }
                            }
                        nicknameField
                    } footer: {
                        VStack(alignment: .leading, spacing: Theme.Space.s) {
                            Text("Both phones must be on the same Wi-Fi. The host keeps Borrowed Time open; if they close it, you'll see “Host is offline” and reconnect by yourself when they're back.")
                            Text("The first time, iPhone asks to find devices on your local network. Tap Allow.")
                        }
                    }
                    Section {
                        Button("Join room") { join() }
                            .disabled(code.count < 5 || trimmedNickname.isEmpty)
                    }
                } else {
                    Section {
                        TextField("Room name", text: $roomName)
                            .focused($focused, equals: .roomName)
                            .submitLabel(.next)
                            .onSubmit { focused = .nickname }
                        nicknameField
                    } footer: {
                        VStack(alignment: .leading, spacing: Theme.Space.s) {
                            Text("Your phone becomes the room. Keep Borrowed Time open on the same Wi-Fi as your friends; the screen stays awake while you host. Up to 15 people, including you.")
                            Text("Midnight follows this phone's time zone.")
                        }
                    }
                    Section {
                        Button("Host room") {
                            if store.mode == .host { confirmingSwitch = true } else { host() }
                        }
                        .disabled(trimmedNickname.isEmpty)
                    }
                }

                Section {
                    if store.mode == .demo {
                        Label("You're in the demo room", systemImage: "checkmark")
                            .foregroundStyle(.secondary)
                    } else {
                        Button("Leave and open the demo room", role: .destructive) {
                            store.leaveRoom()
                            dismiss()
                        }
                    }
                } footer: {
                    Text("The demo runs on this phone alone, with pretend friends.")
                }
            }
            .navigationTitle("Play with friends")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
            }
            .confirmationDialog("Start a new room?", isPresented: $confirmingSwitch, titleVisibility: .visible) {
                Button("Start new room", role: .destructive) { host() }
            } message: {
                Text("Your current room closes for everyone.")
            }
            .onAppear {
                if nickname.isEmpty { nickname = store.savedNickname.isEmpty ? (store.me?.nickname ?? "") : store.savedNickname }
                if store.mode == .demo { nickname = store.savedNickname }
            }
        }
    }

    private var nicknameField: some View {
        TextField("Your nickname", text: $nickname)
            .textContentType(.nickname)
            .focused($focused, equals: .nickname)
            .submitLabel(.go)
            .onSubmit { tab == .join ? join() : host() }
    }

    private var trimmedNickname: String {
        nickname.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func join() {
        guard code.count == 5, !trimmedNickname.isEmpty else { return }
        store.joinRoom(code: code, nickname: trimmedNickname)
        dismiss()
    }

    private func host() {
        guard !trimmedNickname.isEmpty else { return }
        store.createRoom(name: roomName, nickname: trimmedNickname)
        dismiss()
    }
}

/// The room code to share, who's in, and how the connection is doing.
struct RoomInfoView: View {
    @Environment(RoomStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                if let room = store.state {
                    Section {
                        VStack(alignment: .leading, spacing: Theme.Space.s) {
                            Text("Room code")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Text(room.code)
                                .font(.system(size: 44, weight: .bold, design: .monospaced))
                                .tracking(6)
                                .foregroundStyle(Theme.ink)
                                .textSelection(.enabled)
                                .accessibilityLabel("Room code \(room.code.map(String.init).joined(separator: " "))")
                        }
                        .padding(.vertical, Theme.Space.s)
                        if store.mode == .host {
                            ShareLink(item: "Join my Borrowed Time room “\(room.name)”. Code: \(room.code). Same Wi-Fi as me.") {
                                Label("Share code", systemImage: "square.and.arrow.up")
                            }
                        }
                    } footer: {
                        Text(connectionText)
                    }

                    Section("\(room.members.count) of \(RoomState.maxMembers) people") {
                        ForEach(room.members) { member in
                            HStack {
                                Text(member.nickname)
                                if member.id == store.meID {
                                    Text("you").font(.footnote).foregroundStyle(.secondary)
                                }
                                if member.isHost {
                                    Text("host").font(.footnote).foregroundStyle(.secondary)
                                }
                                Spacer()
                                if member.personalMinutes > 0 {
                                    Text("\(member.personalMinutes) min")
                                        .monospacedDigit()
                                        .foregroundStyle(Theme.accent)
                                }
                                if store.mode == .host, !member.isHost {
                                    Circle()
                                        .fill(store.onlineMembers.contains(member.id) ? Color.green : Theme.rule)
                                        .frame(width: 8, height: 8)
                                        .accessibilityLabel(store.onlineMembers.contains(member.id) ? "online" : "offline")
                                }
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }

                    Section {
                        LabeledContent("Resets", value: midnightText(room))
                    }
                }
            }
            .navigationTitle("Room")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
    }

    private var connectionText: String {
        switch store.link {
        case .demo:
            return "Demo room on this phone only."
        case let .hosting(advertising, online):
            return advertising
                ? "Hosting on this Wi-Fi. \(online) other phone\(online == 1 ? "" : "s") connected. Keep Borrowed Time open."
                : "Starting the room… If this stays, check that Local Network access is on in Settings › Borrowed Time."
        case let .guest(status):
            switch status {
            case .connected: return "Connected to the host."
            case .hostUnavailable: return "Host is offline. Reconnects by itself when they open Borrowed Time."
            case .searching, .connecting: return "Looking for the host on this Wi-Fi…"
            case let .rejected(reason): return reason
            }
        }
    }

    private func midnightText(_ room: RoomState) -> String {
        let midnight = room.day.nextMidnight(in: room.timeZone)
        let formatter = DateFormatter()
        formatter.timeZone = room.timeZone
        formatter.dateStyle = .none
        formatter.timeStyle = .short
        let zone = room.timeZone.localizedName(for: .shortGeneric, locale: .current) ?? room.timeZoneID
        return "\(formatter.string(from: midnight)) · \(zone)"
    }
}

/// Friends mode only: report app time by hand until Screen Time measurement exists.
struct LogUsageView: View {
    @Environment(RoomStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var app: TrackedApp = .tiktok
    @State private var minutes = 5
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("App", selection: $app) {
                        ForEach(TrackedApp.allCases) { Text($0.displayName).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    Picker("Minutes", selection: $minutes) {
                        ForEach([5, 15, 60, 240], id: \.self) { Text("\($0) min").tag($0) }
                    }
                    .pickerStyle(.segmented)
                } footer: {
                    Text("Prototype: the app can't measure TikTok or Instagram yet, so you report it here. Room time goes first, then your own minutes.")
                }
                if let errorMessage {
                    Section { Text(errorMessage).foregroundStyle(Theme.accent) }
                }
                Section {
                    Button("Log \(minutes) min of \(app.displayName)") {
                        Task {
                            do {
                                try await store.logUsage(app, minutes: minutes)
                                dismiss()
                            } catch {
                                errorMessage = error.localizedDescription
                            }
                        }
                    }
                    .disabled(!store.canAct)
                }
            }
            .navigationTitle("Log app time")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
        }
        .presentationDetents([.medium])
    }
}
