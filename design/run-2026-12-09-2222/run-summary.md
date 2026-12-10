# Run summary — Borrowed Time, the "Maya got 10 min, room stays 0:00" moment

Design question: when Maya gets ten more minutes but the room stays at zero, how do Maya, the approving friend (Eli) and everyone else (Priya) immediately understand what happened?

## Approach comparison

| Approach | One line | Tested | Structural difference |
|---|---|---|---|
| `wallet-under-the-clock` | Room 0:00 is the hero on every phone; a "Your minutes" row under it fills only for whoever has minutes. | 3 key screens, 11 stubs | Position teaches: room above, me below. Eli gets a receipt inside the beg sheet. |
| `beg-card-becomes-receipt` | Maya's beg card stamps itself "Maya got 10 min" on every phone, then collapses to a capsule. | 3 key screens, 11 stubs | Cause and result are the same object; the clock never moves. |
| `room-roster` | A strip of member chips (locked / asking / has time) under the clock; Maya's chip flips to "10". | 3 key screens, 10 stubs | Public, per-person minutes; everyone can answer "who can open TikTok?" |

## Key bets

- **Wallet** — "position does the teaching": *validated in-app*. All three personas read "room still empty, Maya has minutes". Most of the work is done by the detail line directly under the clock ("Eli gave Maya 10 min"). Arrival card *failed*: redundant and below the fold at AX sizes on SE.
- **Receipt** — "the card is the explanation": *validated while visible*, *failed* when Maya isn't watching (60 s collapse leaves a big 0:00 and a tiny capsule → "did it fail?").
- **Roster** — "public per-person minutes stop misreads": *validated at default size*, *untested* at AX sizes where the strip must fold; *failed* for emergency minutes (looks like a bail-out).

Cross-cutting findings, all three: receipt must wait for the host (no take-backs); race loser needs honest copy that names the winner; VoiceOver must announce results to whoever tapped; tiles must say "Blocked"/"Open" in words; Emergency must not sit next to fresh minutes.

## Recommendation — build `wallet-under-the-clock`, with three borrowings

1. **Room clock is the only hero, identical on every phone.** "Room time left", one big monospaced 0:00, slim 4-hour track. Never swaps to personal time.
2. **Detail line under the clock, with relative time** ("Eli gave Maya 10 min · just now") — the strongest teacher in testing (wallet AI-6).
3. **Wallet row = arrival card (merged).** On Maya's phone the "Your minutes" row itself carries the news: "Eli gave you 10 min" + 10:00 + "Yours only · until midnight", pinned with a "Got it" until she has actually seen it (borrowed from receipt AI-1; fixes wallet AI-3 below-the-fold). Collapsed (not shown) for people with no minutes.
4. **App previews in words.** Two tiles, "TikTok · Blocked" / "Instagram · Open", glyph + word, never color alone (wallet AI-2, roster AI-7). Tapping opens the "Block preview".
5. **Eli's receipt lives in the beg sheet** and waits for host confirmation: button → "Sending…" (disabled) → the "10 min" settles into "Maya got 10 min", with "Room still 0:00 · Didn't cost you anything" (wallet + roster cost line). Success haptic + VoiceOver announcement.
6. **Race loser**: "Eli got there first. Maya got 10 min." No success haptic, announced.
7. **Primary action follows context** (roster AI-3): someone else asking → "See Maya's beg"; I'm blocked → "Ask for time"; my beg is out → "Waiting for a yes" status. Emergency appears only when I'm blocked and still have today's emergency, never beside fresh minutes (receipt AI-7, wallet AI-7).
8. **Source line** separates gifted vs emergency ("from Eli" / "emergency") without a roster.

Reduce Motion: every transition becomes a crossfade to the same end state; the words ("Maya got 10 min", "Room still 0:00") carry the meaning.

## Decision trail

| Phase | Decision | Alternatives | Reasoning | Tag |
|---|---|---|---|---|
| Frame | Frame the brief around the one approval moment | Whole-app brief | The user's single design question | [confident] |
| Frame | Bystanders learn via detail line only | Push notification to all | Avoid noise for 15 people | [review] |
| Frame | Success = each role states who/how many/room still 0 at a glance, incl. RM/VO/AX on SE | — | From brief | [confident] |
| Ideate | Reject "big number swaps to Your time" | Keep as 4th approach | Same position must mean the same thing on every phone | [confident] |
| Ideate | Eli's receipt waits for host confirmation | Optimistic receipt | No take-backs; LAN is fast | [confident] |
| Ideate | Race loser names the winner | Generic error | Honest, non-alarming | [confident] |
| Ideate | Personal minutes tick only while in TikTok/IG; room shows last balance | Live countdown | Depends on Screen Time; prototype is manual | [review] |
| Ideate | One open beg per person at a time; minutes stack after approval | Unlimited begs | Keeps the room readable | [review] |
| Ideate | Gifted + emergency share one balance with a source line | Separate balances | Simpler wallet | [review] |
| Wireframe (wallet) | Arrival card below wallet row | Above clock | Keep clock first | [review] → superseded: merged into wallet row |
| Wireframe (receipt) | Card collapses after ~60 s | Pin until seen | — | [review] → failed in test |
| Wireframe (roster) | Chips sorted once, never live re-sort | Live sort | Avoid jumping | [review] |
| Wireframe (roster) | Cost line on Eli's beg sheet | No caption | Eli's fear: "did I give my own time?" | [review] → adopted |
| Summary | Build wallet + merged arrival + context primary action + word tiles | Roster hybrid | Best tested; smallest surface; scales to 15 | [review] |

## Items for review

- [ ] No notification to bystanders; Maya's out-of-app notification deferred (local network only works while apps are open).
- [ ] One open beg per person at a time.
- [ ] Gifted and emergency minutes share one balance with a source line.
- [ ] Wallet row doubles as the arrival card, pinned until "Got it".
- [ ] Prototype personal minutes only change when usage is reported (no live countdown).

## Action items (carried into implementation)

- Specify out-of-app delivery for Maya (local notification) — deferred: requires background networking; listed in README "Path to release".
- Eli swipes the sheet away during "Sending…": the result still lands in the detail line; failures surface as an alert on the room.
- VoiceOver announcements for approve success, race loss and timeout — implemented.
- Verify AX5 on iPhone SE: clock scales down via `minimumScaleFactor` and wallet stacks vertically — **needs device/simulator check on the Mac**.
