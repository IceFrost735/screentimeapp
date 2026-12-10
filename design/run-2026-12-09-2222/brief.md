# Brief: Borrowed Time — the "Maya got 10 min, room still at zero" moment

## Problem in one sentence

When one friend approves a beg, three people on three phones need to read the same event three different ways ("I gave", "I got", "someone else got"). The room clock has to stay at 0:00 the whole time without anyone thinking the bank was refilled, the approval failed, or the apps unlocked for everyone.

## Who feels this

**Maya (requester).** She is locked out, a little embarrassed, and has the begging screen or the Room open, waiting. She has staked a photo of a half-built robot on this. When the approval lands she needs to know in under a second that the minutes are hers, how many she has, and that TikTok and Instagram open again for her. She also needs to see that the room is still empty, so she doesn't assume her friends got minutes too and doesn't spend her ten as if more were coming.

**Eli (approver).** He tapped "Give Maya 10 min" on a funny photo, probably while he was locked out too. He needs a receipt confirming it went through and went to Maya. He also needs to see it cost him nothing and didn't top up the room, so he doesn't feel cheated when his own apps stay blocked. If another member approved at the same moment and Eli's tap lost the race, he needs an honest, non-alarming "Already covered" result instead of a fake success.

**Everyone else (the other 1–13 members).** They are mostly not looking at the app. If they are, they are on the Room screen at 0:00, maybe holding their own pending beg. They need to see that Maya has minutes and they don't, without it reading as a room refill ("did the clock come back?") and without it turning into a feed of noise. The human detail line ("Eli gave Maya 10 min") is the obvious carrier.

All three are on the smallest supported phone (SE 3rd gen / 13 mini) at large Dynamic Type, or using VoiceOver, as often as anyone else.

## Known constraints

- **Platform.** iOS 17+, SwiftUI, native iPhone only. Sheets are native. Must work on iPhone SE 3rd gen and 13 mini. Dynamic Type, VoiceOver and safe areas are all required.
- **Visual system.** Warm near-white surfaces, deep ink, one accent that must also work in dark mode. Translucent material only where content actually passes behind. Springs restrained, haptics subtle.
- **Voice.** The app stays dry and brief. The friends supply the comedy (photo plus excuse), never the UI copy.
- **Signature transition (given).** On Eli's phone, "10 min" settles into a receipt reading "Maya got 10 min". On Maya's phone, her personal balance updates and the two app previews unlock. The room clock stays visibly at zero. This must be equally clear with Reduce Motion, so the meaning has to survive as a static end state.
- **Money model.** Approved minutes go to the requester only, never to the bank. Self-approval is impossible. One approval from any other member is enough. Simultaneous approvals credit once. Personal minutes work across both apps.
- **Blocking model.** At room 0, both apps are blocked for every member who has no personal minutes. Borrowed Time itself stays usable for begging and approving.
- **Sync.** Host-authoritative over local Wi-Fi. Non-host phones learn about the approval through the host, so there is a latency window where Eli's tap is "sent" but not yet "confirmed".
- **Existing Room anatomy (given).** Room name, "Room time left", one big monospaced balance, a slim 4h track, one human detail line, personal minutes labeled separately, and the most relevant action easiest to reach.
- **Demo.** A single-phone demo mode seeds a 5-person room at 12 min, with a separate Demo Controls sheet. This moment must be demonstrable on one phone, where Maya's and Eli's views can't both be on screen at once.
- **No existing design system files** in the run directory. Nothing to inherit beyond the stated direction.

## What we already know

- **Direction.** "Clean Apple utility meets unserious group chat". The shared clock should be understood in five seconds, and the first request should get a laugh.
- **Seeded content.** Maya's beg: a half-built robot photo plus "The wiring tutorial is on Instagram and I already plugged this thing in backwards once." Primary button copy: "Give Maya 10 min". Receipt copy: "Maya got 10 min".
- **Room vs. personal is the core distinction.** The brief separates them everywhere: the bank is a shared clock that drains in parallel, and personal minutes are a private wallet that works across both apps. This moment is the first time most users will see the two diverge, so it effectively teaches the model.
- **Emergency is a parallel personal source.** It's 10 min, once per person per day, with no vote. It probably shares the "personal minutes" slot visually, so a gifted 10 and an emergency 10 must not be confusable on Maya's screen. **[inferred, review]**
- **Midnight reset clears personal balances.** Maya's 10 min expire at host midnight, which affects how a late-night grant should read.

## Open questions

- **What does Maya's Room look like at the moment of grant?** Does the big monospaced number stay the room's 0:00 while her personal 10:00 appears as a secondary figure, or does the hero number switch to "your time" while she has any? This is the central layout question and the one the comparison below addresses.
- **Does Maya's personal balance drain only while she's in TikTok/Instagram?** If so, does the Room show it ticking down live, or only on return?
- **Are other members notified at all?** Is the detail line on the Room enough, or is there a push/local notification? Notifications on local-network sync with the app closed are technically uncertain.
- **Race-loser copy.** When Eli and Priya approve simultaneously, what does the loser see? "Priya got there first. Maya got 10 min." is the honest version, but it hasn't been confirmed.
- **Pending state on Eli's phone before host confirmation.** Does the receipt wait for the host ack, or show optimistically and roll back?
- **Can multiple begs from Maya stack?** If two different friends approve two different begs, does she end up with 20? The input says "one approval grants", not one per person per day.
- **Where does the "app previews unlock" moment live?** It could be a pair of app tiles on the Room, or a confirmation sheet. The input names "two app previews" but doesn't place them.

## Layout options for the moment (comparison)

All three keep the room's 0:00 on screen. They differ in which number gets hero status on Maya's phone.

- **A. Room stays hero; personal minutes get a "wallet" row.** The big monospaced number stays the room's 0:00 for everyone, with the track empty. Under it, a separately labeled card reads "Your minutes 10:00" with TikTok and Instagram tiles flipping from locked to open. Eli's and everyone else's Rooms gain the detail line "Eli gave Maya 10 min".
  - *Pro:* there is one hero meaning across all phones, the room never visually moves, and it teaches the model.
  - *Con:* Maya's good news sits in second place.
- **B. Hero swaps to "Your time" while personal > 0.** Maya's big number becomes 10:00 labeled "Your time", and the room's 0:00 demotes to a compact chip above it.
  - *Pro:* the emotional payoff is strong and her live drain is clear.
  - *Con:* phones now disagree about what the big number means. A screenshot or glance over a shoulder misleads ("wait, the room has 10?"), and the five-second clock comprehension breaks.
- **C. Split clock: two equal-weight figures side by side.** "Room 0:00 | You 10:00".
  - *Pro:* the distinction is explicit.
  - *Con:* two monospaced heroes don't fit an SE at accessibility sizes (they stack, losing the comparison), and it doubles the visual weight on every phone, including people with 0 personal minutes.

The transition itself (shared by all options): on Eli's phone, the button label "10 min" physically travels and settles into a receipt row ("Maya got 10 min"), with a subtle success haptic and room 0:00 unchanged above it. On Maya's phone, a sheet or banner reading "Eli gave you 10 min" appears with her photo thumbnail, and the personal row counts up while the app tiles unlock. With Reduce Motion, each becomes a crossfade to the same end state, and the text carries all of the meaning.

## First instinct

Go with **A**. The room clock is sacred: it's the same number in the same place on every phone, and on this screen it never moves. Maya's grant shows up as her own labeled wallet row directly beneath it, with the two app tiles unlocking inside that row, so "the room is still empty, but you're not" reads as one vertical glance. Option B is the tempting crowd-pleaser, and we should reject it because it makes the big number mean different things on different phones. Fold B's emotional payoff into a one-time "Eli gave you 10 min" moment rather than a permanent hero swap. For everyone else, the human detail line does the whole job with no extra chrome.

## Auto-resolved decisions

1. **Primary trigger / framing of the work**
   - **Decision:** Framed as new capability design for an unbuilt app, focused on the specific design question (comprehension of the approval moment), not the whole app.
   - **Alternatives:** A whole-app brief, or a brief centered on the Room screen.
   - **Reasoning:** The run explicitly names one design question. The rest of the context is supporting constraints.
   - **Confidence:** **[confident]**
2. **Who counts as "everyone else"**
   - **Decision:** Treated as passive observers who learn via the Room's human detail line, with notifications left as an open question.
   - **Alternatives:** Push or local notification to all members, or an activity feed.
   - **Reasoning:** The input names exactly one human detail line and a dry, brief voice. A feed contradicts the "one detail line" spec, and notifications over local-only sync are technically uncertain.
   - **Confidence:** **[review]**
3. **Success criteria**
   - **Decision:** Success means each of the three roles can state correctly, within one glance, who got the minutes, how many, and that the room is still at zero. It must hold equally with Reduce Motion, VoiceOver and at accessibility text sizes on an SE.
   - **Alternatives:** Delight or laugh metrics, or speed-of-approval metrics.
   - **Reasoning:** The design question is about comprehension. The laugh belongs to the Beg screen, not this moment.
   - **Confidence:** **[confident]**
4. **Number of layouts to compare**
   - **Decision:** Three (A wallet row, B hero swap, C split clock), with a recommendation for A.
   - **Alternatives:** Two options, or deferring the comparison entirely to ideating-in-forma.
   - **Reasoning:** The run asks to "compare layouts for that moment". A light comparison in the brief gives ideation a sharp starting point without doing its job for it.
   - **Confidence:** **[review]**
5. **Simultaneous-approval loser experience**
   - **Decision:** Flagged as in scope. The loser sees honest "already covered" copy rather than a false receipt.
   - **Alternatives:** Hide the race and show the same receipt to both approvers.
   - **Reasoning:** "Simultaneous approvals credit once" is an explicit rule. A false receipt would mislead an approver about what happened.
   - **Confidence:** **[review]**
6. **Emergency vs. gifted minutes**
   - **Decision:** Treated as possibly sharing the personal-minutes slot, flagged for distinguishability.
   - **Alternatives:** Keep emergency minutes as an entirely separate meter.
   - **Reasoning:** Both are personal and both are 10 min, so confusion is likely. The input doesn't specify.
   - **Confidence:** **[review]**
