# Test Results v1
**Tested against:** wireframes v1

**Personas** (from `../personas.md`, all members of "Robot Club" at room 0:00):
- **Maya**, the requester. 13 mini, default text. She glances at her phone between soldering steps.
- **Eli**, the approver. iPhone 15, dark mode, impatient. He wants proof and is afraid he refilled the room or gave away his own time.
- **Priya**, the bystander and late approver. SE 3rd gen, accessibility text size, Reduce Motion, occasional VoiceOver.

**Adaptive elements tested per persona:** The detail line is perspective-aware ("Eli gave you…" / "You gave Maya…" / "Eli gave Maya…"). The Wallet Row has two states (expanded for Maya, collapsed for Eli and Priya). The pending-beg slot shows the arrival card for Maya and is empty or holds her own beg for Priya. The sheet result is a receipt for Eli and a neutral result for Priya. Each persona was walked against their own view, not against Screen 1.

---

## Action items

### New findings

- **AI-1.** Maya has no defined out-of-app path. The wireframes assume she is looking at the Room when the grant lands. *(structure)* — Her persona checks her phone between steps, which most likely means the lock screen, not the app. The concept's named risk ("arrives via a notification") is the case with the least design: Stub 8 only covers the landing, not the trigger.
  - *Evidence:* Maya (glances between soldering steps) puts the phone down after posting the beg. Nothing on Screens 1–3 reaches her until she reopens the app on her own. When she does, the count-up has already played, so the only "news" is static.
- **AI-2.** The app tiles' affordance is ambiguous. In "[TikTok · open]", "open" reads as either a status ("unlocked") or a verb ("tap to launch"). In the collapsed row, "TikTok ⊘" is a glyph with no word. *(structure + content)* — "Can I open Instagram now?" is Maya's third question and Priya's first, and both answers ride on these marks.
  - *Evidence:* Maya taps [Instagram · open] expecting it to launch Instagram. The wireframe doesn't say whether it does, or whether she should go to the home screen.
  - *Evidence:* Priya at an accessibility size reads "TikTok ⊘ Instagram ⊘" as decoration. Under VoiceOver the glyph needs a spoken "locked" or it carries nothing.
- **AI-3.** The arrival card sits below the fold at AX sizes on SE, and on Maya's screen it is the third mention of Eli. *(structure)* — The card is the concept's mitigation for "good news feels second-place", but it is the lowest element on the screen. The detail line ("Eli gave you 10 min", directly under the clock) is what actually carries the news on first glance. The card adds redundancy at default sizes and drops out of view at AX sizes.
  - *Evidence:* Maya reads top-down: 0:00 → "Eli gave you 10 min" → 10:00 accent. She already has the answer before she reaches the card. She sees "Eli" three times (detail line, "from Eli", card headline).
  - *Evidence:* Per Stub 9, an AX3 SE pushes the card, and its [Done], below the fold. The card stays undismissed indefinitely.
- **AI-4.** What happens if the sheet is swiped down during "Sending…" is undefined. *(structure)* — The latency window is real (host-authoritative), and Eli is impatient. If he swipes away before ack, he never sees the receipt, which was the one thing he wanted.
  - *Evidence:* Eli (impatient) taps "Give Maya 10 min", sees "Sending…", and swipes the sheet down. He lands on a Room whose detail line may not have updated yet. That reproduces his persona risk: "doesn't know whether it went through".
- **AI-5.** The race-loser result has no VoiceOver announcement, and the sheet doesn't say the beg is closed. *(content)* — Stub 10 specifies announcements for Maya and Eli only. Priya is the persona most likely to use VoiceOver and also the one who loses the race.
  - *Evidence:* Priya (VoiceOver, Reduce Motion) taps Give, and the button region silently changes to "Eli got there first. Maya got 10 min." Focus stays where it was, so she hears nothing until she swipes. She may not realize her tap "didn't count".
- **AI-6.** The detail line has no timestamp and persists "until the next room event". *(content)* — A late opener reads a stale fact as current.
  - *Evidence:* Priya opens the app an hour later and sees "Eli gave Maya 10 min". She can't tell whether Maya still has minutes or whether this just happened. It also reads as the latest room news, which nudges her to beg Eli next.
- **AI-7.** "Emergency 10 · once today" stays visible on Maya's screen while she holds 10 gifted minutes. *(content)* — It invites her to stack emergency minutes on a gift, and the two sources aren't visually distinct until Stub 12 is resolved.
  - *Evidence:* Maya, seeing two "10"s on one screen (her 10:00 and "Emergency 10"), asks whether her 10 *is* the emergency one. The "from Eli" source line answers it, but only if she reads the line.

---

## What works

- **Frozen clock + perspective-aware detail line.** No persona thought the room was refilled. Eli reads "Room still 0:00. Didn't cost you anything." and stops worrying. Priya reads "Eli gave Maya 10 min" under an unmoving 0:00 and correctly concludes that she can't scroll and Maya can.
- **Second-person detail line in position 3.** Maya's risk ("thinks the approval failed") doesn't materialize at default size. The line directly below 0:00 says "Eli gave you 10 min" before her eye reaches the wallet row.
- **Collapse→expand as a signal.** Maya's own before/after (Stub 4 → Screen 1) is a visible structural change: a one-liner becomes a labeled row with an accent figure. She notices it without reading.
- **Host-ack receipt with disabled "Sending…".** It blocks Eli's double-tap and means the success haptic only fires on a real success.
- **Honest race-loser copy.** For sighted Priya, "Eli got there first. Maya got 10 min." explains both what happened and why nothing happened, without alarm.
- **Same structure on every phone.** A screenshot from any of the three phones answers "how much time does the room have?" (0:00, top) in under five seconds.

---

## Consensus issues

1. **The tiles' status vs. action is unclear (AI-2).** Maya doesn't know whether to tap the tile or leave the app. Priya can't parse the lock glyph at AX sizes or with VoiceOver.
   - ***Fix now:*** This is a copy and labeling change to an existing component. It directly answers the "can I open it?" question that two of three personas ask first.
2. **Result delivery is fragile outside the happy path (AI-1, AI-4, AI-5).** In each case, someone misses the result:
   - Maya is out of the app.
   - Eli dismisses the sheet mid-send.
   - Priya gets no VoiceOver announcement.

   The happy path assumes the person is watching the right surface at the right moment.
   - ***Fix now:*** A single "result delivery" spec covers all three: where the result lands if the surface is gone, and what is announced.
3. **The detail line is overloaded and goes stale (AI-3, AI-6).** It does more teaching than the arrival card, but it has no time context for late readers.
   - ***Defer:*** Adding a relative time ("· 2 min ago") is a small change that can go into hydration. The redundancy of the card is a judgment call, not a blocker.

---

## Highest-leverage fix

**Specify result delivery for each role when the person is not watching the sheet or Room: a requester-only lock-screen notification for Maya, a post-dismiss toast/detail-line fallback for Eli, and a VoiceOver announcement for the race loser.**
- It closes the concept's own named risk (Maya arriving via notification), which is currently the least-designed path.
- It makes Eli's receipt survive an impatient swipe, so "did it go through?" never goes unanswered.
- It gives Priya the same certainty with VoiceOver that sighted users get.
- It touches no layout. The Room structure stays as is, and only Stubs 6–8 and 10 need definition.

**Readiness:** The structure is sound. **Key bet ("position does the teaching") is validated in-app, with a caveat.** All three personas read "room still empty, Maya has minutes" correctly from their own screen. However, most of the teaching is done by the perspective-aware detail line sitting in position 3, not by the wallet row alone. At AX sizes the wallet row is still above the fold, but the arrival card isn't. The concept's biggest risk (Maya's news feeling second-place) did not materialize in-app. It remains untested out-of-app because that path isn't designed.

**Next step:**
1. Fix AI-2 (tile labels) and write the result-delivery spec (AI-1, AI-4, AI-5).
2. Hydrate Stubs 6, 8, 9 and 10.
3. Re-test with Priya at AX3 + VoiceOver and with Maya arriving from the lock screen.

---

## Adoption

- **Maya:** Adopts. In-app the news reads instantly, and "from Eli · yours only" matches how she thinks about the favor. She's hesitant only if she has to remember to reopen the app between soldering steps.
- **Eli:** Adopts. The receipt answers all three of his worries (went to Maya, cost nothing, room not refilled) in one card. Only the swipe-during-send gap could leave him unsure.
- **Priya:** Hesitant. The visual reading is correct for her, but at an accessibility size with VoiceOver, the lock glyphs and a silent race-loser result leave her guessing about her own state.
