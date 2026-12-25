extends EnemyState
## Death state for N3 The Magnet-Wench.

var winch: MagnetWenchEnemy
var _timer: float = 0.0


func enter(_data: Dictionary = {}) -> void:
	winch = enemy as MagnetWenchEnemy
	winch.is_jammed = false
	winch.clear_telegraph_line()
	winch.clear_active_hook()
	winch.movement.halt_immediately()
	winch.hook_coming_home = false
	_timer = winch.stats.death_duration
	winch.anim_controller.play(&"Death", 0.05)


func physics_update(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0 and winch.free_on_death:
		winch.queue_free()
