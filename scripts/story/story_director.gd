class_name StoryDirector
extends Node
## Counts what happens in a scene and tells the beat that fits. GameUIController creates one and reports to it.

signal screen_toggled(open: bool)
signal beat_told(beat: StoryBeat)

const SCREEN_SCENE := preload("res://scenes/ui/screens/story_screen.tscn")
## Seconds before a beat opens, so the fall or the banner is seen first.
const DELAY := {
	StoryBeat.Moment.DEATH: 1.3,
	StoryBeat.Moment.HUB: 0.8,
	StoryBeat.Moment.BOSS_START: 0.1,
	StoryBeat.Moment.BOSS_BEATEN: 2.4,
	StoryBeat.Moment.ROOM_CLEARED: 1.2,
	StoryBeat.Moment.HIDEOUT: 0.6,
	StoryBeat.Moment.QUEST_EVENT: 0.0,
}

var screen: StoryScreen = null
var is_open: bool = false

var _room_manager: RoomRunManager = null
var _boss: EnemyBase = null
var _boss_beaten: bool = false
var _run_begun: bool = false
var _ticket: int = 0 # A newer moment, or cancel(), replaces a beat that has not opened yet.
var _paused_by_us: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


## Test arenas have rooms too, but nothing in them counts.
func watch_rooms(manager: RoomRunManager) -> void:
	if manager.room_pool == null or not manager.room_pool.room_code.is_empty():
		return
	_room_manager = manager
	manager.wave_director.enemy_spawned.connect(func(enemy: EnemyBase) -> void: enemy.died.connect(_on_enemy_died))


func on_room_loaded(room_index: int) -> void:
	cancel()
	var starts_run := _room_manager != null and ((_room_manager.room_pool != null and _room_manager.room_pool.resets_run_state) or _room_manager.get_floor_code() == "FL-01")
	if starts_run and room_index == 1 and not _run_begun:
		_run_begun = true
		StoryState.begin_run()


func on_room_cleared() -> void:
	_floor_moment(StoryState.ROOMS_CLEARED, StoryBeat.Moment.ROOM_CLEARED)


func on_hideout_entered() -> void:
	_floor_moment(StoryState.HIDEOUTS, StoryBeat.Moment.HIDEOUT)


func on_hub_entered() -> void:
	tell(StoryBeat.Moment.HUB, StoryState.last_killer)


func on_boss_met(boss: EnemyBase) -> void:
	if boss == _boss:
		return
	_boss = boss
	_boss_beaten = false
	StoryState.record(StoryState.BOSS_MET, id_of(boss))
	StoryState.save()
	tell(StoryBeat.Moment.BOSS_START, id_of(boss))


## Returns once the beat, if there is one, was read.
func on_boss_beaten(boss: EnemyBase) -> void:
	if _boss_beaten:
		return
	_boss_beaten = true
	StoryState.record(StoryState.BOSS_BEATEN, id_of(boss))
	StoryState.save()
	await tell(StoryBeat.Moment.BOSS_BEATEN, id_of(boss))


## Returns once the beat, if there is one, was read. Whoever dies in a boss fight died to the boss, even when
## one of its helpers or the floor struck last.
func on_all_players_died(last_attacker: StringName) -> void:
	var killer := last_attacker
	if is_instance_valid(_boss) and not _boss.health.is_dead:
		killer = id_of(_boss)
	if _room_manager == null and _boss == null:
		return
	StoryState.last_killer = killer
	StoryState.record(StoryState.DEATHS, killer)
	StoryState.save()
	await tell(StoryBeat.Moment.DEATH, killer)


## Picks and shows the beat for a moment. False when nothing was told.
func tell(moment: StoryBeat.Moment, about: StringName) -> bool:
	if is_open:
		return false
	cancel()
	if not StoryState.is_on():
		return false
	var beat := StoryCatalog.pick(moment, about)
	if beat == null:
		return false
	var ticket := _ticket
	await _wait(float(DELAY.get(moment, 0.0)))
	# A loading screen, a reward or the pause menu goes first.
	while get_tree().paused:
		await _wait(0.05)
	if ticket != _ticket or is_open:
		return false
	await play(beat)
	return true


## Drops a beat that is still waiting to open. It is not lost: it was not told.
func cancel() -> void:
	_ticket += 1


## Shows a beat at once, whatever its conditions say.
func play(beat: StoryBeat, apply_effects: bool = true) -> void:
	if is_open or beat == null:
		return
	is_open = true
	var first_time := not StoryState.was_told(beat.id)
	StoryState.mark_told(beat.id)
	if apply_effects:
		_apply_side_effects(beat, first_time)
	if screen == null:
		screen = SCREEN_SCENE.instantiate() as StoryScreen
		add_child(screen)
	if not get_tree().paused:
		get_tree().paused = true
		_paused_by_us = true
	for player in CoopPlayerSpawner.get_all_players(self):
		player.input_controller.clear_virtual_inputs()
	screen_toggled.emit(true)
	screen.present(beat.get_speeches())
	await screen.finished
	# The press that closed it must not also swing or dash.
	await get_tree().process_frame
	is_open = false
	_unpause()
	screen_toggled.emit(false)
	beat_told.emit(beat)


## The folder of its scene, which also names its portrait: "harvester", "weed_wacker".
static func id_of(node: Node) -> StringName:
	return StringName(node.scene_file_path.get_base_dir().get_file()) if is_instance_valid(node) else &""


func _on_enemy_died(enemy: EnemyBase) -> void:
	StoryState.record(StoryState.KILLS, id_of(enemy))


func _floor_moment(fact: StringName, moment: StoryBeat.Moment) -> void:
	if _room_manager == null:
		return
	var floor_code := StringName(_room_manager.get_floor_code())
	StoryState.record(fact, floor_code)
	StoryState.save()
	tell(moment, floor_code)


## Bound to this node, so leaving the scene ends it quietly. Hit-stop does not stretch it.
func _wait(seconds: float) -> void:
	var tween := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_ignore_time_scale(true)
	tween.tween_interval(seconds)
	await tween.finished


func _unpause() -> void:
	if _paused_by_us:
		get_tree().paused = false
		_paused_by_us = false


func _apply_side_effects(beat: StoryBeat, first_time: bool) -> void:
	if beat == null:
		return
	if beat.grants_fact != &"" and StoryState.count(beat.grants_fact) == 0:
		StoryState.record(beat.grants_fact)
		StoryState.save()
	if first_time and (beat.grant_scrap > 0 or beat.grant_seeds > 0):
		var reward_fact := StringName(String(beat.id) + "_rewarded")
		if StoryState.count(reward_fact) == 0:
			StoryState.record(reward_fact)
			HubGarden.load_once()
			HubGarden.scrap += beat.grant_scrap
			HubGarden.seeds += beat.grant_seeds
			HubGarden.save()
			StoryState.save()


func _exit_tree() -> void:
	_unpause()
	StoryState.save()
