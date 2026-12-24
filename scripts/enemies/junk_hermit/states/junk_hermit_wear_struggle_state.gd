class_name JunkHermitWearStruggleState
extends EnemyState
## Half-way into the new shell and stuck there: its big opening.

const POP_TIME := 0.4

var _remaining: float = 0.0
var _popped: bool = false


func can_be_interrupted_by_light_hit() -> bool:
	return false


func enter(context: Dictionary = {}) -> void:
	var hermit := enemy as JunkHermitEnemy
	_remaining = hermit.hermit_data.wear_duration
	_popped = false
	hermit.movement.halt_immediately()
	if context.get("prop", false) and hermit.ai.can_still_take(hermit.ai.wanted):
		hermit.ai.take_wanted()
	else:
		hermit.wear(JunkHermitEnemy.Shell.LID)
	hermit.is_open = true
	hermit.health.damage_multiplier = hermit.hermit_data.wear_damage_multiplier
	hermit.anim_controller.play(&"Wear_Struggle", 0.08)


func exit() -> void:
	var hermit := enemy as JunkHermitEnemy
	hermit.is_open = false
	hermit.health.damage_multiplier = 1.0


func physics_update(delta: float) -> void:
	var hermit := enemy as JunkHermitEnemy
	_remaining -= delta
	if not _popped and _remaining <= 0.0:
		_popped = true
		hermit.is_open = false
		hermit.health.damage_multiplier = 1.0
		hermit.anim_controller.play_scaled_to_duration(&"Wear_Done", POP_TIME, 0.04, true)
		hermit.emit_vfx_event(&"shell_on", {})
	if _remaining <= -POP_TIME:
		hermit.start_attack_cooldown(0.5)
		state_machine.transition_to(&"Hidden")
