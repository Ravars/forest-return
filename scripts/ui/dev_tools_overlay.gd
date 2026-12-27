class_name DevToolsOverlay
extends CanvasLayer
## Toggleable developer testing overlay (press F1 or Backquote/`~`).
## Provides instant combat & level testing actions without modifying gameplay scripts.

signal action_executed(action_name: StringName)
signal power_panel_requested
signal story_panel_requested

const FLOOR1_RUN_SCENE := "res://scenes/rooms/floor1_run.tscn"
const FLOOR1_BOSS_SCENE := "res://scenes/rooms/floor1_boss_fight.tscn"
const FLOOR2_RUN_SCENE := "res://scenes/rooms/floor2_run.tscn"
const FLOOR2_BOSS_SCENE := "res://scenes/rooms/floor2_boss_fight.tscn"
const FLOOR3_RUN_SCENE := "res://scenes/rooms/floor3_run.tscn"
const FLOOR3_BOSS_SCENE := "res://scenes/rooms/floor3_boss_fight.tscn"
const FLOOR4_RUN_SCENE := "res://scenes/rooms/floor4_run.tscn"
const FLOOR4_BOSS_SCENE := "res://scenes/rooms/floor4_boss_fight.tscn"

@export var force_show_mobile_toggle_in_editor: bool = false

@onready var mobile_toggle_button: Button = $Root/BtnMobileToggle
@onready var _panel: PanelContainer = $Root/Panel
@onready var _status_label: Label = $Root/Panel/Margin/VBox/StatusLabel
@onready var _btn_restart: Button = $Root/Panel/Margin/VBox/Buttons/BtnRestart
@onready var _btn_win: Button = $Root/Panel/Margin/VBox/Buttons/BtnWin
@onready var _btn_lose: Button = $Root/Panel/Margin/VBox/Buttons/BtnLose
@onready var _btn_heal: Button = $Root/Panel/Margin/VBox/Buttons/BtnHeal
@onready var _btn_kill_player: Button = $Root/Panel/Margin/VBox/Buttons/BtnKillPlayer
@onready var _btn_kill_enemies: Button = $Root/Panel/Margin/VBox/Buttons/BtnKillEnemies
@onready var _btn_kill_boss: Button = $Root/Panel/Margin/VBox/Buttons/BtnKillBoss
@onready var _btn_reroll_room: Button = $Root/Panel/Margin/VBox/Buttons/BtnRerollRoom
@onready var _btn_next_room: Button = $Root/Panel/Margin/VBox/Buttons/BtnNextRoom
@onready var _btn_floor1_scene: Button = $Root/Panel/Margin/VBox/Buttons/BtnFloor1Scene
@onready var _btn_boss_scene: Button = $Root/Panel/Margin/VBox/Buttons/BtnBossScene
@onready var _btn_floor2_scene: Button = $Root/Panel/Margin/VBox/Buttons/BtnFloor2Scene
@onready var _btn_floor2_boss: Button = $Root/Panel/Margin/VBox/Buttons/BtnFloor2Boss
@onready var _btn_floor3_scene: Button = $Root/Panel/Margin/VBox/Buttons/BtnFloor3Scene
@onready var _btn_floor3_boss: Button = $Root/Panel/Margin/VBox/Buttons/BtnFloor3Boss
@onready var _btn_floor4_scene: Button = $Root/Panel/Margin/VBox/Buttons/BtnFloor4Scene
@onready var _btn_floor4_boss: Button = $Root/Panel/Margin/VBox/Buttons/BtnFloor4Boss
@onready var _btn_close: Button = $Root/Panel/Margin/VBox/BtnClose

var is_open: bool = false
var _forced_mobile_toggle: bool = false


func _ready() -> void:
	layer = 50
	_panel.add_theme_stylebox_override(
		"panel",
		UITokens.make_panel_style(Color(0.11, 0.12, 0.10, 0.94), UITokens.ACCENT_LANTERN, 3, 6, 18, 16)
	)
	_btn_restart.pressed.connect(restart_level)
	_btn_win.pressed.connect(win_level)
	_btn_lose.pressed.connect(lose_level)
	_btn_heal.pressed.connect(heal_player)
	_btn_kill_player.pressed.connect(kill_player)
	_btn_kill_enemies.pressed.connect(kill_all_enemies)
	_btn_kill_boss.pressed.connect(kill_boss)
	_btn_reroll_room.pressed.connect(reroll_current_room)
	_btn_next_room.pressed.connect(load_new_random_room)
	_btn_floor1_scene.pressed.connect(load_floor1_scene)
	_btn_boss_scene.pressed.connect(load_boss_scene)
	_btn_floor2_scene.pressed.connect(load_floor2_scene)
	_btn_floor2_boss.pressed.connect(load_floor2_boss)
	_btn_floor3_scene.pressed.connect(load_floor3_scene)
	_btn_floor3_boss.pressed.connect(load_floor3_boss)
	_btn_floor4_scene.pressed.connect(load_floor4_scene)
	_btn_floor4_boss.pressed.connect(load_floor4_boss)
	var btn_powers := Button.new()
	btn_powers.name = "BtnPowers"
	btn_powers.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_powers.text = "Powers  [F2]"
	btn_powers.pressed.connect(func() -> void:
		set_open(false)
		power_panel_requested.emit())
	_btn_restart.get_parent().add_child(btn_powers)
	_btn_restart.get_parent().move_child(btn_powers, 0)
	var btn_story := Button.new()
	btn_story.name = "BtnStory"
	btn_story.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_story.text = "Story  [F3]"
	btn_story.pressed.connect(func() -> void:
		set_open(false)
		story_panel_requested.emit())
	_btn_restart.get_parent().add_child(btn_story)
	_btn_restart.get_parent().move_child(btn_story, 1)
	var btn_perf := Button.new()
	btn_perf.name = "BtnPerfMonitor"
	btn_perf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_update_perf_button_label(btn_perf)
	btn_perf.pressed.connect(func() -> void:
		var perf := get_tree().root.get_node_or_null("PerformanceDirector")
		if perf != null and perf.has_method(&"cycle_perf_monitor"):
			perf.call(&"cycle_perf_monitor")
		_update_perf_button_label(btn_perf))
	_btn_restart.get_parent().add_child(btn_perf)
	_btn_restart.get_parent().move_child(btn_perf, 2)
	var perf_dir := get_tree().root.get_node_or_null("PerformanceDirector")
	if perf_dir != null and perf_dir.has_method(&"get_perf_monitor"):
		var mon: PerformanceMonitorOverlay = perf_dir.call(&"get_perf_monitor")
		if mon != null:
			mon.mode_changed.connect(func(_m: int) -> void:
				if is_instance_valid(btn_perf):
					_update_perf_button_label(btn_perf))
	if DemoMode.is_web_demo():
		_btn_floor2_scene.visible = false
		_btn_floor2_boss.visible = false
		_btn_floor3_scene.visible = false
		_btn_floor3_boss.visible = false
		_btn_floor4_scene.visible = false
		_btn_floor4_boss.visible = false
	if _btn_close != null:
		_btn_close.pressed.connect(func() -> void: set_open(false))
	if mobile_toggle_button != null:
		mobile_toggle_button.pressed.connect(toggle)
	_refresh_mobile_toggle_visibility()
	set_open(false)


func is_android_platform() -> bool:
	return OS.has_feature("android") or OS.get_name() == "Android"


func set_mobile_toggle_forced(forced: bool) -> void:
	_forced_mobile_toggle = forced
	_refresh_mobile_toggle_visibility()


func _refresh_mobile_toggle_visibility() -> void:
	if mobile_toggle_button == null:
		return
	mobile_toggle_button.visible = is_android_platform() or _forced_mobile_toggle or (force_show_mobile_toggle_in_editor and OS.has_feature("editor"))


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key_ev := event as InputEventKey
		if key_ev.keycode == KEY_F1 or key_ev.keycode == KEY_QUOTELEFT:
			toggle()
			get_viewport().set_input_as_handled()


func toggle() -> void:
	set_open(not is_open)


func set_open(open: bool) -> void:
	is_open = open
	_panel.visible = is_open


func restart_level() -> void:
	_set_status("Restarting level...")
	action_executed.emit(&"restart_level")
	if get_tree() != null:
		get_tree().reload_current_scene()


func win_level() -> void:
	var boss := _find_boss()
	if boss != null and not boss.health.is_dead:
		kill_boss()
		# Also trigger immediate liberation if in boss arena so elevator opens right away.
		boss.plant_liberated.emit(boss)
		_set_status("Won level (Boss defeated & elevator unlocked)")
	else:
		var manager := _find_room_run_manager()
		if manager != null:
			manager.force_win_current_room()
			_set_status("Won level (All waves cleared — doors unlocked)")
		else:
			var killed := kill_all_enemies()
			_set_status("Won level (%d enemies cleared — doors unlocked)" % killed)
	action_executed.emit(&"win_level")


func lose_level() -> void:
	kill_player()
	_set_status("Lost level (Player defeated)")
	action_executed.emit(&"lose_level")


func heal_player() -> void:
	var player := _find_player()
	if player == null or player.health == null:
		_set_status("No Player found")
		return
	if player.health.is_dead:
		_set_status("Player is dead — use Restart Level")
		return
	player.health.current_health = player.health.max_health
	player.health.health_changed.emit(player.health.current_health, player.health.max_health)
	_set_status("Healed Player to %d/%d HP" % [int(player.health.current_health), int(player.health.max_health)])
	action_executed.emit(&"heal_player")


func kill_player() -> void:
	var player := _find_player()
	if player == null or player.health == null:
		_set_status("No Player found")
		return
	if player.health.is_dead:
		_set_status("Player already dead")
		return
	player.hurtbox.invulnerable = false
	var hit := HitData.create(player.health.max_health * 10.0, HitData.HitStrength.HEAVY, 6.0, Vector3.BACK, self)
	player.hurtbox.receive_hit(hit)
	_set_status("Killed Player")
	action_executed.emit(&"kill_player")


func kill_all_enemies() -> int:
	var killed := 0
	var player := _find_player()
	for node in get_tree().get_nodes_in_group(&"enemies"):
		if not (node is EnemyBase):
			continue
		var enemy := node as EnemyBase
		if enemy.is_boss():
			continue
		if enemy.health != null and not enemy.health.is_dead:
			enemy.hurtbox.invulnerable = false
			enemy.hurtbox.deflects_light_frontal = false
			var hit := HitData.create(99999.0, HitData.HitStrength.HEAVY, 5.0, Vector3.FORWARD, player)
			enemy.hurtbox.receive_hit(hit)
			killed += 1
	_set_status("Killed %d regular enemies" % killed)
	action_executed.emit(&"kill_all_enemies")
	return killed


func kill_boss() -> bool:
	var boss := _find_boss()
	if boss == null or boss.health == null or boss.health.is_dead:
		_set_status("No living boss in scene")
		return false
	var player := _find_player()
	boss.hurtbox.invulnerable = false
	var hit := HitData.create(99999.0, HitData.HitStrength.HEAVY, 5.0, Vector3.FORWARD, player)
	boss.hurtbox.receive_hit(hit)
	_set_status("Killed Boss (%s)" % boss.stats.display_name)
	action_executed.emit(&"kill_boss")
	return true


func reroll_current_room() -> void:
	var manager := _find_room_run_manager()
	if manager != null:
		manager.reroll_current_room()
		_set_status("Rerolled room #%d/%d (same index)" % [manager.current_room_index, manager.get_rooms_before_boss()])
		action_executed.emit(&"reroll_current_room")
		return
	_set_status("No RoomRunManager in scene")


func load_new_random_room() -> void:
	var manager := _find_room_run_manager()
	if manager != null:
		if manager.advance_room_or_boss():
			_set_status("Cleared %d rooms — entering Boss Fight!" % manager.get_rooms_before_boss())
			action_executed.emit(&"load_boss_scene")
		else:
			_set_status("Advanced to room #%d/%d" % [manager.current_room_index, manager.get_rooms_before_boss()])
			action_executed.emit(&"load_new_random_room")
		return
	_set_status("Switching to Floor 1 Run...")
	action_executed.emit(&"load_new_random_room")
	_transition_to_scene(FLOOR1_RUN_SCENE)


func load_floor1_scene() -> void:
	_set_status("Switching to Floor 1 Run...")
	action_executed.emit(&"load_floor1_scene")
	_transition_to_scene(FLOOR1_RUN_SCENE)


func load_boss_scene() -> void:
	_set_status("Switching to Floor 1 Boss Fight...")
	action_executed.emit(&"load_boss_scene")
	_transition_to_scene(FLOOR1_BOSS_SCENE)


func load_floor2_scene() -> void:
	if DemoMode.is_web_demo():
		_set_status("Floor 2 is not included in the Web Demo.")
		return
	_set_status("Switching to Floor 2 Run...")
	action_executed.emit(&"load_floor2_scene")
	_transition_to_scene(FLOOR2_RUN_SCENE)


func load_floor2_boss() -> void:
	if DemoMode.is_web_demo():
		_set_status("Floor 2 Boss is not included in the Web Demo.")
		return
	_set_status("Switching to Floor 2 Boss...")
	action_executed.emit(&"load_floor2_boss")
	_transition_to_scene(FLOOR2_BOSS_SCENE)


func load_floor3_scene() -> void:
	if DemoMode.is_web_demo():
		_set_status("Floor 3 is not included in the Web Demo.")
		return
	_set_status("Switching to Floor 3 Run...")
	action_executed.emit(&"load_floor3_scene")
	_transition_to_scene(FLOOR3_RUN_SCENE)


func load_floor3_boss() -> void:
	if DemoMode.is_web_demo():
		_set_status("Floor 3 Boss is not included in the Web Demo.")
		return
	_set_status("Switching to Floor 3 Boss...")
	action_executed.emit(&"load_floor3_boss")
	_transition_to_scene(FLOOR3_BOSS_SCENE)


func load_floor4_scene() -> void:
	if DemoMode.is_web_demo():
		_set_status("Floor 4 is not included in the Web Demo.")
		return
	_set_status("Switching to Floor 4 Run...")
	action_executed.emit(&"load_floor4_scene")
	_transition_to_scene(FLOOR4_RUN_SCENE)


func load_floor4_boss() -> void:
	if DemoMode.is_web_demo():
		_set_status("Floor 4 Boss is not included in the Web Demo.")
		return
	_set_status("Switching to Floor 4 Boss...")
	action_executed.emit(&"load_floor4_boss")
	_transition_to_scene(FLOOR4_BOSS_SCENE)


func _transition_to_scene(scene_path: String) -> void:
	if get_tree() == null or scene_path.is_empty():
		return
	var perf := get_tree().root.get_node_or_null("PerformanceDirector")
	if perf != null and perf.has_method(&"change_scene"):
		perf.call(&"change_scene", scene_path)
	else:
		get_tree().change_scene_to_file(scene_path)


func _set_status(msg: String) -> void:
	if _status_label != null:
		_status_label.text = msg


func _update_perf_button_label(btn: Button) -> void:
	var mode_val := GameSettings.perf_monitor_mode
	var perf := get_tree().root.get_node_or_null("PerformanceDirector") if get_tree() != null else null
	if perf != null and perf.has_method(&"get_perf_monitor"):
		var mon: PerformanceMonitorOverlay = perf.call(&"get_perf_monitor")
		if mon != null:
			mode_val = int(mon.get_mode())
	btn.text = "Perf: %s  [F9]" % PerformanceMonitorOverlay.get_mode_name(mode_val)


func _find_player() -> PlayerBase:
	if get_tree() == null:
		return null
	return get_tree().get_first_node_in_group(&"player") as PlayerBase


func _find_boss() -> EnemyBase:
	if get_tree() == null:
		return null
	for node in get_tree().get_nodes_in_group(&"enemies"):
		if node is EnemyBase and (node as EnemyBase).is_boss():
			return node as EnemyBase
	return null


func _find_room_run_manager() -> RoomRunManager:
	var root_node := get_tree().current_scene if get_tree() != null else null
	if root_node is RoomRunManager:
		return root_node as RoomRunManager
	if get_parent() != null and get_parent().get_parent() is RoomRunManager:
		return get_parent().get_parent() as RoomRunManager
	return null
