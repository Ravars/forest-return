class_name MulchSpitterAIController
extends Node
## Dedicated AI decision, kiting, predictive aiming, and hit-routing controller
## for The Mulch-Spitter.

var spitter: MulchSpitterEnemy
## Where its current glob will land; other spitters aim elsewhere until then.
var claimed_spot: Vector3 = Vector3.INF
var _cut_off: Vector3 = Vector3.ZERO


func setup(p_spitter: MulchSpitterEnemy) -> void:
	spitter = p_spitter


func should_pursue() -> bool:
	return spitter != null and spitter.sensor.is_aggroed and spitter.sensor.has_valid_target()


func get_locomotion_state_name() -> StringName:
	if spitter != null and spitter.is_dome_broken:
		return &"Move_GroundedHobble"
	return &"Move_Glide"


func should_retreat() -> bool:
	if not should_pursue() or spitter.is_dome_broken:
		return false
	return spitter.sensor.get_distance_to_target() < spitter.lob_attack.retreat_trigger_range


func should_start_lob() -> bool:
	if not should_pursue() or spitter.is_dome_broken or not spitter.is_attack_ready():
		return false
	return spitter.sensor.get_distance_to_target() <= spitter.lob_attack.trigger_range


func should_start_panic_splash() -> bool:
	if not should_pursue() or not spitter.is_dome_broken or not spitter.is_attack_ready():
		return false
	return spitter.sensor.get_distance_to_target() <= spitter.lob_attack.panic_range


## Decides once per lob: aim at the player, or, when that spot is already taken, at their way out.
func choose_aim() -> void:
	_cut_off = Vector3.ZERO
	claimed_spot = Vector3.INF
	var aim := _lead_target()
	if not _is_spot_taken(aim):
		return
	var player_at := spitter.sensor.target.global_position
	var heading := spitter.get_estimated_target_velocity()
	if heading.length() < 0.5:
		heading = spitter.sensor.get_direction_to_target()
	heading = heading.normalized()
	var best := -INF
	for i in range(8):
		var offset := heading.rotated(Vector3.UP, TAU * float(i) / 8.0) * spitter.lob_attack.cut_off_distance
		var spot := player_at + offset
		var score := heading.dot(offset.normalized()) - (4.0 if _is_spot_taken(spot) else 0.0) - (8.0 if _is_behind_wall(player_at, spot) else 0.0)
		if score > best:
			best = score
			_cut_off = offset


func release_claim() -> void:
	claimed_spot = Vector3.INF


func _lead_target() -> Vector3:
	var target_pos := spitter.sensor.target.global_position
	var lead := spitter.get_estimated_target_velocity() * spitter.lob_attack.prediction_lead_seconds
	return Vector3(target_pos.x + lead.x, spitter.global_position.y, target_pos.z + lead.z)


func _is_spot_taken(spot: Vector3) -> bool:
	for node in spitter.get_tree().get_nodes_in_group(&"enemies"):
		var other := node as MulchSpitterEnemy
		if other != null and other != spitter and not other.health.is_dead and other.ai.claimed_spot.is_finite():
			if other.ai.claimed_spot.distance_to(spot) < spitter.lob_attack.puddle_radius * 1.4:
				return true
	for node in spitter.get_tree().get_nodes_in_group(AcidMossPuddle.GROUP):
		var puddle := node as AcidMossPuddle
		if not puddle.is_drip and not puddle.serves_player and puddle.covers(spot):
			return true
	return false


func _is_behind_wall(from: Vector3, to: Vector3) -> bool:
	var lift := Vector3(0.0, 0.8, 0.0)
	var query := PhysicsRayQueryParameters3D.create(from + lift, to + lift, 1, [spitter.get_rid()])
	return not spitter.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func compute_reposition_direction() -> Vector3:
	if not should_pursue():
		return Vector3.ZERO
	var to_target := spitter.sensor.get_direction_to_target()
	var dist := spitter.sensor.get_distance_to_target()
	var desired := Vector3.ZERO

	if spitter.is_dome_broken and dist > spitter.lob_attack.panic_range * 0.7:
		desired = to_target # No more zoning: it comes at the player, leaking.
	elif dist > spitter.lob_attack.optimal_max_range:
		desired = to_target
	elif dist < spitter.lob_attack.optimal_min_range and not spitter.is_dome_broken:
		desired = -to_target
	else:
		# Gentle lateral strafe inside optimal range.
		desired = to_target.rotated(Vector3.UP, PI * 0.5)

	var combined := desired + spitter.movement.compute_pack_separation()
	combined.y = 0.0
	return combined.normalized() if combined.length_squared() > 0.0001 else desired


func predict_target_landing_position() -> Vector3:
	if not spitter.sensor.has_valid_target():
		return spitter.global_position + spitter.movement.get_forward() * 5.0
	claimed_spot = _lead_target() + _cut_off
	return claimed_spot


func route_hit_reaction(hit_data: HitData) -> void:
	if spitter == null or spitter.health.is_dead:
		return
	var current := spitter.state_machine.current_state
	if current == null:
		return

	# Strong / Heavy dome-shattering strike breaks the glass dome immediately if intact.
	if not spitter.is_dome_broken and hit_data.is_heavy():
		spitter.trigger_dome_break_stagger(hit_data)
		return

	# Non-break hit triggers buoy Hit_React during interruptible states.
	if current.can_be_interrupted_by_light_hit():
		spitter.state_machine.transition_to(&"Hit_React", {"hit_data": hit_data}, true)
