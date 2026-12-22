class_name PlaytestMainMenu
extends Control
## Temporary first-playtest main menu with Play buttons, controls tutorial,
## and Dev Tools reference. Stored under temp_playtest/ for easy replacement later.

const BASE_HUB_SCENE := "res://scenes/rooms/base_level.tscn"
const FLOOR1_RUN_SCENE := "res://scenes/rooms/floor1_run.tscn"
const FLOOR1_BOSS_SCENE := "res://scenes/rooms/floor1_boss_fight.tscn"
const FLOOR2_RUN_SCENE := "res://scenes/rooms/floor2_run.tscn"
const FLOOR2_BOSS_SCENE := "res://scenes/rooms/floor2_boss_fight.tscn"
const ENEMY_TEST_ARENA_SCENE := "res://scenes/test/enemy_test_arena.tscn"

@onready var _actions_panel: PanelContainer = $Margin/VBox/ContentRow/ActionsPanel
@onready var _tutorial_panel: PanelContainer = $Margin/VBox/ContentRow/TutorialPanel
@onready var _btn_play_base: Button = $Margin/VBox/ContentRow/ActionsPanel/Margin/VBox/BtnPlayBase
@onready var _btn_play: Button = $Margin/VBox/ContentRow/ActionsPanel/Margin/VBox/BtnPlay
@onready var _btn_play_floor2: Button = $Margin/VBox/ContentRow/ActionsPanel/Margin/VBox/BtnPlayFloor2
@onready var _btn_boss: Button = $Margin/VBox/ContentRow/ActionsPanel/Margin/VBox/BtnBoss
@onready var _btn_boss_floor2: Button = $Margin/VBox/ContentRow/ActionsPanel/Margin/VBox/BtnBossFloor2
@onready var _btn_test_arena: Button = $Margin/VBox/ContentRow/ActionsPanel/Margin/VBox/BtnTestArena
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
	_btn_play.pressed.connect(_on_play_pressed)
	_btn_play_floor2.pressed.connect(_on_play_floor2_pressed)
	_btn_boss.pressed.connect(_on_boss_pressed)
	_btn_boss_floor2.pressed.connect(_on_boss_floor2_pressed)
	if _btn_test_arena != null:
		_btn_test_arena.pressed.connect(_on_test_arena_pressed)
	_btn_quit.pressed.connect(_on_quit_pressed)
	_btn_play_base.grab_focus()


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


func _on_quit_pressed() -> void:
	if get_tree() != null:
		get_tree().quit()
