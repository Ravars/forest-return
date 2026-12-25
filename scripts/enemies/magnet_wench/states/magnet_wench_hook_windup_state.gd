extends EnemyState
## 0.65s Windup telegraph: the boom rears back while the coil draws in scrap, over a lane as wide as the hook.
## Tracks target for the first half of windup, then locks aim so player can sidestep cleanly.

var winch: MagnetWenchEnemy
var _timer: float = 0.0
var _lock_threshold: float = 0.30
var _is_locked: bool = false


func enter(_data: Dictionary = {}) -> void:
	winch = enemy as MagnetWenchEnemy
	winch.is_jammed = false
	_is_locked = false
	winch.movement.halt_immediately()
	_timer = winch.hook_data.windup_duration
	_lock_threshold = winch.hook_data.windup_duration * 0.45
	var aim: Vector3 = winch.sensor.get_direction_to_target() if winch.sensor.has_valid_target() else winch.movement.get_forward()
	winch.show_telegraph_line(aim)
	winch.anim_controller.play(&"Hook_Windup", 0.08)


func exit() -> void:
	if winch != null:
		winch.clear_telegraph_line()


func physics_update(delta: float) -> void:
	if _timer > _lock_threshold and winch.sensor.has_valid_target():
		var dir: Vector3 = winch.sensor.get_direction_to_target()
		winch.movement.face_direction(dir, delta)
		winch.show_telegraph_line(dir)
	elif _timer <= _lock_threshold and not _is_locked:
		_is_locked = true
		winch.emit_vfx_event(&"aim_locked")

	_timer -= delta
	if _timer <= 0.0:
		state_machine.transition_to(&"Hook_LaunchAndPull")
