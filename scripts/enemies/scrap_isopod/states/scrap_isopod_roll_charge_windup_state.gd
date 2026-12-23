class_name ScrapIsopodRollChargeWindupState
extends EnemyState
## 0.35s Launch Telegraph.
## Armor plates locked (deflects light frontal hits), direction locked, spins in place before launching.
## Strong/Heavy hit cracks shell immediately into Uncurl_DizzyLoop.

var _elapsed: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return true


func enter(_context: Dictionary = {}) -> void:
	var isopod := enemy as ScrapIsopodEnemy
	_elapsed = 0.0
	isopod.set_armored_curl(true)
	isopod.movement.halt_immediately()
	isopod.movement.face_direction(isopod.active_roll_direction, 1.0, 20.0)
	isopod.anim_controller.play(&"Roll_ChargeWindup", 0.04, 1.0, true)
	isopod.emit_vfx_event(&"roll_rev_dust", {})


func physics_update(delta: float) -> void:
	var isopod := enemy as ScrapIsopodEnemy
	_elapsed += delta
	isopod.vfx.show_route(isopod.global_position, isopod.active_roll_direction, 0.5 + 0.5 * _elapsed / isopod.roll_attack.charge_windup_duration)
	if _elapsed >= isopod.roll_attack.charge_windup_duration:
		state_machine.transition_to(&"Roll_AttackLoop")
