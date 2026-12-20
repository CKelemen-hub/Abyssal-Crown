# 0007: Shadow Wolf Stage 1 plan approved; the wolf only bites for now
Status: Accepted (by the user, 2026-12-20): "Approve, start modelling" and "Just bite for now"
Date: 2026-12-20
Area: art, gameplay

## Context
The user added the Shadow Wolf model sheet (Stitch, pull R-8), the summon of
shadow's Q when no enemy fell nearby. The Blender Artist's Stage 1 analysis and
plan is `docs/characters/shadow_wolf-tech.md`. The sheet's text also mentions
flanking leaps and a shadow-corrosion bleed on bite combos; the game's wolf only
bites.

## Decision
- The plan in shadow_wolf-tech.md section 9 as written: 0.85 m at the shoulder;
  target 6,000 and cap 8,000 triangles, 3 materials, 43 bones; flame mane and
  tail as mesh cards with a VFX shader, embers and wisps as particles, face
  lines in the emission mask; tail with a fur core and flame cards, fur fringes
  on the hind legs, no straps on the plates; clips `idle`, `run`, `attack`,
  `rise` (`leap` optional).
- The wolf keeps its single bite. The leap and the bleed wait for a later
  request (the model still gets the optional `leap` clip).

## Consequences
- SW-2 (Stage 2 base model) starts; the user approves its previews (Stage 2
  gate).
- Before the model goes into the game, the Systems Engineer lets a summon keep
  its own materials and plays `rise` at spawn (shadow_wolf-tech.md section 2).
