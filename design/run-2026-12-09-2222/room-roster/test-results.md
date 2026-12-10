# Test Results v1
**Tested against:** wireframes v1

## Personas
These are taken from `../personas.md` and were not regenerated.
- **Maya (requester).** She is on a 13 mini at default text size. She glances at her phone between soldering steps. Her risk is reading the room's 0:00 as "the approval failed".
- **Eli (approver).** He is on an iPhone 15 in dark mode and is impatient. His risks are tapping twice and thinking he refilled the room or gave away his own time.
- **Priya (bystander and late approver).** She is on an SE at accessibility text sizes, with Reduce Motion and occasional VoiceOver. Her risks are reading "10 min" as a room refill and being confused when her approval doesn't count.

## Adaptive screens
The Room is role-adaptive. Maya gets an enlarged own-chip card and app tiles. Everyone else gets the flat strip. Each persona was tested against their own view:
- **Maya:** Screen 2.
- **Eli:** Screen 3a, then 3b, then Screen 1 with his chip locked.
- **Priya:** Stub 8, since she uses AX sizes, not Screen 1. She also hits Stub 6 as the late approver.

**Untested personalization: Priya's real view is a stub.** Findings about her are therefore lower-fidelity, and the key bet's hardest reader has not been tested against a full wireframe.

- **Structure** findings: AI-1, AI-2, AI-3, AI-4.
- **Content** findings: AI-5, AI-6, AI-7.

---

## Action items

### New findings

- **AI-1.** The accessibility-size roster (Stub 8) is a stub, but it is the primary path for the reader the concept is built around. The bet ("public, per-person minutes stop misreads") depends on three facts sitting next to each other: room 0:00, Maya 10, me locked. At AX sizes the strip folds to "Maya has 10 min / You and 3 others locked ›", and nobody has checked whether those facts still sit next to each other under a hero 0:00 that takes most of the SE screen.
  - *Evidence:* Priya (AX sizes, SE) gets the hero clock and the track filling the first screen. In the stub, it's unclear whether the summary is above the fold. If it isn't, she sees only 0:00 plus "Eli gave Maya 10 min" below it, which is exactly the single-detail-line setup the concept was meant to replace.
- **AI-2.** There is no "covered" state for a beg opened after it was granted, and no defined tap behavior for a has-time chip. A late opener who isn't in a race has nowhere honest to land.
  - *Evidence:* Priya, the late approver, opens the app a minute after Eli. Maya's chip is now `▮ 10`. If she taps it to look at the robot photo, the wireframes don't say what she sees. Stub 6 covers only the simultaneous race.
  - *Evidence:* Maya's own "View your beg (Covered)" action implies a covered beg view that isn't specified.
- **AI-3.** The only way into a beg from the Room is tapping a small `asking›` chip. The primary action stays "Ask for time" even when a friend is asking, which goes against the brief's rule to put the most relevant action within easiest reach.
  - *Evidence:* Eli (impatient) opens the Room in Stub 4, sees the big "Ask for time" button and the detail line "Maya is asking for 10 min", and either taps the button by mistake or scans for a "see beg" control. The chevron on a 5-across chip is the smallest tap target on the screen.
- **AI-4.** The roster peek inside the receipt (13) is too cryptic to be useful. "Robot Club You ⊘ Maya ▮ 10 +3 ⊘" is a row of glyphs that Eli won't parse before tapping Done.
  - *Evidence:* Eli (impatient) reads "✓ Maya got 10 min" and hits Done. The peek adds density without being read. The proof that actually reaches him is the pre-commit cost line (10) and, after dismiss, his own `⊘` chip.
- **AI-5.** The summary copy "1 of 5 has time · nobody else unlocked" is ambiguous. "Nobody else" can be read relative to the viewer ("nobody besides me?") rather than relative to Maya.
  - *Evidence:* Priya, asking "can I scroll?", lands on "nobody else unlocked" and has to work out whether "else" includes her. A concrete line like "Only Maya can open apps · you're locked" answers both of her questions directly.
- **AI-6.** Making emergency use visible is a privacy risk the concept left at [review]. Under this roster, an emergency 10 shows as `▮ 10` to all 14 members, which reads the same as "someone bailed you out".
  - *Evidence:* Priya uses her own emergency minutes. Everyone sees her chip fill, assumes someone gave her time, and asks who. She either has to explain or stops using emergency minutes. This is the "surveillance, not banter" risk the concept named.
- **AI-7.** In dark mode, the three chip states depend on fill vs. outline vs. grey. The glyph and word cues (`⊘`, `asking›`, `▮ 10`) must hold up without color.
  - *Evidence:* Eli (dark mode) needs to tell the `asking›` outline from the greyed locked chips at a glance. The text label "asking" saves it in the wireframe, so it has to stay in the visual design and not be reduced to an outline color alone.

## What works

- **One chip changes, nothing else moves.** Under Reduce Motion, Priya's static end state is identical to the animated one: Maya `▮ 10`, You `⊘`, 0:00. The order freeze means the chip never jumps, so the meaning holds up without motion.
- **Maya's "you vs. room" split reads in one glance.** Maya sees 0:00 labeled "Room time left" and then, directly under it, a pulsing card: "You · 10:00 · from Eli" with "TikTok open / Instagram open". She doesn't take the 0:00 as a failure, because her figure is labeled "You" and comes with open tiles.
- **Locked chips answer "did my friends get some too?".** For Maya, the "Others" row (Sam asking, Eli, Priya and Jo locked) quietly prevents her assuming more minutes are coming. Nobody has to tell her.
- **No optimistic receipt plus "Sending…".** Eli's double tap does nothing, and he never sees a receipt that later rolls back.
- **The pre-commit cost line (10).** "Doesn't cost you or refill the room" settles Eli's main worry before he taps. The roster then confirms it after dismiss.
- **The race-loser copy.** "Eli got there first. / Maya got 10 min." plus "Nothing was used" lets Priya see what happened, and the roster underneath corroborates it.
- **Screenshot truth.** Every non-Maya phone shows the same strip, so any member's screenshot is accurate.

## Consensus issues

1. **The critical paths are still stubs.** The AX roster (Priya), the covered beg (Priya, and Maya's own action), and the race loser (Priya) are all stubs. Two of the three personas run into an unspecified screen during their main task.
   - ***Fix now.*** The key bet can't be called validated until Priya's AX view exists as a full wireframe.
2. **Getting to and leaving a beg is under-specified.** Eli can't easily find the beg (AI-3). Priya can't see what a granted beg looks like (AI-2). Both show the Room's action layer has no state for "someone is asking" or "someone got covered".
   - ***Fix now.*** Make the primary action context-aware ("See Maya's beg" while she's asking) and define the covered beg view. Both are cheap and sit on the main path.
3. **The proof elements are terse glyph rows.** The summary line (Priya) and the roster peek (Eli) both try to state "only Maya has time" in compressed form, and both are misread or skipped.
   - ***Fix now*** for the summary copy (AI-5).
   - ***Defer*** removing the peek (AI-4) until the Room behind the sheet is checked on a real medium detent.

## Highest-leverage fix

**Hydrate Stub 8 (the AX-size Room), and make the roster summary a single, concrete, viewer-relative sentence used at every size: "Only Maya has time · you're locked".**
- It tests the key bet on its hardest reader (Priya on an SE at AX sizes) instead of on the comfortable 5-across strip.
- It fixes the ambiguous "nobody else unlocked" copy (AI-5) across all sizes in one move.
- It gives VoiceOver, the AX fallback and the default strip the same sentence, so the meaning matches across modalities.
- It forces the decision on whether the summary sits above the fold under a large hero 0:00, which is the density risk the concept flagged.

**Readiness:** the structure works at default text size, but it is not ready to commit. Screens 1–3 hold up for Maya and Eli. The concept's own risk, density at scale and at AX sizes, is still untested because it lives in stubs.
- **Next step:** do one revision pass to hydrate Stub 8, add a covered beg view, and make the primary action context-aware. Then re-test with Priya as the lead persona.

**Key bet: partially validated.**
- **Validated (default text size):** a bystander can answer "who can open TikTok?" from the strip without opening anything. Maya doesn't assume her friends were also granted, because the locked chips in "Others" carry that.
- **Unvalidated (AX sizes, larger rooms):** the bet relies on facts sitting next to each other, and the fold to a summary may break that.
- **Contradicted risk (emergency visibility):** public per-person minutes create a privacy cost for emergency use (AI-6). The concept's "suits the banter" assumption holds for gifts, not for emergency use.

## Adoption

- **Maya:** Adopts. In one glance she gets who gave, how much and which apps are open, which is exactly what she checks between soldering steps. Being visibly bailed out is fine because her beg was already public.
- **Eli:** Adopts, if he can find the beg. Today he'd answer in the group chat. The cost line and receipt earn his trust, but the small `asking›` chip as the only entry point slows him down.
- **Priya:** Hesitant. Her AX-size view is a stub, so whether she can answer "can I scroll?" at a glance is unproven. She is also the persona most exposed by emergency use showing on the roster.
