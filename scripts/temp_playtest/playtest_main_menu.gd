class_name PlaytestMainMenu
extends Control
## Temporary first-playtest main menu with Play buttons, controls tutorial,
## and Dev Tools reference. Stored under temp_playtest/ for easy replacement later.

const BASE_HUB_SCENE := "res://scenes/rooms/base_level.tscn"
const FLOOR1_RUN_SCENE := "res://scenes/rooms/floor1_run.tscn"
const FLOOR1_BOSS_SCENE := "res://scenes/rooms/floor1_boss_fight.tscn"
const FLOOR2_RUN_SCENE := "res://scenes/rooms/floor2_run.tscn"
const FLOOR3_RUN_SCENE := "res://scenes/rooms/floor3_run.tscn"
const FLOOR3_BOSS_SCENE := "res://scenes/rooms/floor3_boss_fight.tscn"
const FLOOR2_BOSS_SCENE := "res://scenes/rooms/floor2_boss_fight.tscn"
const ENEMY_TEST_ARENA_SCENE := "res://scenes/test/enemy_test_arena.tscn"
const POWER_TEST_ARENA_SCENE := "res://scenes/test/power_test_arena.tscn"
const AUDIO_TEST_LAB_SCENE := "res://scenes/test/audio_test_lab.tscn"
const COOP_LOBBY_SCENE := "res://scenes/ui/screens/coop_lobby_screen.tscn"

@onready var _actions_panel: PanelContainer = $Margin/VBox/ContentRow/ActionsPanel
@onready var _tutorial_panel: PanelContainer = $Margin/VBox/ContentRow/TutorialPanel
@onready var _coop_mode_label: Label = $Margin/VBox/ContentRow/ActionsPanel/Margin/VBox/CoopModeLabel
@onready var _btn_coop_setup: Button = $Margin/VBox/ContentRow/ActionsPanel/Margin/VBox/BtnCoopSetup
@onready var _btn_play_base: Button = $Margin/VBox/ContentRow/ActionsPanel/Margin/VBox/BtnPlayBase
@onready var _btn_play: Button = $Margin/VBox/ContentRow/ActionsPanel/Margin/VBox/BtnPlay
@onready var _btn_play_floor2: Button = $Margin/VBox/ContentRow/ActionsPanel/Margin/VBox/BtnPlayFloor2
@onready var _btn_play_floor3: Button = $Margin/VBox/ContentRow/ActionsPanel/Margin/VBox/BtnPlayFloor3
@onready var _btn_boss_floor3: Button = $Margin/VBox/ContentRow/ActionsPanel/Margin/VBox/BtnBossFloor3
@onready var _btn_boss: Button = $Margin/VBox/ContentRow/ActionsPanel/Margin/VBox/BtnBoss
@onready var _btn_boss_floor2: Button = $Margin/VBox/ContentRow/ActionsPanel/Margin/VBox/BtnBossFloor2
@onready var _btn_test_arena: Button = $Margin/VBox/ContentRow/ActionsPanel/Margin/VBox/BtnTestArena
@onready var _btn_audio_lab: Button = $Margin/VBox/ContentRow/ActionsPanel/Margin/VBox/BtnAudioLab
@onready var _btn_quit: Button = $Margin/VBox/ContentRow/ActionsPanel/Margin/VBox/BtnQuit


func _ready() -> void:
	_actions_panel.add_theme_stylebox_override(
		"panel",
		UITokens.make_panel_style(UITokens.SURFACE_IRON, UITokens.ACCENT_LANTERN, 3, 6, 24, 24)
	)
	_tutorial_panel.add_theme_stylebox_override(
		"panel",
		UITokens.make_panel_style(Color(0.13, 0.14, 0.12, 0.96), UITokens.ACCENT_BRASS, 3, 6, 28, 24)
	)

	_btn_play_base.pressed.connect(_on_play_base_pressed)
	if _btn_coop_setup != null:
		_btn_coop_setup.pressed.connect(_on_coop_setup_pressed)
	_refresh_coop_mode_label()
	_add_form_button()
	_btn_play.pressed.connect(_on_play_pressed)
	_btn_play_floor2.pressed.connect(_on_play_floor2_pressed)
	_btn_play_floor3.pressed.connect(func() -> void: _load_scene(FLOOR3_RUN_SCENE))
	_btn_boss_floor3.pressed.connect(func() -> void: _load_scene(FLOOR3_BOSS_SCENE))
	_btn_boss.pressed.connect(_on_boss_pressed)
	_btn_boss_floor2.pressed.connect(_on_boss_floor2_pressed)
	if _btn_test_arena != null:
		_btn_test_arena.pressed.connect(_on_test_arena_pressed)
	var btn_power_arena := _btn_test_arena.duplicate(0) as Button
	btn_power_arena.name = "BtnPowerArena"
	btn_power_arena.text = "POWER TEST ARENA"
	btn_power_arena.pressed.connect(func() -> void: _load_scene(POWER_TEST_ARENA_SCENE))
	_btn_test_arena.add_sibling(btn_power_arena)
	if _btn_audio_lab != null:
		_btn_audio_lab.pressed.connect(_on_audio_lab_pressed)
	_btn_quit.pressed.connect(_on_quit_pressed)
	_btn_play_base.grab_focus()


func _add_form_button() -> void:
	var button := FormSelectButton.new()
	button.player_index = 0
	button.name = "BtnForm"
	_btn_play_base.get_parent().add_child(button)
	button.get_parent().move_child(button, _btn_play_base.get_index())
	button.form_changed.connect(_show_controls)
	_show_controls(PlayerForms.get_selected(0))


func _show_controls(form_id: StringName) -> void:
	var info: Dictionary = PlayerForms.INFO[form_id]
	var column := "Margin/VBox/ContentRow/TutorialPanel/Margin/VBox/"
	(get_node(column + "ControlsHeader") as Label).text = "CONTROLS  (%s — %s)" % [info["title"], info["role"]]
	(get_node(column + "ControlsBody") as Label).text = info["controls"]


func _load_scene(path: String) -> void:
	if get_tree() == null:
		return
	var perf := get_tree().root.get_node_or_null("PerformanceDirector")
	if perf != null and perf.has_method(&"change_scene"):
		perf.call(&"change_scene", path)
	else:
		get_tree().change_scene_to_file(path)


func _on_play_base_pressed() -> void:
	_load_scene(BASE_HUB_SCENE)


func _on_play_pressed() -> void:
	_load_scene(FLOOR1_RUN_SCENE)


func _on_play_floor2_pressed() -> void:
	_load_scene(FLOOR2_RUN_SCENE)


func _on_boss_pressed() -> void:
	_load_scene(FLOOR1_BOSS_SCENE)


func _on_boss_floor2_pressed() -> void:
	_load_scene(FLOOR2_BOSS_SCENE)


func _on_test_arena_pressed() -> void:
	_load_scene(ENEMY_TEST_ARENA_SCENE)


func _on_audio_lab_pressed() -> void:
	_load_scene(AUDIO_TEST_LAB_SCENE)


func _on_coop_setup_pressed() -> void:
	_load_scene(COOP_LOBBY_SCENE)


func _refresh_coop_mode_label() -> void:
	if _coop_mode_label == null or get_tree() == null:
		return
	var csm := get_tree().root.get_node_or_null("CoopSessionManager")
	if csm != null and csm.has_method(&"get_mode_summary"):
		_coop_mode_label.text = String(csm.call(&"get_mode_summary"))


func _on_quit_pressed() -> void:
	if get_tree() != null:
		get_tree().quit()
