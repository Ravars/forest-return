extends EnemyState
## Hit reaction state for N3 The Magnet-Wench.

var winch: MagnetWenchEnemy
var _timer: float = 0.0


func enter(_data: Dictionary = {}) -> void:
	winch = enemy as MagnetWenchEnemy
	winch.clear_telegraph_line()
	winch.clear_active_hook()
	winch.movement.halt_immediately()
	winch.hook_coming_home = false
	_timer = winch.stats.hit_react_duration
	winch.anim_controller.play(&"Hit_React", 0.05)


func physics_update(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		winch.start_state_delay(0.35)
		state_machine.transition_to(&"Idle")
