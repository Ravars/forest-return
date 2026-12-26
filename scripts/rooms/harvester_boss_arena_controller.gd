class_name HarvesterBossArenaController
extends BossArenaController
## Orchestrates the Floor 1 Boss Fight inside `room_boss_harvester.tscn`.
## Wires player at EntryPoint, HarvesterBoss at BossSpawn, Phase 2 HeatedGrateHazards,
## and opens the Floor 2 Elevator gate once the Harvester's Plant Liberation completes.

signal phase2_hazards_activated
signal elevator_exit_entered

@export var boss_scene: PackedScene
@export var boss_room_path: NodePath = ^"RoomBoss_Harvester"
@export var player_path: NodePath = ^"PlayerSpawn"
@export var next_floor_scene_path: String = "res://scenes/rooms/floor2_run.tscn"
@export var auto_change_scene_on_elevator: bool = true

var boss_room: Node3D = null
var player: PlayerBase = null
var boss: HarvesterBoss = null
var heated_grates: Array[HeatedGrateHazard] = []
var elevator_exit_door: RoomExitDoor = null
var elevator_unlocked: bool = false


func _ready() -> void:
	boss_room = get_node_or_null(boss_room_path) as Node3D
	player = _resolve_or_spawn_player(player_path)

	call_deferred(&"_initialize_boss_fight")


func _initialize_boss_fight() -> void:
	if boss_room == null:
		push_error("HarvesterBossArenaController: Boss room node not found.")
		return

	# Place player(s) at BossMarkers/EntryPoint facing the boss.
	if player is PlayerBase:
		CoopPlayerSpawner.ensure_coop_players(self, player)
	var entry := boss_room.get_node_or_null(^"BossMarkers/EntryPoint") as Marker3D
	if player != null and entry != null:
		if player is PlayerBase:
			CoopPlayerSpawner.place_players_at(self, entry.global_position, Vector3.FORWARD)
		else:
			player.global_position = entry.global_position

	# Spawn B1: The Harvester at BossMarkers/BossSpawn.
	if boss_scene != null:
		boss = boss_scene.instantiate() as HarvesterBoss
		boss_room.add_child(boss)
		var boss_spawn := boss_room.get_node_or_null(^"BossMarkers/BossSpawn") as Marker3D
		if boss_spawn != null:
			boss.global_position = boss_spawn.global_position
		if player != null:
			boss.sensor.set_target(player, true)
		boss.phase2_started.connect(_on_boss_phase2_started)
		boss.died.connect(_on_boss_died)
		boss.plant_liberated.connect(_on_boss_plant_liberated)

	_setup_heated_grates()
	_setup_elevator_exit_door()

	if boss != null:
		boss_fight_started.emit(boss)


func _setup_heated_grates() -> void:
	heated_grates.clear()
	var grates_root := boss_room.get_node_or_null(^"Phase2HeatedGrates")
	if grates_root == null:
		return

	var idx := 0
	for child in grates_root.get_children():
		if child is Node3D:
			var hazard := HeatedGrateHazard.new()
			hazard.name = "HeatedGrateHazard_%d" % idx
			child.add_child(hazard)
			if boss != null and boss.boss_data != null:
				var d := boss.boss_data
				hazard.configure(
					d.heated_grate_cooldown,
					d.heated_grate_warn_duration,
					d.heated_grate_active_duration,
					d.heated_grate_damage,
					boss,
					float(idx) * 0.45 # Stagger eruptions across the 4 grates
				)
			hazard.set_enabled(false)
			heated_grates.append(hazard)
			idx += 1


func _setup_elevator_exit_door() -> void:
	var exit_marker := boss_room.get_node_or_null(^"BossMarkers/ElevatorExitMarker") as Marker3D
	if exit_marker == null:
		return
	elevator_exit_door = RoomExitDoor.new()
	elevator_exit_door.name = "Floor2ElevatorDoor"
	elevator_exit_door.door_id = &"Floor2_Elevator"
	elevator_exit_door.trigger_size = Vector3(4.0, 3.0, 4.0)
	boss_room.add_child(elevator_exit_door)
	elevator_exit_door.global_transform = exit_marker.global_transform
	elevator_exit_door.set_unlocked(false)
	elevator_exit_door.door_chosen.connect(_on_elevator_door_chosen)


func _on_boss_phase2_started() -> void:
	for grate in heated_grates:
		if is_instance_valid(grate):
			grate.set_enabled(true)
	phase2_hazards_activated.emit()


func _on_boss_died(_enemy: EnemyBase) -> void:
	for grate in heated_grates:
		if is_instance_valid(grate):
			grate.set_enabled(false)


func _on_boss_plant_liberated(defeated_boss: HarvesterBoss) -> void:
	elevator_unlocked = true
	var gate_col := boss_room.get_node_or_null(^"Collision/ElevatorGateBlocker/ElevatorGateCol") as CollisionShape3D
	if gate_col != null:
		gate_col.set_deferred(&"disabled", true)
	if elevator_exit_door != null:
		elevator_exit_door.set_unlocked(true)
	boss_fight_completed.emit(defeated_boss)


func get_boss_node() -> EnemyBase:
	return boss


func get_floor_room_code() -> String:
	return "FL-01 · BOSS"


func get_boss_title() -> String:
	return "The Harvester"


func get_boss_subtitle() -> String:
	return "Furnace-mech of the Trashbin"


func get_exit_prompt() -> String:
	return "BOARD ELEVATOR · FINISH DEMO" if DemoMode.is_web_demo() else "BOARD FLOOR 2 ELEVATOR"


func grants_post_boss_reward() -> bool:
	return true


func bind_hud(hud: HudScreen, boss_node: EnemyBase) -> void:
	var harvester := boss_node as HarvesterBoss
	if harvester == null:
		return
	hud.bind_boss("The Harvester", harvester.health, [harvester.boss_data.phase2_hp_ratio, harvester.boss_data.frenzy_hp_ratio], ["Furnace open", "Meltdown"], "harvester")


func _on_elevator_door_chosen(_door: RoomExitDoor) -> void:
	elevator_exit_entered.emit()
	if DemoMode.is_web_demo():
		demo_exit_reached.emit()
		return
	if auto_change_scene_on_elevator:
		_transition_to_scene(next_floor_scene_path)
