import SwiftUI

/// Single-phone demo only. Kept in its own sheet, away from the everyday room.
struct DemoControlsView: View {
    @Environment(RoomStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var app: TrackedApp = .tiktok
    @State private var confirmingRestore = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("View as", selection: Binding(get: { store.meID },
                                                         set: { store.switchDemoIdentity(to: $0) })) {
                        ForEach(DemoScene.switchable, id: \.self) { id in
                            Text(store.state?.nickname(id) ?? "?").tag(id)
                        }
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("Whose phone is this?")
                } footer: {
                    Text("Switch to see the same moment from Maya's, Eli's or Priya's side.")
                }

                Section {
                    Picker("App", selection: $app) {
                        ForEach(TrackedApp.allCases) { Text($0.displayName).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    ForEach([1, 5, 12], id: \.self) { minutes in
                        Button("\(name) scrolls \(minutes) min of \(app.displayName)") {
                            store.demoLogUsage(for: store.meID, app: app, minutes: minutes)
                        }
                    }
                    Button("Everyone else scrolls 5 min each") {
                        for member in store.state?.members ?? [] where member.id != store.meID {
                            store.demoLogUsage(for: member.id, app: app, minutes: 5)
                        }
                    }
                } header: {
                    Text("Simulate app usage")
                } footer: {
                    Text("Room time goes first, then personal minutes. Several people scrolling at once drain the room together.")
                }

                Section {
                    LabeledContent("Room clock", value: store.now.formatted(date: .abbreviated, time: .shortened))
                    Button("Advance to midnight") { store.advanceDemoToMidnight() }
                } header: {
                    Text("Clock")
                } footer: {
                    Text("Restores 4:00, clears personal minutes, expires open asks and renews emergencies.")
                }

                Section {
                    Button("Restore starting scene", role: .destructive) { confirmingRestore = true }
                } footer: {
                    Text("Five friends, 12 minutes left, Maya's robot ask waiting.")
                }

                Section("Try this") {
                    Text("1. As Eli, scroll 12 min of TikTok. The room hits 0:00 and both apps block.")
                    Text("2. Close this, open Maya's ask, tap “Give Maya 10 min”.")
                    Text("3. View as Maya: her minutes arrive, her apps unlock, the room stays at 0:00.")
                    Text("4. View as Priya: still blocked. She can spend her emergency.")
                }
                .font(.subheadline)
            }
            .navigationTitle("Demo Controls")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
            .confirmationDialog("Restore the starting scene?", isPresented: $confirmingRestore, titleVisibility: .visible) {
                Button("Restore", role: .destructive) { store.startDemo(reset: true) }
            } message: {
                Text("Today's demo changes are cleared.")
            }
        }
        .presentationDetents([.medium, .large])
    }

    private var name: String { store.state?.nickname(store.meID) ?? "You" }
}
