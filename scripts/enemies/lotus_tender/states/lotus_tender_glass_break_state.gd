class_name LotusTenderGlassBreakState
extends EnemyState
## The column bursts and the flower hangs: its one long opening.

const BURST := 0.8

var _elapsed: float = 0.0
var _drooped: bool = false


func can_be_interrupted_by_light_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var tender := enemy as LotusTenderEnemy
	_elapsed = 0.0
	_drooped = false
	tender.movement.halt_immediately()
	tender.health.damage_multiplier = tender.tender_data.wilt_damage_multiplier
	tender.anim_controller.play_scaled_to_duration(&"GlassBreak_Wilt", BURST, 0.04, true)


func exit() -> void:
	enemy.health.damage_multiplier = 1.0
	enemy.start_attack_cooldown(1.2)


func physics_update(delta: float) -> void:
	_elapsed += delta
	enemy.movement.stop_horizontal()
	if not _drooped and _elapsed >= BURST:
		_drooped = true
		enemy.anim_controller.play(&"Wilt_Daze", 0.1)
	if _elapsed >= (enemy as LotusTenderEnemy).tender_data.wilt_duration:
		state_machine.transition_to(&"Move_Follow")
