class_name SaguaroBruiserVfx
extends DesertEnemyVfx
## Effects of 21 The Saguaro-Bruiser.


func show_attack(attack: StringName) -> void:
	var bruiser := _enemy as SaguaroBruiserEnemy
	var data := bruiser.bruiser_data
	var host := bruiser.get_parent()
	var time := bruiser.windup_time(attack)
	if attack == &"Hook":
		# The fill runs from its left to its right, as the fist will.
		var points := PackedVector3Array()
		for i in 13:
			var angle := deg_to_rad(lerpf(data.hook_half_angle, -data.hook_half_angle, i / 12.0))
			points.append(ground() + bruiser.movement.get_forward().rotated(Vector3.UP, angle) * data.hook_reach * 0.58)
		add_warning(CentipedeFx.lane(host, points, data.hook_reach * 0.84, time, COLOR_WARN))
	else:
		add_warning(CentipedeFx.telegraph(host, bruiser.strike_centre(attack) + Vector3(0.0, 0.08, 0.0), data.clap_radius if attack == &"Clap" else data.slam_radius, time, COLOR_WARN))


func _eye_look() -> Array:
	match _state:
		&"Hook_Windup", &"Slam_Windup", &"Clap_Windup": return blinking(true)
		&"Hook", &"Slam", &"Clap": return [COLOR_HOT, 3.0]
		&"Recover", &"Arm_Break": return blinking(false)
		&"Death": return [COLOR_WARN, 0.0]
	return [COLOR_WARN, 1.5]


func _puff(host: Node) -> float:
	if _state == &"Walk":
		CentipedeFx.burst(host, ground(), CentipedeFx.PUFF, Color(COLOR_SAND, 0.5), 3, 1.4, 0.5, 0.5, -0.5)
		return 0.6
	return 0.3


func _on_vfx_event(event_name: StringName, payload: Dictionary) -> void:
	var bruiser := _enemy as SaguaroBruiserEnemy
	var host := bruiser.get_parent()
	var middle := bruiser.global_position + Vector3(0.0, 1.3, 0.0)
	match event_name:
		&"strike":
			if payload["attack"] == &"Hook":
				var at := bruiser.global_transform
				at.origin += Vector3(0.0, 0.9, 0.0)
				CentipedeFx.slash(host, at.orthonormalized(), 1.1, bruiser.bruiser_data.hook_reach, -bruiser.bruiser_data.hook_half_angle, bruiser.bruiser_data.hook_half_angle * 2.0, COLOR_HOT, 0.2)
				trauma(0.12)
				return
			var clap: bool = payload["attack"] == &"Clap"
			var spot := bruiser.strike_centre(payload["attack"]) + Vector3(0.0, 0.08, 0.0)
			CentipedeFx.shockwave(host, spot, bruiser.bruiser_data.clap_radius if clap else bruiser.bruiser_data.slam_radius, COLOR_HOT, 0.32)
			CentipedeFx.dust_ring(host, spot, 0.9, COLOR_SAND, 22 if clap else 14, 4.6)
			CentipedeFx.burst(host, spot, CentipedeFx.SHARD, Color("#BC8E6C"), 14, 6.0, 0.6, 0.22, 14.0)
			trauma(0.34 if clap else 0.24)
		&"arm_hurt":
			CentipedeFx.burst(host, _arm_at(payload["arm"]), CentipedeFx.SHARD, COLOR_CACTUS, 5, 4.5, 0.4, 0.16, 12.0)
		&"arm_off":
			var spot := _arm_at(payload["arm"])
			star(spot, COLOR_GOLD, 2.4)
			CentipedeFx.burst(host, spot, CentipedeFx.SPARK, COLOR_GOLD, 14, 7.0, 0.35, 0.2, 9.0)
			CentipedeFx.burst(host, spot, CentipedeFx.SHARD, COLOR_CACTUS, 14, 6.0, 0.7, 0.26, 13.0)
			_drop_arm(payload["arm"], payload["mesh"], payload["direction"])
			trauma(0.26)
		&"death":
			CentipedeFx.burst(host, middle, CentipedeFx.SHARD, COLOR_CACTUS, 18, 6.0, 0.8, 0.3, 13.0)
			CentipedeFx.burst(host, middle + Vector3.UP, CentipedeFx.PETAL, Color("#F0569A"), 14, 3.5, 1.2, 0.24, 2.0)
			trauma(0.2)


func _arm_at(arm: StringName) -> Vector3:
	return _enemy.global_transform * Vector3(-0.8 if arm == SaguaroBruiserEnemy.LEFT else 0.8, 1.5, 0.0)


## The broken arm tumbles off and sinks into the sand.
func _drop_arm(arm: StringName, mesh: Mesh, push: Vector3) -> void:
	var pivot := Node3D.new()
	var limb := MeshInstance3D.new()
	limb.mesh = mesh
	limb.position = -Vector3(0.9 if arm == SaguaroBruiserEnemy.LEFT else -0.9, 1.6, 0.1)
	pivot.add_child(limb)
	_enemy.get_parent().add_child(pivot)
	pivot.global_transform = Transform3D(_enemy.global_basis.orthonormalized().rotated(Vector3.UP, PI), _arm_at(arm))
	push.y = 0.0
	var side := _enemy.global_basis.x.normalized() * (-1.0 if arm == SaguaroBruiserEnemy.LEFT else 1.0)
	var land := pivot.global_position + (side + push.normalized() * 0.8) * 1.3
	var floor_y := _enemy.global_position.y + 0.25
	var tw := pivot.create_tween()
	tw.tween_property(pivot, ^"global_position", Vector3(land.x, floor_y, land.z), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(pivot, ^"rotation", pivot.rotation + Vector3(PI * 0.5, 0.0, side.x * 2.0), 0.5)
	tw.tween_interval(1.2)
	tw.tween_property(pivot, ^"global_position:y", floor_y - 0.9, 0.7)
	tw.tween_callback(pivot.queue_free)
