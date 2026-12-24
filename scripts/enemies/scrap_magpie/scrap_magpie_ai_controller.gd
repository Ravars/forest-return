class_name ScrapMagpieAIController
extends Node
## What The Scrap-Magpie steals, who it feeds, and how it reacts to a hit.

const PIT_LAYER := 256

var magpie: ScrapMagpieEnemy
var _side: float = 1.0
## Feeds and bombs in turn, so a full pack does not make it harmless.
var _bomb_next: bool = false
var _careful_until: float = 0.0
var _clock: float = 0.0

## Physics frame on which any magpie last began a bomb; keeps them from throwing together.
static var _last_bomb_frame: int = -100000


func setup(p_magpie: ScrapMagpieEnemy) -> void:
	magpie = p_magpie
	_side = 1.0 if magpie.get_instance_id() % 2 == 0 else -1.0


func _physics_process(delta: float) -> void:
	_clock += delta


func should_pursue() -> bool:
	return magpie.sensor.is_aggroed and magpie.sensor.has_valid_target()


## Nearest scrap nobody is eating yet.
func find_scrap() -> CompactorScrapPile:
	var best: CompactorScrapPile = null
	var best_distance := magpie.magpie_data.scrap_seek_range
	for node in get_tree().get_nodes_in_group(CompactorScrapPile.GROUP):
		var pile := node as CompactorScrapPile
		if pile == null or pile.is_queued_for_deletion() or (pile.is_claimed() and pile.eater != magpie):
			continue
		var distance := _flat_distance(pile.global_position)
		if distance < best_distance:
			best_distance = distance
			best = pile
	return best


## Nearest hungry Compactor, or null when it is the player's turn to get the scrap.
func find_customer() -> CompactorEnemy:
	if _bomb_next:
		return null
	var best: CompactorEnemy = null
	var best_distance := magpie.magpie_data.feed_seek_range
	var crammed := 0
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var compactor := node as CompactorEnemy
		if compactor == null or compactor.health.is_dead:
			continue
		if compactor.is_crammed:
			crammed += 1
			continue
		var distance := _flat_distance(compactor.global_position)
		if distance < best_distance:
			best_distance = distance
			best = compactor
	return best if crammed < magpie.magpie_data.max_crammed else null


func note_fed() -> void:
	_bomb_next = true


func should_start_bomb() -> bool:
	if not magpie.is_loaded or not should_pursue() or not magpie.is_attack_ready():
		return false
	if magpie.sensor.get_distance_to_target() > magpie.magpie_data.bomb_range:
		return false
	return float(Engine.get_physics_frames() - _last_bomb_frame) / float(Engine.physics_ticks_per_second) >= magpie.magpie_data.bomb_stagger


func note_bomb_started() -> void:
	_bomb_next = false
	_last_bomb_frame = Engine.get_physics_frames()


## Lazy circle around the player.
func compute_circle_direction() -> Vector3:
	if not should_pursue():
		return Vector3.ZERO
	var to_target := magpie.sensor.get_direction_to_target()
	var off := magpie.sensor.get_distance_to_target() - magpie.magpie_data.keep_distance
	return Vector3(-to_target.z, 0.0, to_target.x) * _side * 0.7 + to_target * clampf(off * 0.6, -1.0, 1.0)


## Flies towards `direction`. With a clear beak it swerves around cover; with scrap in it, it does not.
func steer(direction: Vector3, speed: float, delta: float, arriving: bool = false) -> void:
	var heading := direction * Vector3(1, 0, 1)
	heading = heading.normalized() if heading.length_squared() > 0.0001 else Vector3.ZERO
	heading += magpie.movement.compute_pack_separation() * 0.5
	# Not on the last stretch: the goal itself may lie against cover.
	if not arriving and (not magpie.is_loaded or is_careful()):
		heading += magpie.movement.compute_cover_avoidance()
	magpie.movement.set_move_direction(heading, speed)
	magpie.movement.face_direction(heading, delta)


func notice_wall() -> void:
	if magpie.is_on_wall():
		_side = -_side


func is_careful() -> bool:
	return _clock < _careful_until


func be_careful() -> void:
	_careful_until = _clock + magpie.magpie_data.careful_time


## The metal it has just flown into with a full beak, or null.
func find_caught_metal() -> Node3D:
	if not magpie.is_loaded or is_careful():
		return null
	for i in magpie.get_slide_collision_count():
		var bump := magpie.get_slide_collision(i)
		var metal := bump.get_collider() as Node3D
		if metal != null and metal.is_in_group(&"cover") and bump.get_normal().dot(magpie.movement.get_forward()) < -0.5:
			return metal
	return null


## No digging in the crusher pit.
func has_floor_to_scratch() -> bool:
	var shape := SphereShape3D.new()
	shape.radius = 0.7
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = PIT_LAYER
	query.transform = Transform3D(Basis.IDENTITY, magpie.global_position + Vector3(0.0, 0.4, 0.0))
	return magpie.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func route_hit_reaction(hit_data: HitData) -> void:
	if magpie.health.is_dead:
		return
	var by: Node = hit_data.source if is_instance_valid(hit_data.source) else null
	var state := magpie.state_machine.get_current_state_name()
	if magpie.burst_load(by):
		magpie.state_machine.transition_to(&"Hit_React", {"jolted": true}, true)
	elif state in [&"Idle", &"Fly_Move", &"Swoop_Grab", &"Scratch"]:
		magpie.state_machine.transition_to(&"Hit_React", {}, true)


func _flat_distance(at: Vector3) -> float:
	return Vector2(at.x - magpie.global_position.x, at.z - magpie.global_position.z).length()
