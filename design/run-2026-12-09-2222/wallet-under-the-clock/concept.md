# Concept: Wallet under the clock

Slug: `wallet-under-the-clock`. **Recommended.**

## Concept direction

We're going with a persistent personal wallet row under the shared clock because the room-vs-personal split is the model every member has to learn. The approval is the first time the two diverge, and the cheapest way to teach that is to keep the room number frozen in its usual place while something visibly changes directly beneath it, and only for Maya.

The core interaction is a vertical stack that is identical in structure on every phone. From top to bottom:

1. Room name.
2. "Room time left" with the monospaced **0:00** and an empty 4h track. These never change during this moment.
3. The human detail line ("Eli gave Maya 10 min").
4. A **"Your minutes"** row with the personal balance, its source line, and the two app tiles.

On phones with 0 personal minutes, the row collapses to a single quiet line ("Your minutes · 0:00"), with the tiles locked and the primary action ("Ask for time") beneath it. The approval moment is just this row changing state on Maya's phone, plus one dismissible arrival card. Everyone else sees only the detail line change.

The key bet is that **position does the teaching**. If the shared number never moves and personal minutes always appear in their own labeled row below it, users will read "room still empty, but I'm not" in one top-to-bottom glance, without needing a payoff moment big enough to compete with the clock.

We'll know this works if, after the moment, all three roles can answer "how much time does the room have?" and "who got minutes?" correctly from a screenshot of their own phone in under five seconds, including at AX3 on an SE and with VoiceOver.

The biggest risk is that **Maya's good news feels second-place**. She glances at the big 0:00, thinks the approval failed, and misses the row below. The arrival card mitigates this, but if she has dismissed it or arrives via a notification, the row alone has to carry the news.

## Per-role end states (static, so these survive Reduce Motion)

- **Maya (requester).**
  - A one-time **arrival card** appears in place of her pending-beg card (same position, so no new surface): her robot thumbnail, "Eli gave you 10 min", and a "Done" control.
  - Below it, the wallet row reads "Your minutes **10:00**" (the second-largest type on the screen, monospaced, accent color), with "from Eli" as the source line and TikTok and Instagram tiles that are now open.
  - Room 0:00 is unchanged above. The detail line reads "Eli gave you 10 min" (second person on her phone).
  - After "Done", the card goes away and the wallet row remains.
- **Eli (approver).**
  - The beg sheet resolves in place. The "Give Maya 10 min" button collapses to "Sending…", then on host ack the "10 min" label settles into a receipt row: "**Maya got 10 min**" with a caption, "Room still 0:00. Didn't cost you anything."
  - A success haptic fires. The sheet auto-dismisses after about 2 seconds or on tap.
  - Underneath, the Room shows 0:00 and the detail line "You gave Maya 10 min". His own wallet row is unchanged (0:00, tiles locked), which is the point.
- **Race loser (Priya).** The same sheet position shows a neutral result: "Priya got there first." / "Maya got 10 min." No success haptic, and the sheet dismisses on tap.
- **Everyone else.** Nothing interrupts them. If they are on the Room, the detail line crossfades to "Eli gave Maya 10 min". The clock, track and their own wallet row don't move. No notification.

## Transition notes

- The room clock and track have **no animation of any kind** during the moment. That stillness is part of the message.
- Maya's wallet figure counts up 0:00 → 10:00 (about 0.6 s) while the tiles flip locked → open, staggered. Under Reduce Motion, both crossfade to the end state.
- Eli's "10 min" travels from the button into the receipt row with a restrained spring. Under Reduce Motion, it crossfades.
- **VoiceOver:**
  - On Maya's phone the post announcement is: "Eli gave you 10 minutes. TikTok and Instagram are open for you. Room time is still zero."
  - On Eli's phone: "Maya got 10 minutes. Room time is still zero."
  - Bystanders get no announcement. The detail line is read on next focus.

## Tensions (resolved)

- **Payoff vs. hierarchy.** Maya deserves a moment, but the hero must stay the room. *Resolved:* the payoff is a one-time arrival card occupying the pending-beg slot, not a hero change, and the wallet figure gets the second-largest type size plus the accent color.
- **Wallet row weight for people with zero.** Thirteen members permanently carry a row that says 0:00. *Resolved:* at zero, the row collapses to one quiet line, and only expands when a balance exists. This also means the expansion is a visible signal on Maya's phone.
- **SE at AX sizes.** Two monospaced figures plus tiles is a lot. *Resolved:* at AX sizes the tiles drop to icon-only with labels kept in accessibility labels, the track hides behind the clock, and the arrival card truncates the excuse (photo plus the headline only).
- **Detail line pronouns.** "Eli gave Maya 10 min" reads oddly on Maya's and Eli's phones. *Resolved:* the line is perspective-aware ("Eli gave you…" / "You gave Maya…" / "Eli gave Maya…"). The words differ but the fact is the same.

## Demo

Use the Demo Controls "View as" switch with Run approval. The "Demo · viewing as …" capsule sits above the room name.

## Trimmed

- A thank-you button for Eli.
- A per-member list of who holds minutes (that belongs to `room-roster`).
- A live-ticking wallet.
- Gift history.
