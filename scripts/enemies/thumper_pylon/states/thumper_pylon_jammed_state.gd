class_name ThumperPylonJammedState
extends EnemyState
## The weight is stuck in the floor. It tugs at it, helpless, and takes bonus damage.

const ENTER_TIME := 0.32
const FREE_TIME := 0.45

var _elapsed: float = 0.0
var _phase: int = 0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(context: Dictionary = {}) -> void:
	var pylon := enemy as ThumperPylonEnemy
	_elapsed = 0.0
	_phase = 0
	pylon.movement.halt_immediately()
	pylon.health.damage_multiplier = pylon.beat_data.jam_damage_multiplier
	pylon.anim_controller.play_scaled_to_duration(&"Jam_Enter", ENTER_TIME, 0.03, true)
	pylon.drop_weight(context.get("by", null))
	pylon.jammed.emit()


func exit() -> void:
	enemy.health.damage_multiplier = 1.0


func physics_update(delta: float) -> void:
	var pylon := enemy as ThumperPylonEnemy
	_elapsed += delta
	if _phase == 0 and _elapsed >= ENTER_TIME:
		_phase = 1
		pylon.anim_controller.play(&"Jam_Loop", 0.08)
	elif _phase == 1 and _elapsed >= pylon.beat_data.jam_duration - FREE_TIME:
		_phase = 2
		pylon.anim_controller.play_scaled_to_duration(&"Jam_Free", FREE_TIME, 0.08, true)
	elif _elapsed >= pylon.beat_data.jam_duration:
		state_machine.transition_to(&"Idle")
