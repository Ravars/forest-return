class_name WeedWackerSawWedgedState
extends EnemyState
## Blade stuck in a trash cube or dumpster: open to bonus damage, then it rips free with a Saw Spin.

var _elapsed: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var ww := enemy as WeedWackerEnemy
	_elapsed = 0.0
	ww.movement.halt_immediately()
	ww.health.damage_multiplier = ww.charge_attack.stunned_damage_multiplier
	ww.anim_controller.play(&"WallCrash_StunLoop", 0.06, 1.0, true)


func exit() -> void:
	(enemy as WeedWackerEnemy).health.damage_multiplier = 1.0


func physics_update(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= (enemy as WeedWackerEnemy).charge_attack.wedged_duration:
		state_machine.transition_to(&"Spin_Windup")
