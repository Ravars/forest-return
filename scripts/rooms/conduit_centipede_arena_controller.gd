class_name ConduitCentipedeArenaController
extends BossArenaController
## Orchestrates the Floor 2 Boss Fight inside `room_boss_centipede.tscn`.
## Wires PlayerTank at EntryPoint, ConduitCentipedeBoss at EnemySpawn_01,
## and unlocks the Conservatory Lift exit once the Floor 2 Plant is liberated.

signal lift_exit_entered

@export var boss_scene: PackedScene
@export var boss_room_path: NodePath = ^"F2RoomBossCentipede"
@export var player_path: NodePath = ^"PlayerTank"
@export var next_floor_scene_path: String = "res://scenes/rooms/floor3_run.tscn"
@export var auto_change_scene_on_lift: bool = true
## The boss bursts out of the floor hatch when the fight starts.
@export var play_intro: bool = true

var boss_room: Node3D = null
var player: Node3D = null
var boss: ConduitCentipedeBoss = null
var lift_exit_door: RoomExitDoor = null
var lift_unlocked: bool = false


func _ready() -> void:
	boss_room = get_node_or_null(boss_room_path) as Node3D
	player = get_node_or_null(player_path) as Node3D
	if player == null:
		player = get_tree().get_first_node_in_group(&"player") as Node3D
	call_deferred(&"_initialize_boss_fight")


func _initialize_boss_fight() -> void:
	if boss_room == null:
		push_error("ConduitCentipedeArenaController: Boss room node not found.")
		return

	if player is PlayerTank:
		CoopPlayerSpawner.ensure_coop_players(self, player as PlayerTank)
	var entry := boss_room.get_node_or_null(^"InteriorSlots/EntryPoint") as Marker3D
	if player != null and entry != null:
		if player is PlayerTank:
			CoopPlayerSpawner.place_players_at(self, entry.global_position, Vector3.FORWARD)
		else:
			player.global_position = entry.global_position

	if boss_scene != null:
		boss = boss_scene.instantiate() as ConduitCentipedeBoss
		boss_room.add_child(boss)
		var spawn := boss_room.get_node_or_null(^"InteriorSlots/EnemySpawns/EnemySpawn_01") as Marker3D
		boss.global_position = spawn.global_position if spawn != null else Vector3(0.0, 0.0, -2.5)
		if player != null:
			boss.sensor.set_target(player, true)
		boss.plant_liberated.connect(_on_boss_plant_liberated)
		if play_intro:
			boss.state_machine.transition_to(&"Intro_Emerge")

	_setup_lift_exit_door()

	if boss != null:
		boss_fight_started.emit(boss)


func _setup_lift_exit_door() -> void:
	var lift_node := boss_room.get_node_or_null(^"Decor/Boss_ConservatoryLift") as Node3D
	var lift_pos := lift_node.global_position if lift_node != null else Vector3(7.8, 0.0, -6.2)
	lift_exit_door = RoomExitDoor.new()
	lift_exit_door.name = "Floor3ConservatoryLiftDoor"
	lift_exit_door.door_id = &"Floor3_ConservatoryLift"
	lift_exit_door.trigger_size = Vector3(4.2, 3.0, 4.2)
	boss_room.add_child(lift_exit_door)
	lift_exit_door.global_position = lift_pos
	lift_exit_door.set_unlocked(false)
	lift_exit_door.door_chosen.connect(_on_lift_door_chosen)


func _on_boss_plant_liberated(defeated_boss: ConduitCentipedeBoss) -> void:
	lift_unlocked = true
	if lift_exit_door != null:
		lift_exit_door.set_unlocked(true)
	boss_fight_completed.emit(defeated_boss)


func get_boss_node() -> EnemyBase:
	return boss


func get_floor_room_code() -> String:
	return "FL-02 · BOSS"


func get_boss_title() -> String:
	return "The Conduit-Centipede"


func get_boss_subtitle() -> String:
	return "It lives in the pipes"


func get_exit_prompt() -> String:
	return "BOARD CONSERVATORY LIFT"


func bind_hud(hud: HudScreen, boss_node: EnemyBase) -> void:
	var centipede := boss_node as ConduitCentipedeBoss
	if centipede == null:
		return
	hud.bind_boss("The Conduit-Centipede", centipede.health, [centipede.boss_data.phase2_hp_ratio, centipede.boss_data.frenzy_hp_ratio], ["Pipe ambush", "Frenzy"], "conduit_centipede")
	hud.bind_boss_guard(centipede, centipede.segment_broken, "ARMOUR %d/%d", centipede.get_intact_plate_count, ConduitCentipedeBoss.PLATES.size())


func _on_lift_door_chosen(_door: RoomExitDoor) -> void:
	lift_exit_entered.emit()
	if auto_change_scene_on_lift:
		_transition_to_scene(next_floor_scene_path)
