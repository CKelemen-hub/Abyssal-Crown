class_name SoulEssence
extends Node3D
## Floating life-force remnant left behind ONLY when a T2 Epic monster or Boss
## is slain. Displays a billboarded "[ HOLD Q ] Absorb Life Force" pop-up icon
## when a blood-attuned champion stands nearby, with a live channel progress bar.

const GROUP_NAME := &"soul_essence"
const DEFAULT_LIFETIME := 22.0
const INTERACT_RADIUS := 4.8

var entry: TrophyEntry
var absorbed := false

var _lifetime := DEFAULT_LIFETIME
var _age := 0.0
var _orb: MeshInstance3D
var _ring: MeshInstance3D
var _light: OmniLight3D
var _prompt_root: Node3D
var _prompt_label: Label3D
var _sub_label: Label3D
var _bar_fill: MeshInstance3D
var _bar_width := 1.55
var _prompt_shown := false
var _channel_ratio := 0.0


## Spawns a SoulEssence from a slain Enemy if it is T2 Epic or a Boss.
static func spawn_from_enemy(parent: Node, enemy: Enemy) -> SoulEssence:
	if parent == null or enemy == null:
		return null
	var trophy := TrophyEntry.from_enemy(enemy)
	if trophy == null:
		return null
	var soul := SoulEssence.new()
	soul.name = "SoulEssence_%s" % String(trophy.id)
	soul.entry = trophy
	parent.add_child(soul)
	soul.global_position = Vector3(enemy.global_position.x, enemy.global_position.y, enemy.global_position.z)
	return soul


## Returns the nearest unabsorbed SoulEssence within `max_dist` metres (flat distance).
static func find_nearest(tree: SceneTree, point: Vector3, max_dist: float = INTERACT_RADIUS) -> SoulEssence:
	if tree == null:
		return null
	var best: SoulEssence = null
	var best_d := max_dist
	for node in tree.get_nodes_in_group(GROUP_NAME):
		var s := node as SoulEssence
		if s == null or s.absorbed or not s.is_inside_tree():
			continue
		var d := Vector2(s.global_position.x - point.x, s.global_position.z - point.z).length()
		if d <= best_d:
			best_d = d
			best = s
	return best


func _ready() -> void:
	add_to_group(GROUP_NAME)
	_build_visuals()


func _build_visuals() -> void:
	var is_boss := entry != null and (entry.is_final_boss or entry.tier >= EnemyArchetype.TIER_BOSS)
	var accent := Color(0.95, 0.16, 0.36) if is_boss else Color(0.72, 0.24, 1.0)
	var core_col := Color(0.08, 0.01, 0.05)

	# 1. Floating pulsing soul orb
	_orb = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.36 if is_boss else 0.28
	sphere.height = sphere.radius * 2.0
	_orb.mesh = sphere
	_orb.position = Vector3(0.0, 1.05, 0.0)
	_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var orb_mat := StandardMaterial3D.new()
	orb_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	orb_mat.albedo_color = core_col.lerp(accent, 0.55) * 2.2
	_orb.material_override = orb_mat
	add_child(_orb)

	# 2. Orbiting glowing ring around the orb
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.44 if is_boss else 0.36
	torus.outer_radius = 0.52 if is_boss else 0.43
	_ring.mesh = torus
	_ring.position = Vector3(0.0, 1.05, 0.0)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ring_mat := StandardMaterial3D.new()
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.albedo_color = accent * 2.5
	_ring.material_override = ring_mat
	add_child(_ring)

	# 3. Soft pulsing light
	_light = OmniLight3D.new()
	_light.light_color = accent
	_light.light_energy = 2.0 if is_boss else 1.5
	_light.omni_range = 4.5
	_light.shadow_enabled = false
	_light.position = Vector3(0.0, 1.1, 0.0)
	add_child(_light)

	# 4. Billboarded pop-up prompt icon ("HOLD [Q] · ABSORB LIFE FORCE")
	_prompt_root = Node3D.new()
	_prompt_root.name = "Prompt"
	_prompt_root.position = Vector3(0.0, 2.35, 0.0)
	_prompt_root.visible = false
	add_child(_prompt_root)

	# Dark backing plate
	var bg := MeshInstance3D.new()
	var bg_quad := QuadMesh.new()
	bg_quad.size = Vector2(2.35, 0.78)
	bg.mesh = bg_quad
	bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bg_mat := StandardMaterial3D.new()
	bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bg_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bg_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	bg_mat.no_depth_test = true
	bg_mat.albedo_color = Color(0.04, 0.02, 0.07, 0.86)
	bg.material_override = bg_mat
	_prompt_root.add_child(bg)

	_prompt_label = Label3D.new()
	_prompt_label.text = "[ HOLD Q ]  ABSORB LIFE FORCE"
	_prompt_label.font_size = 34
	_prompt_label.outline_size = 10
	_prompt_label.modulate = Color(1.0, 0.86, 0.90)
	_prompt_label.outline_modulate = Color(0.18, 0.02, 0.08)
	_prompt_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_prompt_label.no_depth_test = true
	_prompt_label.position = Vector3(0.0, 0.16, 0.02)
	_prompt_root.add_child(_prompt_label)

	_sub_label = Label3D.new()
	var label_name := entry.display_name if entry else "Monster"
	var badge := entry.tier_badge() if entry else "EPIC"
	_sub_label.text = "%s  (%s)" % [label_name, badge]
	_sub_label.font_size = 24
	_sub_label.outline_size = 8
	_sub_label.modulate = accent.lerp(Color.WHITE, 0.35)
	_sub_label.outline_modulate = Color(0.05, 0.02, 0.08)
	_sub_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_sub_label.no_depth_test = true
	_sub_label.position = Vector3(0.0, -0.08, 0.02)
	_prompt_root.add_child(_sub_label)

	# Channel progress bar under the text (scales from 0 -> 1 while holding Q)
	_bar_fill = MeshInstance3D.new()
	var bar_quad := QuadMesh.new()
	bar_quad.size = Vector2(_bar_width, 0.10)
	_bar_fill.mesh = bar_quad
	_bar_fill.position = Vector3(0.0, -0.26, 0.03)
	_bar_fill.scale = Vector3(0.001, 1.0, 1.0)
	_bar_fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bar_mat := StandardMaterial3D.new()
	bar_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bar_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	bar_mat.no_depth_test = true
	bar_mat.albedo_color = accent * 2.2
	_bar_fill.material_override = bar_mat
	_prompt_root.add_child(_bar_fill)


## Called by a nearby champion to toggle the pop-up prompt and show hold-Q channel progress (0..1).
func set_prompt_state(show: bool, progress: float = 0.0) -> void:
	_prompt_shown = show
	_channel_ratio = clampf(progress, 0.0, 1.0)
	if _prompt_root:
		_prompt_root.visible = show and not absorbed
	if _bar_fill:
		_bar_fill.scale.x = maxf(_channel_ratio, 0.001)
		_bar_fill.visible = _channel_ratio > 0.01


func _process(delta: float) -> void:
	if absorbed:
		return
	_age += delta
	if _age >= _lifetime:
		queue_free()
		return
	var bob := sin(_age * 3.4) * 0.14
	var pulse := 1.0 + sin(_age * 5.2) * 0.1 + _channel_ratio * 0.35
	if _orb:
		_orb.position.y = 1.05 + bob
		_orb.scale = Vector3.ONE * pulse
	if _ring:
		_ring.position.y = 1.05 + bob
		_ring.rotation.y += (2.4 + _channel_ratio * 5.0) * delta
		_ring.rotation.x = sin(_age * 2.2) * 0.45
	if _light:
		_light.light_energy = (1.8 + _channel_ratio * 2.2) * (0.85 + 0.15 * sin(_age * 6.0))


## Consumes this essence, plays a soul-siphon burst toward `collector`, and returns its TrophyEntry.
func absorb(collector: Node3D) -> TrophyEntry:
	if absorbed:
		return null
	absorbed = true
	remove_from_group(GROUP_NAME)
	var parent := get_parent()
	if parent:
		var accent := Color(0.95, 0.16, 0.36) if (entry and (entry.is_final_boss or entry.tier >= EnemyArchetype.TIER_BOSS)) else Color(0.72, 0.24, 1.0)
		BurstEffect.ring(parent, global_position + Vector3.UP * 0.15, 2.6, accent, 0.5)
		if collector != null and is_instance_valid(collector):
			TetherBeam.spawn(parent, global_position + Vector3.UP * 1.0, collector, accent, Color(1.0, 0.8, 0.9), 0.45, 0.22, 1.1)
	queue_free()
	return entry
