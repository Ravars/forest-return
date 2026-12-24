class_name BioVatSentinelVatBreakState
extends EnemyState
## The vat bursts, the eye shorts out and it hangs there until it restarts.

const BURST := 0.9
const REBOOT := 0.6

var _elapsed: float = 0.0
var _step: int = 0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var sentinel := enemy as BioVatSentinelEnemy
	_elapsed = 0.0
	_step = 0
	sentinel.movement.halt_immediately()
	sentinel.vfx.hide_all()
	sentinel.health.damage_multiplier = sentinel.sentinel_data.stun_damage_multiplier
	sentinel.anim_controller.play_scaled_to_duration(&"TankBreak_ShortCircuit", BURST, 0.03, true)


func exit() -> void:
	enemy.health.damage_multiplier = 1.0


func physics_update(delta: float) -> void:
	var stunned := (enemy as BioVatSentinelEnemy).sentinel_data.stun_duration
	_elapsed += delta
	enemy.movement.stop_horizontal()
	if _step == 0 and _elapsed >= BURST:
		_step = 1
		enemy.anim_controller.play(&"Stunned_Loop", 0.1)
	elif _step == 1 and _elapsed >= stunned:
		_step = 2
		enemy.anim_controller.play_scaled_to_duration(&"Reboot", REBOOT, 0.08, true)
	elif _step == 2 and _elapsed >= stunned + REBOOT:
		enemy.start_attack_cooldown(0.8)
		state_machine.transition_to(&"Aim_Track")
