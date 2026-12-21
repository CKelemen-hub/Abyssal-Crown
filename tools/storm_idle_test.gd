extends SceneTree
## Check the active gameplay animation, including the return from movement.
func _initialize() -> void:
	call_deferred("_test")


func _test() -> void:
	var body := ChampionBody.create(load("res://game/champions/storm/storm.tres"))
	root.add_child(body)
	var anim := body._anim
	var rig := ChampionBody._find_skeleton(body._model_root)
	var failed := anim.current_animation != "combat_idle"
	var length := anim.current_animation_length
	var start := Vector3.ZERO
	var motion := 0.0
	for i in 33:
		anim.seek(length * i / 32.0, true)
		for side in ["Left", "Right"]:
			var hand := rig.get_bone_global_pose(rig.find_bone(side + "Hand")).origin
			var shoulder := rig.get_bone_global_pose(rig.find_bone(side + "UpperArm")).origin
			if hand.y > shoulder.y - 0.28 or absf(hand.x) > 0.48:
				push_error("Arm out of stance at sample %d: %s" % [i, hand])
				failed = true
			if side == "Right":
				if i == 0:
					start = hand
				motion = maxf(motion, hand.distance_to(start))
				if i == 32 and hand.distance_to(start) > 0.003:
					push_error("Idle has a visible wrist discontinuity")
					failed = true
	if motion < 0.01 or not anim.get_animation("combat_idle").loop_mode == Animation.LOOP_LINEAR:
		failed = true
	body.set_moving(true)
	await process_frame
	await process_frame
	if anim.current_animation != "run":
		failed = true
	body.set_moving(false)
	await process_frame
	await process_frame
	if anim.current_animation != "combat_idle":
		failed = true
	print("Storm idle ", length, " s, wrist travel ", motion, " m, failed ", failed)
	body.queue_free()
	quit(int(failed))
