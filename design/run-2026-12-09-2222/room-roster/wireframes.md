# Wireframes v1

Concept: **Room roster** (`room-roster`). A strip of member chips under the room clock makes every grant a visible fact about one person, identical on every phone.
Room: "Robot Club", 5 members (Maya, Eli, Priya, Sam, Jo). Room bank 0:00. Approval: Eli gives Maya 10 min.

**Legend**
- `⊘` locked chip (greyed, small lock)
- `asking›` asking chip (accent outline; tapping it opens that member's beg)
- `▮ 10` has-time chip (filled, small monospaced personal figure, never in clock format)
- `(MR)` avatar

**Key screens (3).** Each one is essential:
1. **Room, bystander view.** This is the concept's core bet: a roster that answers "who can open TikTok right now?" without opening anything. It is also the view Eli lands on after he dismisses.
2. **Room, Maya's view.** This is the only per-phone difference: her chip is pulled out and enlarged, and the app tiles unlock. It carries the "room 0:00 vs. you 10:00" comprehension test.
3. **Beg sheet to receipt, Eli's view.** This is the brief's given signature transition. Without it, the flow has no approve step. It is shown as two frames: before the tap and the confirmed end state.

---

## Screen 1: Room, everyone else (Priya, after the approval)
Priya opens Borrowed Time at 0:00 and checks whether she can scroll and who has time.

```
┌──────────────────────────────────────────────┐
│ Robot Club                            [···]  │ // Width: Narrow (~48 chars), iPhone SE
│                                              │
│ Room time left                               │ // 1: Room Clock
│                    0:00                      │ // hero, monospaced, never moves
│ ░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░  0 / 4h  │ // empty 4h track
│                                              │
│ Who has time                                 │ // 2: Roster Strip
│ ┌──────────────────────────────────────────┐ │
│ │  You     Maya    Sam      Eli     Jo     │ │ // own chip first, then has-time,
│ │  (PK)    (MR)    (SL)     (EB)    (JT)   │ │ // asking, locked; order frozen
│ │  ⊘       ▮ 10    asking›  ⊘       ⊘      │ │ // while screen is open
│ └──────────────────────────────────────────┘ │
│  1 of 5 has time · nobody else unlocked      │ // 3: Roster Summary
│                                              │
│ Eli gave Maya 10 min · just now              │ // 4: Detail Line (human event)
│                                              │
│ [*        Ask for time         *]            │ // 5: Primary Action
│  <Use emergency 10 min>                      │ // secondary, once per day
└──────────────────────────────────────────────┘
```

- **Before the flip (Stub 4):** Maya's chip reads `asking›` and the detail line reads "Maya is asking for 10 min".
- **The flip:** only Maya's chip changes. The outline fills and the "10" counts in. The clock, the track and Priya's own chip don't move.
- **Chip order:** the strip sorts own chip, then has-time, then asking, then locked. The order is computed when the screen opens and is **not** re-sorted live, so a flipping chip never jumps position.
- **VoiceOver:** the strip is one container labeled "Who has time. 1 of 5 members has time." Each chip is announced as "Maya, 10 personal minutes", "Sam, asking for time. Opens beg." or "You, locked".

## Screen 2: Room, Maya's view (after the approval)
Maya glances up from soldering to see whether someone said yes, how much she has, and whether Instagram works now.

```
┌──────────────────────────────────────────────┐
│ Robot Club                            [···]  │ // Width: Narrow (~48 chars), 13 mini
│                                              │
│ Room time left                               │ // 1: Room Clock (same as everyone)
│                    0:00                      │
│ ░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░  0 / 4h  │
│                                              │
│ ┌──────────────────────────────────────────┐ │
│ │  (MR)  You · 10:00  personal             │ │ // 6: Own Chip (enlarged)
│ │        from Eli · resets at midnight     │ │ // source line only on own phone
│ │                                          │ │
│ │  ┌────────────────┐ ┌────────────────┐   │ │ // 7: App Tiles
│ │  │ TikTok    open │ │ Instagram open │   │ │ // tap = deep link into app
│ │  └────────────────┘ └────────────────┘   │ │
│ │  Counts down only while you're in them   │ │
│ └──────────────────────────────────────────┘ │
│                                              │
│ Others                                       │ // 2: Roster Strip (minus you)
│  Sam      Eli      Priya    Jo               │
│  (SL)     (EB)     (PK)     (JT)             │
│  asking›  ⊘        ⊘        ⊘                │
│                                              │
│ Eli gave you 10 min · just now               │ // 4: Detail Line
│                                              │
│ [         View your beg         ]            │ // 5: Primary Action (beg Covered)
└──────────────────────────────────────────────┘
```

- **Arrival:** on first arrival, the own-chip card (6) gets a single accent pulse. Under Reduce Motion it gets a static highlight ring instead, which clears once she has viewed it.
- **Live drain:** the 10:00 in (6) is the only figure on this screen in clock format besides the room hero. It sits in a card at a smaller type size and on a different baseline from 0:00.
- **Emergency vs. gifted:** the source line reads "from Eli" or "emergency". Gifted and emergency minutes never share a line without that label (see Stub 9).
- **VoiceOver announcement:** "Eli gave you 10 minutes. TikTok and Instagram are open for you. Room time is still zero."

## Screen 3: Beg sheet to receipt, Eli's view
Eli opens Maya's beg from her `asking›` chip, laughs, and taps give.

**Frame 3a: before the tap**
```
┌──────────────────────────────────────────────┐
│                   ───                        │ // Width: Narrow (~48 chars), sheet
│ Maya is asking                         [x]   │ // 8: Beg Sheet
│                                              │
│ ┌──────────────────────────────────────────┐ │
│ │                                          │ │
│ │     [ photo: half-built robot, wires ]   │ │ // 9: Beg Card
│ │                                          │ │
│ │  "The wiring tutorial is on Instagram    │ │
│ │  and I already plugged this thing in     │ │
│ │  backwards once."                        │ │
│ │  Maya · 2 min ago · wants 10 min         │ │
│ └──────────────────────────────────────────┘ │
│                                              │
│  Goes to Maya only. Doesn't cost you or      │ // 10: Cost Line (pre-commit)
│  refill the room.                            │
│                                              │
│ [*      Give Maya 10 min        *]           │ // 11: Give Button
│  <Not now>                                   │
└──────────────────────────────────────────────┘
```

**Frame 3b: end state (host confirmed)**
```
┌──────────────────────────────────────────────┐
│                   ───                        │ // end state after host confirms
│ Maya is asking                         [x]   │
│                                              │
│ ┌──────────────────────────────────────────┐ │
│ │  ✓ Maya got 10 min                       │ │ // 12: Receipt Row
│ │    from you · just now                   │ │ // '10 min' label lands here
│ └──────────────────────────────────────────┘ │
│                                              │
│  Robot Club   You ⊘   Maya ▮ 10   +3 ⊘       │ // 13: Roster Peek (Room behind
│                                              │ // sheet, medium detent)
│                                              │
│ [*             Done             *]           │
└──────────────────────────────────────────────┘
```

- **Transition:** in 3a to 3b, the "10 min" label from (11) travels into (12), followed by a subtle success haptic. Under Reduce Motion this is a crossfade to 3b, and the text alone carries the meaning.
- **Done:** dismisses the sheet to Screen 1 (Eli's own chip is `⊘`, Maya's is `▮ 10`). Per the concept, this roster is the "cost you nothing, didn't top up the room" proof. The peek (13) shows it before dismiss.

---

## Stubs

### Stub 4: Room, pre-approval (any non-Maya member)
The bystander Room before anyone gives.
- Strip: You ⊘ · Maya `asking›` · Sam `asking›` · Eli ⊘ · Jo ⊘
- Summary: "Nobody has time · 2 asking"
- Detail line: "Maya is asking for 10 min"
- Tapping an `asking›` chip opens Screen 3a for that member

### Stub 5: Beg sheet, "Sending…" (Eli, waiting for the host)
The latency window between the tap and the host ack.
- (11) becomes a disabled `[ Sending… ]` with a spinner. A second tap does nothing, which prevents the double-tap.
- The receipt is not shown optimistically. It appears only on the host ack (3b).
- After more than 5 s: "Still sending to Robot Club's host…" with `<Cancel>`

### Stub 6: Beg sheet, race loser (Priya approves a moment after Eli)
The honest "already covered" result.
- The receipt row (12) is replaced by "Eli got there first." / "Maya got 10 min."
- Neutral styling: no checkmark, no error red, plus "Nothing was used. Your tap didn't count twice."
- The roster peek shows the same `Maya ▮ 10`, which corroborates the message
- `[* Done *]`

### Stub 7: Room, large room (up to 14 members), default text size
How the strip folds.
- Order: You · has-time chips · asking chips · `+9 ⊘` fold chip
- The fold chip opens Stub 8b (full roster sheet)
- The summary line stays: "1 of 14 has time · 2 asking"

### Stub 8: Room, accessibility text sizes (Priya on SE, AX sizes)
The strip collapses to a summary.
- **8a:** the hero 0:00 and track remain. The strip is replaced by a 2-line tappable summary: "Maya has 10 min" / "You and 3 others locked ›"
- **8b, full roster sheet:** a vertical list with one row per member (avatar, name, state). Has-time rows come first, then asking (with a "See beg" action), then locked.
- Detail line below the summary, wrapping freely

### Stub 9: Room, Maya with emergency minutes
How emergency and gifted minutes stay distinct.
- Own chip: "You · 10:00 · emergency" with no "from" name
- If both exist: one total, "You · 20:00", with a breakdown underneath: "10 from Eli · 10 emergency"
- Others see only `▮ 10` / `▮ 20`, never the source **[review: should emergency use be visible at all]**

### Stub 10: Room, Maya's minutes spent or expired
The return to locked.
- Own chip shrinks back into the strip as `⊘`, and the tiles relock
- Detail line: "Your 10 min ran out" or, at midnight, "Personal minutes reset at midnight"
- Late-night grants: the own chip's source line reads "resets in 25 min" when under 1 h remains

### Stub 11: Room, host unreachable or syncing
The sync error state.
- A banner under the clock: "Can't reach Robot Club's host · showing last known"
- The roster dims, and chips show their last known state with a timestamp ("as of 4:12")
- `[* Give *]` is disabled in begs, with the reason inline

### Stub 12: Room, empty roster states
- Everyone locked, nobody asking: summary "Nobody has time". The primary action is "Ask for time".
- A room of 1 (only you): the strip is hidden, replaced by "Invite friends to share a clock"

### Stub 13: Demo Controls sheet (single-phone demo)
- A "View as" segmented control: Maya | Eli | Priya
- `[* Run approval *]` animates the flip in the current perspective
- `[ Run race ]` shows Stub 6 when viewing as Priya
- `[ Reset demo ]`

---

## Component index
1. Room Clock
2. Roster Strip
3. Roster Summary
4. Detail Line
5. Primary Action
6. Own Chip
7. App Tiles
8. Beg Sheet
9. Beg Card
10. Cost Line
11. Give Button
12. Receipt Row
13. Roster Peek

## Auto-resolved decisions

1. **Number of key screens**
   - **Decision:** Three key screens: the bystander Room, Maya's Room, and Eli's beg sheet to receipt (as two frames).
   - **Alternatives:** Two key screens (Rooms only, with the receipt as a stub), or four (adding the race loser).
   - **Reasoning:** The roster bet needs both Room views to test the "who has time" and "room vs. you" reads. The receipt is the brief's given signature transition, and without it the approve step is invisible. The race loser is a state variation, so it is a stub.
   - **Confidence:** **[confident]**
2. **Chip order and live re-sorting**
   - **Decision:** The sort order is own, has-time, asking, locked. It is computed when the screen opens and never re-sorted live.
   - **Alternatives:** Live re-sort on change, or a fixed alphabetical order.
   - **Reasoning:** A chip that jumps position during the flip would undercut the "one chip changes" clarity. The sort still surfaces relevant people on the next visit.
   - **Confidence:** **[review]**
3. **Visible roster summary line (3)**
   - **Decision:** The VoiceOver summary is surfaced visually: "1 of 5 has time · nobody else unlocked".
   - **Alternatives:** Keep it VoiceOver-only, as in the concept.
   - **Reasoning:** It is the explicit counter to "did the room refill?" for sighted bystanders, and it is the same string that becomes the AX-size fallback.
   - **Confidence:** **[review]**: it adds chrome, which is the concept's stated risk.
4. **Cost line on the beg sheet (10)**
   - **Decision:** Add the pre-commit line "Goes to Maya only. Doesn't cost you or refill the room."
   - **Alternatives:** No line, relying only on the post-dismiss roster as proof, as the concept intends.
   - **Reasoning:** Eli's persona risk ("thinks he refilled the room") occurs at decision time, before the roster can prove anything. This is one dry line.
   - **Confidence:** **[review]**: it deviates slightly from the concept's "no caption needed".
5. **Roster peek in the receipt (13)**
   - **Decision:** The sheet opens at medium detent so the Room's roster is visible behind the receipt, mirrored as a one-line peek.
   - **Alternatives:** A full-height sheet, where the proof only appears after Done.
   - **Reasoning:** This brings the concept's proof (Maya's chip filled, Eli's locked) into the receipt moment without a new caption.
   - **Confidence:** **[review]**
6. **No optimistic receipt**
   - **Decision:** The receipt waits for the host ack, and "Sending…" disables the button.
   - **Alternatives:** An optimistic receipt with rollback.
   - **Reasoning:** A false success that rolls back is worse than a 1 s wait, and it also solves the double-tap risk.
   - **Confidence:** **[confident]**
7. **Width tier**
   - **Decision:** Narrow (~48 chars) for all screens, sized to the SE.
   - **Alternatives:** Standard.
   - **Reasoning:** It is native iPhone only, and the SE is the binding constraint.
   - **Confidence:** **[confident]**
8. **Room name and member set**
   - **Decision:** "Robot Club", with Maya, Eli, Priya, Sam and Jo.
   - **Alternatives:** A generic room name.
   - **Reasoning:** This matches personas.md and the seeded 5-person demo.
   - **Confidence:** **[confident]**
