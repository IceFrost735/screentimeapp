# Wireframes v1

**Concept:** The beg card becomes the receipt (`beg-card-becomes-receipt`). One shared card with three readings: it asks on every phone, then is stamped in place on every phone. The room clock above it never moves.

**Scope:** First pass. Key screens: 3. Everything else is a stub. Mobile, narrow tier, drawn at iPhone 13 mini default text size. Seeded room "Robot Club": 5 members, bank 0:00.

**Why 3 key screens:** The concept *is* "same object, three readings." With only the pending card (S1), the transform can't be seen. With only one resolved reading, the bet can't be checked: Maya's receipt doubles as her wallet (S2), while everyone else's is a stamp with no wallet sitting next to a bystander's own open beg (S3). Eli's reading differs from S3 only in its caption, so it is annotated on S3 and not drawn separately.

---

## Screen 1: Room with a pending beg (Eli's view, before approval)
Eli opens the Room at 0:00 and finds Maya's beg in the action slot.

```
// Width: Narrow (~50 chars)
┌────────────────────────────────────────────────┐
│ ‹ Rooms        Robot Club           (5) ⋯      │ // 1: Room Header
│                                                │
│            Room time left                      │ // 2: Room Clock
│               ┌──────────┐                     │
│               │   0:00   │                     │
│               └──────────┘                     │
│  ░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░  0/4h │
│  Bank empty since 4:12 PM · resets midnight    │ // 3: Detail Line
│                                                │
│ ┌────────────────────────────────────────────┐ │
│ │ Maya is asking                   2 min ago │ │ // 4: Beg Card (pending)
│ │ ┌──────────────────────────────────────┐   │ │
│ │ │                                      │   │ │
│ │ │     [ photo: half-built robot,       │   │ │
│ │ │       wires everywhere ]             │   │ │
│ │ │                                      │   │ │
│ │ └──────────────────────────────────────┘   │ │
│ │ "The wiring tutorial is on Instagram and   │ │
│ │ I already plugged this thing in            │ │
│ │ backwards once."                           │ │
│ │                                            │ │
│ │ [*        Give Maya 10 min           *]    │ │ // primary; Maya's own phone shows
│ │                                            │ │ // "Waiting for a friend…" here, no button
│ └────────────────────────────────────────────┘ │
│  <2 more asking ›>                             │ // 5: More Begs link
│                                                │
│  [ Ask for time ]   [ Emergency 10 · 1 left ]  │ // 6: Personal Actions
└────────────────────────────────────────────────┘

```

- **Action slot rule:** the most relevant pending beg takes the slot. Priority: the newest beg you haven't acted on, excluding your own. The rest go behind "2 more asking".
- **Maya's copy of this card:** same photo and excuse. The button is replaced by a muted footer: "Waiting for a friend…". See stub S5.

---

## Screen 2: Receipt card (Maya's view, just approved)
Maya glances up from soldering. Her card has been stamped, and it now holds her minutes and her two open apps.

```
// Width: Narrow (~50 chars)
┌────────────────────────────────────────────────┐
│ ‹ Rooms        Robot Club           (5) ⋯      │
│                                                │
│            Room time left                      │ // 2: Room Clock
│               ┌──────────┐                     │
│               │   0:00   │                     │
│               └──────────┘                     │
│  ░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░  0/4h │
│  Eli gave Maya 10 min · just now               │ // 3: Detail Line
│                                                │
│ ┌────────────────────────────────────────────┐ │
│ │ ┌──────┐ Your request              now     │ │ // 7: Receipt Card (Maya)
│ │ │robot │ "The wiring tutorial is on In…"   │ │
│ │ └──────┘                                   │ │
│ ├────────────────────────────────────────────┤ │
│ │   ✓ Eli gave you 10 min                    │ │ // 8: Stamp Row
│ ├────────────────────────────────────────────┤ │
│ │ Your minutes                    10:00      │ │ // 9: Wallet Footer
│ │ from Eli · expires midnight                │ │ // replaces 'Waiting for a friend…'
│ │ ┌──────────────────┐ ┌──────────────────┐  │ │
│ │ │ TikTok      Open │ │ Instagram   Open │  │ │
│ │ └──────────────────┘ └──────────────────┘  │ │
│ │                         <Dismiss>          │ │ // swipe or tap collapses to capsule (S7)
│ └────────────────────────────────────────────┘ │
│  [ Emergency 10 · 1 left ]                     │ // 6 (no 'Ask' while a balance is open)
└────────────────────────────────────────────────┘

```

- **Transform:** the photo shrinks to a 44 pt thumbnail and the excuse truncates to one line. "Waiting for a friend…" is replaced by the stamp row and the wallet footer. The room clock and track do not animate.
- **Pin:** the card stays expanded for about 60 s, or until it is dismissed, then collapses to the capsule. See S7.
- **Haptic:** one success tap, on Maya's phone only.
- **VoiceOver announcement:** "Eli gave you 10 minutes. TikTok and Instagram are open for you. Room time is still zero."

---

## Screen 3: Receipt card (everyone else's view, with your own beg still open)
Priya is at 0:00 with her own beg pending. Maya's card stamps in above it. Her own card doesn't change.

```
// Width: Narrow (~50 chars)
┌────────────────────────────────────────────────┐
│ ‹ Rooms        Robot Club           (5) ⋯      │
│                                                │
│            Room time left                      │ // 2: Room Clock
│               ┌──────────┐                     │
│               │   0:00   │                     │
│               └──────────┘                     │
│  ░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░  0/4h │
│  Eli gave Maya 10 min · just now               │ // 3: Detail Line
│                                                │
│ ┌────────────────────────────────────────────┐ │
│ │ ┌──────┐ Maya's request            now     │ │ // 10: Receipt Card (others)
│ │ │robot │ "The wiring tutorial is on In…"   │ │
│ │ └──────┘                                   │ │
│ ├────────────────────────────────────────────┤ │
│ │   ✓ Maya got 10 min                        │ │ // 8: Stamp Row; fades in
│ │     approved by Eli                        │ │ // Eli sees: "Approved by you ·
│ │                                            │ │ // Room still 0:00"
│ └────────────────────────────────────────────┘ │
│                                                │
│  Your request · waiting                        │ // 11: Own Pending Beg
│ ┌────────────────────────────────────────────┐ │
│ │ ┌──────┐ "My bus is 40 min late and I      │ │ // Priya's own beg, untouched
│ │ │ bus  │  left my book at home."           │ │
│ │ └──────┘ Waiting for a friend…             │ │
│ └────────────────────────────────────────────┘ │
│  <1 more asking ›>                             │ // 5
└────────────────────────────────────────────────┘

```

- **No wallet footer** on anyone's phone except Maya's. The card carries cause and outcome only.
- **Eli's variant:** identical layout. Stamp: "✓ Maya got 10 min". Caption: "Approved by you · Room still 0:00". Motion: the button's "10 min" label travels into the stamp row. See S4 for the in-flight state before that.
- **Newest wins:** at most one resolved card shows at a time. If a second beg resolves, it replaces this one.
- **VoiceOver card label:** "Maya's request. Approved by Eli. Maya got 10 minutes."

---

## Stubs

> Stubs are placeholders for state variations and secondary flows. They are not full wireframes.

**S4 (stub): Eli, in flight (tapped, no host ack yet)**
Covers the latency window between Eli's tap and host confirmation.
- The button collapses to a disabled "Sending…" with a spinner. It can't be tapped again, which prevents a double-tap.
- On host ack, it becomes the S3 Eli variant (label travels into the stamp, success haptic).
- If there's no ack after about 8 s: the button returns with the line "Couldn't reach the host. Try again." No receipt is shown optimistically.

**S5 (stub): Maya, pending (her own beg, waiting)**
Maya's view before anyone approves.
- Same card as S1: full photo and excuse.
- In place of the button, a footer: "Waiting for a friend…" plus a "Sent 2 min ago" timestamp.
- Secondary: <Withdraw request>.
- Personal actions: only [ Emergency 10 · 1 left ]. "Ask for time" is hidden because only one open beg is allowed per person.

**S6 (stub): Race loser (Priya tapped a beat after Eli)**
Shows what the second approver sees.
- The card resolves to the same stamp as S3: "✓ Maya got 10 min · approved by Eli".
- A small line sits above the stamp: "Eli got there first."
- No success haptic. Her tap isn't counted, and nothing reads like an error.
- With Reduce Motion: crossfade from "Sending…" to the stamp.

**S7 (stub): After collapse (Maya's view)**
After about 60 s or a dismiss, Maya's balance moves to its secondary home.
- The card is gone. The action slot goes back to the next most relevant item, which may be empty.
- A capsule directly under the clock reads "You · 9:42 · from Eli". It ticks only while she's in TikTok or Instagram.
- Tapping the capsule opens a sheet with "Your minutes 9:42", the TikTok and Instagram tiles, "expires midnight", and a source line.
- The detail line reads "Eli gave Maya 10 min · 1 min ago".
- The capsule is hidden when her balance is 0.

**S8 (stub): After collapse (everyone else / late arrival)**
A member who opens the app after the pin window.
- Clock 0:00, empty track.
- The detail line is the only trace: "Eli gave Maya 10 min · 3 min ago".
- No card and no capsule. The action slot shows their own state (a pending beg, or [ Ask for time ]).

**S9 (stub): More begs ("2 more asking" sheet)**
A native sheet listing the other pending begs.
- Each row shows a thumbnail, name, one-line excuse, and [ Give {name} 10 min ].
- Tapping a row's button follows the same S4 → stamp flow inside the sheet. The stamp also appears on the Room card if that beg is currently in the slot.

**S10 (stub): Emergency vs. gifted minutes (Maya's wallet)**
Disambiguates the two personal sources when they're combined.
- If Maya also uses Emergency, the wallet footer or capsule sheet shows source lines: "from Eli 10:00" and "Emergency 10:00", with total "Your minutes 20:00".
- The capsule reads "You · 20:00".

**S11 (stub): SE 3rd gen at accessibility text size (S2 reflow)**
Keeps the stamp and wallet above the fold on the smallest phone.
- The clock block compresses: label and number stay, and the track hides.
- The card thumbnail stays 44 pt. The excuse is hidden, not truncated.
- The stamp row wraps to 2 lines. The wallet tiles stack vertically.
- Target: the stamp row and "Your minutes 10:00" are visible without scrolling. The tiles may sit below the fold.

**S12 (stub): Reduce Motion / VoiceOver**
Accessibility variants of the transform.
- All transforms become a 0.2 s crossfade to the same static end state.
- The VoiceOver strings are given under S2 and S3. Focus stays on the card, not the clock, when it is stamped.

**S13 (stub): Midnight expiry**
What happens to Maya's balance when the host resets at midnight.
- The capsule shows "expires 12:00 AM" once less than 30 min remain before midnight.
- At reset, the capsule disappears and the detail line reads "New day · room refilled 4:00".

**S14 (stub): Demo mode**
How the single-phone demo shows the moment.
- Demo Controls sheet: "View as (Maya | Eli | Priya)" plus [ Run approval ].
- Runs the stamp on the seeded robot card from the chosen perspective. Switching perspective shows the same card in its other readings.

---

## Auto-resolved decisions

1. **Key screen count and choice**
   - **Decision:** 3 key screens: S1 pending, S2 Maya's receipt, S3 the others' receipt with a pending beg of their own.
   - **Alternatives:** 2 key screens (pending plus Maya), with Eli and the bystander as stubs. Or 4, drawing Eli separately.
   - **Reasoning:** The bet is explicitly about how bystanders and Maya read the same object. Eli's reading differs only in caption, so it is an annotation.
   - **Confidence:** [confident]
2. **Width tier**
   - **Decision:** Narrow (~50) at 13 mini default text size. The SE/AX reflow is a stub.
   - **Alternatives:** Draw at SE AX size as the primary.
   - **Reasoning:** The conventions put mobile at narrow tier. AX reflow is a state variation, and states are stubs.
   - **Confidence:** [confident]
3. **Optimistic vs. ack-gated receipt for Eli**
   - **Decision:** Ack-gated. The disabled "Sending…" state prevents double-taps, and the stamp appears only on host ack.
   - **Alternatives:** An optimistic stamp with rollback.
   - **Reasoning:** The concept says "on host ack". A rollback of a receipt is worse than a short wait.
   - **Confidence:** [review]
4. **Race-loser copy**
   - **Decision:** "Eli got there first." above a normal stamp, with no haptic.
   - **Alternatives:** "Already covered" as a standalone toast.
   - **Reasoning:** The concept uses this wording. It's honest without being alarming.
   - **Confidence:** [confident]
5. **Personal actions row placement**
   - **Decision:** [ Ask for time ] and [ Emergency 10 ] sit below the action slot. "Ask" is hidden while you have an open beg or a balance.
   - **Alternatives:** Put them in a toolbar, or inside the card.
   - **Reasoning:** The concept doesn't place them. Putting them below the slot keeps the slot for the most relevant beg.
   - **Confidence:** [review]
6. **Capsule ticking**
   - **Decision:** The capsule drains only while Maya is in TikTok or Instagram, and shows its live value on return.
   - **Alternatives:** A live tick on the Room.
   - **Reasoning:** The brief leaves this open. Draining in-app only matches the "personal wallet across both apps" model.
   - **Confidence:** [review]
7. **Withdraw on pending beg**
   - **Decision:** Added <Withdraw request> to S5.
   - **Alternatives:** No withdraw option.
   - **Reasoning:** One open beg per person means Maya needs a way out of a stale request.
   - **Confidence:** [review]
