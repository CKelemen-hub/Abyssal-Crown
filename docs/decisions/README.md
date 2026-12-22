# Decision records

Big decisions get a short numbered file, so nobody has to rediscover why
something is the way it is. Any agent may draft one; the Director records the outcome under DEC-0009.

**File name:** `NNNN-short-title.md` (next free number).

**Statuses:** Proposed → Accepted, or Rejected. Later replaced by a newer
decision: Superseded by NNNN.

**Template:**

```
# NNNN: Title
Status: Proposed | Accepted (authority, date) | Rejected | Superseded by NNNN
Date: YYYY-MM-DD
Area: architecture | art | design | workflow

## Context
What needs deciding and why now.

## Options
A. … (pros, cons)
B. …

## Recommendation
Which option and why.

## Consequences
What changes, who is affected, what follows.
```

| # | Decision | Status |
|---|---|---|
| [0001](0001-team-structure.md) | Team structure, ownership and approvals | Accepted (requested by the user, 2026-12-19) |
| [0002](0002-version-control.md) | Put the project under Git version control (local, with LFS) | Accepted (by the user, 2026-12-19) |
| [0003](0003-character-modelling-approach.md) | Characters are modelled in Blender by the Blender Artist, in six stages | Accepted (user's brief, 2026-12-19) |
| [0004](0004-shadow-design-adjustments.md) | Shadow champion design adjustments at the Stage 1 gate | Superseded by 0005 |
| [0005](0005-shadow-follows-stitch.md) | The shadow champion follows the Stitch model picture exactly | Accepted (by the user, 2026-12-19) |
| [0006](0006-storm-controls-and-naming.md) | Ultimate input (I-1), storm Stage 1 gate (N-2), and canonical champion names (N-1) | Accepted (by the user, 2026-12-19) |
| [0007](0007-shadow-wolf-stage1.md) | Shadow Wolf Stage 1 plan approved; the wolf only bites for now | Accepted (by the user, 2026-12-20) |
| [0008](0008-champion-names-and-wind-meter.md) | Updated canonical champion names (Veyrath, the Void Ripper; Susanoo + Kushinadahime) and HUD Wind Meter replacing charge pips | Accepted (by the user, 2026-12-20) |
| [0009](0009-standing-authorization.md) | Standing project and publication authorization | Accepted by user instruction |
| [0010](0010-unreal-engine-5.md) | UE5 production migration, Windows PC first | Accepted by user instruction |
