# Approaches: the "Maya got 10 min, room still at zero" moment

All three approaches share the resolved baseline below: the room's 0:00 stays the hero number on every phone (option B's hero swap is rejected), Eli's receipt waits for the host to confirm, and the race loser gets honest "already covered" copy. They differ in **where the event lives**, meaning which object carries "Maya got 10 min" and how each role meets it.

| # | Slug | Core interaction model | Prioritizes | Trades away |
|---|------|------------------------|-------------|-------------|
| 1 | `wallet-under-the-clock` | A **persistent personal layer** stacks under the shared clock. The approval is a state change in Maya's own "Your minutes" row, and others only see the human detail line. | One vertical glance teaches room vs. personal. Minimal chrome for the 13 bystanders. | Maya's good news is second-placed. Others get the least information. |
| 2 | `beg-card-becomes-receipt` | The **beg card itself is the object that resolves**. The same card (photo, excuse, button) transforms in place into a shared receipt on all three phones. The Room clock is never touched because the event never visits it. | The cause and the effect sit in one object. It is identical on every phone and continues the comedy. Eli's "10 min" really does travel into the receipt. | Personal balance lives on a card rather than a stable place. The card must persist and then get out of the way. |
| 3 | `room-roster` | A **shared roster of member chips** under the clock shows who is unlocked. The approval flips Maya's chip from locked to "10 min" on every phone, and her own chip is enlarged on her phone. | "Who has time and who doesn't" is explicit to everyone. It is a social signal and is screenshot-honest. | It adds a persistent row for up to 14 people (tight on an SE at AX sizes). It expands the given one-detail-line anatomy. |

**Recommended:** `wallet-under-the-clock` for v1 (closest to the given Room anatomy and the brief's instinct). `beg-card-becomes-receipt` is the strongest alternative if testing shows Maya misses her grant. **[review]**

Each approach's concept direction is in `{slug}/concept.md`.

**Trimmed (all approaches):** activity feed, push notifications to bystanders, reactions or thank-you replies to Eli, per-app minute splitting, an "undo approval" option, and a gift-history screen. None of these are implied by the brief.

---

## Auto-resolved decisions

1. **Hero number on Maya's Room (open question 1)**
   - **Decision:** The room's 0:00 stays the hero on every phone in every approach. Personal minutes are always a separately labeled secondary figure.
   - **Alternatives:** B hero swap ("Your time" becomes the hero while personal > 0), or C split equal-weight clocks.
   - **Reasoning:** The brief's core rule is the same number in the same place on every phone. A hero swap breaks screenshot and over-the-shoulder honesty. Split clocks fail at AX sizes on an SE. Varying this would create chrome variants, not different interaction models, so the approaches vary in where the event lives instead.
   - **Confidence:** **[confident]**

2. **Does personal balance drain only inside TikTok/Instagram, and is it shown live? (open question 2)**
   - **Decision:** Yes, it drains only while a shielded app is in the foreground (via the DeviceActivity threshold). Borrowed Time shows the balance as last known, refreshed on foreground, with no live ticking on the Room, since it isn't draining while she's looking at the Room. After returning from an app, the figure animates down once from the old to the new value (a crossfade under Reduce Motion).
   - **Alternatives:** Always draining once granted, like a timer, or a live ticking figure.
   - **Reasoning:** The brief says personal minutes "work across both apps", like a wallet rather than a timer. A live tick on a screen where nothing drains would imply false loss. A wallet that only decreases when spent also reinforces the difference from the room clock, which drains in parallel.
   - **Confidence:** **[review]**. This depends on Screen Time API granularity, and the engineering team should confirm.

3. **Are other members notified? (open question 3)**
   - **Decision:** No push or local notification to bystanders. They learn about it in-app only (the detail line, card, or roster depending on the approach). Maya gets a best-effort local notification ("Eli gave you 10 min") only if her app is running in the background when the host relays the grant. Otherwise she sees it on next open.
   - **Alternatives:** Notify everyone; notify no one, including Maya; or an in-app feed.
   - **Reasoning:** Local-Wi-Fi sync with the app closed is unreliable, so designing around guaranteed delivery would be dishonest. Bystander notifications are noise and don't fit the dry voice. Maya is the one person with a stake in being told.
   - **Confidence:** **[review]**

4. **Race-loser copy (open question 4)**
   - **Decision:** The loser's sheet resolves to a neutral (non-error) receipt: "Priya got there first." on line one and "Maya got 10 min." on line two, with no success haptic. It uses a light, neutral haptic and no red or warning glyph. VoiceOver reads it as: "Already covered. Priya got there first. Maya got 10 minutes."
   - **Alternatives:** A fake success shown to both approvers, or a generic "Request no longer open".
   - **Reasoning:** "Credit once" is a hard rule, so a false receipt lies. A generic message leaves Eli unsure whether Maya got the minutes at all. The honest version answers his actual worry (is Maya okay?) in two short lines.
   - **Confidence:** **[confident]**

5. **Pending state before host confirmation (open question 5)**
   - **Decision:** No optimistic receipt. After the tap, the button collapses into a "Sending…" state (label plus a spinner, still showing "10 min") until the host acks. The ack produces either a receipt or the race-loser result. If the host doesn't ack within about 4 seconds, the state reads "Waiting for [host name]'s phone…" with a Cancel option, and Eli cannot tap again.
   - **Alternatives:** An optimistic receipt with rollback, or blocking the whole screen until the ack.
   - **Reasoning:** Races make rollback a real path, and a receipt that un-happens is worse than a short wait. On local Wi-Fi the ack is usually under a second, so the cost is small. The "10 min travels into the receipt" transition simply starts at the ack instead of at the tap.
   - **Confidence:** **[confident]**

6. **Can begs stack? (open question 6)**
   - **Decision:** Maya can have only one open beg at a time. One approval closes it and grants 10. After that she may beg again (no daily cap in v1), and personal minutes add up (10 + 10 = 20:00). Every grant is 10, so there are no custom amounts.
   - **Alternatives:** One granted beg per person per day, or multiple concurrent begs.
   - **Reasoning:** One open beg makes "credit once" trivially well-defined and keeps the room uncluttered. Sequential stacking matches "one approval grants" without inventing a quota the brief doesn't state.
   - **Confidence:** **[review]**. A daily cap may be wanted for game balance.

7. **Where do the "app previews unlock" (open question 7)**
   - **Decision:** The previews are two small app tiles (TikTok and Instagram) attached to wherever Maya's personal minutes live, which differs by approach. The tiles stay on screen and flip from locked (lock glyph, dimmed) to open (full color, "Open" affordance). There is no separate confirmation sheet beyond Maya's one-time arrival moment.
   - **Alternatives:** A dedicated unlock confirmation sheet, or no previews at all.
   - **Reasoning:** The unlock must be legible as a static end state under Reduce Motion, so it has to be persistent UI rather than a transient animation.
   - **Confidence:** **[confident]**

8. **Gifted vs. emergency minutes**
   - **Decision:** There is one personal balance, with a source line under it listing where the minutes came from: "from Eli", "emergency", or "from Eli + emergency". VoiceOver reads the source. Emergency minutes never use a friend's name or photo.
   - **Alternatives:** Separate meters per source.
   - **Reasoning:** Both are spendable the same way, so separate meters would add weight on an SE. A source line removes the confusion cheaply.
   - **Confidence:** **[review]**

9. **Midnight expiry**
   - **Decision:** The personal balance shows "until midnight" in its caption only when midnight (host time) is less than 60 minutes away, or when the balance is greater than the time left before midnight. Otherwise it is omitted.
   - **Alternatives:** Always show expiry, or never show it.
   - **Reasoning:** Expiry only matters when it bites. Always showing it adds a third number to an already two-number screen.
   - **Confidence:** **[review]**

10. **Single-phone demo**
    - **Decision:** The Demo Controls sheet gains a "View as" segmented control (Maya / Eli / Priya) and a "Run approval" action that plays the moment from the selected perspective, plus "Run race (Eli loses)". The view-as state is shown as a small persistent "Demo · viewing as Eli" capsule so a one-phone viewer never mistakes roles.
    - **Alternatives:** Split-screen with all three views, or a scripted auto-play tour.
    - **Reasoning:** The brief says the views can't share the screen. Explicit perspective switching makes the "three readings of one event" the point of the demo.
    - **Confidence:** **[confident]**

11. **Approach selection**
    - **Decision:** Wrote concept directions for all three as instructed, and recommended `wallet-under-the-clock`.
    - **Alternatives:** Recommend `beg-card-becomes-receipt` (stronger payoff and cause-effect link) or `room-roster` (most explicit to bystanders).
    - **Reasoning:** The wallet is closest to the given Room anatomy and the brief's instinct, and it adds the least chrome for the 13 bystanders and on an SE at AX sizes. The other two are real competitors with different bets, which is why they are kept.
    - **Confidence:** **[review]**
