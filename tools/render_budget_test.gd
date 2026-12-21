extends SceneTree

func _initialize() -> void:
	call_deferred("check")


func check() -> void:
	var budget = root.get_node("RenderBudget")
	assert(budget._scale_for(Vector2i(2560, 1440)) == 1.0)
	assert(is_equal_approx(budget._scale_for(Vector2i(3840, 2160)), 2.0 / 3.0))
	for i in 250:
		budget._sample(1.0/45)
	assert(budget._height == 1080)
	assert(is_equal_approx(root.mesh_lod_threshold, 2.0))
	var spec := FxKit.Burst.new()
	spec.amount = 50
	assert(FxKit.burst(root, Vector3.ZERO, spec).amount == 30)
	spec.amount = 6
	assert(FxKit.burst(root, Vector3.ZERO, spec).amount == 6)
	assert(budget._scale_for(Vector2i(2560, 1440)) == 0.75)
	assert(budget._scale_for(Vector2i(1280, 720)) == 1.0)
	for i in 1000:
		budget._sample(1.0/60)
	assert(budget._height == 1440)
	assert(is_equal_approx(root.mesh_lod_threshold, 1.0))
	assert(is_equal_approx(root.get_meta(&"burst_density"), 1.0))
	print("PASS scale, LOD and particles")
	quit()
