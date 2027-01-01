class_name DungeonZone
extends Node3D
## One part of a big room. Its robots come when a living player steps in, and they never leave it: enemies have no
## pathfinding, so they must not have to cross a whole dungeon. Markers below it are where they land.

signal woken(zone: DungeonZone)
signal enemy_spawned(enemy: EnemyBase)
signal beaten(zone: DungeonZone)

enum Phase { ASLEEP, FIGHTING, BEATEN }

## Only robots that were told to stay home collide with it: players, shots and hooks pass.
const FENCE_LAYER := 1024
const FENCE_HEIGHT := 6.0

@export var zone_id: StringName = &""
@export var title: String = ""
## Width and depth of the floor that wakes it, around this node.
@export var size: Vector2 = Vector2(12.0, 12.0)
## One of these is picked at random when it wakes.
@export var fights: Array[EnemyWaveConfig] = []
## The ways in and out: x and z of the middle from this node, then the width, and 1 when it runs along z.
@export var openings: Array[Vector4] = []

var phase: Phase = Phase.ASLEEP
## Set by the chamber: a zone behind a closed gate stays asleep.
var can_wake: bool = true

var _spawner: EnemyCeilingDropSpawner = null
var _alive: Array[EnemyBase] = []


func _ready() -> void:
	_spawner = EnemyCeilingDropSpawner.new()
	add_child(_spawner)
	_spawner.enemy_landed.connect(_on_landed)
	var fence := StaticBody3D.new()
	fence.name = "Fence"
	fence.collision_layer = FENCE_LAYER
	fence.collision_mask = 0
	add_child(fence)
	for opening in openings:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.4, FENCE_HEIGHT, opening.z) if opening.w > 0.5 else Vector3(opening.z, FENCE_HEIGHT, 0.4)
		shape.shape = box
		shape.position = Vector3(opening.x, FENCE_HEIGHT * 0.5, opening.y)
		fence.add_child(shape)


func _physics_process(_delta: float) -> void:
	if phase == Phase.ASLEEP and can_wake and get_players_inside().size() > 0:
		wake()


func contains(at: Vector3) -> bool:
	var local := to_local(at)
	return absf(local.x) <= size.x * 0.5 and absf(local.z) <= size.y * 0.5


func get_players_inside() -> Array[PlayerBase]:
	return CoopPlayerSpawner.get_all_players(self).filter(func(p: PlayerBase) -> bool:
		return not p.health.is_dead and contains(p.global_position))


func get_alive_count() -> int:
	return _alive.size() + _spawner.get_active_drop_count()


func wake() -> void:
	if phase != Phase.ASLEEP:
		return
	phase = Phase.FIGHTING
	woken.emit(self)
	if not fights.is_empty():
		var wave := fights.pick_random() as EnemyWaveConfig
		_drop(RoomDanger.with_one_more(wave) if RunRust.has(RunRust.ALARM) else wave)
	_check_beaten()


## Ends the fight at once, or marks a zone nobody entered as done.
func force_beat() -> void:
	if phase == Phase.BEATEN:
		return
	_spawner.cancel_all()
	phase = Phase.FIGHTING
	for enemy: EnemyBase in _alive.duplicate():
		if is_instance_valid(enemy) and not enemy.health.is_dead:
			enemy.hurtbox.invulnerable = false
			enemy.hurtbox.deflects_light_frontal = false
			enemy.hurtbox.receive_hit(HitData.create(99999.0, HitData.HitStrength.HEAVY, 5.0, Vector3.FORWARD, null))
	_alive.clear()
	_check_beaten()


func _drop(wave: EnemyWaveConfig) -> void:
	var spots := find_children("*", "Marker3D", false, false)
	if spots.is_empty():
		return
	spots.shuffle()
	var room := get_parent() as Node3D
	var i := 0
	var delay := 0.0
	for entry in wave.entries:
		if entry == null or entry.enemy_scene == null:
			continue
		for _n in entry.roll_count():
			var at := (spots[i % spots.size()] as Marker3D).global_position
			if i >= spots.size():
				at += Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * 1.35
			_spawner.spawn_with_ceiling_drop(room, entry.enemy_scene, at, entry, delay)
			delay += entry.stagger_delay
			i += 1


func _on_landed(enemy: EnemyBase) -> void:
	_alive.append(enemy)
	enemy.collision_mask |= FENCE_LAYER
	enemy.died.connect(_on_died)
	var near := get_players_inside()
	if not near.is_empty():
		enemy.sensor.set_target(near[0], true)
	enemy_spawned.emit(enemy)


func _on_died(enemy: EnemyBase) -> void:
	_alive.erase(enemy)
	_check_beaten()


func _check_beaten() -> void:
	if phase != Phase.FIGHTING or get_alive_count() > 0:
		return
	phase = Phase.BEATEN
	beaten.emit(self)
