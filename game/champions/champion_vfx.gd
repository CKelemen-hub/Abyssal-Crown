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
			var arc := maxf(step.arc_degrees, 138.0)
			var mirror := step.vfx_mirror or step.motion != AttackStep.Motion.THRUST
			ClawTrail.spawn(parent, floor_origin, facing, step.reach, arc, color(&"wind", champion.primary_color),
				color(&"silver", Color.WHITE), color(&"lightning", champion.secondary_color), 0.34, 3, mirror, 0.96)
		&"thunder_cone":
			ThunderCone.spawn(parent, floor_origin, facing, step.reach, step.arc_degrees * 0.5, color(&"cyan", champion.primary_color),
				color(&"silver", Color.WHITE), color(&"lightning", champion.secondary_color), 0.3, 1.0)
		_:
			SlashEffect.spawn(parent, floor_origin + Vector3.UP * 0.9, facing, step.reach, step.arc_degrees, champion.primary_color)


## Void Katana Sword Slash (active during Veyrath's Ultimate stance):
## crisp wide crimson-violet sword crescent (spatial cracks reserved for Ultimate hits).
func katana_slash(parent: Node, step: AttackStep, floor_origin: Vector3, facing: Vector3) -> void:
	var dir := FxKit.flat(facing)
	var slash_reach := step.reach * 1.45
	var slash_arc := maxf(step.arc_degrees, 155.0)
	var ink := color(&"ink", champion.base_color)
	var violet := color(&"glow", champion.secondary_color)
	var crimson := color(&"blood", champion.accent_color)
	var edge := crimson.lerp(violet, 0.35)

	InkSlash.spawn(parent, floor_origin, dir, slash_reach, slash_arc,
		ink, edge, 0.36, Color(violet, 0.45), crimson,
		step.vfx_mirror, 0.98, violet)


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
			var anchor: Node3D = data.get("caster", null) as Node3D
			var fwd_off: float = float(data.get("forward_offset", 0.6))
			SpiritBeam.spawn(parent, data["origin"], data["direction"], data["length"], data["width"],
				data["duration"], data["ground_duration"], color(&"cyan", champion.primary_color),
				color(&"silver", Color.WHITE), color(&"lightning", champion.secondary_color), champion.secondary_color,
				anchor, fwd_off)
		&"dimension_slash":
			var edge := color(&"edge", champion.primary_color)
			var glow := color(&"glow", champion.secondary_color)
			var blood := color(&"blood", champion.accent_color)
			var hot := blood.lerp(Color.WHITE, 0.45)
			var void_col := Color(0.04, 0.01, 0.10, 0.98)
			match data.get("stage", &""):
				&"draw":
					DimensionSlash.draw(parent, data["center"], edge, glow, color(&"ink", champion.base_color))
				&"hop":
					DimensionSlash.cut(parent, data["from"], data["to"], edge, glow, data.get("hold_time", 0.45), blood)
				&"slice":
					var hit_center: Vector3 = data["center"]
					InkSlash.spawn(parent, hit_center, data["direction"], 2.0, 70.0,
						color(&"ink", champion.base_color), edge, 0.24, Color(glow, 0.35), edge, false, 1.0, glow)
					# Delay opening each Void Severance spatial rift by 0.20 s so ChainDash finishes
					# hopping through every target before the rift's suction/swallow activates.
					var angle := randf() * TAU
					var dist := randf_range(0.75, 1.85)
					var rift_origin := Vector3(hit_center.x + cos(angle) * dist, hit_center.y, hit_center.z + sin(angle) * dist)
					var rift_dir := Vector3(cos(angle + randf_range(-0.9, 0.9)), 0.0, sin(angle + randf_range(-0.9, 0.9)))
					var rift_len := randf_range(2.2, 5.2)
					var rift_elev := randf_range(0.55, 2.35)
					var rift_dur := randf_range(2.2, 3.2)
					if parent != null and parent.is_inside_tree():
						parent.get_tree().create_timer(0.20).timeout.connect(func() -> void:
							if is_instance_valid(parent) and parent.is_inside_tree():
								DimensionalRift.spawn(parent, rift_origin, rift_dir, rift_len, rift_dur,
									glow, hot, void_col, rift_elev, -1, true, 0.22))
				&"burst":
					DimensionSlash.shatter(parent, data["center"], edge, glow, blood)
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
		&"void_vortex":
			var primary := color(&"glow", Color(0.56, 0.14, 1.0))
			var highlight := Color(0.94, 0.22, 0.92)
			var core_ink := Color(0.025, 0.008, 0.065)
			VoidVortex.spawn(parent, data["center"], data["radius"], data["duration"], primary, highlight, core_ink)
		&"crimson_slash":
			var crimson := color(&"blood", Color(0.92, 0.06, 0.16))
			var hot := color(&"blood_hot", Color(1.0, 0.88, 0.92))
			var ink := Color(0.035, 0.005, 0.015)
			if body != null:
				body.play_crimson_slash_flurry()
			CrimsonSlash.spawn(parent, data["origin"], data["direction"], data["length"], data["width"],
				data["duration"], data["ground_duration"], crimson, hot, ink, body)
		&"phantom_vortex_impact":
			var sphere := body.take_phantom_sphere() if body != null else null
			if sphere != null:
				PhantomVortexImpact.launch_burst(parent, sphere.global_position, data["center"])
				sphere.release_into_impact()
			var charge_lvl := clampf(float(data.get("charge_ratio", 0.0)), 0.0, 1.0)
			PhantomVortexImpact.impact(parent, data["center"], data["radius"], data["duration"], charge_lvl)
