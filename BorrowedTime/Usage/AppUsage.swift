import Foundation

// The replaceable seam between the room rules and the device.
//
// The prototype measures nothing and blocks nothing: usage is reported by hand (Demo Controls, or
// "Log app time" in a real room) and blocking is shown as a "Block preview". A release build would
// swap in implementations backed by Apple's Screen Time APIs (DeviceActivity + ManagedSettings),
// which need the Family Controls entitlement. See README → Path to release.

/// Reports minutes spent in TikTok or Instagram for this device's member.
@MainActor
protocol UsageReporter: AnyObject {
    var onUsage: ((TrackedApp, Int) -> Void)? { get set }
    func start()
    func stop()
}

/// Applies or lifts the block on TikTok and Instagram for this device.
@MainActor
protocol AppShield: AnyObject {
    var isBlocked: Bool { get }
    func update(blocked: Bool)
}

/// Prototype reporter: minutes come from a button, not from the system.
@MainActor
final class ManualUsageReporter: UsageReporter {
    var onUsage: ((TrackedApp, Int) -> Void)?
    func start() {}
    func stop() {}

    func record(_ app: TrackedApp, minutes: Int) {
        guard minutes > 0 else { return }
        onUsage?(app, minutes)
    }
}

/// Prototype shield: remembers the decision so the UI can draw the "Block preview". Blocks nothing.
@MainActor
final class PreviewShield: AppShield {
    private(set) var isBlocked = false
    func update(blocked: Bool) { isBlocked = blocked }
}
