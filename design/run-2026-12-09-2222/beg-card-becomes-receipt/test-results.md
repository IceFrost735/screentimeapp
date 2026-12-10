# Test Results v1
**Tested against:** wireframes v1

## Personas (from `../personas.md`)
- **Maya (requester).** 17, iPhone 13 mini, default text size. Glances at the screen between soldering steps. Risk: sees the room clock at 0:00 and assumes the approval failed.
- **Eli (approver).** 18, iPhone 15, dark mode, impatient. Risks: double-taps, isn't sure his tap went through, thinks he refilled the room.
- **Priya (bystander / late approver).** 17, iPhone SE 3rd gen, accessibility text size, Reduce Motion, sometimes VoiceOver. Risks: reads "10 min" as a room refill, or is confused when her approval "didn't count".

## Per-persona views tested (adaptive card)
The beg card reads differently depending on who is looking, so each persona was walked through their own variant:
- **Maya:** S5 (pending) → S2 (receipt plus wallet) → S7 (capsule).
- **Eli:** S1 → S4 (Sending…) → the S3 Eli variant ("Approved by you · Room still 0:00"). This variant is annotated only, not drawn.
- **Priya:** S3 (stamp plus her own pending beg) at SE accessibility size, S6 (race loser), and S8 (late arrival).
- **Untested personalization:** S11 specifies the SE/accessibility reflow only for Maya's S2. Priya's S3 at accessibility size isn't specified anywhere, so that walkthrough used the most likely reflow (clock compressed, card at full height).

## Action items

### New findings
- **AI-1.** The receipt pin is a ~60 s wall-clock timer, so Maya can miss her own receipt entirely. It should stay pinned on her phone until she has actually seen it. *(structure)*
  - *Evidence:* Maya (glances between soldering steps) puts the phone down, and Eli approves 2 minutes later. When she looks back, the card has already collapsed. She sees a big 0:00 and a small "You · 10:00 · from Eli" capsule, which is exactly the "approval failed?" risk the concept was meant to remove. No notification is specified to bring her back sooner.
- **AI-2.** At SE accessibility size, Maya's stamped receipt on Priya's phone pushes Priya's own pending beg below the fold. That breaks the concept's claim that a bystander can see her own beg is still open. *(structure)*
  - *Evidence:* Priya (accessibility text size, SE) sees the clock, then a tall card with a thumbnail, an excuse line, and a two-line stamp. Her "Your request · waiting" card is off-screen, and she asks whether her beg was cancelled or merged.
- **AI-3.** The "TikTok Open" and "Instagram Open" tiles read as status labels, not as buttons. Maya can't tell whether she's supposed to tap them or just leave the app. *(content)*
  - *Evidence:* Maya (wants "can I open Instagram now?" answered in one look) understands it's allowed but hesitates over whether tapping the tile launches Instagram. She'd rather it said "Open Instagram ›".
- **AI-4.** Eli's caption answers "did I refill the room?" but not "did this cost me anything?". *(content)*
  - *Evidence:* Eli (wants proof he didn't give away his own time) reads "Approved by you · Room still 0:00". He's locked out too, so his own balance is invisible, and he still wonders whether the 10 came out of something of his. Adding "Didn't use your time" to the caption would close this.
- **AI-5.** VoiceOver is specified only for Maya's announcement and the card's label. The approver and the race loser get no announcement when their tap resolves. *(structure)*
  - *Evidence:* Priya (occasional VoiceOver) taps Give Maya 10 min, hears "Sending…", and then nothing, because focus stays on a card whose label changed silently. "Eli got there first" is never read out to her.
  - *Evidence:* Eli's S4 timeout ("Couldn't reach the host") also has no announcement.
- **AI-6.** After the card collapses, the "You · 10:00" capsule sits directly under the big 0:00. On a glance it can read as a second figure for the room, the same misread option B had. *(structure)*
  - *Evidence:* Maya (one-look glancer) sees "0:00" and, right under it, "10:00" and briefly reads it as "the room has 10 now?". She has to read the word "You" to sort it out. That's a smaller misread than option B's, but it is the same kind of problem.
- **AI-7.** The Emergency 10 button sits directly under Maya's fresh wallet on S2. It suggests she still has to do something, and invites her to spend her emergency minutes by accident. *(structure)*
  - *Evidence:* Maya (wants to know in one look whether she's done) sees "Emergency 10 · 1 left" right under her open tiles and wonders whether she needs it to unlock. While her balance is above zero, the button should be hidden or moved behind the "⋯" menu.
- **AI-8.** The receipt has no defined home if Maya is on the beg screen, not the Room, when approval lands. The brief says she may be on either. *(structure)*
  - *Evidence:* Maya (staked the robot photo, has the beg detail open) isn't on the Room, so the card that transforms in place isn't what she's looking at. The beg screen needs to stamp too, or route her to the Room.

## What works
- **Same card, stamped.** Maya on the Room reads "✓ Eli gave you 10 min" inside the robot card she has been watching. She doesn't re-open the beg screen, and she connects cause and effect right away.
- **Clock untouched above the receipt.** Eli sees "Room still 0:00" in the caption and the unchanged 0:00 directly above the stamp. The refill misread didn't happen.
- **Name-first stamp for bystanders.** Priya reads "✓ Maya got 10 min · approved by Eli" next to Maya's thumbnail and describes it as "Maya's thing got approved". "10 min" stays attached to Maya and never floats free as a room figure.
- **Ack-gated "Sending…".** Eli (impatient) can't double-tap: the button disables right away, and the stamp only appears once the host has confirmed it.
- **Honest race loser.** With Reduce Motion, Priya sees the same stamp everyone else sees, plus "Eli got there first." It isn't alarming and doesn't give a fake success.
- **The late-arrival detail line.** For Priya opening the app later (S8), "Eli gave Maya 10 min · 3 min ago" plus 0:00 is enough. No chrome is needed.

## Consensus issues
1. **The receipt disappears on a timer, not when it's been seen.** Maya misses her own receipt (AI-1). After that, the capsule fallback (AI-6) is weaker than a labeled wallet row. For Priya arriving late, the card is already gone, which is fine for her, but it confirms that the concept's whole teaching moment lasts only as long as the pin.
   - ***Fix now:*** this is the concept's own named risk, and it shows up in the most likely real scenario: a requester who isn't watching her phone.
2. **Card height crowds out everything else on small, large-text screens.** Priya's own beg drops below the fold (AI-2), and Maya's tiles fall below the fold at accessibility sizes (S11 already allows that).
   - ***Fix now:*** on phones other than Maya's, the resolved card should collapse to a one-row stamp (no excuse line, 28 pt thumbnail) right away. The full receipt is only needed on Maya's phone.
3. **Resolution isn't announced to the person who acted.** Eli's timeout and Priya's race loss resolve silently under VoiceOver (AI-5).
   - ***Fix now:*** this is a small copy and spec addition, and the brief makes VoiceOver parity a requirement.
4. **Personal-action chrome competes with the receipt.** The Emergency button under the wallet (AI-7) and the capsule sitting right under the clock (AI-6) both make "you're done, and this is yours" less clear.
   - ***Defer:*** this resolves with the AI-1 fix plus a placement pass in round 2.

## Highest-leverage fix
**Pin Maya's receipt until it has been seen on her phone, and pin it only briefly everywhere else.**
- On Maya's phone, the receipt-as-wallet (S2) stays until the app is in the foreground, the card has been on screen for at least 3 s, and then either she dismisses it or 60 s pass. That removes the "0:00, did it fail?" moment for the requester who glances, which is the concept's biggest risk.
- On everyone else's phones, the stamp shows at one-row height and collapses on the existing timer. That keeps noise low for 13 people and stops it pushing a bystander's own beg off-screen at accessibility sizes.
- The capsule then only has to be a reminder, not the main place she learns the news, so AI-6 matters less.

**Readiness:** The structure is sound and the core interaction reads correctly for all three roles while the card is visible. It isn't ready for hi-fi until the pin rule (AI-1) and the bystander card height (AI-2) are fixed. Next step: one wireframe round on AI-1, AI-2, AI-5 and AI-7, then hydrate S4, S6, S7 and S11.

**Key bet:** *Cause and effect in one object beats a fixed layout position.*
- **Validated while the card is visible.** Bystanders read it as "Maya's thing got approved", and Maya doesn't re-open the beg screen.
- **Contradicted for the requester who isn't watching**, and that's the typical case. With the timed pin, she often meets only the demoted capsule, and the fixed wallet row from `wallet-under-the-clock` would have taught more. The bet holds only if the pin is tied to when Maya actually sees the card.

## Adoption
- **Maya:** Hesitant. Today she'd text a friend and wait for "ok". The stamped card beats that when she's looking, but if she returns to just a capsule she'd text Eli "did it work?" anyway.
- **Eli:** Adopts. Tap, "Sending…", "Maya got 10 min · Room still 0:00" is faster and clearer than replying in a group chat. Only the "did it cost me" question is left (AI-4).
- **Priya:** Hesitant. The stamp and race-loser copy are clear, but at accessibility size her own beg disappears below the fold and VoiceOver goes quiet after she taps, so she ends up checking manually.
