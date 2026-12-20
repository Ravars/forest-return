class_name SapSiphonTetherWindupState
extends EnemyState
## 0.50s Anticipation: Halo accelerates, needle aims at target ally, Bio-Mint core surges.

var _elapsed: float = 0.0
var _target_ally: EnemyBase = null


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return true


func enter(context: Dictionary = {}) -> void:
	var siphon := enemy as SapSiphonEnemy
	_elapsed = 0.0
	_target_ally = context.get("ally") as EnemyBase
	if _target_ally == null:
		_target_ally = siphon.ai.find_best_ally_to_tether()

	siphon.movement.stop_horizontal()
	siphon.anim_controller.play_scaled_to_duration(
		&"Tether_Windup",
		siphon.tether_data.windup_duration,
		0.06,
		true
	)
	siphon.emit_vfx_event(&"sap_siphon_tether_windup", {
		"color": SapSiphonEnemy.COLOR_TETHER_CORE,
	})


func physics_update(delta: float) -> void:
	var siphon := enemy as SapSiphonEnemy
	if not is_instance_valid(_target_ally) or _target_ally.health == null or _target_ally.health.is_dead:
		state_machine.transition_to(&"Move_Glide")
		return

	siphon.movement.face_position(_target_ally.global_position, delta, 1.4)
	_elapsed += delta
	if _elapsed >= siphon.tether_data.windup_duration:
		if siphon.global_position.distance_to(_target_ally.global_position) <= siphon.tether_data.tether_break_range:
			state_machine.transition_to(&"Tether_ChannelLoop", {"ally": _target_ally})
		else:
			state_machine.transition_to(&"Move_Glide")
