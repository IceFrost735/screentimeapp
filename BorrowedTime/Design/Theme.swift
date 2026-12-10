import SwiftUI

/// Warm near-white paper, deep ink, one tomato accent. All three adapt to dark mode (Assets.xcassets).
enum Theme {
    static let paper = Color("Paper")
    static let ink = Color("Ink")
    static let card = Color("Card")
    static let accent = Color.accentColor
    /// Hairlines and the empty part of the track.
    static let rule = Color("Ink").opacity(0.10)

    /// One spacing scale, in points.
    enum Space {
        static let xs: CGFloat = 4
        static let s: CGFloat = 8
        static let m: CGFloat = 16
        static let l: CGFloat = 24
        static let xl: CGFloat = 40
        /// Equal left and right content edge on every screen.
        static let edge: CGFloat = 20
    }

    /// One radius scale.
    enum Radius {
        static let small: CGFloat = 12
        static let card: CGFloat = 20
        static let photo: CGFloat = 28
    }

    /// Restrained springs. Callers swap these for `nil`/opacity under Reduce Motion.
    static let settle = Animation.spring(response: 0.5, dampingFraction: 0.86)
    static let quick = Animation.spring(response: 0.3, dampingFraction: 0.9)
}

// MARK: - Formatting

enum Clock {
    /// 228 → "3:48", 12 → "0:12", 0 → "0:00". Hours and minutes, like a clock.
    static func hm(_ minutes: Int) -> String {
        let m = max(0, minutes)
        return String(format: "%d:%02d", m / 60, m % 60)
    }

    /// For VoiceOver: "3 hours 48 minutes", "12 minutes", "no minutes".
    static func spoken(_ minutes: Int) -> String {
        let m = max(0, minutes)
        if m == 0 { return "no minutes" }
        let h = m / 60, r = m % 60
        var parts: [String] = []
        if h > 0 { parts.append(h == 1 ? "1 hour" : "\(h) hours") }
        if r > 0 { parts.append(r == 1 ? "1 minute" : "\(r) minutes") }
        return parts.joined(separator: " ")
    }

    static func relative(_ date: Date, now: Date) -> String {
        let seconds = now.timeIntervalSince(date)
        if seconds < 60 { return "just now" }
        let minutes = Int(seconds / 60)
        if minutes < 60 { return "\(minutes) min ago" }
        let hours = minutes / 60
        return hours == 1 ? "1 hr ago" : "\(hours) hr ago"
    }
}

// MARK: - Buttons

/// The one filled button. Steps down on press; honours Reduce Motion via the system.
struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .multilineTextAlignment(.center)
            .foregroundStyle(Color.white)
            .frame(maxWidth: .infinity, minHeight: 54)
            .padding(.horizontal, Theme.Space.m)
            .background(Theme.accent.opacity(isEnabled ? 1 : 0.45), in: RoundedRectangle(cornerRadius: Theme.Radius.small + 4, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(Theme.quick, value: configuration.isPressed)
            .contentShape(Rectangle())
    }
}

/// The one quiet button: ink on a tinted card.
struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .multilineTextAlignment(.center)
            .foregroundStyle(Theme.ink)
            .frame(maxWidth: .infinity, minHeight: 54)
            .padding(.horizontal, Theme.Space.m)
            .background(Theme.ink.opacity(configuration.isPressed ? 0.12 : 0.07),
                        in: RoundedRectangle(cornerRadius: Theme.Radius.small + 4, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(Theme.quick, value: configuration.isPressed)
            .contentShape(Rectangle())
    }
}

/// Card rows that respond to touch without looking like buttons.
struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(Theme.quick, value: configuration.isPressed)
    }
}

extension View {
    func card() -> some View {
        self
            .padding(Theme.Space.m)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
    }

    /// Spring when motion is allowed; a plain crossfade when Reduce Motion is on.
    func motionAware(_ reduceMotion: Bool) -> Animation {
        reduceMotion ? .easeInOut(duration: 0.2) : Theme.settle
    }
}

/// App glyphs drawn with SF Symbols; we never imitate the real TikTok or Instagram logos.
struct AppGlyph: View {
    let app: TrackedApp
    var size: CGFloat = 36

    var body: some View {
        Image(systemName: app == .tiktok ? "music.note" : "camera")
            .font(.system(size: size * 0.46, weight: .semibold))
            .foregroundStyle(Color.white)
            .frame(width: size, height: size)
            .background(app == .tiktok ? Color("Ink") : Color("AccentColor"),
                        in: RoundedRectangle(cornerRadius: size * 0.28, style: .continuous))
            .environment(\.colorScheme, .light)
            .accessibilityHidden(true)
    }
}
