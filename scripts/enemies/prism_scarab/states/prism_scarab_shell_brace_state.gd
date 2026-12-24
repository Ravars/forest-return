class_name PrismScarabShellBraceState
extends EnemyState
## Ducks as a hit glances off.

var _left: float = 0.0


func enter(context: Dictionary = {}) -> void:
	_left = enemy.stats.hit_react_duration
	enemy.movement.stop_horizontal()
	enemy.anim_controller.play_scaled_to_duration(&"Hit_React" if context.get("heavy", false) else &"Reflect_BraceDeflect", _left, 0.03, true)


func physics_update(delta: float) -> void:
	var scarab := enemy as PrismScarabEnemy
	_left -= delta
	scarab.movement.stop_horizontal()
	# Being hit without end must not keep it shut for ever.
	if scarab.is_attack_ready() and scarab.is_engaged() and scarab.sensor.get_distance_to_target() <= scarab.scarab_data.trigger_distance:
		state_machine.transition_to(&"Prism_Open")
	elif _left <= 0.0:
		state_machine.transition_to(&"Move_March")
