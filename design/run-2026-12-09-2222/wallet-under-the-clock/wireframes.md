# Wireframes v1

Concept: **Wallet under the clock** (`concept.md`). iPhone SE 3rd gen / 13 mini baseline, so all screens are Narrow tier.

**Shared structure (every phone, top to bottom):** 1 Room Header → 2 Room Clock + 4h track → 3 Detail Line → 4 Wallet Row → 5/10 Pending-Beg Slot → 6 Action Bar. Only the Wallet Row, the slot and the detail-line wording differ by role. The Room Clock never animates.

**Why 3 key screens:**
- **Screen 1 (Maya, granted):** this is the bet. The expanded wallet row under a frozen 0:00 is the whole concept.
- **Screen 2 (Eli, beg sheet → receipt):** this is the signature transition from the brief, and the only surface where the approver learns "it went to Maya, didn't cost me, room didn't refill".
- **Screen 3 (Everyone else / zero balance):** this is the baseline that most members see and Maya's own "before" state. Without it, the collapse→expand signal that Screen 1 relies on is invisible.

---

## Screen 1: Room — Maya after approval (key)
Maya glances up between soldering steps and needs to read: room still empty, I have 10, Instagram is open.

```
// Width: Narrow (~50 chars)
┌────────────────────────────────────────────────┐
│ Robot Club                                     │ // 1: Room Header
│ Room time left                                 │ // 2: Room Clock (frozen)
│                                                │
│             0:00                               │ // hero, monospaced, ink, no animation
│                                                │
│ ░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░ │ // empty 4h track
│ 0                                           4h │
│                                                │
│ Eli gave you 10 min                            │ // 3: Detail Line (2nd person)
├────────────────────────────────────────────────┤
│ Your minutes                                   │ // 4: Wallet Row (expanded)
│ 10:00                               from Eli   │ // 2nd-largest type, accent, mono
│ Yours only · ends at midnight                  │ // source + expiry caption
│ [TikTok · open]  [Instagram · open]            │ // tiles flip locked→open, staggered
│                                                │
│ ┌────────────────────────────────────────────┐ │ // 5: Arrival Card (pending-beg slot)
│ │ [robot   Eli gave you 10 min               │ │ // replaces 'Your beg · waiting'
│ │  thumb]  "The wiring tutorial is on        │ │
│ │           Instagram and I already..."      │ │
│ │                                  [Done]    │ │ // one-time; row stays after Done
│ └────────────────────────────────────────────┘ │
│                                                │
│ [Ask for time]   [Emergency 10 · once today]   │ // 6: Action Bar (secondary now)
└────────────────────────────────────────────────┘
```

- Vertical order is the teaching device: the shared number on top, frozen; "Your minutes" in its own labeled row below a hairline.
- The 10:00 is the only accent-colored figure on screen. It's mono, one step below the hero.
- "from Eli" is the source line. "Yours only · ends at midnight" separates this from a room refill and from emergency minutes, and covers the midnight reset.
- The Arrival Card (5) occupies the same slot her pending beg used (10 on Screen 3), so no new surface appears. After [Done] the slot empties and row 4 stays.

---

## Screen 2: Beg sheet — Eli approves (key)
Eli opens Maya's beg from the Room, laughs at the photo, taps the primary, and needs proof it went to Maya without costing him.

```
// Width: Narrow (~50 chars)
┌────────────────────────────────────────────────┐
│ Robot Club · 0:00                              │ // dimmed Room behind sheet
├────────────────────────────────────────────────┤
│                ───                             │ // grabber
│ Maya's beg                                     │ // 7: Beg Sheet
│ ┌────────────────────────────────────────────┐ │
│ │           [half-built robot photo]         │ │
│ │                                            │ │
│ └────────────────────────────────────────────┘ │
│ "The wiring tutorial is on Instagram and I     │
│ already plugged this thing in backwards once." │
│                                                │
│ ── state a: idle ───────────────────────────── │
│ [*        Give Maya 10 min         *]          │ // 8: Approve Action
│                                                │
│ ── state b: tapped, awaiting host ack ──────── │
│ [         Sending…                  ]          │ // disabled; blocks double-tap
│                                                │
│ ── state c: host ack → receipt ─────────────── │
│ ┌────────────────────────────────────────────┐ │ // 9: Receipt Row
│ │ ✓  Maya got 10 min                         │ │ // '10 min' springs in from button
│ │    Room still 0:00.                        │ │
│ │    Didn't cost you anything.               │ │
│ └────────────────────────────────────────────┘ │
│                  tap to close                  │ // auto-dismiss ~2s; success haptic
└────────────────────────────────────────────────┘
```

- States a→b→c occupy the **same** button region. They are stacked here for review only, and only one is visible at a time.
- State b ("Sending…") is disabled, which absorbs double-taps during the host-ack latency window. There is no optimistic receipt.
- State c: the "10 min" label from the button settles into "Maya got 10 min" (restrained spring; crossfade under Reduce Motion). The success haptic fires on host ack, not on tap.
- After dismiss, Eli lands on his Room: 0:00, detail line "You gave Maya 10 min", and his own wallet row still collapsed at 0:00 (Screen 3 layout).

---

## Screen 3: Room — everyone else / zero personal minutes (key)
Priya (or any member, including Maya before the grant) checks whether she can scroll now and who has time.

```
// Width: Narrow (~50 chars)
┌────────────────────────────────────────────────┐
│ Robot Club                                     │ // 1: Room Header
│ Room time left                                 │ // 2: Room Clock (same as S1)
│                                                │
│             0:00                               │ // unchanged, no motion
│                                                │
│ ░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░ │
│ 0                                           4h │
│                                                │
│ Eli gave Maya 10 min                           │ // 3: Detail Line (3rd person, crossfade)
├────────────────────────────────────────────────┤
│ Your minutes · 0:00    TikTok ⊘  Instagram ⊘   │ // 4: Wallet Row (collapsed, one line)
│                                                │
│ ┌────────────────────────────────────────────┐ │ // 10: Pending-Beg Slot (= 5 when granted)
│ │ Your beg · waiting for 1 yes               │ │ // Priya's own beg, if any
│ │ "Bio homework is literally a TikTok"       │ │ // empty slot if no beg
│ └────────────────────────────────────────────┘ │
│                                                │
│ [*            Ask for time            *]       │ // 6: Action Bar (primary)
│ [Emergency 10 · once today]                    │
└────────────────────────────────────────────────┘
```

- Wallet Row (4) is collapsed to one quiet line with inline lock glyphs. There's no big figure, so nothing can be mistaken for "10 min" belonging to her.
- The Detail Line (3) is the only thing that changes when Eli approves: a crossfade from the previous line. The clock, track and her row don't move. No notification.
- The Pending-Beg Slot (10) is empty when she has no beg. Maya's version of this screen before the grant shows "Your beg · waiting for 1 yes" plus her robot excuse.
- "Ask for time" is primary here because she has no personal minutes. On Screen 1 it demotes to secondary.

---

## Stubs

**Stub 4: Room — Maya before approval (pending)**
Maya waiting with her beg out.
- Screen 3 layout: row 4 collapsed "Your minutes · 0:00", tiles locked
- Slot 10: "Your beg · waiting for 1 yes" + robot thumb + excuse (truncated)
- Detail line: the previous event (e.g. "Room ran out at 3:12 PM")
- Action bar: [Ask for time] dimmed (beg already out), [Emergency 10 · once today]

**Stub 5: Room — Maya after [Done]**
The arrival card is dismissed; this is the steady state while she holds minutes.
- Slot 5 empty; the action bar moves up under row 4
- Row 4 unchanged: "10:00 · from Eli · Yours only · ends at midnight", tiles open
- Detail line stays "Eli gave you 10 min" until the next room event

**Stub 6: Beg sheet — race loser (Priya)**
Priya tapped "Give Maya 10 min" a beat after Eli.
- Same sheet, same button region as Screen 2 state c
- Neutral result row, with no checkmark and no success haptic: "Eli got there first. Maya got 10 min."
- Dismiss on tap only (no auto-dismiss), so she has time to read it

**Stub 7: Beg sheet — host ack timeout / failure**
Eli's tap is sent but the host doesn't confirm (Wi-Fi drop, host phone asleep).
- State b holds "Sending…" for up to ~5 s, then: "Couldn't reach the room. Maya hasn't got it yet." + [Try again]
- No receipt, no haptic; the Room is unchanged

**Stub 8: Maya arrives via notification / reopens app**
She never saw the count-up.
- Lands directly on the Screen 1 end state: arrival card present (if not yet Done), row 4 already at 10:00 with no count-up
- If the card was already dismissed on a previous visit, the row alone carries the news (the concept's named risk)

**Stub 9: Screen 1 at AX3 on SE (Dynamic Type accessibility sizes)**
The same stack, reflowed.
- Track hidden behind the clock; "Room time left 0:00" wraps to two lines
- Row 4: "Your minutes" / "10:00" / "from Eli" each on its own line; tiles become icon-only (labels kept in accessibility labels)
- Arrival card: thumb + headline only, excuse truncated
- The screen scrolls, so the arrival card is likely below the fold **[review]**

**Stub 10: VoiceOver reading order + announcements**
- Order: Room name → "Room time left, zero minutes" → detail line → "Your minutes, 10 minutes, from Eli, yours only, ends at midnight" → TikTok open → Instagram open → arrival card → actions
- Post announcement (Maya): "Eli gave you 10 minutes. TikTok and Instagram are open for you. Room time is still zero."
- Post announcement (Eli): "Maya got 10 minutes. Room time is still zero."
- Bystanders: no announcement

**Stub 11: Reduce Motion end states**
- Maya: count-up and tile flip → single crossfade to the Screen 1 end state
- Eli: "10 min" travel → crossfade to the receipt
- Clock: no motion in any mode

**Stub 12: Wallet row — emergency vs gifted minutes**
Distinguishes the two personal sources.
- Emergency only: "10:00 · Emergency · yours only", with a different source line and no arrival card
- Both at once: a single total figure with two source lines ("from Eli 10:00 · Emergency 10:00") **[review]**

**Stub 13: Wallet row — after spending in an app**
- Returning from Instagram: row shows remaining (e.g. "6:40"); no live tick on the Room (trimmed)
- At 0: row collapses back to the Screen 3 one-liner; detail line unchanged

**Stub 14: Demo mode — "View as" capsule**
Single-phone demo of the moment.
- "Demo · viewing as Maya ▾" capsule above the Room Header
- Demo Controls sheet: View as (Maya / Eli / Priya), [Run approval], [Run race]
- Switching "View as" re-renders the Room with that role's perspective-aware detail line and wallet row

---

## Auto-resolved decisions

1. **Key screen count and selection**
   - **Decision:** 3 key screens: Maya granted, Eli sheet, bystander/zero.
   - **Alternatives:** 2 key screens (Maya + Eli) with the bystander as a stub; or 4 (adding the race loser).
   - **Reasoning:** The zero-collapsed row is the baseline for most members and Maya's before state. The concept's "expansion is a visible signal" claim can't be evaluated without it. The race loser reuses Screen 2's region, so it's a stub.
   - **Confidence:** [confident]
2. **Where the pending-beg / arrival slot sits**
   - **Decision:** Below the wallet row, above the action bar.
   - **Alternatives:** Above the Room Header (top of screen); between the clock and the wallet row.
   - **Reasoning:** The concept fixes the clock at the top and the wallet row directly beneath it. Putting the card above the clock would make it the first read and compete with the hero. Placing it under the wallet row ties the news to the row it explains. The trade-off is that it's low on the screen, so it's at risk at AX sizes.
   - **Confidence:** [review]
3. **Eli's sheet: optimistic vs. host-ack receipt**
   - **Decision:** The receipt waits for host ack. A disabled "Sending…" shows in between, and there's a timeout failure stub.
   - **Alternatives:** An optimistic receipt with rollback.
   - **Reasoning:** The concept specifies "on host ack". A disabled state also prevents the double-tap risk in Eli's persona.
   - **Confidence:** [confident]
4. **Caption on the wallet row ("Yours only · ends at midnight")**
   - **Decision:** Add the caption under the figure.
   - **Alternatives:** No caption (source line only); expiry only in an info popover.
   - **Reasoning:** "Yours only" pre-empts the room-refill misreading, and the midnight reset is a known constraint. It's one short line in the dry voice.
   - **Confidence:** [review]
5. **Collapsed row shows inline lock glyphs**
   - **Decision:** One line: "Your minutes · 0:00  TikTok ⊘ Instagram ⊘".
   - **Alternatives:** The text line only, with app status hidden at zero.
   - **Reasoning:** The concept says "tiles locked" at zero. Keeping them inline (not as tiles) keeps the line quiet while still answering "can I scroll now?".
   - **Confidence:** [confident]
6. **Race-loser copy**
   - **Decision:** "Eli got there first. Maya got 10 min." on Priya's phone, naming the winner.
   - **Alternatives:** "Already covered."
   - **Reasoning:** The concept's example ("Priya got there first") was written from the other side. Naming the winner is honest and explains why nothing happened.
   - **Confidence:** [confident]
