class_name BroodHopperEnemy
extends EnemyBase
## 11 — The Brood-Hopper (Floor 2 — Spawner / Bio-Mech Leaper).
## Squat vermilion amphibious bio-mech that bounds across the arena and shakes off chasing
## explosive TadpoleMineDrone pods on landing, plus stationary Brood_SpawnBurst and TongueSnap_Melee.

signal drones_spawned(drones: Array[TadpoleMineDrone])

const COLOR_VERMILION := Color(0.94902, 0.329412, 0.105882, 1.0) # #F2541B
const COLOR_POD_YELLOW := Color(1.0, 0.882353, 0.301961, 1.0) # #FFE14D

@export var spawn_data: BroodHopperSpawnData
@export var free_on_death: bool = false

@onready var ai: BroodHopperAIController = $BroodHopperAIController
@onready var tongue_hitbox: Hitbox3D = $TongueHitbox3D

var _tongue_cooldown_remaining: float = 0.0
var _leap_direction: Vector3 = Vector3.FORWARD
var _active_drones: Array[TadpoleMineDrone] = []


func _on_enemy_ready() -> void:
	if spawn_data == null:
		spawn_data = BroodHopperSpawnData.new()
	tongue_hitbox.owner_entity = self
	tongue_hitbox.deactivate()
	ai.setup(self)


func _process(delta: float) -> void:
	super._process(delta)
	if _tongue_cooldown_remaining > 0.0:
		_tongue_cooldown_remaining = maxf(_tongue_cooldown_remaining - delta, 0.0)


func is_tongue_ready() -> bool:
	return _tongue_cooldown_remaining <= 0.0 and _state_delay_remaining <= 0.0


func start_tongue_cooldown() -> void:
	_tongue_cooldown_remaining = spawn_data.tongue_cooldown if spawn_data != null else 1.6
	start_state_delay(0.35)


func clear_all_cooldowns() -> void:
	_attack_cooldown_remaining = 0.0
	_tongue_cooldown_remaining = 0.0
	_state_delay_remaining = 0.0


func set_leap_direction(dir: Vector3) -> void:
	var flat := Vector3(dir.x, 0.0, dir.z)
	_leap_direction = flat.normalized() if flat.length_squared() > 0.0001 else movement.get_forward()


func get_leap_direction() -> Vector3:
	return _leap_direction


func get_active_drone_count() -> int:
	_prune_drones()
	return _active_drones.size()


func spawn_tadpole_wave() -> Array[TadpoleMineDrone]:
	_prune_drones()
	var spawned: Array[TadpoleMineDrone] = []
	var host := get_parent()
	if host == null or spawn_data == null:
		return spawned

	var allowed := maxi(spawn_data.max_active_drones - _active_drones.size(), 0)
	var count := mini(spawn_data.drones_per_spawn, allowed)
	if count <= 0:
		return spawned

	var origin := global_position + Vector3(0.0, 0.85, 0.0)
	for i in range(count):
		var angle := (TAU / float(count)) * float(i) + randf_range(-0.25, 0.25)
		var launch_vel := Vector3(cos(angle) * 4.2, 5.2, sin(angle) * 4.2)
		var drone := TadpoleMineDrone.spawn_drone(
			host,
			origin,
			launch_vel,
			spawn_data.drone_damage,
			spawn_data.drone_speed,
			self
		)
		_active_drones.append(drone)
		spawned.append(drone)

	drones_spawned.emit(spawned)
	return spawned


func _prune_drones() -> void:
	var alive: Array[TadpoleMineDrone] = []
	for d in _active_drones:
		if is_instance_valid(d):
			alive.append(d)
	_active_drones = alive


func _handle_non_lethal_hit(hit_data: HitData) -> void:
	if state_machine.current_state != null and state_machine.current_state.on_hit_received(hit_data):
		return
	ai.route_hit_reaction(hit_data)
