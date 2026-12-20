class_name SapSiphonTetherChannelLoopState
extends EnemyState
## Active Bio-Mint (#2CF2B3) ally buff channel:
## Grants damage reduction shield aura + slow HP regeneration.
## Breaks violently into Tether_BreakStagger if the tethered ally dies or Siphon takes a Heavy hit.

var _ally: EnemyBase = null


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return true


func enter(context: Dictionary = {}) -> void:
	var siphon := enemy as SapSiphonEnemy
	_ally = context.get("ally") as EnemyBase
	if not siphon.attach_ally_tether(_ally):
		state_machine.transition_to(&"Move_Glide")
		return

	siphon.movement.stop_horizontal()
	siphon.anim_controller.play(&"Tether_ChannelLoop", 0.08, true)
	siphon.emit_vfx_event(&"sap_siphon_tether_active", {
		"ally": _ally,
		"color": SapSiphonEnemy.COLOR_BIO_MINT,
	})


func exit() -> void:
	var siphon := enemy as SapSiphonEnemy
	siphon.release_ally_tether(false)


func physics_update(delta: float) -> void:
	var siphon := enemy as SapSiphonEnemy

	# If tethered ally died mid-channel, trigger violent feedback stagger!
	if not is_instance_valid(_ally) or _ally.health == null or _ally.health.is_dead:
		siphon.release_ally_tether(true)
		state_machine.transition_to(&"Tether_BreakStagger")
		return

	# If ally moved beyond max tether break range, disengage cleanly and glide after them
	var dist_to_ally := siphon.global_position.distance_to(_ally.global_position)
	if dist_to_ally > siphon.tether_data.tether_break_range:
		siphon.release_ally_tether(false)
		siphon.start_tether_cooldown()
		state_machine.transition_to(&"Move_Glide")
		return

	# If player dives right into the Siphon's face, break tether to flee
	if siphon.ai.should_flee_from_player():
		siphon.release_ally_tether(false)
		siphon.start_tether_cooldown()
		state_machine.transition_to(&"Move_Flee")
		return

	siphon.movement.face_position(_ally.global_position, delta, 1.2)
	siphon.tick_tether_regen(delta)
