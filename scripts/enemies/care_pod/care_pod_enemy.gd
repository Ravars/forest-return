class_name CarePodEnemy
extends EnemyBase
## 05 — The Care-Pod (Overgrown Hopper / Unstable Turret).
## Thin scene coordinator wiring CarePodAttackData, danger ring telegraph,
## airborne hop collision mode, 6-seed radial nova spawner, and CarePodAIController.

signal nova_fired(projectiles: Array[ThornSeedProjectile])

@export var nova_attack: CarePodAttackData
@export var free_on_death: bool = false

@onready var ai: CarePodAIController = $CarePodAIController
@onready var danger_ring: MeshInstance3D = $DangerRing
@onready var nova_origin: Marker3D = $NovaOrigin

var is_airborne: bool = false
var _default_collision_mask: int = 7


func _on_enemy_ready() -> void:
	if nova_attack == null:
		nova_attack = CarePodAttackData.new()

	_default_collision_mask = collision_mask
	set_danger_ring_visible(false)
	ai.setup(self)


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
	is_airborne = airborne
	movement.set_use_gravity(not airborne)
	if not health.is_dead:
		# Pass cleanly over ground hazards and other enemies while hopping.
		collision_mask = 1 if airborne else _default_collision_mask


func spawn_thorn_seed_nova() -> Array[ThornSeedProjectile]:
	var spawned: Array[ThornSeedProjectile] = []
	if nova_attack == null or nova_attack.projectile_scene == null or get_parent() == null:
		return spawned

	var count := maxi(nova_attack.projectile_count, 1)
	var origin := nova_origin.global_position if nova_origin != null else (global_position + Vector3(0.0, 0.85, 0.0))
	var base_yaw := rotation.y

	for i in range(count):
		var angle := base_yaw + (TAU * float(i) / float(count))
		var dir := Vector3(-sin(angle), 0.0, -cos(angle)).normalized()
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
		spawned.append(seed_proj)

	nova_fired.emit(spawned)
	return spawned


func _handle_non_lethal_hit(hit_data: HitData) -> void:
	if state_machine.current_state != null and state_machine.current_state.on_hit_received(hit_data):
		return
	ai.route_hit_reaction(hit_data)
