class_name SovereignGlasshouseArenaController
extends BossArenaController
## Floor 3 boss fight in the Grand Rotunda. Seats the boss in its socket, gives it the floor hatches, changes the
## room's light with the phases and opens the way back to the Mother Tree once the Seed is free.

signal exit_entered

const LIGHT_PHASE_2 := Color("#9CFFD0")
const LIGHT_PHASE_3 := Color("#FF7A3C")
const LIGHT_FREE := Color("#D8FF9A")

@export var boss_scene: PackedScene
@export var boss_room_path: NodePath = ^"F3RoomBossRotunda"
@export var player_path: NodePath = ^"PlayerTank"
@export var next_scene_path: String = "res://scenes/rooms/base_level.tscn"
@export var auto_change_scene_on_exit: bool = true
@export var play_intro: bool = true

var boss_room: Node3D = null
var player: Node3D = null
var boss: SovereignGlasshouseBoss = null
var exit_door: RoomExitDoor = null
var is_exit_open: bool = false

var _light: OmniLight3D = null
var _light_energy: float = 1.8
var _flicker: bool = false
var _time: float = 0.0


func _ready() -> void:
	boss_room = get_node_or_null(boss_room_path) as Node3D
	player = get_node_or_null(player_path) as Node3D
	_initialize_boss_fight.call_deferred()


func _process(delta: float) -> void:
	if _flicker and _light != null:
		_time += delta
		_light.light_energy = _light_energy * (1.0 + 0.22 * sin(_time * 9.0) * sin(_time * 3.7))


func _initialize_boss_fight() -> void:
	if boss_room == null or boss_scene == null:
		push_error("SovereignGlasshouseArenaController: boss room or boss scene missing.")
		return
	if player is PlayerTank:
		CoopPlayerSpawner.ensure_coop_players(self, player as PlayerTank)
		var entry := boss_room.get_node(^"InteriorSlots/EntryPoint") as Marker3D
		CoopPlayerSpawner.place_players_at(self, entry.global_position, Vector3.FORWARD)
	_light = boss_room.get_node_or_null(^"Lighting/Centre") as OmniLight3D
	if _light != null:
		# It hangs right over the dome and would bleach the ceramic.
		_tint_light(_light.light_color, 0.8)

	boss = boss_scene.instantiate() as SovereignGlasshouseBoss
	boss.position = (boss_room.get_node(^"InteriorSlots/BossSpawn") as Marker3D).position
	# Faces the door it is about to see open.
	boss.rotation.y = PI
	boss_room.add_child(boss)
	for slot in boss_room.get_node(^"InteriorSlots/TendrilSlots").get_children():
		boss.hatches.append((slot as Marker3D).global_position)
	if player != null:
		boss.sensor.set_target(player, true)
	boss.phase_changed.connect(_on_phase_changed)
	boss.plant_liberated.connect(_on_plant_liberated)
	if play_intro:
		boss.state_machine.transition_to(&"Intro_Awaken")
	_frame_boss(boss)
	_setup_exit()
	boss_fight_started.emit(boss)


func _setup_exit() -> void:
	exit_door = RoomExitDoor.new()
	exit_door.name = "MotherTreeReturn"
	exit_door.door_id = &"MotherTreeReturn"
	exit_door.trigger_size = Vector3(4.0, 3.0, 2.4)
	exit_door.position = (boss_room.get_node(^"Doors/SeedReturn_Marker") as Marker3D).position
	boss_room.add_child(exit_door)
	exit_door.set_unlocked(false)
	exit_door.door_chosen.connect(_on_exit_chosen)


## The throne is taller than anything else in the game; the camera leans towards it while it stands.
func _frame_boss(anchor: Node3D) -> void:
	var camera := get_tree().get_first_node_in_group(&"main_camera") as IsometricFollowCamera
	if camera != null:
		camera.anchor = anchor


func _on_phase_changed(phase: int) -> void:
	_flicker = phase >= 3
	_tint_light(LIGHT_PHASE_3 if phase >= 3 else LIGHT_PHASE_2, 1.3)


func _tint_light(color: Color, energy: float) -> void:
	_light_energy = energy
	if _light == null:
		return
	var tween := create_tween().set_parallel()
	tween.tween_property(_light, ^"light_color", color, 1.2)
	tween.tween_property(_light, ^"light_energy", energy, 1.2)


func _on_plant_liberated(defeated: SovereignGlasshouseBoss) -> void:
	_flicker = false
	_tint_light(LIGHT_FREE, 2.2)
	is_exit_open = true
	_frame_boss(null)
	exit_door.set_unlocked(true)
	boss_fight_completed.emit(defeated)


func get_boss_node() -> EnemyBase:
	return boss


func get_floor_room_code() -> String:
	return "FL-03 · BOSS"


func get_boss_title() -> String:
	return "The Sovereign Glasshouse"


func get_boss_subtitle() -> String:
	return "Keeper of every caged flower"


func get_exit_prompt() -> String:
	return "RETURN TO THE MOTHER TREE"


func bind_hud(hud: HudScreen, boss_node: EnemyBase) -> void:
	var sovereign := boss_node as SovereignGlasshouseBoss
	if sovereign == null:
		return
	hud.bind_boss("The Sovereign Glasshouse", sovereign.health, [sovereign.boss_data.phase2_hp_ratio, sovereign.boss_data.phase3_hp_ratio], ["Dome cracks", "Overgrown"], "sovereign_glasshouse")
	hud.bind_boss_guard(sovereign, sovereign.shield_broken, "SHIELDS %d/%d", sovereign.get_intact_shield_count, SovereignGlasshouseBoss.SHIELD_COUNT)


func _on_exit_chosen(_door: RoomExitDoor) -> void:
	exit_entered.emit()
	if auto_change_scene_on_exit:
		_transition_to_scene(next_scene_path)
