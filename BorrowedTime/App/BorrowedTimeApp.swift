import SwiftUI

@main
struct BorrowedTimeApp: App {
    @State private var store = RoomStore()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RoomView()
                .environment(store)
                .tint(Theme.accent)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { store.sceneBecameActive() }
            if phase == .background { store.sceneWentToBackground() }
        }
    }
}
