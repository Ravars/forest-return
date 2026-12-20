class_name PrunerDashSlashBladeLockState
extends EnemyState
## 0.60s Recovery / Punish Window:
## Shears cross-locked shut trembling with sparks; zero mobility and fully interruptible.

var _elapsed: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	var pruner := enemy as PrunerEnemy
	var data := pruner.dash_slash_data
	_elapsed = 0.0

	pruner.movement.halt_immediately()
	pruner.start_attack_cooldown(data.cooldown)
	pruner.anim_controller.play_scaled_to_duration(
		&"DashSlash_BladeLock",
		data.blade_lock_duration,
		0.05,
		true
	)
	pruner.spawn_blade_lock_sparks()
	pruner.emit_vfx_event(&"pruner_blade_lock", {
		"duration": data.blade_lock_duration,
		"color": PrunerEnemy.COLOR_SPARK_AMBER,
	})


func physics_update(delta: float) -> void:
	var pruner := enemy as PrunerEnemy
	_elapsed += delta
	if _elapsed >= pruner.dash_slash_data.blade_lock_duration:
		pruner.start_state_delay()
		state_machine.transition_to(&"Move_Stalk")
