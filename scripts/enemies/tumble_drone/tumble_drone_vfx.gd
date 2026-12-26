class_name TumbleDroneVfx
extends DesertEnemyVfx
## Effects of 20 The Tumble-Drone.

const COLOR_TWIG := Color("#9C6E3E")

var _trail: CPUParticles3D = null


func show_lane() -> void:
	var drone := _enemy as TumbleDroneEnemy
	var data := drone.drone_data
	var length := drone.trace_lane(drone.roll_direction, data.roll_distance)
	add_warning(CentipedeFx.lane(drone.get_parent(), PackedVector3Array([ground(), ground() + drone.roll_direction * length]), data.roll_radius * 1.8, data.windup_duration, COLOR_WARN))


func _eye_look() -> Array:
	match _state:
		&"Roll_Windup": return blinking(true)
		&"Roll_AttackLoop": return [COLOR_GOLD if (_enemy as TumbleDroneEnemy).is_hit_back else COLOR_HOT, 3.5]
		&"Dizzy", &"Hit_React": return blinking(false)
		&"Death": return [COLOR_WARN, 0.0]
	return [COLOR_WARN, 1.5]


func _puff(host: Node) -> float:
	match _state:
		&"Drift":
			CentipedeFx.burst(host, ground(), CentipedeFx.PUFF, Color(COLOR_SAND, 0.35), 1, 1.0, 0.4, 0.35, -0.4)
			return 0.32
		&"Roll_Windup":
			CentipedeFx.burst(host, ground(), CentipedeFx.PUFF, COLOR_SAND, 2, 2.6, 0.4, 0.4, -0.4, Vector3.UP * 0.5 - (_enemy as TumbleDroneEnemy).roll_direction, 25.0)
			return 0.07
		&"Roll_AttackLoop":
			CentipedeFx.burst(host, ground(), CentipedeFx.PUFF, COLOR_SAND, 2, 1.8, 0.45, 0.55, -0.5)
			CentipedeFx.burst(host, ground(), CentipedeFx.SHARD, COLOR_TWIG, 1, 4.0, 0.4, 0.14, 12.0)
			return 0.05
		&"Dizzy":
			star(_enemy.global_position + Vector3(cos(_clock * 5.0) * 0.5, 1.3, sin(_clock * 5.0) * 0.5), COLOR_GOLD, 0.5)
			return 0.2
	return 0.2


func _on_state_changed(from: StringName, to: StringName) -> void:
	super._on_state_changed(from, to)
	if to != &"Roll_AttackLoop" and is_instance_valid(_trail):
		_trail.emitting = false
		CentipedeFx.free_after(_trail, 0.6)
		_trail = null


func _on_vfx_event(event_name: StringName, payload: Dictionary) -> void:
	var host := _enemy.get_parent()
	var middle := _enemy.global_position + Vector3(0.0, 0.6, 0.0)
	match event_name:
		&"struck":
			star(middle, COLOR_HOT, 1.6)
			trauma(0.18)
		&"hit_back":
			star(middle, COLOR_GOLD, 2.6)
			CentipedeFx.burst(host, middle, CentipedeFx.SPARK, COLOR_GOLD, 16, 8.0, 0.3, 0.2, 8.0)
			trauma(0.2)
			if not is_instance_valid(_trail):
				_trail = CentipedeFx.make_particles(CentipedeFx.GLOW, COLOR_GOLD, 16, 0.4, 0.35, 0.8, 0.0)
				_trail.local_coords = false
				_trail.position.y = 0.55
				add_child(_trail)
				_trail.emitting = true
		&"bowled":
			star(payload["at"], COLOR_GOLD, 2.0)
			CentipedeFx.burst(host, payload["at"], CentipedeFx.SPARK, COLOR_GOLD, 12, 8.0, 0.3, 0.2, 8.0)
			trauma(0.2)
		&"crash":
			CentipedeFx.dust_ring(host, ground(), 0.7, COLOR_SAND, 12, 3.2)
			CentipedeFx.burst(host, middle, CentipedeFx.SHARD, COLOR_TWIG, 14, 6.0, 0.6, 0.2, 13.0)
			trauma(0.22)
		&"death":
			CentipedeFx.burst(host, middle, CentipedeFx.SHARD, COLOR_TWIG, 20, 6.5, 0.7, 0.24, 13.0)
			CentipedeFx.dust_ring(host, ground(), 0.6, COLOR_SAND, 9, 2.4)
