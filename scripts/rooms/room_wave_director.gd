class_name RoomWaveDirector
extends Node
## Orchestrates multi-wave room encounters:
## 1. Waits until the player starts moving (or acts) in the room.
## 2. Spawns waves 1..N sequentially using staggered ceiling drops via EnemyCeilingDropSpawner.
## 3. Emits `all_waves_cleared` only when every enemy in the final wave is defeated.

## An ambush gives this much time between its cause and the first hatch.
const AMBUSH_BEAT := 0.6
const AMBUSH_WARNING := 0.9
const AMBUSH_STAGGER := 0.35
const AMBUSH_PLAYER_DISTANCE := 3.5
## Long enough for a hatch to close before the same spot opens again.
const AMBUSH_REUSE_DELAY := 2.6

enum DirectorState {
	IDLE,
	WAITING_FOR_PLAYER_MOVE,
	WAVE_ACTIVE,
	BETWEEN_WAVES,
	ENCOUNTER_CLEARED,
}

signal encounter_triggered
signal wave_started(wave_index: int, total_waves: int)
signal wave_cleared(wave_index: int, total_waves: int)
signal enemy_spawned(enemy: EnemyBase)
signal all_waves_cleared

var spawner: EnemyCeilingDropSpawner = null
var state: DirectorState = DirectorState.IDLE
var current_wave_index: int = 0 # 1-based while active
var total_waves: int = 0
var active_enemies: Array[EnemyBase] = []

var _room_instance: Node3D = null
var _spawn_parent: Node3D = null
var _player: Node3D = null
var _encounter: RoomEncounterConfig = null
var _spawn_markers: Array[Marker3D] = []
var _entry_origin: Vector3 = Vector3.ZERO
var _alive_in_wave: int = 0
var _between_wave_timer: float = 0.0
var _generation_id: int = 0


func _ready() -> void:
	spawner = EnemyCeilingDropSpawner.new()
	spawner.name = "EnemyCeilingDropSpawner"
	add_child(spawner)
	spawner.enemy_landed.connect(_on_enemy_landed)


func reset() -> void:
	_generation_id += 1
	if spawner != null:
		spawner.cancel_all()
	state = DirectorState.IDLE
	current_wave_index = 0
	total_waves = 0
	_alive_in_wave = 0
	_between_wave_timer = 0.0
	active_enemies.clear()
	_spawn_markers.clear()
	_room_instance = null
	_spawn_parent = null
	_encounter = null


func configure_room(
	room_instance: Node3D,
	player_node: Node3D,
	encounter_config: RoomEncounterConfig,
	fallback_pool: FloorRoomPool = null,
	spawn_parent: Node3D = null
) -> void:
	FloorDrawOrder.apply(room_instance)
	WallCutout.attach(room_instance)
	reset()
	_room_instance = room_instance
	_spawn_parent = spawn_parent if spawn_parent != null else _room_instance
	_player = player_node
	_encounter = encounter_config

	if _encounter == null and fallback_pool != null:
		_encounter = _build_fallback_encounter(fallback_pool)

	if _room_instance != null:
		var spawns_root := _room_instance.get_node_or_null(^"InteriorSlots/EnemySpawns")
		if spawns_root != null:
			for child in spawns_root.get_children():
				if child is Marker3D:
					_spawn_markers.append(child as Marker3D)

	if _player != null:
		_entry_origin = _player.global_position
	else:
		_entry_origin = Vector3.ZERO

	if _encounter == null or _encounter.waves.is_empty() or _spawn_markers.is_empty():
		state = DirectorState.ENCOUNTER_CLEARED
		all_waves_cleared.emit()
		return

	total_waves = _encounter.waves.size()
	state = DirectorState.WAITING_FOR_PLAYER_MOVE


func _physics_process(delta: float) -> void:
	match state:
		DirectorState.WAITING_FOR_PLAYER_MOVE:
			if _has_player_started_moving():
				trigger_encounter_now()
		DirectorState.BETWEEN_WAVES:
			_between_wave_timer -= delta
			if _between_wave_timer <= 0.0:
				_start_wave(current_wave_index + 1)


func trigger_encounter_now() -> void:
	if state != DirectorState.WAITING_FOR_PLAYER_MOVE:
		return
	encounter_triggered.emit()
	_start_wave(1)


## A new fight in a room that was already cleared. Ends with `all_waves_cleared` like the first one.
func start_ambush(encounter: RoomEncounterConfig) -> bool:
	if encounter == null or state != DirectorState.ENCOUNTER_CLEARED or _spawn_markers.is_empty():
		return false
	_encounter = encounter
	total_waves = encounter.waves.size()
	current_wave_index = 1
	state = DirectorState.WAVE_ACTIVE
	_alive_in_wave = 0
	_open_hatches(encounter.waves[0])
	wave_started.emit(1, total_waves)
	return true


## Robots come up through the floor one after another, away from the players as far as the room allows.
func _open_hatches(wave: EnemyWaveConfig) -> void:
	var spots := _spawn_markers.filter(func(marker: Marker3D) -> bool:
		return get_tree().get_nodes_in_group(&"player").all(func(p: Node) -> bool:
			return not p is Node3D or (p as Node3D).global_position.distance_to(marker.global_position) >= AMBUSH_PLAYER_DISTANCE))
	if spots.is_empty():
		spots = _spawn_markers.duplicate()
	spots.shuffle()
	var i := 0
	for entry in wave.entries:
		if entry == null or entry.enemy_scene == null:
			continue
		for _n in entry.roll_count():
			var delay := AMBUSH_BEAT + AMBUSH_STAGGER * (i % spots.size()) + AMBUSH_REUSE_DELAY * (i / spots.size())
			var spot := spots[i % spots.size()] as Marker3D
			spawner.spawn_from_floor(_spawn_parent if _spawn_parent != null else _room_instance, entry.enemy_scene, spot.global_position, delay, AMBUSH_WARNING)
			i += 1


func get_alive_or_dropping_count() -> int:
	var dropping := spawner.get_active_drop_count() if spawner != null else 0
	return _alive_in_wave + dropping


func force_clear_all_waves() -> void:
	if state == DirectorState.ENCOUNTER_CLEARED:
		return
	_generation_id += 1
	if spawner != null:
		spawner.cancel_all()
	for enemy in active_enemies.duplicate():
		if is_instance_valid(enemy) and not enemy.health.is_dead:
			enemy.hurtbox.invulnerable = false
			enemy.hurtbox.deflects_light_frontal = false
			enemy.hurtbox.receive_hit(HitData.create(99999.0, HitData.HitStrength.HEAVY, 5.0, Vector3.FORWARD, _player))
	_alive_in_wave = 0
	state = DirectorState.ENCOUNTER_CLEARED
	all_waves_cleared.emit()


func _has_player_started_moving() -> bool:
	var threshold := _encounter.player_move_trigger_distance if _encounter != null else 0.75
	var candidates: Array[Node3D] = []
	if get_tree() != null:
		for node in get_tree().get_nodes_in_group(&"player"):
			if node is Node3D and is_instance_valid(node):
				candidates.append(node as Node3D)
	if candidates.is_empty() and _player != null and is_instance_valid(_player):
		candidates.append(_player)

	for p in candidates:
		var flat_dist := Vector2(
			p.global_position.x - _entry_origin.x,
			p.global_position.z - _entry_origin.z
		).length()
		if flat_dist >= threshold:
			return true
		if p is PlayerBase:
			var pb := p as PlayerBase
			var st := pb.state_machine.get_current_state_name()
			if st not in [&"Idle_Combat", &"Rebirth_Rise", &""]:
				return true
	return false


func _start_wave(wave_num: int) -> void:
	if _encounter == null or wave_num < 1 or wave_num > _encounter.waves.size():
		state = DirectorState.ENCOUNTER_CLEARED
		all_waves_cleared.emit()
		return

	current_wave_index = wave_num
	state = DirectorState.WAVE_ACTIVE
	_alive_in_wave = 0

	var wave_cfg := _encounter.waves[wave_num - 1]
	var markers := _spawn_markers.duplicate()
	markers.shuffle()

	var marker_idx := 0
	var cumulative_delay := 0.0
	var queued_any := false

	for entry in wave_cfg.entries:
		if entry == null or entry.enemy_scene == null:
			continue
		var count := entry.roll_count()
		for _i in range(count):
			var base_marker: Marker3D = markers[marker_idx % markers.size()]
			var pos := base_marker.global_position
			# If a pack wraps around spawn markers, add slight horizontal scatter so enemies never stack.
			if marker_idx >= markers.size():
				var angle := randf() * TAU
				pos += Vector3(cos(angle) * 1.35, 0.0, sin(angle) * 1.35)
			marker_idx += 1

			var target_parent := _spawn_parent if _spawn_parent != null else _room_instance
			spawner.spawn_with_ceiling_drop(target_parent, entry.enemy_scene, pos, entry, cumulative_delay)
			cumulative_delay += entry.stagger_delay
			queued_any = true

	wave_started.emit(current_wave_index, total_waves)

	if not queued_any:
		_check_wave_completion()


func _on_enemy_landed(enemy: EnemyBase) -> void:
	if state != DirectorState.WAVE_ACTIVE or enemy == null or not is_instance_valid(enemy):
		return
	active_enemies.append(enemy)
	_alive_in_wave += 1
	if not enemy.died.is_connected(_on_enemy_died):
		enemy.died.connect(_on_enemy_died)
	if _player != null and is_instance_valid(_player):
		enemy.sensor.set_target(_player, true)
	enemy_spawned.emit(enemy)


func _on_enemy_died(_enemy: EnemyBase) -> void:
	if state != DirectorState.WAVE_ACTIVE:
		return
	_alive_in_wave = maxi(_alive_in_wave - 1, 0)
	_check_wave_completion()


func _check_wave_completion() -> void:
	if state != DirectorState.WAVE_ACTIVE:
		return
	if _alive_in_wave > 0:
		return
	if spawner != null and spawner.get_active_drop_count() > 0:
		return

	wave_cleared.emit(current_wave_index, total_waves)
	if current_wave_index < total_waves:
		state = DirectorState.BETWEEN_WAVES
		var next_wave := _encounter.waves[current_wave_index]
		_between_wave_timer = maxf(next_wave.delay_before_wave, 0.15)
	else:
		state = DirectorState.ENCOUNTER_CLEARED
		all_waves_cleared.emit()


func _build_fallback_encounter(pool: FloorRoomPool) -> RoomEncounterConfig:
	var cfg := RoomEncounterConfig.new()
	cfg.encounter_name = "Fallback Encounter"
	var w1 := EnemyWaveConfig.new()
	w1.wave_name = "Wave 1"
	var e1 := EnemyWaveEntry.new()
	e1.enemy_scene = pool.pick_random_enemy()
	e1.min_count = 2
	e1.max_count = 3
	w1.entries = [e1]
	cfg.waves = [w1]
	return cfg
