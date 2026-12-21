# 0003: Characters are modelled in Blender by the Blender Artist, in six stages

> [DEC-0009](0009-standing-authorization.md) supersedes the approval and publishing rules below.

Status: Accepted (from the user's Blender Artist brief, 2026-12-19)
Date: 2026-12-19
Area: art, workflow

## Context

The champions need real 3D models to replace the placeholder bodies. The user's
brief asks the Blender Artist to build them in Blender from the supplied concept
art, through six stages with approval after Stage 1 (reference analysis) and
Stage 2 (base model), and with every result inspected from several views. The
first character is the shadow champion; the storm champion starts only after
the shadow champion's Stage 2 is approved.

Earlier, docs/champions.md section 6 suggested AI image-to-3D tools (Meshy,
Tripo, Hunyuan3D) plus Mixamo. The brief replaces that as the main route.

## How it works here

- No Blender MCP server is connected. The Blender Artist writes Python scripts,
  one per component or step, runs them with Blender in background mode, saves a
  new `.blend` version, renders previews (front, side, rear, three-quarter and
  the game camera's view) and inspects the images before going on. That meets
  the brief's rules: incremental work, saved versions, nothing assumed.
- If the user later connects a Blender MCP server (third-party software, so an
  approval item), the agent can work in a live Blender window instead.

## Honest expectations

Scripted modelling handles clean hard-surface shapes well: armour plates, the
coat, weapons, the chest emblem, accessories, the rig and the export. The
hardest parts by script are an expressive face, natural hands and very organic
hair. Stage 2 is the checkpoint: if the base model's face and proportions fall
short of the concept art, the fallback is an AI image-to-3D base mesh made from
the concept art, which the Blender Artist then cleans up, retopologises, rigs
and exports with the same pipeline. Choosing the fallback is a new decision for
the user.

## Consequences

- Stage gates go on the approval list (workflow.md section 6).
- Folder layout, naming, units, sockets and export rules: asset-pipeline.md.
- The shadow champion's brief: characters/shadow.md.
