# Borrowed Time

Up to 15 friends share four hours of TikTok and Instagram a day. When the room runs out, someone posts a picture and begs. One yes from a friend gives *them* the minutes, never the room.

Native iPhone app, Swift + SwiftUI, iOS 17+. No accounts. Two ways to play together: **internet rooms** (a 6-character code works from anywhere, backed by a free Supabase project) and **same-Wi-Fi rooms** (5-character code, phones talk directly, no server).

> **Built without a Mac.** This project was written on Windows, so it has **never been compiled, run, or tested**. The first build happens on your Mac. Read [Needs testing on the Mac](#needs-testing-on-the-mac) before you start, and expect to fix a compile error or two.

---

## Requirements

| | |
|---|---|
| Mac | Xcode **16** or newer (the code uses one iOS 18 effect behind an availability check) |
| iPhones | iOS **17.0** or newer: iPhone XS / XR and later, including iPhone SE (2nd and 3rd gen) |
| Apple ID | A free Apple ID is enough. No paid developer account needed |
| Network | Internet rooms: any internet connection. Same-Wi-Fi rooms: both phones on one Wi-Fi |
| Supabase | Internet rooms only: run `supabase/setup.sql` once (see [Internet rooms](#internet-rooms-play-from-anywhere)) |

**Why iOS 17:** it has the Observation framework (`@Observable`), built-in haptics (`sensoryFeedback`), numeric text transitions for the clock, and `ContentUnavailableView`. These keep the code small, and every phone that runs iOS 16 can also run iOS 17.

---

## 1. Clone and open (on the Mac)

```bash
git clone https://github.com/<your-account>/BorrowedTime.git
cd BorrowedTime
open BorrowedTime.xcodeproj
```

You can also use Xcode › **Clone Repository…** and paste the GitHub URL.

## 2. Sign it with your Apple ID (one time)

1. Xcode › **Settings… › Accounts** › **+** › Apple ID › sign in.
2. In the project navigator, click the blue **BorrowedTime** project › select the **BorrowedTime** target › **Signing & Capabilities**.
3. Tick **Automatically manage signing**. For **Team**, pick *Your Name (Personal Team)*.
4. Change **Bundle Identifier** from `com.changeme.borrowedtime` to something unique, e.g. `com.yourname.borrowedtime`. A free team can't use an ID that someone else has registered.
5. Select the **BorrowedTimeTests** target and set the same **Team**. Its bundle ID becomes `com.yourname.borrowedtime.tests`.

## 3. Run on an iPhone

1. Plug the iPhone into the Mac with a cable. Unlock it and tap **Trust**.
2. On the iPhone: **Settings › Privacy & Security › Developer Mode** › on › restart. (This switch only appears after the phone has been connected to Xcode once.)
3. In Xcode's toolbar, choose the iPhone as the run destination, then press **⌘R**.
4. The first time, the phone refuses to open an app from an "untrusted developer". On the iPhone: **Settings › General › VPN & Device Management** › your Apple ID › **Trust**. Then press ⌘R again.
5. The app opens in the **demo room** (see below).

Repeat for the second iPhone: plug it in, pick it as the destination, ⌘R. One Mac can install on both phones.

> **Free Apple ID limits:** the app stops opening after **7 days**; plug in and press ⌘R again to renew it. A free team can have at most 3 of your own apps on one phone at a time.

## 4. Allow local network access

The first time you **host** or **join** a room, iOS asks: *"Borrowed Time would like to find and connect to devices on your local network."* Tap **Allow** on **both** phones.

If someone tapped Don't Allow: **Settings › Privacy & Security › Local Network › Borrowed Time** › on.

The permission text (`NSLocalNetworkUsageDescription`) and the Bonjour service (`NSBonjourServices`: `_borrowedtime._tcp`) are already in `BorrowedTime/Info.plist`.

---

## Single-iPhone demo

The app opens in a seeded five-person room, **Robot Club**: 12 shared minutes left, and Maya has asked for 10 with a photo of her half-built robot.

Open **⋯ › Demo Controls** to switch who you are (Maya, Eli, Priya), simulate TikTok or Instagram use, jump to midnight, or restore the starting scene. Try this:

1. In Demo Controls, view as **Eli** and tap **Eli scrolls 12 min of TikTok**. The room hits **0:00** and both app tiles say **Blocked**.
2. Close the sheet. Tap **See Maya's ask** and look at the photo. Tap **Give Maya 10 min**: the "10 min" settles into **"Maya got 10 min"**, under *"Room still 0:00. Didn't cost you anything."*
3. Demo Controls › view as **Maya**. Her card reads **"Eli gave you 10 min"**, her tiles say **Open**, and the room still says **0:00**.
4. View as **Priya**: still blocked. She can **Use today's emergency · 10 min** (it asks first, because it spends her one emergency for today).
5. **Advance to midnight**: back to 4:00, personal minutes cleared, open asks expired, emergencies renewed.

Tap either app tile to see the **Block preview** screen, which shows what TikTok or Instagram would show. The prototype doesn't actually block anything.

## Internet rooms (play from anywhere)

### One-time setup (on any computer, about 2 minutes)

1. Open your project at [supabase.com/dashboard](https://supabase.com/dashboard) › **SQL Editor** › **New query**.
2. Paste the whole of [`supabase/setup.sql`](supabase/setup.sql) and click **Run**. It should say *Success. No rows returned*. Running it again is harmless.

The app already holds the project URL and the **publishable** key in `BorrowedTime/Online/SupabaseConfig.swift`. The publishable key is meant to ship inside apps and can only call the room functions. Never put the database password or a `service_role` / secret key in the app or the repo.

### Play

1. Phone A: **⋯ › Play with friends › Host a room**, choose **Friends are: Anywhere**, enter a nickname, then tap **Host room**. **⋯ › Room and members** shows a **6-character code**; tap **Share code** to send it.
2. Phone B, anywhere with internet: **⋯ › Play with friends › Join a room**, enter the code and a nickname, then tap **Join room**.
3. Everything else works like the Wi-Fi demo below (Log app time, asks with photos, approvals). Changes show up on the other phone within about 2 seconds.

**How it works:** each room is one row in Supabase that holds the room as JSON plus a revision number. Phones apply the same tested `RoomEngine` rules, then save with *compare-and-swap*: the save only succeeds if nobody else saved since. If two friends approve at once, one save wins and the other phone reloads, re-applies, and gets "Someone already said yes", so the minutes are credited exactly once. Phones check for changes every 2 seconds while the app is open. Photos are stored in the database (about 300 KB each) and deleted after 3 days; rooms untouched for 30 days are deleted.

**Trust model (prototype):** anyone who knows a room's code can join it and edit it. That's fine for friends, but a public release would move the rules into server-side functions and add real accounts. See [Path to release](#path-to-release).

## Two-iPhone demo, same Wi-Fi (the acceptance test)

Both phones on the same Wi-Fi, app installed on both (steps 1–4).

**Phone A (you, the host)**
1. **⋯ › Play with friends › Host a room**, choose **Friends are: Same Wi-Fi**. Room name: anything. Nickname: e.g. *Maya*. Tap **Host room**. Allow local network access.
2. **⋯ › Room and members** shows the 5-character **room code**. Tell your friend the code, or tap **Share code**.

**Phone B (your friend)**
3. **⋯ › Play with friends › Join a room**. Enter the code and a nickname (e.g. *Eli*). Tap **Join room**. Allow local network access.
4. Within a few seconds Phone B shows the room. Phone A's subtitle changes to *"2 people · code ABCDE · 1 online"*.

**Empty the room** (the app can't measure real TikTok use yet, so you report it)
5. On either phone: **⋯ › Log app time** › TikTok › **240 min** › **Log 240 min of TikTok**. Both phones show **0:00** and **Blocked**.

**Beg and approve**
6. Phone A: **Ask for time** › **Choose photo** (or **Use sample photo**) › 10 › write an excuse › **Send ask for 10 min**.
7. Phone B: the ask appears by itself. Tap **See Maya's ask**, which shows the actual photo. Tap **Give Maya 10 min** to get the receipt "Maya got 10 min".
8. Phone A: **"Eli gave you 10 min"**, tiles **Open**. Phone B: room **0:00**, tiles **Blocked**.

Neither phone switches identity or refreshes by hand. Each phone stays the same member in friends mode, even after it is closed and reopened.

**Host reconnection:** on Phone A, swipe up to the Home Screen for 30 seconds. Phone B shows **"Host is offline"** with the last room it saw. Reopen the app on Phone A: Phone B reconnects by itself within a few seconds. While hosting, Phone A's screen stays awake so the room stays reachable. iOS pauses the room whenever the host app is in the background.

---

## Run the tests

In Xcode: **⌘U** (any iPhone simulator works).

From Terminal:

```bash
xcodebuild test -project BorrowedTime.xcodeproj -scheme BorrowedTime \
  -destination 'platform=iOS Simulator,name=iPhone 16'
```

`BorrowedTimeTests/RoomEngineTests.swift` covers:
- the 240-minute bank and parallel use (3 × 20 = 60)
- blocking at zero
- an approval that credits only the requester, with the bank staying at 0
- self-approval refused
- simultaneous approvals credited exactly once, including from four threads through the host's serial queue
- beg validation and a resent beg not duplicated
- one open ask per person
- personal minutes spent after the bank and never refilling it
- one emergency a day
- midnight reset in the **host's** time zone
- an app closed across several midnights
- the 15-person cap including the host
- a rejoin that keeps identity and balance even when the room is full
- a state that survives a save and reload

---

## How it's built

```
BorrowedTime/
  Core/      RoomModels.swift, RoomEngine.swift   ← all room rules: plain Swift, no UI, fully unit-tested
  Store/     RoomStore.swift (the one @Observable object views use), DemoScene, PhotoStore
  Sync/      HostServer, GuestClient, WireProtocol ← same-Wi-Fi rooms: Network framework, Bonjour + TCP, length-prefixed JSON
  Online/    OnlineRoom, SupabaseConfig           ← internet rooms: Supabase RPC over HTTPS, compare-and-swap saves, 2 s polling
supabase/setup.sql                                ← tables + functions for internet rooms (run once in the SQL Editor)
  Usage/     AppUsage.swift                       ← the replaceable seam: UsageReporter + AppShield
  Views/     RoomView, RoomParts, BegView, AskView, BlockPreviewView, DemoControlsView, FriendsView
  Design/    Theme.swift                          ← colours, spacing, radius, buttons, springs
  Assets.xcassets                                 ← AppIcon, AccentColor/Paper/Ink/Card (light+dark), SampleRobot
BorrowedTimeTests/RoomEngineTests.swift
design/run-2026-12-09-2222/                       ← the Forma design run (brief, 3 approaches, wireframes, tests, decision log)
tools/generate_xcodeproj.py                       ← regenerates the .xcodeproj (written without Xcode)
```

- **The host is the authority.** Every rule runs in `RoomEngine` on the host phone, one command at a time, so two approvals that arrive together credit once. After every change the host sends the whole room, plus any photos a phone hasn't seen yet, to every connected phone.
- **No MultipeerConnectivity:** its sessions cap at 8 peers, and a room holds 15. It uses `NWListener` / `NWBrowser` with the Bonjour name `BorrowedTime-<CODE>` instead.
- **Identity:** each phone generates one member ID the first time it runs and keeps it in `UserDefaults`. The host's room and a guest's last-seen room are saved as JSON in Application Support, so a relaunch shows the right balances right away.
- **Midnight:** `RoomEngine.rollover` runs on launch, on foreground, every 5 s, and before every command. It compares calendar days in the host's time zone, so a phone that was closed at midnight catches up the next time anything happens.
- **Usage and blocking** go through `UsageReporter` and `AppShield` (`Usage/AppUsage.swift`). Today those are a manual reporter and a "Block preview". They don't need Screen Time entitlements.
- **The sample photo** (`SampleRobot`) is a drawn placeholder of a half-built robot. To use a real one, drop a JPEG into `Assets.xcassets/SampleRobot.imageset` with the same name.

**Adding files:** the `.xcodeproj` is generated. After you open it in Xcode, add files the normal way; Xcode then owns the project file. Or keep using `python3 tools/generate_xcodeproj.py`.

---

## Needs testing on the Mac

Nothing below has been run. In order:

1. **Does it compile?** Build with ⌘B. The code was checked by reading only. The most likely trouble spots are Swift concurrency warnings or errors around the Network framework callbacks in `Sync/` (Swift 5 language mode, minimal concurrency checking), and Observation/SwiftUI type-checking in the larger views.
2. **Do the tests pass?** ⌘U.
3. **Does the project open cleanly?** The generated `project.pbxproj` was checked for structure (balanced, every reference resolves) but has never been opened in Xcode. If it fails to open, run `python3 tools/generate_xcodeproj.py` and report the error.
4. **Screens** on a simulator: the room, the photo ask, the approval receipt. Check iPhone SE (3rd gen), iPhone 16 Pro Max, **dark mode**, **largest accessibility text size** (the clock should shrink, the tiles should stack), **Reduce Motion** (the "10 min" should crossfade into the receipt instead of moving), and **VoiceOver** (approving should announce "Maya got 10 minutes…").
5. **Internet rooms:** after running `supabase/setup.sql`, host an "Anywhere" room on one simulator and join it from another simulator or a phone on cellular data. Check that photos arrive, that a double approval credits once, and that turning Wi-Fi off shows "No connection" and recovers.
6. **Two simulators (same-Wi-Fi rooms):** run on two simulators at once (Xcode › Window › Devices and Simulators, or `xcrun simctl`). Host on one, join on the other. Bonjour usually works between simulators on the same Mac, but it's not guaranteed.
7. **Two physical iPhones:** the acceptance test above. Also try: 15-member cap, relaunch after an approval, host backgrounded then reopened, both phones approving within a second of each other (one gets "… got there first").
8. **Photos:** pick a large HEIC photo, then check it arrives on the second phone at a reasonable size (it's resized to 1600 px JPEG first).

---

## Path to release

The prototype proves the social loop. A real release needs these:

1. **Measure real TikTok and Instagram use.** Apple's Screen Time API: [FamilyControls](https://developer.apple.com/documentation/familycontrols) (the user authorizes, `AuthorizationCenter` with `.individual`, and picks apps with `FamilyActivityPicker`), plus [DeviceActivity](https://developer.apple.com/documentation/deviceactivity) (a monitor extension that fires at usage thresholds). Replace `ManualUsageReporter` with a reporter driven by those events. Note that the app can't learn exact minutes, only threshold crossings you schedule.
2. **Actually block the apps.** [ManagedSettings](https://developer.apple.com/documentation/managedsettings) (`ManagedSettingsStore().shield.applications`) and a custom shield via [ManagedSettingsUI](https://developer.apple.com/documentation/managedsettingsui). Replace `PreviewShield`.
3. **The entitlement.** All of the above requires the [Family Controls entitlement](https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.developer.family-controls), which needs a paid Apple Developer Program membership and, for distribution, Apple's approval.
4. **Harden internet rooms.** The prototype already syncs through Supabase from anywhere. For release: move the rules into Postgres functions (or an Edge Function) so a modified app can't edit a room arbitrarily, add [Supabase Auth](https://supabase.com/docs/guides/auth) (anonymous sign-ins work) and row-level security per member, swap 2-second polling for [Supabase Realtime](https://supabase.com/docs/guides/realtime), and add [push notifications](https://developer.apple.com/documentation/usernotifications) so Maya hears "Eli gave you 10 min" with the app closed.
5. **Local network today:** [TN3179: Understanding local network privacy](https://developer.apple.com/documentation/technotes/tn3179-understanding-local-network-privacy) and the [Network framework](https://developer.apple.com/documentation/network).
6. **Ship:** [TestFlight](https://developer.apple.com/testflight/) for friends beyond your two phones, then the [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/) before submitting. App Store submission is a later milestone.
