extends SceneTree
## Bake a separate combat idle for the playable storm040 rig.
const OUTPUT := "res://game/champions/storm/combat_idle.tres"


func _initialize() -> void:
	call_deferred("_bake")


func _bake() -> void:
	var actor := preload("res://assets/characters/storm/storm040.glb").instantiate()
	root.add_child(actor)
	var player := actor.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var rig := actor.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var clip := player.get_animation("idle").duplicate() as Animation
	clip.resource_name = "combat_idle"
	clip.loop_mode = Animation.LOOP_LINEAR
	clip.length = 3.2
	# Retime the original weight shift and cloth tracks to a slower breath.
	for track in clip.get_track_count():
		for key in range(clip.track_get_key_count(track) - 1, -1, -1):
			clip.track_set_key_time(track, key, clip.track_get_key_time(track, key) * 1.6)
	var arms := ["LeftUpperArm", "LeftLowerArm", "RightUpperArm", "RightLowerArm"]
	var path := actor.get_path_to(rig)
	var tracks := {}
	for bone in arms:
		var target := NodePath(str(path) + ":" + bone)
		var old := clip.find_track(target, Animation.TYPE_ROTATION_3D)
		if old >= 0:
			clip.remove_track(old)
	for bone in arms:
		var track := clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(track, NodePath(str(path) + ":" + bone))
		tracks[bone] = track
	player.play("idle")
	for sample in 17:
		var phase := float(sample) / 16.0
		player.seek(phase * 2.0, true)
		var breath := sin(TAU * phase)
		var drift := cos(TAU * phase)
		# Rig space is +Z forward. Keep elbows outside the coat and hands ahead of the belt.
		var directions := [
			Vector3(0.14, -0.30, -0.02 + 0.014 * breath),
			Vector3(-0.055, -0.20 + 0.016 * breath, 0.17),
			Vector3(-0.155 - 0.009 * drift, -0.29, 0.03),
			Vector3(0.065, -0.11 + 0.025 * breath, 0.24 + 0.01 * drift),
		]
		for i in arms.size():
			var id := rig.find_bone(arms[i])
			var tip := rig.find_bone(arms[i].replace("UpperArm", "LowerArm") if i % 2 == 0 else arms[i].replace("LowerArm", "Hand"))
			var pose := rig.get_bone_global_pose(id)
			var current := rig.get_bone_global_pose(tip).origin - pose.origin
			var turn := Quaternion(current.normalized(), directions[i].normalized())
			var parent := rig.get_bone_global_pose(rig.get_bone_parent(id)).basis
			var local := (parent.inverse() * Basis(turn) * pose.basis).get_rotation_quaternion()
			rig.set_bone_pose_rotation(id, local)
			clip.rotation_track_insert_key(tracks[arms[i]], phase * clip.length, local)
	var result := ResourceSaver.save(clip, OUTPUT)
	actor.free()
	quit(result)
