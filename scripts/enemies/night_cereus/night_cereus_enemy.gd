class_name NightCereusEnemy
extends EnemyBase
## 22 — The Night-Cereus (Floor 4 — Shade Hunter).
## Shut and armoured in the sun; in the shade it opens and fires fans of petals, and can be hurt. It walks to
## where the shade will fall next. Break that cover, and the coming Noon catches it in the open: it wilts.

signal wilted
signal petals_fired(petals: Array)

const COLOR_PETAL := Color("#D9CCFF")
const SPOT_RADIUS := 0.55

@export var cereus_data: NightCereusData
@export var free_on_death: bool = false

var vfx: NightCereusVfx = null
var is_closed: bool = true
## Where it is heading, and the cover that shades it.
var spot := Vector3.INF
var spot_cover: ShadeCover = null
var _wilted_this_noon: bool = false
## Covers it could not reach. Forgotten when the sun changes sides.
var _given_up: Array[ShadeCover] = []


func _on_enemy_ready() -> void:
	if cereus_data == null:
		cereus_data = NightCereusData.new()
	vfx = NightCereusVfx.new()
	add_child(vfx)
	vfx.setup(self)
	set_closed(true)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if health.is_dead:
		return
	var noon := get_noon()
	if noon == null or noon.phase != NoonCycle.Phase.FLARE:
		_wilted_this_noon = false
	elif not _wilted_this_noon and not noon.is_safe(self):
		_wilted_this_noon = true
		wilted.emit()
		state_machine.transition_to(&"Wilt", {}, true)


func set_closed(closed: bool, multiplier: float = 1.0) -> void:
	is_closed = closed
	health.damage_multiplier = cereus_data.closed_damage_multiplier if closed else multiplier


func get_noon() -> NoonCycle:
	return get_tree().get_first_node_in_group(NoonCycle.GROUP) as NoonCycle


## Shade as it is now, or as it will fall at the next Noon. Rooms without a Noon are always dark enough.
func is_in_shade() -> bool:
	return get_noon() == null or _is_shady(global_position)


func _is_shady(point: Vector3) -> bool:
	var toward := get_noon().coming_toward()
	for node in get_tree().get_nodes_in_group(ShadeCover.GROUP):
		if (node as ShadeCover).shades(point, toward):
			return true
	return false


## True when it may open here: in the shade, or when there is no shade left to look for.
func can_open() -> bool:
	return is_in_shade() or not find_spot()


func is_engaged() -> bool:
	return sensor.is_aggroed and sensor.has_valid_target()


func can_fire() -> bool:
	return is_engaged() and is_attack_ready() and sensor.get_distance_to_target() <= cereus_data.fire_range


## Looks for the best shady spot that is free. False when the room has none.
func find_spot() -> bool:
	spot = Vector3.INF
	spot_cover = null
	var noon := get_noon()
	if noon == null:
		return false
	var toward := noon.coming_toward()
	var best := INF
	for node in get_tree().get_nodes_in_group(ShadeCover.GROUP):
		var cover := node as ShadeCover
		if cover.is_broken or _given_up.has(cover):
			continue
		for gap: float in [0.9, 1.7]:
			var point := cover.global_position + toward * (cover.radius + gap)
			point.y = global_position.y
			if not cover.shades(point, toward) or not _is_free(point):
				continue
			var score := global_position.distance_to(point)
			if sensor.has_valid_target():
				var distance := sensor.target.global_position.distance_to(point)
				score += maxf(distance - cereus_data.fire_range * 0.75, 0.0) * 2.0 + maxf(3.0 - distance, 0.0) * 2.0
				score += 0.0 if _has_clear_shot(point) else 5.0
			if score < best:
				best = score
				spot = point
				spot_cover = cover
	return spot_cover != null


func is_spot_good() -> bool:
	return is_instance_valid(spot_cover) and not spot_cover.is_broken and spot_cover.shades(spot, get_noon().coming_toward())


func give_up_spot() -> void:
	_given_up.append(spot_cover)


func forget_given_up() -> void:
	_given_up.clear()


func _is_free(point: Vector3) -> bool:
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var other := node as NightCereusEnemy
		if other != null and other != self and not other.health.is_dead \
				and (other.global_position.distance_to(point) < 1.3 or (other.spot != Vector3.INF and other.spot.distance_to(point) < 1.3)):
			return false
	var space := get_world_3d().direct_space_state
	var ball := SphereShape3D.new()
	ball.radius = SPOT_RADIUS
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.transform = Transform3D(Basis.IDENTITY, point + Vector3(0.0, 0.9, 0.0))
	query.collision_mask = 1
	if not space.intersect_shape(query, 1).is_empty():
		return false
	return not space.intersect_ray(PhysicsRayQueryParameters3D.create(point + Vector3(0.0, 0.5, 0.0), point + Vector3(0.0, -1.0, 0.0), 1)).is_empty()


func _has_clear_shot(point: Vector3) -> bool:
	var up := Vector3(0.0, 0.9, 0.0)
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(point + up, sensor.target.global_position + up, 1)).is_empty()


func get_petal_directions() -> Array[Vector3]:
	var directions: Array[Vector3] = []
	var count := cereus_data.petal_count
	for i in count:
		var turn := 0.0 if count < 2 else (float(i) / (count - 1) - 0.5) * cereus_data.fan_degrees
		directions.append(movement.get_forward().rotated(Vector3.UP, deg_to_rad(turn)))
	return directions


func fire_petals() -> void:
	var petals: Array = []
	for direction in get_petal_directions():
		var hit := HitData.create(cereus_data.petal_damage, HitData.HitStrength.LIGHT, 4.0, direction, self)
		petals.append(CyanNeedleProjectile.spawn_needle(get_parent(), global_position + Vector3(0.0, 0.95, 0.0) + direction * 0.7, direction, cereus_data.petal_speed, cereus_data.petal_lifetime, hit, self, COLOR_PETAL))
	emit_vfx_event(&"fire", {})
	petals_fired.emit(petals)


func _on_hurtbox_hit_received(hit_data: HitData) -> void:
	var was_closed := is_closed
	super._on_hurtbox_hit_received(hit_data)
	if was_closed and not health.is_dead:
		hurtbox.hit_deflected.emit(hit_data)
		emit_vfx_event(&"armour", {})


func _handle_non_lethal_hit(hit_data: HitData) -> void:
	# Only a heavy blow interrupts it, and only while it is open.
	if not is_closed and hit_data.is_heavy() and state_machine.get_current_state_name() in [&"Idle_Open", &"Aim"]:
		state_machine.transition_to(&"Hit_React", {}, true)
