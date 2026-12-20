class_name ChampionVfx
extends RefCounted
## Plays a champion's Stitch effects (docs/vfx.md, classes in core/feel/) in the
## colours from its ChampionData.fx_colors. The Player calls it at the matching
## moments; which effect plays comes from the data ids: AttackStep.vfx, DashData.vfx,
## and the vfx_id of the ability effects (routed here by AbilityContext.vfx).
## SummonEffect uses &"shadow_portal" with stage &"slam" (dagger slam) or any other
## stage (a portal pillar where a summon rises or leaves).
## Effects that have no Stitch version yet keep their placeholders elsewhere.

var champion: ChampionData
var body: ChampionBody


func _init(p_champion: ChampionData, p_body: ChampionBody) -> void:
	champion = p_champion
	body = p_body


## The named effect colour, or `fallback` if the champion doesn't set it.
func color(id: StringName, fallback: Color) -> Color:
	var value: Variant = champion.fx_colors.get(id, fallback)
	return value if value is Color else fallback


# --- Basic attack ------------------------------------------------------------------

## The swing effect for one combo hit. `floor_origin` is the attacker's feet.
func attack(parent: Node, step: AttackStep, floor_origin: Vector3, facing: Vector3) -> void:
	match step.vfx:
		&"ink_slash":
			var violet := color(&"glow", champion.secondary_color)
			var edge := color(&"edge", champion.primary_color)
			InkSlash.spawn(parent, floor_origin, facing, step.reach, step.arc_degrees, color(&"ink", champion.base_color), edge,
				0.32, Color(violet, 0.28), edge, step.vfx_mirror, 0.9, violet)
		&"claw_trail":
			var arc := 0.0 if step.motion == AttackStep.Motion.THRUST else step.arc_degrees
			var claws := 3 if arc < 30.0 else 4
			ClawTrail.spawn(parent, floor_origin, facing, step.reach, arc, color(&"wind", champion.primary_color),
				color(&"silver", Color.WHITE), color(&"lightning", champion.secondary_color), 0.3, claws, step.vfx_mirror, 1.0)
		&"thunder_cone":
			ThunderCone.spawn(parent, floor_origin, facing, step.reach, step.arc_degrees * 0.5, color(&"cyan", champion.primary_color),
				color(&"silver", Color.WHITE), color(&"lightning", champion.secondary_color), 0.3, 1.0)
		_:
			SlashEffect.spawn(parent, floor_origin + Vector3.UP * 0.9, facing, step.reach, step.arc_degrees, champion.primary_color)


## Void Katana Sword Slash (active during Veyrath's Ultimate stance):
## wide crimson-violet crescent + starry-nebula DimensionalRift + DimensionSlash space cut.
func katana_slash(parent: Node, step: AttackStep, floor_origin: Vector3, facing: Vector3) -> void:
	var dir := FxKit.flat(facing)
	var slash_reach := step.reach * 1.45
	var slash_arc := maxf(step.arc_degrees, 155.0)
	var ink := color(&"ink", champion.base_color)
	var violet := color(&"glow", champion.secondary_color)
	var crimson := color(&"blood", champion.accent_color)
	var edge := crimson.lerp(violet, 0.35)
	var hot := crimson.lerp(Color.WHITE, 0.45)

	InkSlash.spawn(parent, floor_origin, dir, slash_reach, slash_arc,
		ink, edge, 0.36, Color(violet, 0.45), crimson,
		step.vfx_mirror, 0.98, violet)

	var rift_pos := floor_origin + dir * (slash_reach * 0.72)
	DimensionalRift.spawn(parent, rift_pos, dir, maxf(slash_reach * 0.9, 2.6), 1.6,
		violet, hot, Color(0.04, 0.01, 0.10, 0.98))

	var side := dir.cross(Vector3.UP).normalized()
	if side.length() < 0.1:
		side = Vector3.RIGHT
	var half_chord := slash_reach * 0.78
	var from_pt := rift_pos - side * half_chord
	var to_pt := rift_pos + side * half_chord
	if step.vfx_mirror:
		var tmp := from_pt
		from_pt = to_pt
		to_pt = tmp
	DimensionSlash.cut(parent, from_pt, to_pt, edge, violet, 0.48, crimson)


## Colours for the Shadow Mark sigil: [edge, fill, inner].
func mark_colors() -> Array[Color]:
	var violet := color(&"glow", champion.secondary_color)
	return [color(&"edge", champion.primary_color), color(&"mark_fill", Color(0.08, 0.03, 0.16, 0.6)), Color(violet, 0.5)]


# --- Dash ----------------------------------------------------------------------------

## At dash start, before the hero moves. `lifetime` is how long a left-behind effect lasts.
func dash_start(parent: Node, hero: Node3D, from: Vector3, to: Vector3, dash: DashData, lifetime: float) -> void:
	match dash.vfx:
		&"afterimage_decoy":
			var style := AfterimageDecoy.Style.new()
			style.rim = color(&"glow", champion.secondary_color)
			style.eyes = color(&"edge", champion.primary_color)
			style.wisps = style.eyes
			style.lightning = style.rim
			style.eye_points = body.eye_points
			AfterimageDecoy.spawn(parent, body, style, lifetime)
			AfterimageDecoy.trail(parent, from, to, style.eyes, style.rim, dash.time + 0.35)
		&"wind_cyclone":
			var wind := color(&"wind", champion.primary_color)
			var silver := color(&"silver", Color.WHITE)
			var bolt := color(&"lightning", champion.secondary_color)
			WindCyclone.wrap(hero, 0.75, 2.0, wind, silver, dash.time)
			WindCyclone.trail(parent, from, to, 0.6, wind, silver, dash.time, 0.45, 0.9, bolt)
			WindCyclone.spawn(parent, from, 1.2, 2.0, wind, silver, 1.0, bolt)


# --- Ability effects (AbilityContext.vfx) ----------------------------------------------

func effect(parent: Node, id: StringName, data: Dictionary) -> void:
	match id:
		&"sigil_pulse":
			SigilPulse.spawn(parent, data["center"], data["radius"], color(&"blood", champion.accent_color),
				color(&"blood_hot", Color.WHITE), data.get("pulled", []), 0.9)
		&"vortex_dome":
			var orb := body.take_storm_sphere()
			if orb:
				orb.slam(data["center"], 0.12, data["radius"], data["duration"])
			else:
				VortexDome.spawn(parent, data["center"], data["radius"], data["duration"], color(&"wind", champion.primary_color),
					color(&"silver", Color.WHITE), color(&"lightning", champion.secondary_color))
		&"spirit_beam":
			SpiritBeam.spawn(parent, data["origin"], data["direction"], data["length"], data["width"],
				data["duration"], data["ground_duration"], color(&"cyan", champion.primary_color),
				color(&"silver", Color.WHITE), color(&"lightning", champion.secondary_color), champion.secondary_color)
		&"dimension_slash":
			var edge := color(&"edge", champion.primary_color)
			var glow := color(&"glow", champion.secondary_color)
			var blood := color(&"blood", champion.accent_color)
			var hot := blood.lerp(Color.WHITE, 0.45)
			var void_col := Color(0.04, 0.01, 0.10, 0.98)
			match data.get("stage", &""):
				&"draw":
					var center: Vector3 = data["center"]
					DimensionSlash.draw(parent, center, edge, glow, color(&"ink", champion.base_color))
					var draw_dir := -body.global_transform.basis.z if body != null else Vector3.FORWARD
					DimensionalRift.spawn(parent, center + FxKit.flat(draw_dir) * 1.1, draw_dir, 3.2, 2.4, glow, hot, void_col)
				&"hop":
					var from_pos: Vector3 = data["from"]
					var to_pos: Vector3 = data["to"]
					DimensionSlash.cut(parent, from_pos, to_pos, edge, glow, data.get("hold_time", 0.45), blood)
					var hop_mid := from_pos.lerp(to_pos, 0.5)
					var hop_dir := to_pos - from_pos
					DimensionalRift.spawn(parent, hop_mid, hop_dir, clampf(hop_dir.length() * 0.75, 2.4, 4.2), 2.2, glow, hot, void_col)
				&"slice":
					InkSlash.spawn(parent, data["center"], data["direction"], 2.0, 70.0,
						color(&"ink", champion.base_color), edge, 0.24, Color(glow, 0.35), edge, false, 1.0, glow)
				&"burst":
					var center: Vector3 = data["center"]
					DimensionSlash.shatter(parent, center, edge, glow, blood)
					var burst_dir := Vector3(cos(randf() * TAU), 0.0, sin(randf() * TAU))
					DimensionalRift.spawn(parent, center, burst_dir, 3.6, 2.8, glow, hot, void_col)
		&"tempest_dragon":
			var wind := color(&"wind", champion.primary_color)
			var silver := color(&"silver", Color.WHITE)
			var bolt := color(&"lightning", champion.secondary_color)
			if data.get("stage", &"") == &"takeoff":
				TempestDragon.takeoff(parent, data["center"], 2.4, wind, silver, bolt, data.get("duration", 0.65))
		&"tempest_dragon_vortex":
			TempestDragon.dive(parent, data["center"], data["radius"], data["duration"],
				color(&"wind", champion.primary_color), color(&"silver", Color.WHITE),
				color(&"lightning", champion.secondary_color), champion.secondary_color)
		&"shadow_portal":
			var edge := color(&"edge", champion.primary_color)
			var glow := color(&"glow", champion.secondary_color)
			var ink := color(&"ink", champion.base_color)
			if data.get("stage", &"") == &"slam":
				ShadowPortal.slam(parent, data["center"], edge, glow)
			else:
				ShadowPortal.spawn(parent, data["center"], data.get("radius", 1.15), edge, glow, ink, data.get("duration", 1.6))
