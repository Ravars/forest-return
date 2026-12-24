class_name MirrorLilyFlashFireState
extends EnemyState
## Lets the light go. If the player was not in it, the lily has only blinded itself.

const DURATION := 0.4

var _left: float = 0.0
var _missed: bool = false


func enter(_context: Dictionary = {}) -> void:
	var lily := enemy as MirrorLilyEnemy
	_left = DURATION
	lily.movement.halt_immediately()
	lily.anim_controller.play_scaled_to_duration(&"Flash_Fire", DURATION, 0.02, true)
	lily.start_attack_cooldown(lily.lily_data.glare_cooldown)
	_missed = not lily.fire_glare()


func exit() -> void:
	(enemy as MirrorLilyEnemy).is_turned = false


func physics_update(delta: float) -> void:
	_left -= delta
	enemy.movement.stop_horizontal()
	if _left <= 0.0:
		var next := &"Drift_Move" if (enemy as MirrorLilyEnemy).ai.is_alone else &"Mirror_Hold"
		state_machine.transition_to(&"Crack_Daze" if _missed else next)
