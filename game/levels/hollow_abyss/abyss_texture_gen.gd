extends SceneTree
## Bakes the Hollow Abyss surface textures from the Stitch R-9 art and texture
## board (cracked stone floor with roots; glowing cyan rune glyphs) into
## assets/environment/hollow_abyss/textures/. Colours are the board's palette.
## Run once from the project folder, then import:
##   <godot> --headless --path . --script res://game/levels/hollow_abyss/abyss_texture_gen.gd

const OUT := "res://assets/environment/hollow_abyss/textures/"

## Palette sampled from the art and texture board's swatches.
const ABYSS_BLACK := Color("0f141a")
const DARK_TEAL := Color("154245")
const SLATE := Color("4e626b")

const SLAB_ROWS := 4
const GROUT := 5.0
const BEVEL := 13.0


func _init() -> void:
	_bake_floor(1024)
	_bake_runes(1024, 128, 8)
	print("ABYSS TEXTURES: DONE")
	quit(0)


# --- Cracked stone floor with roots -------------------------------------------

func _bake_floor(size: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var blotch := _seamless_noise(size, 4, 0.006)
	var grain := _seamless_noise(size, 7, 0.05)

	# Rows of slabs with random widths and a random sideways shift per row; the
	# shift wraps, so the tile stays seamless.
	var row_h := size / SLAB_ROWS
	var rows: Array = []
	for r in SLAB_ROWS:
		var widths: Array[int] = []
		var left := size
		while left > 0:
			var w := mini(left, [192, 256, 320][rng.randi_range(0, 2)])
			if left - w < 160 and left - w > 0:
				w = left
			widths.append(w)
			left -= w
		var tones: Array[float] = []
		var splits: Array[bool] = []
		for w in widths:
			tones.append(rng.randf())
			splits.append(rng.randf() < 0.3)
		rows.append({"shift": rng.randi_range(0, size - 1), "widths": widths, "tones": tones, "splits": splits})

	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		var r := y / row_h
		var row: Dictionary = rows[r]
		var ly := float(y - r * row_h)
		for x in size:
			var sx := (x + int(row["shift"])) % size
			var x0 := 0
			var k := 0
			var widths: Array[int] = row["widths"]
			while sx >= x0 + widths[k]:
				x0 += widths[k]
				k += 1
			var w := float(widths[k])
			var lx := float(sx - x0)
			var top := 0.0
			var h := float(row_h)
			if row["splits"][k]:
				h = row_h * 0.5
				if ly >= h:
					top = h
			var dl := lx
			var dr := w - lx
			var dt := ly - top
			var db := top + h - ly
			var d := minf(minf(dl, dr), minf(dt, db))
			var b := blotch.get_pixel(x, y).r
			var g := grain.get_pixel(x, y).r
			var c: Color
			if d < GROUT:
				c = ABYSS_BLACK.lerp(DARK_TEAL, 0.15 * b)
			else:
				var tone: float = row["tones"][k]
				c = SLATE.darkened(0.3).lerp(DARK_TEAL.lightened(0.05), tone * 0.6)
				c = c * (0.78 + 0.42 * b) * (0.94 + 0.12 * g)
				if d < GROUT + BEVEL:
					var t := 1.0 - (d - GROUT) / BEVEL
					if d == dl or d == dt:
						c = c.lightened(0.16 * t)
					else:
						c = c.darkened(0.3 * t)
				c.a = 1.0
			img.set_pixel(x, y, c)

	# Cracks: thin dark random walks across some slabs.
	for i in 22:
		var p := Vector2(rng.randf() * size, rng.randf() * size)
		var dir := Vector2.from_angle(rng.randf() * TAU)
		var steps := rng.randi_range(80, 220)
		for s in steps:
			dir = dir.rotated(rng.randf_range(-0.45, 0.45))
			p += dir * 1.0
			_stamp(img, p, 1.2, ABYSS_BLACK, 1.0)
			_stamp(img, p + Vector2(1.0, 1.5), 0.8, SLATE.lightened(0.1), 0.25)
			if rng.randf() < 0.025:
				var q := p
				var qd := dir.rotated(rng.randf_range(0.6, 1.2) * (1.0 if rng.randf() < 0.5 else -1.0))
				for t in rng.randi_range(8, 30):
					qd = qd.rotated(rng.randf_range(-0.4, 0.4))
					q += qd * 1.0
					_stamp(img, q, 1.0, ABYSS_BLACK, 1.0)

	# Roots: tapering, winding tubes with a drop shadow and a lit upper side.
	var roots: Array = []
	for i in 5:
		_grow_root(rng, Vector2(rng.randf() * size, rng.randf() * size), Vector2.from_angle(rng.randf() * TAU), rng.randf_range(5.0, 8.0), rng.randi_range(180, 320), roots, 0)
	for seg in roots:
		_stamp(img, seg[0] + Vector2(3.0, 4.0), seg[1] * 1.7, ABYSS_BLACK, 0.35)
	var root_dark := Color("0b1214")
	var root_lit := Color("2a3a38")
	for seg in roots:
		var p: Vector2 = seg[0]
		var rad: float = seg[1]
		_stamp_tube(img, p, rad, root_dark, root_lit)

	img.save_png(OUT + "abyss_cracked_floor_albedo.png")


func _grow_root(rng: RandomNumberGenerator, p: Vector2, dir: Vector2, radius: float, steps: int, out: Array, depth: int) -> void:
	var turn := 0.0
	for s in steps:
		turn = clampf(turn + rng.randf_range(-0.06, 0.06), -0.08, 0.08)
		dir = dir.rotated(turn)
		p += dir * 2.6
		var rad := lerpf(radius, 1.6, float(s) / steps)
		out.append([p, rad])
		if depth < 2 and rng.randf() < 0.012:
			var side := 1.0 if rng.randf() < 0.5 else -1.0
			_grow_root(rng, p, dir.rotated(side * rng.randf_range(0.5, 1.1)), rad * 0.65, int((steps - s) * 0.6), out, depth + 1)


## Paints a disc (wrapping around the tile edges) blended by `alpha`.
func _stamp(img: Image, center: Vector2, radius: float, color: Color, alpha: float) -> void:
	var size := img.get_width()
	var r := int(ceil(radius))
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var dist := Vector2(dx, dy).length()
			if dist > radius:
				continue
			var x := posmod(int(center.x) + dx, size)
			var y := posmod(int(center.y) + dy, size)
			var a := alpha * clampf(radius - dist + 0.5, 0.0, 1.0)
			img.set_pixel(x, y, img.get_pixel(x, y).lerp(color, a))


## Paints a root cross-section: dark core, lit on its upper-left side.
func _stamp_tube(img: Image, center: Vector2, radius: float, dark: Color, lit: Color) -> void:
	var size := img.get_width()
	var r := int(ceil(radius))
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var dist := Vector2(dx, dy).length()
			if dist > radius:
				continue
			var x := posmod(int(center.x) + dx, size)
			var y := posmod(int(center.y) + dy, size)
			var light := clampf(-(dx + dy) / (radius * 1.6) + 0.15, 0.0, 1.0)
			var c := dark.lerp(lit, light)
			var a := clampf(radius - dist + 0.5, 0.0, 1.0)
			img.set_pixel(x, y, img.get_pixel(x, y).lerp(c, a))


func _seamless_noise(size: int, seed: int, frequency: float) -> Image:
	var noise := FastNoiseLite.new()
	noise.seed = seed
	noise.frequency = frequency
	noise.fractal_octaves = 4
	var img := noise.get_seamless_image(size, size)
	img.convert(Image.FORMAT_RGB8)
	return img


# --- Rune glyph mask ----------------------------------------------------------

## A strip of `count` square glyph cells, white glyph strokes with a soft glow
## on black. Tiles horizontally, so a ring can repeat it; one cell fills a door.
func _bake_runes(width: int, height: int, count: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var cell := width / count
	var glyphs: Array = []
	var grid: Array[Vector2] = []
	for gy in 3:
		for gx in 3:
			grid.append(Vector2(0.22 + gx * 0.28, 0.2 + gy * 0.3))
	for i in count:
		var strokes: Array = []
		# A spine stroke, then two to four more between points of a 3x3 grid.
		var col := rng.randi_range(0, 2)
		strokes.append([grid[col], grid[col + 6]])
		for s in rng.randi_range(2, 4):
			var a := grid[rng.randi_range(0, 8)]
			var b := grid[rng.randi_range(0, 8)]
			if a.distance_to(b) < 0.2:
				continue
			strokes.append([a, b])
		glyphs.append(strokes)

	var img := Image.create(width, height, false, Image.FORMAT_RGB8)
	for y in height:
		for x in width:
			var k := x / cell
			var uv := Vector2(float(x - k * cell) / cell, float(y) / height)
			var d := 9.0
			for st in glyphs[k]:
				d = minf(d, _segment_distance(uv, st[0], st[1]))
			var core := 1.0 - smoothstep(0.035, 0.05, d)
			var glow := exp(-d * 14.0) * 0.5
			var v := clampf(maxf(core, glow), 0.0, 1.0)
			img.set_pixel(x, y, Color(v, v, v))
	img.save_png(OUT + "abyss_rune_mask.png")


func _segment_distance(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * t)
