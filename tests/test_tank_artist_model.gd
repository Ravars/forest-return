extends SceneTree
## The artist's Tank must move exactly like the Tank in the game: same bones, same clips, same timing.

var _failed: int = 0


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print("  [%s] %s" % ["PASS" if ok else "FAIL", what])
	_failed += int(not ok)


func _spawn(artist: bool, at: Vector3) -> PlayerTank:
	PlayerTank.use_artist_model = artist
	var tank := (load("res://scenes/player/tank/player_tank.tscn") as PackedScene).instantiate() as PlayerTank
	tank.position = at
	root.add_child(tank)
	tank.set_physics_process(false)
	tank.set_process(false)
	return tank


func _part(tank: PlayerTank, type: String) -> Node:
	return tank.visuals.find_children("*", type, true, false)[0]


func _run() -> void:
	var current := _spawn(false, Vector3.ZERO)
	var artist := _spawn(true, Vector3(6, 0, 0))
	await physics_frame
	_check(current.visuals.find_child("Tank_Body", true, false) != null, "The Tank keeps its own model by default")
	_check(artist.visuals.find_child("TankArtist_Body", true, false) != null, "The other one wears the artist's")
	var bones_a := _part(current, "Skeleton3D") as Skeleton3D
	var bones_b := _part(artist, "Skeleton3D") as Skeleton3D
	_check(bones_a.get_bone_count() == bones_b.get_bone_count(), "Same bones (%d)" % bones_b.get_bone_count())
	var clips_a := _part(current, "AnimationPlayer") as AnimationPlayer
	var clips_b := _part(artist, "AnimationPlayer") as AnimationPlayer
	var worst := 0.0
	var worst_clip := ""
	var late := 0.0
	var names := clips_a.get_animation_list()
	for clip in names:
		if not clips_b.has_animation(clip):
			_check(false, "Clip %s is missing" % clip)
			continue
		var length := clips_a.get_animation(clip).length
		late = maxf(late, absf(length - clips_b.get_animation(clip).length))
		for step in 9:
			for player: AnimationPlayer in [clips_a, clips_b]:
				player.play(clip)
				player.seek(length * step / 8.0, true)
				player.advance(0.0)
			for i in bones_a.get_bone_count():
				var name_of := bones_a.get_bone_name(i)
				var apart := bones_a.get_bone_global_pose(i).origin.distance_to(bones_b.get_bone_global_pose(bones_b.find_bone(name_of)).origin)
				if apart > worst:
					worst = apart
					worst_clip = "%s, %s" % [clip, name_of]
	_check(names.size() >= 23 and worst < 0.02, "All %d clips pose it the same (%.4f m at most: %s)" % [names.size(), worst, worst_clip])
	_check(late < 0.02, "And last as long (%.4f s)" % late)
	PlayerTank.use_artist_model = false
	current.free()
	artist.free()
	print("TANK ARTIST MODEL: %s" % ("ALL PASSED" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)
