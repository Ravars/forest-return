class_name ValveMonkAIController
extends Node
## Keeps The Valve-Monk at a distance and lays out its vents.

const FLOOR_MASK := 1

var monk: ValveMonkEnemy
var _side: float = 1.0
var _casts: int = 0

## Physics frame on which any monk last began a sequence.
static var _last_cast_frame: int = -100000


func setup(p_monk: ValveMonkEnemy) -> void:
	monk = p_monk
	_side = 1.0 if monk.get_instance_id() % 2 == 0 else -1.0


func is_engaged() -> bool:
	return monk.sensor.is_aggroed and monk.sensor.has_valid_target()


func should_cast() -> bool:
	if not is_engaged() or not monk.is_attack_ready() or monk.has_open_sequence():
		return false
	if monk.sensor.get_distance_to_target() > monk.monk_data.cast_range:
		return false
	var gap := float(Engine.get_physics_frames() - _last_cast_frame) / float(Engine.physics_ticks_per_second)
	return gap >= monk.monk_data.cast_stagger


func note_cast_started() -> void:
	_last_cast_frame = Engine.get_physics_frames()


## Backs off when crowded, closes when far, otherwise paces sideways.
func compute_move_direction() -> Vector3:
	var to_target := monk.sensor.get_direction_to_target()
	var off := monk.sensor.get_distance_to_target() - monk.monk_data.keep_distance
	var move := to_target * clampf(off * 0.6, -1.0, 1.0) + Vector3(-to_target.z, 0.0, to_target.x) * _side * 0.55
	move += monk.movement.compute_pack_separation()
	move.y = 0.0
	return move.normalized() if move.length_squared() > 0.0001 else Vector3.ZERO


func notice_wall() -> void:
	if monk.is_on_wall():
		_side = -_side


## Alternates a ring that closes round the player with rows that roll towards them.
func plan_sequence() -> Dictionary:
	_casts += 1
	var target := monk.sensor.target.global_position if monk.sensor.has_valid_target() else monk.global_position + monk.movement.get_forward() * 5.0
	target.y = monk.global_position.y
	return plan_ring(target) if _casts % 2 == 1 else plan_rows(target)


func plan_ring(centre: Vector3) -> Dictionary:
	var data := monk.monk_data
	var points: Array[Vector3] = []
	var times: Array[float] = []
	var first := monk.global_position - centre
	first.y = 0.0
	first = first.normalized() if first.length() > 0.1 else Vector3.BACK
	var slot := 0
	for i in 6:
		var at := centre + first.rotated(Vector3.UP, _side * TAU * i / 6.0) * data.ring_radius
		if is_open_floor(at):
			points.append(at)
			times.append(data.first_delay + data.ring_step * slot)
			slot += 1
	# The middle goes last: stand still and it gets you, follow the blasts out and it does not.
	points.append(centre)
	times.append(data.first_delay + data.ring_step * (slot + 1))
	return {"points": points, "times": times}


func plan_rows(target: Vector3) -> Dictionary:
	var data := monk.monk_data
	var points: Array[Vector3] = []
	var times: Array[float] = []
	var forward := target - monk.global_position
	forward.y = 0.0
	forward = forward.normalized() if forward.length() > 0.1 else monk.movement.get_forward()
	var across := Vector3(-forward.z, 0.0, forward.x)
	for row in 3:
		for column in 3:
			var at := target + forward * (row - 1) * data.row_spacing + across * (column - 1) * data.row_spacing
			if is_open_floor(at) or at.is_equal_approx(target):
				points.append(at)
				times.append(data.first_delay + data.row_step * row)
	return {"points": points, "times": times}


## Flat floor at the monk's own height, with no cover on it.
func is_open_floor(at: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(at + Vector3(0.0, 4.0, 0.0), at - Vector3(0.0, 1.0, 0.0), FLOOR_MASK)
	var hit := monk.get_world_3d().direct_space_state.intersect_ray(query)
	return not hit.is_empty() and absf((hit["position"] as Vector3).y - monk.global_position.y) < 0.3


func find_room_vents() -> Array[PressureVent]:
	var found: Array[PressureVent] = []
	for node in monk.get_tree().get_nodes_in_group(PressureVent.GROUP):
		var vent := node as PressureVent
		if vent != null and vent.global_position.distance_to(monk.global_position) <= monk.monk_data.room_vent_range:
			found.append(vent)
	return found


func route_hit_reaction(hit_data: HitData) -> void:
	if monk.health.is_dead:
		return
	if monk.strain_wheel(hit_data):
		monk.state_machine.transition_to(&"Valve_Reverse", {}, true)
		return
	var current := monk.state_machine.current_state
	if current != null and current.can_be_interrupted_by_light_hit():
		monk.state_machine.transition_to(&"Hit_React", {}, true)
