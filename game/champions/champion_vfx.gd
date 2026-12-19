class_name ChampionVfx
extends RefCounted
## Plays a champion's Stitch effects (docs/vfx.md, classes in core/feel/) in the
## colours from its ChampionData.fx_colors. The Player calls it at the matching
## moments; which effect plays comes from the data ids: AttackStep.vfx, DashData.vfx,
## and the vfx_id of AreaEffect and VortexEffect (routed here by AbilityContext.vfx).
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
				0.32, Color(violet, 0.2), edge, step.vfx_mirror, 0.9)
		&"claw_trail":
			var arc := 0.0 if step.motion == AttackStep.Motion.THRUST else step.arc_degrees
			ClawTrail.spawn(parent, floor_origin, facing, step.reach, arc, color(&"wind", champion.primary_color),
				color(&"silver", Color.WHITE), color(&"lightning", champion.secondary_color), 0.3, 3, step.vfx_mirror, 1.0)
		&"thunder_cone":
			ThunderCone.spawn(parent, floor_origin, facing, step.reach, step.arc_degrees * 0.5, color(&"cyan", champion.primary_color),
				color(&"silver", Color.WHITE), color(&"lightning", champion.secondary_color), 0.3, 1.0)
		_:
			SlashEffect.spawn(parent, floor_origin + Vector3.UP * 0.9, facing, step.reach, step.arc_degrees, champion.primary_color)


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
		&"wind_cyclone":
			var wind := color(&"wind", champion.primary_color)
			var silver := color(&"silver", Color.WHITE)
			WindCyclone.wrap(hero, 0.75, 2.0, wind, silver, dash.time)
			WindCyclone.trail(parent, from, to, 0.6, wind, silver, dash.time, 0.45, 0.9)
			WindCyclone.spawn(parent, from, 1.2, 2.0, wind, silver, 1.0)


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
