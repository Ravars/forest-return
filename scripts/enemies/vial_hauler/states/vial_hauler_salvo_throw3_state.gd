class_name VialHaulerSalvoThrow3State
extends EnemyState
## 0.75s Active Triple-Salvo: Hurls 3 spinning glass chemical flasks in staggered beats.

var _elapsed: float = 0.0
var _thrown_count: int = 0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return true


func enter(_context: Dictionary = {}) -> void:
	var hauler := enemy as VialHaulerEnemy
	_elapsed = 0.0
	_thrown_count = 0
	hauler.movement.halt_immediately()
	hauler.anim_controller.play_scaled_to_duration(
		&"Salvo_Throw3",
		hauler.salvo_data.salvo_throw_duration,
		0.04,
		true
	)


func exit() -> void:
	var hauler := enemy as VialHaulerEnemy
	hauler.clear_salvo_telegraphs()


func physics_update(delta: float) -> void:
	var hauler := enemy as VialHaulerEnemy
	var data := hauler.salvo_data
	_elapsed += delta

	var total := maxi(data.salvo_count, 1)
	var step := data.salvo_throw_duration / float(total + 1)
	while _thrown_count < total and _elapsed >= step * float(_thrown_count + 1):
		hauler.launch_salvo_flask(_thrown_count)
		_thrown_count += 1

	if _elapsed >= data.salvo_throw_duration:
		state_machine.transition_to(&"Salvo_Reload")
