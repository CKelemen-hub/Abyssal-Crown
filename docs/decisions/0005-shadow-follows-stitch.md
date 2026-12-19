# 0005: The shadow champion follows the Stitch model picture exactly
Status: Accepted (by the user, 2026-12-19): "Follow Stitch exactly". Supersedes DEC-0004
Date: 2026-12-19
Area: art

## Context
Since rule 9 (CLAUDE.md), every design comes from the user's newest Stitch pull.
The Stitch in-game model picture for shadow
(`art/characters/shadow/reference/stitch_shadow_storm_dungeon_crawler_shadow_ingame_model.jpg`,
pulled in R-2) shows the same design DEC-0004 had adjusted, without those
adjustments. The Director pointed out that its eyes (red right, violet left with
rings), bangs, chest star, dagger lightning and torn coat, together with the
black spiky hair and the katana, read as a famous anime swordsman (rule 1).

## Options
A. Keep DEC-0004's adjustments. B. Follow the Stitch picture exactly. C. Pause
the shadow model until the user changes the design in Stitch.

## Decision
B, chosen by the user knowing about the resemblance. The resemblance is recorded
here and is not flagged again for these features.

## Consequences
- The model follows the Stitch picture. The approved Stage 2 base
  (`shadow_stage2_approved.blend`) stays unless the picture clearly differs.
- 3a: Stitch hair (spiky mass, bangs, the long lock between the eyes); right eye
  red, left eye pale violet with concentric rings (colours in Stage 4).
- 3b: chest emblem is the glowing violet four-point star; segmented scale plates.
- 3c: high soft folded collar with crimson piping; coat with jagged tears and
  holes; curved daggers as drawn.
- Effects: violet lightning on shadow wherever the Stitch pictures show it.
- `docs/characters/shadow.md` section 7 describes DEC-0004 and is now history.
- Update, 2026-12-19 (R-4): the two new shadow sheets disagree. The user chose
  the turnaround (`stitch_shadow_turnaround`): violet four-point star, red right
  eye, violet left eye. The 6-view's red X and two red eyes are not used.
- Names are a separate matter: the borrowed words in the Stitch sheets (board
  N-1) still wait for the user to rename them in Stitch.
