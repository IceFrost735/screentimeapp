# Concept: The beg card becomes the receipt

Slug: `beg-card-becomes-receipt`.

## Concept direction

We're going with the beg card as the single carrier of the event because, for all three people, the approval is about a specific request: this robot photo and this excuse. The card already exists on every phone that's looking. If the card that asked is the same card that answers, nobody has to connect a number change elsewhere on screen back to its cause, and the room clock is never implicated because the event never touches it.

The core interaction is **one shared object with three readings**. Maya's beg appears as a card in the Room's action area on every member's phone (photo, excuse, "Give Maya 10 min"; on Maya's own phone, "Waiting for a friend…"). When any member approves and the host confirms, the card **transforms in place on every phone** into a resolved receipt card. The photo shrinks to a thumbnail, the button is replaced by a stamped result row, and the card stays pinned for about a minute before collapsing into the Room's detail line.

Personal minutes are not a permanent Room row in this model. On Maya's phone, the receipt card *is* her wallet while it's open. It has a "Your minutes 10:00" footer with the two app tiles. When it collapses, her balance moves to a compact capsule under the clock ("You · 10:00 · from Eli") that taps open the tiles.

The key bet is that **cause and effect in one object beats a fixed layout position** for comprehension. People understand "my request was answered" faster than "a number in a row changed", and seeing the *same card* resolved on Eli's and others' phones makes the outcome feel shared and settled. This is especially true for bystanders holding their own pending beg, who see it isn't a refill but someone else's card being stamped.

We'll know this works if bystanders who glance at the Room during the minute after approval describe it as "Maya's thing got approved" and not "time came back", and if Maya never re-opens the beg screen to check whether the approval worked.

The biggest risk is that **the receipt is transient and the balance is demoted afterward**. Once the card collapses, Maya's minutes live in a small capsule with less teaching power than a labeled row. Any member arriving after the collapse sees only the detail line, which is the same as `wallet-under-the-clock` but without the stable wallet location.

## Per-role end states (static)

- **Maya.**
  - Her card's "Waiting for a friend…" footer is replaced by a stamped row: "**Eli gave you 10 min**".
  - Below it is a wallet footer, "Your minutes 10:00 · from Eli", with TikTok and Instagram tiles that are open.
  - Room 0:00 is above the card and unchanged.
  - After the pin period, or when she swipes the card away, a capsule under the clock reads "You · 10:00".
- **Eli.**
  - His "Give Maya 10 min" button collapses to "Sending…" and then, on host ack, the "10 min" label slides into the stamp: "**Maya got 10 min**".
  - The caption reads "Approved by you · Room still 0:00".
  - There is no sheet: the card lives on the Room, so the receipt sits directly under the unchanged clock, which makes "it didn't top up the room" self-evident.
- **Race loser.** The card resolves to the same stamp as everyone else's ("Maya got 10 min · approved by Priya"), with a small line above it: "Priya got there first." No success haptic.
- **Everyone else.** Their copy of Maya's card stamps "Maya got 10 min · approved by Eli" and the button disappears. If they hold their own pending beg, it stays in place below, untouched, which shows that theirs is still open. After about a minute, Maya's card collapses and the detail line reads "Eli gave Maya 10 min".

## Transition notes

- The stamp is the signature motion: the button's "10 min" travels to the stamp row on the approver's phone, and on other phones the stamp fades in. The room clock is static throughout.
- Under Reduce Motion: a crossfade from button to stamp. The stamp text carries all of the meaning.
- **VoiceOver:**
  - The card's label updates to "Maya's request. Approved by Eli. Maya got 10 minutes."
  - On Maya's phone there is an announcement: "Eli gave you 10 minutes. TikTok and Instagram are open for you. Room time is still zero."

## Tensions (resolved)

- **Shared object vs. personal balance.** If the card is the wallet, where does the balance go after it collapses? *Resolved:* a compact "You · 10:00" capsule directly under the clock, present only while the balance is above zero. It is a secondary home, accepted as the cost of this model.
- **Pinned card vs. noise for 13 people.** A stamped card on every phone could become feed-like with many begs. *Resolved:* only one open beg per person, a resolved card pins for about a minute and then collapses, and at most one resolved card shows at a time (newest wins).
- **Card on the Room vs. a beg sheet.** This model needs begs to appear inline on the Room, not only in a sheet. *Resolved:* the most relevant pending beg occupies the action slot (meeting the "most relevant action easiest to reach" rule). Others are reachable via "2 more asking".
- **SE at AX sizes.** A photo card is tall. *Resolved:* once resolved, the photo shrinks to a 44 pt thumbnail and the excuse truncates to one line, so the stamp row and the wallet footer stay above the fold.

## Demo

"View as" plus "Run approval" stamps the seeded robot card from the chosen perspective. This model demos especially well because the same card is visible from all three views.

## Trimmed

- Reactions on the stamped card.
- Comment threads.
- Keeping resolved cards in a history list.
