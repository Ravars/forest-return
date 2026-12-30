class_name CarePodEnemy
extends EnemyBase
## 05 — The Care-Pod (Overgrown Hopper / Unstable Turret).
## Thin scene coordinator wiring CarePodAttackData, pressure ring, airborne hop collision mode,
## 6-seed radial nova spawner, CarePodVfx and CarePodAIController.

signal nova_fired(projectiles: Array[ThornSeedProjectile])
## Its nova went off because of the player, after hurting `victims`.
signal kicked_nova_popped(victims: Array[EnemyBase])

const KICKED_SEED_START := 1.0

@export var nova_attack: CarePodAttackData
@export var free_on_death: bool = false

@onready var ai: CarePodAIController = $CarePodAIController
@onready var danger_ring: MeshInstance3D = $DangerRing
@onready var nova_origin: Marker3D = $NovaOrigin

var is_airborne: bool = false
## Height of the ground it last stood on, for effects drawn while it is in the air.
var floor_height: float = 0.0
var _hiss_poise: float = 0.0
var _root_plan: Dictionary = {} # index of a nova direction -> distance at which that seed takes root
var _owed_damage: float = 0.0
var _default_collision_mask: int = 7


func _on_enemy_ready() -> void:
	if nova_attack == null:
		nova_attack = CarePodAttackData.new()

	_default_collision_mask = collision_mask
	set_danger_ring_visible(false)
	ai.setup(self)
	var vfx := CarePodVfx.new()
	vfx.name = "CarePodVfx"
	add_child(vfx)
	vfx.setup(self)


func set_danger_ring_visible(visible_state: bool) -> void:
	if danger_ring == null:
		return
	danger_ring.visible = visible_state
	if visible_state:
		set_danger_ring_progress(0.15)


func set_danger_ring_progress(ratio: float) -> void:
	if danger_ring == null:
		return
	var r := (nova_attack.danger_ring_radius if nova_attack != null else 2.2) * lerpf(0.25, 1.0, clampf(ratio, 0.0, 1.0))
	danger_ring.scale = Vector3(r, 1.0, r)


func set_airborne(airborne: bool) -> void:
	if airborne and not is_airborne:
		floor_height = global_position.y
	is_airborne = airborne
	movement.set_use_gravity(not airborne)
	if not health.is_dead:
		# Pass cleanly over ground hazards and other enemies while hopping.
		collision_mask = (1 | HOLE_LAYER) if airborne else _default_collision_mask


func get_nova_directions(turn_degrees: float = 0.0) -> Array[Vector3]:
	var directions: Array[Vector3] = []
	var count := maxi(nova_attack.projectile_count, 1)
	for i in range(count):
		var angle := rotation.y + deg_to_rad(turn_degrees) + TAU * float(i) / float(count)
		directions.append(Vector3(-sin(angle), 0.0, -cos(angle)))
	return directions


func get_seed_range() -> float:
	return nova_attack.projectile_speed * nova_attack.projectile_lifetime


## Distance along the floor to the first wall, crate or bush, at most `limit`, stopping `margin` short of it.
func trace_clear_distance(direction: Vector3, limit: float, margin: float) -> float:
	var from := global_position + Vector3(0.0, 0.85, 0.0)
	var query := PhysicsRayQueryParameters3D.create(from, from + direction * (limit + margin), 1, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return limit
	return maxf(from.distance_to(hit["position"]) - margin, 0.1)


## `at` moved onto the floor below it, so small sinks never add up from hop to hop.
func snap_to_floor(at: Vector3) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.8, at + Vector3.DOWN * 0.8, 1, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return at if hit.is_empty() else hit["position"] as Vector3


func wants_second_nova() -> bool:
	return health.get_health_ratio() <= nova_attack.second_nova_health_ratio


func begin_hiss() -> void:
	_hiss_poise = 0.0
	_plan_roots()


## Floor spots where seeds of the coming nova will take root.
func get_root_spots() -> Array[Vector3]:
	var directions := get_nova_directions()
	var spots: Array[Vector3] = []
	for index: int in _root_plan:
		spots.append(global_position + directions[index] * float(_root_plan[index]))
	return spots


## How far the seed with this index flies: to its root spot, or to the first wall.
func get_seed_reach(index: int, direction: Vector3) -> float:
	return _root_plan.get(index, trace_clear_distance(direction, get_seed_range(), 0.0))


## The seeds flying closest past the player root a little behind them, closing in the space there.
func _plan_roots() -> void:
	_root_plan.clear()
	if not sensor.has_valid_target():
		return
	var to_player := sensor.get_direction_to_target()
	var directions := get_nova_directions()
	var order: Array = range(directions.size())
	order.sort_custom(func(a: int, b: int) -> bool: return directions[a].dot(to_player) > directions[b].dot(to_player))
	var wanted := clampf(sensor.get_distance_to_target() + nova_attack.root_overshoot, nova_attack.root_min_distance, nova_attack.root_max_distance)
	for index: int in order:
		if _root_plan.size() >= nova_attack.root_seeds:
			return
		var distance := trace_clear_distance(directions[index], wanted, 1.0)
		if distance >= nova_attack.root_min_distance and _has_room_for_bush(global_position + directions[index] * distance):
			_root_plan[index] = distance


func _has_room_for_bush(at: Vector3) -> bool:
	for node in get_tree().get_nodes_in_group(ThornBush.GROUP):
		if (node as Node3D).global_position.distance_to(at) < ThornBush.SPACING:
			return false
	return true


## The nova of a pod the player launched: a blast plus six seeds that hurt enemies, not the player.
func pop_kicked_nova(kicker: Node) -> void:
	var source: Node = kicker if is_instance_valid(kicker) else self
	var victims := find_allies_within(nova_attack.pop_radius)
	for other in victims:
		var away := other.global_position - global_position
		away.y = 0.0
		var hit := HitData.create(nova_attack.pop_damage, HitData.HitStrength.MID, 8.0, away.normalized(), source, 30.0)
		hit.hit_position = other.global_position + Vector3(0.0, 0.6, 0.0)
		other.hurtbox.receive_hit(hit)
	for direction in get_nova_directions():
		var seed_proj := nova_attack.projectile_scene.instantiate() as ThornSeedProjectile
		get_parent().add_child(seed_proj)
		var seed_hit := HitData.create(nova_attack.pop_seed_damage, HitData.HitStrength.LIGHT, 4.0, direction, source)
		seed_proj.serve_player()
		seed_proj.launch(
			global_position + Vector3(0.0, 0.6, 0.0) + direction * KICKED_SEED_START, direction,
			nova_attack.projectile_speed * 1.6, nova_attack.projectile_lifetime * 0.5, seed_hit, source
		)
	emit_vfx_event(&"kicked_pop", {})
	kicked_nova_popped.emit(victims)


## The rest of the blow that launched it, plus what its own nova did to it.
func settle_kick_damage(kicker: Node) -> void:
	var source: Node = kicker if is_instance_valid(kicker) else null
	health.apply_damage(HitData.create(nova_attack.pop_self_damage + _owed_damage, HitData.HitStrength.MID, 0.0, Vector3.ZERO, source))
	_owed_damage = 0.0


func spawn_thorn_seed_nova(turn_degrees: float = 0.0) -> Array[ThornSeedProjectile]:
	var spawned: Array[ThornSeedProjectile] = []
	if nova_attack == null or nova_attack.projectile_scene == null or get_parent() == null:
		return spawned

	var origin := nova_origin.global_position if nova_origin != null else (global_position + Vector3(0.0, 0.85, 0.0))

	var directions := get_nova_directions(turn_degrees)
	for i in range(directions.size()):
		var dir := directions[i]
		var seed_proj := nova_attack.projectile_scene.instantiate() as ThornSeedProjectile
		if seed_proj == null:
			continue
		get_parent().add_child(seed_proj)
		var hit_data := nova_attack.build_hit_data(dir, self)
		seed_proj.launch(
			origin,
			dir,
			nova_attack.projectile_speed,
			nova_attack.projectile_lifetime,
			hit_data,
			self
		)
		if _root_plan.has(i):
			seed_proj.take_root_at(float(_root_plan[i]), nova_attack, self)
		spawned.append(seed_proj)

	_root_plan.clear()
	nova_fired.emit(spawned)
	return spawned


func _on_hurtbox_hit_received(hit_data: HitData) -> void:
	if not health.is_dead and state_machine.get_current_state_name() == &"Nova_PlantWindup":
		_hiss_poise += hit_data.poise_damage
		if hit_data.is_heavy() or _hiss_poise >= nova_attack.kick_poise:
			_kick(hit_data)
			return
	super._on_hurtbox_hit_received(hit_data)


## A launched pod never dies from the kick itself: whatever would have killed it is paid when it lands.
func _kick(hit_data: HitData) -> void:
	var multiplier := maxf(health.damage_multiplier, 0.01)
	var full := hit_data.damage * multiplier
	var now := minf(full, health.current_health - 1.0)
	_owed_damage = (full - now) / multiplier
	var direction := Vector3(hit_data.knockback_direction.x, 0.0, hit_data.knockback_direction.z)
	if direction.length_squared() < 0.001:
		direction = -movement.get_forward()
	hit_flash.trigger_flash()
	if now > 0.0:
		var softened := hit_data.duplicate_for_delivery(hit_data.knockback_direction, hit_data.source, hit_data.hit_position)
		softened.damage = now / multiplier
		health.apply_damage(softened)
	state_machine.transition_to(&"Kicked", {"direction": direction.normalized(), "kicker": hit_data.source}, true)


func _handle_non_lethal_hit(hit_data: HitData) -> void:
	if state_machine.current_state != null and state_machine.current_state.on_hit_received(hit_data):
		return
	ai.route_hit_reaction(hit_data)
