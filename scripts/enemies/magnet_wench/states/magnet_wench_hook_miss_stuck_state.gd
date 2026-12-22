extends EnemyState
## 1.3s Punish state when the magnetic claw misses and buries into the floor.
## Exposed winch gear takes bonus damage (1.35x) while jammed.

var winch: MagnetWenchEnemy
var _timer: float = 0.0


func enter(_data: Dictionary = {}) -> void:
	winch = enemy as MagnetWenchEnemy
	winch.is_jammed = true
	winch.movement.halt_immediately()
	_timer = winch.hook_data.miss_stuck_duration
	winch.anim_controller.play(&"Hook_MissStuck", 0.06)
	winch.hook_jammed.emit()


func exit() -> void:
	if winch != null:
		winch.is_jammed = false
		winch.clear_active_hook()


func physics_update(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		winch.start_attack_cooldown(winch.hook_data.attack_cooldown)
		state_machine.transition_to(&"Idle")
