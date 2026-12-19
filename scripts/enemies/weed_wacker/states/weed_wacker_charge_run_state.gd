class_name WeedWackerChargeRunState
extends EnemyState
## Active unstoppable ram charge with continuous front sawblade Hitbox3D and hyper-armor.
## Outcome A: Reaches max_charge_distance in open space -> Charge_Brake.
## Outcome B: Collides with a wall/pillar -> WallCrash_Impact.

var _charge_direction: Vector3 = Vector3.FORWARD
var _distance_traveled: float = 0.0
var _last_position: Vector3 = Vector3.ZERO


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(context: Dictionary = {}) -> void:
	var ww := enemy as WeedWackerEnemy
	var attack := ww.charge_attack
	_distance_traveled = 0.0
	_last_position = ww.global_position
	ww.cancel_flinch()

	_charge_direction = context.get("charge_direction", ww.movement.get_forward())
	if _charge_direction.length_squared() < 0.0001:
		_charge_direction = ww.movement.get_forward()
	_charge_direction = _charge_direction.normalized()

	ww.movement.face_direction(_charge_direction, 1.0, 20.0)
	var hit_data := attack.build_hit_data(_charge_direction, ww)
	ww.saw_hitbox.activate(hit_data)
	ww.anim_controller.play(&"Charge_Run", 0.04, 1.0, true)
	ww.emit_vfx_event(&"charge_run_start", {"direction": _charge_direction})


func exit() -> void:
	var ww := enemy as WeedWackerEnemy
	ww.saw_hitbox.deactivate()


func physics_update(_delta: float) -> void:
	var ww := enemy as WeedWackerEnemy
	var attack := ww.charge_attack

	# Measure distance moved since previous physics frame.
	var step := ww.global_position - _last_position
	step.y = 0.0
	_distance_traveled += step.length()
	_last_position = ww.global_position

	# Outcome B: Wall or pillar collision triggers WallCrash_Impact!
	if ww.movement.has_hit_wall_along(_charge_direction, attack.wall_normal_dot_threshold, 1):
		state_machine.transition_to(&"WallCrash_Impact", {"charge_direction": _charge_direction})
		return

	# Outcome A: Reached max charge distance in open space -> Charge_Brake.
	if _distance_traveled >= attack.max_charge_distance:
		state_machine.transition_to(&"Charge_Brake", {"charge_direction": _charge_direction})
		return

	var speed_mult := attack.charge_speed / maxf(ww.stats.move_speed, 0.1)
	ww.movement.set_move_direction(_charge_direction, speed_mult, 12.0)
