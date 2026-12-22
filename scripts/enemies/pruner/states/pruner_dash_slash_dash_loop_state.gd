class_name PrunerDashSlashDashLoopState
extends EnemyState
## Ultra-fast forward horizontal dash streak along the locked lane,
## transitioning seamlessly into DashSlash_XCross upon closing in, hitting a wall, or reaching max distance.

var _distance_traveled: float = 0.0
var _dash_dir: Vector3 = Vector3.FORWARD


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var pruner := enemy as PrunerEnemy
	_distance_traveled = 0.0
	_dash_dir = pruner.get_locked_dash_direction()
	pruner.set_player_body_passthrough(true)
	pruner.movement.face_direction(_dash_dir, 1.0, 100.0)
	pruner.anim_controller.play(&"DashSlash_DashLoop", 0.04, true)
	pruner.emit_vfx_event(&"pruner_dash_start", {
		"direction": _dash_dir,
		"color": PrunerEnemy.COLOR_DANGER_CRIMSON,
	})


func exit() -> void:
	(enemy as PrunerEnemy).set_player_body_passthrough(false)


func physics_update(delta: float) -> void:
	var pruner := enemy as PrunerEnemy
	var data := pruner.dash_slash_data
	var step_vel := _dash_dir * data.dash_speed
	pruner.movement.apply_impulse(step_vel, 0.0, 0.1)
	_distance_traveled += data.dash_speed * delta

	var hit_wall := pruner.movement.has_hit_wall_along(_dash_dir, 0.35)

	var reached_target := false
	if pruner.sensor.has_valid_target():
		var dist := pruner.sensor.get_distance_to_target()
		if dist <= data.slash_proximity_distance and _distance_traveled >= 0.75:
			reached_target = true

	if hit_wall or reached_target or _distance_traveled >= data.max_dash_distance:
		state_machine.transition_to(&"DashSlash_XCross")
