class_name PlaytestMainMenu
extends Control
## Temporary first-playtest main menu with Play buttons, controls tutorial,
## and Dev Tools reference. Stored under temp_playtest/ for easy replacement later.

const FLOOR1_RUN_SCENE := "res://scenes/rooms/floor1_run.tscn"
const FLOOR1_BOSS_SCENE := "res://scenes/rooms/floor1_boss_fight.tscn"
const FLOOR2_RUN_SCENE := "res://scenes/rooms/floor2_run.tscn"
const FLOOR2_BOSS_SCENE := "res://scenes/rooms/floor2_boss_fight.tscn"

@onready var _actions_panel: PanelContainer = $Margin/VBox/ContentRow/ActionsPanel
@onready var _tutorial_panel: PanelContainer = $Margin/VBox/ContentRow/TutorialPanel
@onready var _btn_play: Button = $Margin/VBox/ContentRow/ActionsPanel/Margin/VBox/BtnPlay
@onready var _btn_play_floor2: Button = $Margin/VBox/ContentRow/ActionsPanel/Margin/VBox/BtnPlayFloor2
@onready var _btn_boss: Button = $Margin/VBox/ContentRow/ActionsPanel/Margin/VBox/BtnBoss
@onready var _btn_boss_floor2: Button = $Margin/VBox/ContentRow/ActionsPanel/Margin/VBox/BtnBossFloor2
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

	_btn_play.pressed.connect(_on_play_pressed)
	_btn_play_floor2.pressed.connect(_on_play_floor2_pressed)
	_btn_boss.pressed.connect(_on_boss_pressed)
	_btn_boss_floor2.pressed.connect(_on_boss_floor2_pressed)
	_btn_quit.pressed.connect(_on_quit_pressed)
	_btn_play.grab_focus()


func _on_play_pressed() -> void:
	if get_tree() != null:
		get_tree().change_scene_to_file(FLOOR1_RUN_SCENE)


func _on_play_floor2_pressed() -> void:
	if get_tree() != null:
		get_tree().change_scene_to_file(FLOOR2_RUN_SCENE)


func _on_boss_pressed() -> void:
	if get_tree() != null:
		get_tree().change_scene_to_file(FLOOR1_BOSS_SCENE)


func _on_boss_floor2_pressed() -> void:
	if get_tree() != null:
		get_tree().change_scene_to_file(FLOOR2_BOSS_SCENE)


func _on_quit_pressed() -> void:
	if get_tree() != null:
		get_tree().quit()
