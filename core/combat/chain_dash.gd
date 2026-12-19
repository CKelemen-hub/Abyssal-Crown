class_name ChainDash
extends Node
## Runs a ChainDashEffect: moves the caster through its targets one after another,
## slicing each as it passes, then bursts every cut once more after a pause. Holds
## the caster (AbilityContext.hold_caster) from start to finish.
## Visual calls sit in the _vfx_ functions (placeholders until the Stitch effects).

var ctx: AbilityContext
var data: ChainDashEffect
var targets: Array[Node3D] = []

var _index := 0
var _hop_age := 0.0
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _hop_dir := Vector3.FORWARD
var _sliced: Array[Node3D] = []
var _burst_left := 0.0
var _holding := false


static func spawn(p_ctx: AbilityContext, p_data: ChainDashEffect, p_targets: Array[Node3D]) -> ChainDash:
	var dash := ChainDash.new()
	dash.ctx = p_ctx
	dash.data = p_data
	dash.targets = p_targets
	p_ctx.effects_parent.add_child(dash)
	return dash


## The enemies a chain dash from `ctx` would visit, in order: marked ones if any are
## in range (when the effect prefers them), otherwise all; each next one is the
## nearest to the last.
static func pick_targets(p_ctx: AbilityContext, p_data: ChainDashEffect) -> Array[Node3D]:
	var found := MeleeArc.query(p_ctx.world(), p_ctx.center, Vector3.FORWARD, p_data.search_radius, 360.0, p_ctx.target_mask)
	var alive: Array[Node3D] = []
	var marked: Array[Node3D] = []
	for body in found:
		var health := Health.of(body)
		if health == null or health.is_dead:
			continue
		alive.append(body)
		var status := StatusEffects.of(body)
		if status and status.is_marked():
			marked.append(body)
	var pool := marked if p_data.prefer_marked and not marked.is_empty() else alive
	return _nearest_chain(pool, p_ctx.center, p_data.max_targets)


static func _nearest_chain(pool: Array[Node3D], start: Vector3, count: int) -> Array[Node3D]:
	var left := pool.duplicate()
	var chain: Array[Node3D] = []
	var point := start
	while not left.is_empty() and chain.size() < count:
		var best: Node3D = left[0]
		var best_distance := INF
		for body: Node3D in left:
			var distance := Vector2(body.global_position.x - point.x, body.global_position.z - point.z).length()
			if distance < best_distance:
				best = body
				best_distance = distance
		chain.append(best)
		left.erase(best)
		point = best.global_position
	return chain


func _ready() -> void:
	_set_holding(true)
	_vfx_draw()
	_start_hop()


func _exit_tree() -> void:
	_set_holding(false)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(ctx.caster):
		_finish()
		return
	if _index < targets.size():
		_process_hop(delta)
		return
	_burst_left -= delta
	if _burst_left <= 0.0:
		_burst_all()
		_finish()


func _process_hop(delta: float) -> void:
	_hop_age += delta
	var t := clampf(_hop_age / maxf(data.hop_time, 0.01), 0.0, 1.0)
	ctx.caster.global_position = _from.lerp(_to, t)
	if t < 1.0:
		return
	_slice(targets[_index])
	_index += 1
	if _index < targets.size():
		_start_hop()
	else:
		_burst_left = data.burst_delay


func _start_hop() -> void:
	# Skip targets that vanished since the chain was planned.
	while _index < targets.size() and not is_instance_valid(targets[_index]):
		_index += 1
	if _index >= targets.size():
		_burst_left = data.burst_delay
		return
	var target := targets[_index]
	_from = ctx.caster.global_position
	var aim := target.global_position - _from
	aim.y = 0.0
	_hop_dir = aim.normalized() if aim.length() > 0.05 else ctx.direction
	var goal := target.global_position + _hop_dir * data.pass_distance
	goal.y = _from.y
	_to = _stop_at_walls(_from, goal)
	_hop_age = 0.0
	var time_left := (targets.size() - _index - 1) * data.hop_time + data.burst_delay
	_vfx_hop(_from, _to, time_left)


## Ends the dash short of any wall between `from` and `goal`.
func _stop_at_walls(from: Vector3, goal: Vector3) -> Vector3:
	var lift := Vector3.UP * 1.0
	var ray := PhysicsRayQueryParameters3D.create(from + lift, goal + lift, PhysicsLayers.WORLD)
	var wall := ctx.world().direct_space_state.intersect_ray(ray)
	if wall.is_empty():
		return goal
	var stop: Vector3 = wall["position"] - _hop_dir * 0.5 - lift
	stop.y = from.y
	return stop


func _slice(target: Node3D) -> void:
	if not is_instance_valid(target):
		return
	if Hits.deal(target, ctx.make_damage(data.slice_damage, _hop_dir * data.slice_knockback)):
		_sliced.append(target)
		ctx.report_hits(1)
	_vfx_slice(target)


func _burst_all() -> void:
	var hits := 0
	for target in _sliced:
		if not is_instance_valid(target):
			continue
		var health := Health.of(target)
		if health == null or health.is_dead:
			continue
		var away := target.global_position - ctx.caster.global_position
		away.y = 0.0
		if Hits.deal(target, ctx.make_damage(data.burst_damage, away.normalized() * data.burst_knockback)):
			hits += 1
		_vfx_burst(target)
	ctx.report_hits(hits)


func _finish() -> void:
	set_physics_process(false)
	_set_holding(false)
	queue_free()


func _set_holding(on: bool) -> void:
	if on == _holding:
		return
	_holding = on
	ctx.hold_caster(on)
	if data.invulnerable:
		var health := Health.of(ctx.caster)
		if health:
			health.invulnerable = on


# --- Visuals (placeholders; the Stitch effects replace these) --------------------

func _vfx_draw() -> void:
	if not is_instance_valid(ctx.caster):
		return
	if ctx.show_vfx(data.vfx_id, {"stage": &"draw", "center": ctx.caster.global_position}):
		return
	BurstEffect.ring(ctx.effects_parent, ctx.caster.global_position, 1.6, ctx.color, 0.25)


## A thin, nearly straight line left along the dash, which lasts until the cuts burst.
func _vfx_hop(from: Vector3, to: Vector3, time_left: float) -> void:
	if ctx.show_vfx(data.vfx_id, {"stage": &"hop", "from": from, "to": to, "hold_time": time_left}):
		return
	var lift := Vector3.UP * 1.0
	LightningArc.spawn(ctx.effects_parent, from + lift, to + lift, ctx.color.lerp(Color.WHITE, 0.45), time_left + 0.1, 0.05, 0.06)


func _vfx_slice(target: Node3D) -> void:
	if ctx.show_vfx(data.vfx_id, {"stage": &"slice", "center": target.global_position, "direction": _hop_dir}):
		return
	var origin := target.global_position + Vector3.UP * 1.0 - _hop_dir * 0.6
	SlashEffect.spawn(ctx.effects_parent, origin, _hop_dir, 1.8, 50.0, ctx.color)


func _vfx_burst(target: Node3D) -> void:
	if ctx.show_vfx(data.vfx_id, {"stage": &"burst", "center": target.global_position}):
		return
	var point := target.global_position + Vector3.UP * 1.0
	BurstEffect.ball(ctx.effects_parent, point, 0.8, ctx.color, 0.2)
	LightningArc.spawn(ctx.effects_parent, point + Vector3(-0.7, 0.6, 0.0), point + Vector3(0.7, -0.6, 0.0), ctx.color.lerp(Color.WHITE, 0.45), 0.18, 0.06, 0.08)
