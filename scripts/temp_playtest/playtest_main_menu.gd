class_name PlaytestMainMenu
extends Control
## The title screen. The Playtest drawer jumps to any floor, boss or test room.

const BASE_HUB_SCENE := "res://scenes/rooms/base_level.tscn"
const FLOOR1_RUN_SCENE := "res://scenes/rooms/floor1_run.tscn"
const FLOOR1_BOSS_SCENE := "res://scenes/rooms/floor1_boss_fight.tscn"
const FLOOR2_RUN_SCENE := "res://scenes/rooms/floor2_run.tscn"
const FLOOR3_RUN_SCENE := "res://scenes/rooms/floor3_run.tscn"
const FLOOR3_BOSS_SCENE := "res://scenes/rooms/floor3_boss_fight.tscn"
const FLOOR4_RUN_SCENE := "res://scenes/rooms/floor4_run.tscn"
const FLOOR4_BOSS_SCENE := "res://scenes/rooms/floor4_boss_fight.tscn"
const FLOOR2_BOSS_SCENE := "res://scenes/rooms/floor2_boss_fight.tscn"
const ENEMY_TEST_ARENA_SCENE := "res://scenes/test/enemy_test_arena.tscn"
const POWER_TEST_ARENA_SCENE := "res://scenes/test/power_test_arena.tscn"
const AUDIO_TEST_LAB_SCENE := "res://scenes/test/audio_test_lab.tscn"
const COOP_LOBBY_SCENE := "res://scenes/ui/screens/coop_lobby_screen.tscn"


@onready var _back: Control = $Back
@onready var _heroes: Control = $Heroes
@onready var _spores: CPUParticles2D = $Spores
@onready var _coop_mode_label: Label = %CoopModeLabel
@onready var _controls_panel: Control = %ControlsPanel
@onready var _playtest_panel: Control = %PlaytestPanel
@onready var _settings_panel: SettingsPanel = %SettingsPanel
@onready var _keys: GridContainer = %Keys
@onready var _btn_play_base: Button = %BtnPlayBase
@onready var _btn_coop_setup: Button = %BtnCoopSetup
@onready var _btn_controls: Button = %BtnControls
@onready var _btn_settings: Button = %BtnSettings
@onready var _btn_playtest: Button = %BtnPlaytest
@onready var _btn_quit: Button = %BtnQuit
@onready var _btn_form: FormSelectButton = %BtnForm
@onready var _btn_play_floor2: Button = %BtnPlayFloor2
@onready var _btn_play_floor3: Button = %BtnPlayFloor3

var _sway := Vector2.ZERO


## Before the form button asks which forms there are.
func _enter_tree() -> void:
	PlayerForms.story_locks = true


func _ready() -> void:
	GameSettings.load_once()
	for entry: Array in [
		[%BtnPlay, FLOOR1_RUN_SCENE], [_btn_play_floor2, FLOOR2_RUN_SCENE], [_btn_play_floor3, FLOOR3_RUN_SCENE],
		[%BtnBoss, FLOOR1_BOSS_SCENE], [%BtnBossFloor2, FLOOR2_BOSS_SCENE], [%BtnBossFloor3, FLOOR3_BOSS_SCENE],
		[%BtnTestArena, ENEMY_TEST_ARENA_SCENE], [%BtnPowerArena, POWER_TEST_ARENA_SCENE], [%BtnAudioLab, AUDIO_TEST_LAB_SCENE],
		[%BtnPlayFloor4, FLOOR4_RUN_SCENE], [%BtnBossFloor4, FLOOR4_BOSS_SCENE],
	]:
		var btn := entry[0] as Button
		var scene_path := String(entry[1])
		btn.pressed.connect(_playtest.bind(scene_path))
		if scene_path.begins_with("res://scenes/test/") and not ResourceLoader.exists(scene_path):
			btn.visible = false
	(%BtnIntro as Button).pressed.connect(_replay.bind(IntroState.SCENE))
	(%BtnRescue as Button).pressed.connect(_replay.bind(IntroState.RESCUE))
	_btn_coop_setup.pressed.connect(_load_scene.bind(COOP_LOBBY_SCENE))
	_btn_play_base.pressed.connect(_play)
	_btn_controls.pressed.connect(_toggle_drawer.bind(_controls_panel))
	_btn_playtest.pressed.connect(_toggle_drawer.bind(_playtest_panel))
	_btn_settings.pressed.connect(_toggle_drawer.bind(_settings_panel))
	_settings_panel.closed.connect(func() -> void:
		_show_drawer(null)
		_btn_settings.grab_focus())
	_btn_quit.visible = not OS.has_feature("web")
	_btn_quit.pressed.connect(func() -> void: get_tree().quit())
	if DemoMode.is_web_demo():
		_btn_playtest.visible = false
		_playtest_panel.visible = false
	_btn_form.form_changed.connect(_show_controls)
	_show_controls(PlayerForms.get_selected(0))
	_refresh_coop_mode_label()
	_scatter_spores()
	for button: Button in _btn_play_base.get_parent().find_children("Btn*", "Button", false):
		button.focus_entered.connect(func() -> void: UIAudioHelper.play(self, UIAudioHelper.SFX_HOVER, -8.0))
		button.mouse_entered.connect(button.grab_focus)
	_btn_play_base.grab_focus()


## The picture leans a little with the mouse, the heroes more than the arena behind them.
func _process(delta: float) -> void:
	var to := ((get_local_mouse_position() / size) - Vector2(0.5, 0.5)).clamp(Vector2(-0.5, -0.5), Vector2(0.5, 0.5))
	to += Vector2(sin(Time.get_ticks_msec() * 0.00025), 0.0) * 0.25
	_sway = _sway.lerp(to, 1.0 - exp(-3.0 * delta))
	_back.position = Vector2(-40.0, -24.0) - _sway * 14.0
	_heroes.position = Vector2(-40.0, -24.0) - _sway * 40.0


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") and (_controls_panel.visible or _playtest_panel.visible or _settings_panel.visible):
		get_viewport().set_input_as_handled()
		if _settings_panel.visible:
			_settings_panel.close()
			return
		(_btn_controls if _controls_panel.visible else _btn_playtest).grab_focus()
		_show_drawer(null)


func _toggle_drawer(drawer: Control) -> void:
	UIAudioHelper.play(self, UIAudioHelper.SFX_TAB, -3.5)
	_show_drawer(null if drawer.visible else drawer)


func _show_drawer(drawer: Control) -> void:
	for each: Control in [_controls_panel, _playtest_panel, _settings_panel]:
		each.visible = each == drawer
	_btn_form.visible = drawer == null
	_coop_mode_label.visible = drawer == null and _coop_mode_label.text != ""
	if drawer == null:
		return
	if drawer == _settings_panel:
		_settings_panel.open()
	elif drawer == _playtest_panel:
		(%BtnPlay as Button).grab_focus()
	drawer.modulate.a = 0.0
	create_tween().tween_property(drawer, ^"modulate:a", 1.0, 0.15)


## PlayerForms writes one line per move: "• [key] or [key]  —  what it does".
func _show_controls(form_id: StringName) -> void:
	var info: Dictionary = PlayerForms.INFO[form_id]
	(%ControlsHeader as Label).text = UITokens.as_name(info["title"])
	(%ControlsHeader as Label).add_theme_color_override(&"font_color", info["color"])
	for child in _keys.get_children():
		child.queue_free()
	for line: String in (info["controls"] as String).split("\n"):
		var parts := line.trim_prefix("• ").split("  —  ")
		var pill := HBoxContainer.new()
		pill.add_theme_constant_override(&"separation", 8)
		for key in parts[0].split(" or "):
			var cap := PromptPill.CAP.instantiate()
			(cap.get_node(^"Label") as Label).text = key.trim_prefix("[").trim_suffix("]")
			(cap as Control).size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			pill.add_child(cap)
		_keys.add_child(pill)
		var about := Label.new()
		about.text = parts[1]
		about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_keys.add_child(about)


func _scatter_spores() -> void:
	var dot := GradientTexture2D.new()
	dot.width = 16
	dot.height = 16
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(1.0, 0.5)
	dot.gradient = Gradient.new()
	dot.gradient.set_color(0, Color(1.0, 0.86, 0.5, 0.9))
	dot.gradient.set_color(1, Color(1.0, 0.7, 0.3, 0.0))
	_spores.texture = dot
	_spores.amount = 46
	_spores.lifetime = 11.0
	_spores.preprocess = 11.0
	_spores.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_spores.emission_rect_extents = Vector2(1000.0, 40.0)
	_spores.direction = Vector2(0.25, -1.0)
	_spores.spread = 22.0
	_spores.gravity = Vector2.ZERO
	_spores.initial_velocity_min = 45.0
	_spores.initial_velocity_max = 125.0
	_spores.scale_amount_min = 0.3
	_spores.scale_amount_max = 1.1
	_spores.emitting = true


## The first game starts with the intro. It has one hero, so two players go straight to the Mother Tree.
func _play() -> void:
	IntroState.replaying = false
	_load_scene(BASE_HUB_SCENE if IntroState.is_seen() or _is_coop() else IntroState.SCENE)


## Straight into a scene, with every form to choose from.
func _playtest(path: String) -> void:
	PlayerForms.story_locks = false
	_load_scene(path)


## Plays a part of the intro again, and what follows it, as if it were the first time.
func _replay(path: String) -> void:
	IntroState.replaying = true
	_load_scene(path)


func _is_coop() -> bool:
	var csm := get_tree().root.get_node_or_null("CoopSessionManager")
	return csm != null and csm.call(&"is_coop_enabled")


func _load_scene(path: String) -> void:
	UIAudioHelper.play(self, UIAudioHelper.SFX_CONFIRM, -2.5)
	var perf := get_tree().root.get_node_or_null("PerformanceDirector")
	if perf != null and perf.has_method(&"change_scene"):
		perf.call(&"change_scene", path)
	else:
		get_tree().change_scene_to_file(path)


func _refresh_coop_mode_label() -> void:
	var csm := get_tree().root.get_node_or_null("CoopSessionManager")
	_coop_mode_label.text = String(csm.call(&"get_mode_summary")) if csm != null and csm.call(&"is_coop_enabled") else ""
	_coop_mode_label.visible = _coop_mode_label.text != ""
	(%BtnIntro as Button).disabled = _is_coop()
	(%BtnRescue as Button).disabled = _is_coop()
