# Concept: Room roster

Slug: `room-roster`.

## Concept direction

We're going with a shared member roster under the clock because the hardest reader in this moment is "everyone else", and a single detail line is easy to miss or misread as a room event. If the Room always shows *who* is unlocked, the approval becomes a visible fact about one person rather than about the room. That fact is identical on every phone, so a screenshot from any member tells the truth.

The core interaction is a **roster strip of member chips** (avatar plus status) directly under the clock and track. Each chip has one of three states:

- **Locked:** greyed, with a small lock.
- **Asking:** accent outline, with a tap that opens the beg.
- **Has time:** filled, with a monospaced personal figure, e.g. "10".

The approval moment is a single chip, Maya's, flipping from Asking to Has time on every phone at once, with the detail line naming who gave it. On Maya's own phone, her chip is pulled out of the strip and shown first, enlarged as "You · 10:00" with the two app tiles attached. That is the only per-phone difference.

The key bet is that **making personal minutes public and per-person is what stops misreads**. Seeing "the room is 0:00, Maya has 10, I have nothing" as three adjacent facts prevents both "did the clock come back?" and Maya's "maybe my friends got some too". The social visibility also suits the group-chat tone: everyone can see who's been bailed out.

We'll know this works if bystanders, asked "who can open TikTok right now?", answer correctly from the Room without opening anything, and if Maya never spends her minutes believing others were also granted.

The biggest risk is **density and scale**. Fourteen chips plus a clock on an SE at AX sizes won't fit as one strip, and the roster adds persistent chrome that the given Room anatomy didn't include. It could also feel like surveillance ("everyone sees my balance") rather than banter.

## Per-role end states (static)

- **Maya.**
  - Her own chip leads the strip, enlarged: "You · **10:00** · from Eli", with TikTok and Instagram tiles that are open.
  - The rest of the strip shows four locked chips.
  - Room 0:00 and the empty track are above.
  - The detail line reads "Eli gave you 10 min".
  - On first arrival, her chip gets a single accent pulse (static highlight ring under Reduce Motion) that clears after she views it.
- **Eli.**
  - The beg sheet's button goes to "Sending…" and then the "10 min" label flies into the receipt: "**Maya got 10 min**".
  - On dismiss, the Room shows Maya's chip filled with "10" and his own chip still locked, which is the "cost you nothing, didn't top up the room" proof without needing a caption.
- **Race loser.** "Priya got there first." / "Maya got 10 min." The roster underneath shows the same filled Maya chip, which corroborates the message.
- **Everyone else.** Maya's chip flips from Asking to Has time and the detail line reads "Eli gave Maya 10 min". The clock and their own chip are unchanged. No notification.

## Transition notes

- Chip flip: the outline fills and the "10" counts in. Room clock and track are static.
- Under Reduce Motion: a crossfade on the one chip only.
- **VoiceOver:**
  - Each chip's label is "Maya, 10 personal minutes" / "Priya, locked" / "Sam, asking for time".
  - The strip is a single accessibility container with a summary label: "1 of 5 members has time."
  - The announcement on Maya's phone matches the other concepts.

## Tensions (resolved)

- **Scale (up to 14 members).** *Resolved:* the strip shows your own chip, anyone asking, and anyone with time first, and folds the remaining locked members into a "+9 locked" chip. At AX sizes, the strip becomes a two-line summary ("Maya has 10 min · 9 locked") that opens a full roster sheet.
- **Privacy of balances.** *Resolved:* others see only the rounded minutes ("10"), never the source or any emergency use, and the source line ("from Eli") is shown only on Maya's own chip. Whether emergency use should be visible to others at all is still **[review]**.
- **Extending the given anatomy.** The given Room has one detail line and no roster. *Resolved:* the detail line stays and the roster is additive. This is the main reason this approach isn't recommended for v1.
- **Two numbers reading as one.** A "10" in a chip next to a "0:00" hero could be summed by the eye. *Resolved:* chips use the person's figure in a small type size, always attached to an avatar, never in clock format, and never on the same baseline as the hero.

## Demo

The seeded 5-person room fits without folding, so "View as" plus "Run approval" shows the chip flip clearly from any perspective.

## Trimmed

- Tapping a chip to see someone's usage history.
- Leaderboards or "most generous" stats.
- Per-member notifications.
