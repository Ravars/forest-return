class_name CompactorScrapSpitState
extends EnemyState
## Crammed attack: rears back, lobs three scrap cubes across the player, then shrinks back.
## The landing discs lock when the windup starts. Only a heavy hit interrupts the windup.

var _elapsed: float = 0.0
var _fired: bool = false
var _targets: Array[Vector3] = []


func can_be_interrupted_by_light_hit() -> bool:
	return _fired


func can_be_interrupted_by_heavy_hit() -> bool:
	return true


func enter(_context: Dictionary = {}) -> void:
	var compactor := enemy as CompactorEnemy
	_elapsed = 0.0
	_fired = false
	compactor.ai.note_attack_started()
	compactor.movement.halt_immediately()
	_targets = compactor.get_spit_targets()
	compactor.movement.face_direction(_targets[0] - compactor.global_position, 1.0, 20.0)
	compactor.anim_controller.play_scaled_to_duration(&"Attack_Telegraph", compactor.pack_data.spit_windup, 0.05, true)
	compactor.emit_vfx_event(&"spit_telegraph", {"targets": _targets})


func exit() -> void:
	var compactor := enemy as CompactorEnemy
	compactor.start_attack_cooldown(compactor.leap_bite_attack.cooldown)
	if not _fired:
		compactor.emit_vfx_event(&"spit_cancelled", {})


func physics_update(delta: float) -> void:
	var compactor := enemy as CompactorEnemy
	var data := compactor.pack_data
	_elapsed += delta
	if not _fired and _elapsed >= data.spit_windup:
		_fired = true
		var mouth := compactor.vfx.get_mouth()
		var volley: Array = []
		for target in _targets:
			CompactorScrapChunk.lob(compactor.get_parent(), mouth, target, data, compactor, volley)
		compactor.empty_out()
		compactor.anim_controller.play_scaled_to_duration(&"Stagger_Knockback", data.spit_recovery, 0.03, true)
		compactor.scrap_spat.emit(_targets)
		compactor.emit_vfx_event(&"spit_fire", {})
	if _elapsed >= data.spit_windup + data.spit_recovery:
		state_machine.transition_to(&"Move_Roll" if compactor.ai.should_pursue() else &"Idle")
