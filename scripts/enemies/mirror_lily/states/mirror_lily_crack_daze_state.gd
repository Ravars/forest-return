class_name MirrorLilyCrackDazeState
extends EnemyState
## Hangs low with dull glass: nothing bounces and every hit counts for more.

var _left: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func enter(context: Dictionary = {}) -> void:
	var lily := enemy as MirrorLilyEnemy
	var cracked: bool = context.get("cracked", false)
	_left = lily.lily_data.cracked_duration if cracked else lily.lily_data.missed_duration
	lily.is_turned = false
	lily.set_open(lily.lily_data.cracked_damage_multiplier if cracked else lily.lily_data.missed_damage_multiplier)
	lily.movement.halt_immediately()
	lily.anim_controller.play(&"Crack_Daze", 0.12)
	if cracked:
		lily.emit_vfx_event(&"cracked", {})


func exit() -> void:
	(enemy as MirrorLilyEnemy).set_open(1.0)


func physics_update(delta: float) -> void:
	_left -= delta
	enemy.movement.stop_horizontal()
	if _left <= 0.0:
		state_machine.transition_to(&"Mend")
