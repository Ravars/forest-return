class_name ChollaBurrThrowState
extends EnemyState
## Lets go.

const RELEASE := 0.07
const DURATION := 0.35

var _elapsed: float = 0.0
var _thrown: bool = false


func enter(_context: Dictionary = {}) -> void:
	_elapsed = 0.0
	_thrown = false
	enemy.movement.stop_horizontal()
	enemy.anim_controller.play_scaled_to_duration(&"Throw", DURATION, 0.02, true)


func exit() -> void:
	var cholla := enemy as ChollaBurrEnemy
	cholla.show_burrs(cholla.burrs)
	cholla.start_attack_cooldown(cholla.burr_data.throw_cooldown)


func physics_update(delta: float) -> void:
	_elapsed += delta
	if not _thrown and _elapsed >= RELEASE and (enemy as ChollaBurrEnemy).burrs > 0:
		_thrown = true
		(enemy as ChollaBurrEnemy).throw_burr()
	if _elapsed >= DURATION:
		state_machine.transition_to(&"Scuttle")
