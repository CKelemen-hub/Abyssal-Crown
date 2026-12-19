"""Stage 1 reference crops for the storm champion (task ST-1).

Plain Python (no Blender inside): writes layout files for the shared
art/scripts/compose_sheet.py and runs Blender once per sheet.

Usage (from the project folder):
  python art/characters/storm/scripts/s1_crops.py [name ...]

With no names, every sheet is built. Output: art/characters/storm/reference/crops/.
The Stitch files in reference/ are only read, never changed.
"""

import json
import pathlib
import shutil
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parents[4]
BLENDER = r"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe"
COMPOSE = ROOT / "art" / "scripts" / "compose_sheet.py"
REF = "art/characters/storm/reference/"
STITCH = "art/reference/stitch/stitch_shadow_storm_dungeon_crawler_"
OUT = "art/characters/storm/reference/crops/"
LAYOUTS = pathlib.Path(tempfile.gettempdir()) / "storm_s1_layouts"   # temporary, not kept

MODEL = REF + "stitch_shadow_storm_dungeon_crawler_storm_ingame_model.png"   # 348 x 550
CONCEPT = REF + "concept_stitch.png"                                          # 896 x 1200
SHEET = STITCH + "storm_ability_vfx_concepts.png"                             # 2560 x 6074
P = {k: STITCH + "storm_vfx_%s.jpg" % k for k in ("lmb", "space", "rmb", "q", "r")}  # 1376 x 768

BG = [0.07, 0.08, 0.10]
WHITE = [1, 1, 1]
GRID = [0.95, 0.85, 0.2]
GRID_MINOR = [0.45, 0.42, 0.25]
LABEL = [0.4, 0.95, 1.0]


def grid_sheet(name, src, crop, scale, step, label_every):
    """Image crop enlarged by `scale`, with a pixel grid in source coordinates."""
    x0, y0, x1, y1 = crop
    m = 60
    w, h = (x1 - x0) * scale, (y1 - y0) * scale
    items = [{"type": "image", "path": src, "x": m, "y": m, "w": w, "h": h, "crop": crop}]
    gx = (x0 // step + 1) * step
    while gx < x1:
        major = gx % label_every == 0
        items.append({"type": "rect", "x": m + (gx - x0) * scale, "y": m, "w": 2 if major else 1,
                      "h": h, "color": GRID if major else GRID_MINOR})
        if major:
            items.append({"type": "text", "text": str(gx), "x": m + (gx - x0) * scale - 12,
                          "y": 18, "size": 18, "color": GRID})
        gx += step
    gy = (y0 // step + 1) * step
    while gy < y1:
        major = gy % label_every == 0
        items.append({"type": "rect", "x": m, "y": m + (gy - y0) * scale, "w": w,
                      "h": 2 if major else 1, "color": GRID if major else GRID_MINOR})
        if major:
            items.append({"type": "text", "text": str(gy), "x": 6, "y": m + (gy - y0) * scale - 10,
                          "size": 18, "color": GRID})
        gy += step
    return {"out": OUT + name + ".png", "size": [int(w + 2 * m), int(h + 2 * m)], "bg": BG,
            "items": items}


def crop_sheet(name, panels, title, cols=None, cell_h=700):
    """Several crops side by side, each enlarged to the same height, with captions.

    panels: list of (src, crop, caption)."""
    m, gap, cap = 30, 24, 70
    items = [{"type": "text", "text": title, "x": m, "y": 14, "size": 26, "color": WHITE}]
    x = m
    top = 60
    for src, crop, caption in panels:
        cw, ch = crop[2] - crop[0], crop[3] - crop[1]
        w = cell_h * cw / ch
        items.append({"type": "image", "path": src, "x": x, "y": top, "h": cell_h, "crop": crop})
        items.append({"type": "text", "text": caption, "x": x, "y": top + cell_h + 10,
                      "size": 20, "color": LABEL})
        x += w + gap
    return {"out": OUT + name + ".png", "size": [int(x - gap + m), int(top + cell_h + cap + 20)],
            "bg": BG, "items": items}


def parts_map(name, src, crop, scale, title, parts, legend_w=760):
    """Numbered markers on an enlarged crop, with a legend on the right.

    parts: list of (number, x, y, text) with x, y in source pixels."""
    x0, y0, x1, y1 = crop
    m, top = 30, 60
    w, h = (x1 - x0) * scale, (y1 - y0) * scale
    items = [{"type": "text", "text": title, "x": m, "y": 14, "size": 26, "color": WHITE},
             {"type": "image", "path": src, "x": m, "y": top, "w": w, "h": h, "crop": crop}]
    for num, px, py, _ in parts:
        sx, sy = m + (px - x0) * scale, top + (py - y0) * scale
        items.append({"type": "rect", "x": sx - 5, "y": sy - 5, "w": 10, "h": 10, "color": [0, 0, 0]})
        items.append({"type": "rect", "x": sx - 3, "y": sy - 3, "w": 6, "h": 6, "color": GRID})
        bw = 22 + 12 * len(str(num))
        items.append({"type": "rect", "x": sx + 7, "y": sy - 26, "w": bw, "h": 26, "color": [0.02, 0.02, 0.03]})
        items.append({"type": "text", "text": str(num), "x": sx + 13, "y": sy - 23, "size": 20, "color": GRID})
    lx, ly = m + w + 30, top
    for num, _, _, text in parts:
        items.append({"type": "text", "text": "%s  %s" % (num, text), "x": lx, "y": ly, "size": 20,
                      "color": LABEL})
        ly += 30 * (text.count("\n") + 1) + 6
    return {"out": OUT + name + ".png", "size": [int(lx + legend_w), int(max(top + h, ly) + 30)],
            "bg": BG, "items": items}


STORM_PARTS = [
    (1, 168, 22, "Top-knot, white, standing up (trails back in Space/Q)"),
    (2, 168, 41, "Hair tie, purple band"),
    (3, 150, 68, "Fringe, white with a lavender tint, swept forward"),
    (4, 172, 87, "Visor: dark lenses, gold frame, V over the nose"),
    (5, 168, 104, "Face, jaw (lower face only visible)"),
    (6, 210, 78, "Left shoulder guard, gold, flared upward spike"),
    (7, 238, 96, "Left sleeve, navy, gold scroll trim"),
    (8, 266, 108, "Bracer: gold cuff plus silver-white plate"),
    (9, 288, 136, "Glove, dark, gold pointed knuckle caps"),
    (10, 196, 140, "Bare chest in the open gi (pecs, abs)"),
    (11, 210, 168, "Gi top, cream-white, gold lapel band to the waist"),
    (12, 96, 118, "Dragon head on the right shoulder, swept-back horn"),
    (13, 160, 150, "Dragon pattern coiling over the right chest"),
    (14, 92, 210, "Right arm: blue dragon-scale energy, scale band spirals"),
    (15, 96, 296, "Right hand, brightest cyan, fingers distinct"),
    (16, 182, 206, "Sash (obi), wide, purple"),
    (17, 150, 232, "Prayer beads: large purple beads, tan spacers, black cord"),
    (18, 134, 268, "Short tabard over the right thigh, white, scale pattern"),
    (19, 190, 330, "Long front tabard, white, gold border, ragged hem"),
    (20, 122, 318, "Trousers, navy-purple, thin gold line pattern"),
    (21, 96, 405, "Shin guard strip, bronze"),
    (22, 85, 515, "Shoe, dark slate, gold edge, flared ankle cuff"),
    (23, 228, 357, "Other shoe (front foot, raised)"),
]

SPIRIT_PARTS = [
    (1, 380, 125, "Long silver-white hair, to the waist or longer"),
    (2, 348, 163, "Pointed ears"),
    (3, 427, 157, "Glowing crescent mark on the forehead"),
    (4, 425, 175, "Glowing white eyes, no pupils"),
    (5, 440, 300, "Off-shoulder robe, dark indigo, plunging neckline"),
    (6, 470, 245, "Collar trim, violet and teal pattern"),
    (7, 240, 350, "Wide hanging sleeve (her right)"),
    (8, 600, 340, "Wide hanging sleeve (her left)"),
    (9, 360, 368, "Sash at the waist"),
    (10, 700, 335, "Hands, open, glowing fingertips"),
    (11, 560, 200, "Ribbons, teal and pink, translucent (cloth or wind?)"),
]

SHEETS = {
    # Measuring grids
    "00_model_grid": grid_sheet("00_model_grid", MODEL, [0, 0, 348, 550], 2, 10, 50),
    "00_concept_grid": grid_sheet("00_concept_grid", CONCEPT, [0, 0, 896, 1200], 1, 25, 100),
    "00_spirit_grid": grid_sheet("00_spirit_grid", CONCEPT, [150, 90, 820, 480], 1.5, 10, 50),

    # In-game model picture (the newer storm design)
    "01_model_head_hair": crop_sheet("01_model_head_hair", [
        (MODEL, [118, 0, 228, 115], "in-game model: hair, top-knot, visor (x6)")],
        "01 Head, hair and visor: in-game model picture", cell_h=690),
    "02_model_torso": crop_sheet("02_model_torso", [
        (MODEL, [60, 60, 300, 250], "in-game model: chest, gi, left shoulder, dragon arm top (x3.7)")],
        "02 Torso and gi: in-game model picture", cell_h=700),
    "03_model_dragon_arm": crop_sheet("03_model_dragon_arm", [
        (MODEL, [55, 70, 175, 320], "in-game model: right (dragon) arm (x2.8)")],
        "03 Dragon-scale arm: in-game model picture", cell_h=700),
    "04_model_left_arm": crop_sheet("04_model_left_arm", [
        (MODEL, [175, 40, 300, 160], "in-game model: left shoulder, sleeve, bracer, fist (x5.8)")],
        "04 Left arm: in-game model picture", cell_h=700),
    "05_model_waist": crop_sheet("05_model_waist", [
        (MODEL, [95, 170, 270, 400], "in-game model: sash, prayer beads, tabards (x3)")],
        "05 Belt, beads and tabards: in-game model picture", cell_h=700),
    "06_model_legs_feet": crop_sheet("06_model_legs_feet", [
        (MODEL, [20, 220, 270, 550], "in-game model: trousers, shins, shoes (x2.1)")],
        "06 Legs and feet: in-game model picture", cell_h=700),

    # Older concept painting
    "10_concept_head": crop_sheet("10_concept_head", [
        (CONCEPT, [380, 380, 580, 580], "concept: hair and visor")],
        "10 Head and visor: concept painting", cell_h=640),
    "11_concept_arms": crop_sheet("11_concept_arms", [
        (CONCEPT, [130, 470, 480, 1090], "concept: right (dragon) arm"),
        (CONCEPT, [540, 440, 780, 820], "concept: left shoulder, bracer, claw gauntlet")],
        "11 Arms: concept painting", cell_h=760),
    "12_concept_waist_legs": crop_sheet("12_concept_waist_legs", [
        (CONCEPT, [180, 720, 896, 1200], "concept: beads, tabard, trousers")],
        "12 Waist and legs: concept painting", cell_h=640),
    "13_concept_spirit": crop_sheet("13_concept_spirit", [
        (CONCEPT, [50, 90, 896, 560], "concept: spirit companion"),
        (CONCEPT, [370, 100, 560, 300], "spirit face: forehead mark, ears, eyes")],
        "13 Spirit companion: concept painting", cell_h=560),

    # Ability paintings: the storm figure and the spirit from the game's camera angle
    "20_paintings_storm": crop_sheet("20_paintings_storm", [
        (P["lmb"], [200, 190, 620, 680], "LMB"),
        (P["space"], [820, 220, 1200, 490], "Space"),
        (P["rmb"], [690, 190, 990, 430], "RMB"),
        (P["q"], [200, 180, 560, 610], "Q"),
        (P["r"], [870, 15, 1180, 340], "R")],
        "20 The storm figure in the five ability paintings", cell_h=520),
    "21_paintings_spirit": crop_sheet("21_paintings_spirit", [
        (P["lmb"], [100, 40, 520, 300], "LMB"),
        (P["space"], [200, 80, 520, 440], "Space"),
        (P["rmb"], [720, 40, 1110, 330], "RMB"),
        (P["q"], [90, 90, 370, 470], "Q"),
        (P["r"], [990, 15, 1250, 300], "R")],
        "21 The spirit companion in the five ability paintings", cell_h=520),
    "22_sheet_header": crop_sheet("22_sheet_header", [
        (SHEET, [60, 270, 2500, 730], "ability sheet: model reference card and its text")],
        "22 Ability sheet: the model reference card", cell_h=420),

    # Annotated parts maps
    "30_parts_map_storm": parts_map("30_parts_map_storm", MODEL, [20, 0, 330, 550], 2,
                                    "30 Storm parts map: in-game model picture (character's own left/right)",
                                    STORM_PARTS),
    "31_parts_map_spirit": parts_map("31_parts_map_spirit", CONCEPT, [150, 90, 820, 480], 1.4,
                                     "31 Spirit companion parts map: concept painting", SPIRIT_PARTS,
                                     legend_w=640),
}


def short_copy(rel):
    """Some Stitch paths exceed Windows' 260-character limit, which Blender can't
    open. Copy the source (read through the long-path prefix) to a short temp
    folder and return that path. The original stays untouched."""
    src = "\\\\?\\" + str((ROOT / rel).resolve())
    dst = pathlib.Path(tempfile.gettempdir()) / "storm_s1_src" / pathlib.Path(rel).name.replace(
        "stitch_shadow_storm_dungeon_crawler_", "")
    dst.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(src, dst)
    return str(dst)


def main():
    names = sys.argv[1:] or list(SHEETS)
    LAYOUTS.mkdir(parents=True, exist_ok=True)
    cache = {}
    for n in names:
        spec = json.loads(json.dumps(SHEETS[n]))
        for it in spec["items"]:
            if it["type"] == "image":
                if it["path"] not in cache:
                    cache[it["path"]] = short_copy(it["path"])
                it["path"] = cache[it["path"]]
        lay = LAYOUTS / (n + ".json")
        lay.write_text(json.dumps(spec, indent=1), encoding="utf-8")
        r = subprocess.run([BLENDER, "--background", "--factory-startup", "--python", str(COMPOSE),
                            "--", str(lay)], cwd=ROOT, capture_output=True, text=True)
        ok = "SHEET" in r.stdout
        print(n, "ok" if ok else "FAILED")
        if not ok:
            print(r.stdout[-2000:], r.stderr[-2000:])


main()
