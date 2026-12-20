class_name SapSiphonAIController
extends Node
## Dedicated AI decision and ally-targeting controller for The Sap-Siphon (Floor 2 Support / Buffer).
## Prioritizes tethering nearby frontline allies, fleeing when the player dives close,
## and breaking tether into Tether_BreakStagger on heavy interruption.

var siphon: SapSiphonEnemy
var candidate_ally: EnemyBase = null


func setup(p_siphon: SapSiphonEnemy) -> void:
	siphon = p_siphon


func is_active_combat() -> bool:
	return siphon != null and siphon.sensor.is_aggroed and siphon.sensor.has_valid_target()


func should_flee_from_player() -> bool:
	if not is_active_combat():
		return false
	var dist := siphon.sensor.get_distance_to_target()
	return dist <= siphon.tether_data.flee_trigger_distance


func has_reached_safe_flee_distance() -> bool:
	if not is_active_combat():
		return true
	return siphon.sensor.get_distance_to_target() >= siphon.tether_data.flee_safe_distance


func find_best_ally_to_tether() -> EnemyBase:
	if siphon == null or siphon.get_tree() == null:
		return null
	var best: EnemyBase = null
	var best_score: float = -INF
	for node in siphon.get_tree().get_nodes_in_group(&"enemies"):
		if node == siphon or not (node is EnemyBase):
			continue
		var ally := node as EnemyBase
		if ally is SapSiphonEnemy:
			continue
		if ally.health == null or ally.health.is_dead:
			continue
		var dist := siphon.global_position.distance_to(ally.global_position)
		if dist > siphon.stats.leash_range:
			continue
		# Prefer closer, injured, or high-HP frontline allies
		var score := -dist + (1.0 - ally.health.get_health_ratio()) * 6.0
		if score > best_score:
			best_score = score
			best = ally
	candidate_ally = best
	return best


func can_start_tether_on(ally: EnemyBase) -> bool:
	if siphon == null or ally == null or not is_instance_valid(ally):
		return false
	if ally.health == null or ally.health.is_dead:
		return false
	if not siphon.is_tether_ready():
		return false
	var dist := siphon.global_position.distance_to(ally.global_position)
	return dist <= siphon.tether_data.tether_range


func compute_glide_direction(ally: EnemyBase) -> Vector3:
	if siphon == null:
		return Vector3.ZERO
	var desired := Vector3.ZERO
	if ally != null and is_instance_valid(ally):
		# Position slightly behind the ally relative to the player
		var to_ally := ally.global_position - siphon.global_position
		to_ally.y = 0.0
		var desired_pos := ally.global_position
		if siphon.sensor.has_valid_target():
			var away_from_player := ally.global_position - siphon.sensor.target.global_position
			away_from_player.y = 0.0
			if away_from_player.length_squared() > 0.001:
				desired_pos = ally.global_position + away_from_player.normalized() * 3.5
		var to_spot := desired_pos - siphon.global_position
		to_spot.y = 0.0
		if to_spot.length() > 0.4:
			desired = to_spot.normalized()
	elif siphon.sensor.has_valid_target():
		# No allies alive: kite at safe midrange from player
		var dist := siphon.sensor.get_distance_to_target()
		var to_player := siphon.sensor.get_direction_to_target()
		if dist < siphon.tether_data.flee_safe_distance:
			desired = -to_player
		else:
			desired = Vector3(-to_player.z, 0.0, to_player.x)

	var sep := siphon.movement.compute_pack_separation()
	var combined := desired + sep
	combined.y = 0.0
	return combined.normalized() if combined.length_squared() > 0.0001 else Vector3.ZERO


func compute_flee_direction() -> Vector3:
	if siphon == null or not siphon.sensor.has_valid_target():
		return Vector3.ZERO
	var away := -siphon.sensor.get_direction_to_target()
	var sep := siphon.movement.compute_pack_separation()
	var combined := away + sep * 0.5
	combined.y = 0.0
	return combined.normalized() if combined.length_squared() > 0.0001 else away


func route_hit_reaction(hit_data: HitData) -> void:
	if siphon == null or siphon.health.is_dead:
		return
	var current := siphon.state_machine.current_state
	if current == null:
		return

	var state_name := siphon.state_machine.get_current_state_name()
	var is_heavy := hit_data.is_heavy() or hit_data.poise_damage >= siphon.stats.poise_threshold

	# Heavy hit during Tether_Windup or Tether_ChannelLoop snaps tether into Tether_BreakStagger
	if is_heavy and (state_name == &"Tether_Windup" or state_name == &"Tether_ChannelLoop"):
		siphon.state_machine.transition_to(&"Tether_BreakStagger", {"hit_data": hit_data})
		return

	if current.can_be_interrupted_by_light_hit():
		siphon.state_machine.transition_to(&"Hit_React", {"hit_data": hit_data})
