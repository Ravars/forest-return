class_name MobileControlsOverlay
extends CanvasLayer
## Android-only on-screen touch controls, with the moves of whoever is played.
## Automatically hidden on non-Android platforms (Windows, Linux, macOS, Web) unless
## explicitly enabled via force_show_in_editor (in-editor) or set_forced_visible(true) (tests).

signal dev_tools_toggled
signal controls_scale_changed(new_scale: float)
## The touch controls were switched on or off (not merely hidden behind a screen).
signal touch_mode_changed(enabled: bool)

const CONFIG_PATH := "user://temp_config.cfg"
const MIN_CONTROLS_SCALE := 0.70
const MAX_CONTROLS_SCALE := 1.50
const DEFAULT_CONTROLS_SCALE := 1.00
const TALK_CAPTION := "TALK"

@export var force_show_in_editor: bool = false

@onready var root_control: Control = $Root
@onready var left_zone: Control = $Root/LeftZone
@onready var right_zone: Control = $Root/RightZone
@onready var joystick: MobileVirtualJoystick = $Root/LeftZone/VirtualJoystick
@onready var btn_attack: TouchActionButton = $Root/RightZone/BtnAttack
@onready var btn_heavy: TouchActionButton = $Root/RightZone/BtnHeavy
@onready var btn_dash: TouchActionButton = $Root/RightZone/BtnDash
@onready var btn_special: TouchActionButton = $Root/RightZone/BtnSpecial
@onready var btn_dev_tools: TouchActionButton = $Root/TopRightZone/BtnDevTools

var _player: PlayerTank = null
var _forced_visible: bool = false
var _suppressed: bool = false
var _attack_caption: String = ""
var _combat_buttons: Array[TouchActionButton] = []
var _special_total: float = 0.0
var _controls_scale: float = DEFAULT_CONTROLS_SCALE
var _base_left_zone: Rect2
var _base_right_zone: Rect2
var _base_joystick_rect: Rect2
var _base_joystick_radius: float = 96.0
var _base_button_rects: Dictionary = {}


func _ready() -> void:
	layer = 35
	_combat_buttons = [btn_attack, btn_heavy, btn_dash, btn_special]

	joystick.direction_changed.connect(_on_joystick_direction_changed)
	for btn in _combat_buttons:
		btn.action_pressed.connect(_on_action_button_pressed)
		btn.action_released.connect(_on_action_button_released)
	btn_dev_tools.action_pressed.connect(_on_dev_tools_button_pressed)

	_attack_caption = btn_attack.caption_text
	_capture_base_layout()
	_load_saved_scale()
	_apply_controls_scale()
	_refresh_visibility()


## A pause swallows the release of whatever is held, which would leave that button deaf to the next touch.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED and is_node_ready():
		reset_all_inputs()


func _process(_delta: float) -> void:
	if not visible or not is_instance_valid(_player) or _player.input_controller == null:
		return
	var left := _player._special_cooldown_remaining
	_special_total = maxf(_special_total, left) if left > 0.0 else 0.0
	btn_special.waiting = left / _special_total if left > 0.0 else 0.0
	btn_dash.waiting = 1.0 if _player.get_dash_pips().x == 0 else 0.0
	btn_attack.set_caption(TALK_CAPTION if _player.input_controller.interact_ready else _attack_caption)


func get_controls_scale() -> float:
	return _controls_scale


func set_controls_scale(new_scale: float, save_to_disk: bool = true) -> void:
	var clamped := snappedf(clampf(new_scale, MIN_CONTROLS_SCALE, MAX_CONTROLS_SCALE), 0.05)
	_controls_scale = clamped
	_apply_controls_scale()
	if save_to_disk:
		_save_scale()
	controls_scale_changed.emit(_controls_scale)


func _capture_base_layout() -> void:
	if left_zone != null:
		_base_left_zone = Rect2(
			left_zone.offset_left,
			left_zone.offset_top,
			left_zone.offset_right - left_zone.offset_left,
			left_zone.offset_bottom - left_zone.offset_top
		)
	if right_zone != null:
		_base_right_zone = Rect2(
			right_zone.offset_left,
			right_zone.offset_top,
			right_zone.offset_right - right_zone.offset_left,
			right_zone.offset_bottom - right_zone.offset_top
		)
	if joystick != null:
		_base_joystick_rect = Rect2(
			joystick.offset_left,
			joystick.offset_top,
			joystick.offset_right - joystick.offset_left,
			joystick.offset_bottom - joystick.offset_top
		)
		_base_joystick_radius = joystick.max_radius
	_base_button_rects.clear()
	for btn in _combat_buttons:
		if btn != null:
			_base_button_rects[btn] = Rect2(
				btn.offset_left,
				btn.offset_top,
				btn.offset_right - btn.offset_left,
				btn.offset_bottom - btn.offset_top
			)


func _apply_controls_scale() -> void:
	var s := _controls_scale
	if left_zone != null and _base_left_zone.size.x > 0.0:
		var base_bottom := _base_left_zone.position.y + _base_left_zone.size.y
		left_zone.offset_left = _base_left_zone.position.x
		left_zone.offset_right = _base_left_zone.position.x + _base_left_zone.size.x * s
		left_zone.offset_bottom = base_bottom
		left_zone.offset_top = base_bottom - _base_left_zone.size.y * s
	if joystick != null and _base_joystick_rect.size.x > 0.0:
		var j_pos := _base_joystick_rect.position * s
		var j_size := _base_joystick_rect.size * s
		joystick.custom_minimum_size = j_size
		joystick.offset_left = j_pos.x
		joystick.offset_top = j_pos.y
		joystick.offset_right = j_pos.x + j_size.x
		joystick.offset_bottom = j_pos.y + j_size.y
		joystick.max_radius = _base_joystick_radius * s
	if right_zone != null and _base_right_zone.size.x > 0.0:
		var base_right := _base_right_zone.position.x + _base_right_zone.size.x
		var base_bottom := _base_right_zone.position.y + _base_right_zone.size.y
		right_zone.offset_right = base_right
		right_zone.offset_left = base_right - _base_right_zone.size.x * s
		right_zone.offset_bottom = base_bottom
		right_zone.offset_top = base_bottom - _base_right_zone.size.y * s
	for btn in _combat_buttons:
		if btn != null and _base_button_rects.has(btn):
			var r: Rect2 = _base_button_rects[btn]
			var b_pos := r.position * s
			var b_size := r.size * s
			btn.custom_minimum_size = b_size
			btn.offset_left = b_pos.x
			btn.offset_top = b_pos.y
			btn.offset_right = b_pos.x + b_size.x
			btn.offset_bottom = b_pos.y + b_size.y


func _load_saved_scale() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG_PATH) == OK:
		var saved := float(cfg.get_value("mobile_controls", "button_scale", DEFAULT_CONTROLS_SCALE))
		_controls_scale = snappedf(clampf(saved, MIN_CONTROLS_SCALE, MAX_CONTROLS_SCALE), 0.05)


func _save_scale() -> void:
	var cfg := ConfigFile.new()
	cfg.load(CONFIG_PATH)
	cfg.set_value("mobile_controls", "button_scale", _controls_scale)
	cfg.save(CONFIG_PATH)


func is_android_platform() -> bool:
	return OS.has_feature("android") or OS.get_name() == "Android"


func should_show_controls() -> bool:
	return uses_touch() and not _suppressed


## Also true while a screen hides the controls.
func uses_touch() -> bool:
	if is_android_platform():
		return true
	if _forced_visible:
		return true
	return force_show_in_editor and OS.has_feature("editor")


func set_forced_visible(forced: bool) -> void:
	_forced_visible = forced
	_refresh_visibility()
	touch_mode_changed.emit(uses_touch())


func set_suppressed(suppressed: bool) -> void:
	_suppressed = suppressed
	_refresh_visibility()


func bind_player(player: PlayerTank) -> void:
	_player = player
	if player != null and is_node_ready():
		btn_attack.set_icon(player.stats.heavy_icon if player.stats.heavy_icon != null else HudScreen.ICON_HAMMER)
		btn_special.set_icon(player.stats.special_icon if player.stats.special_icon != null else HudScreen.ICON_SLAM)
		btn_heavy.visible = player.heavy_attack != null
		btn_special.visible = player.special_attack != null
	_sync_player_touch_state()


func reset_all_inputs() -> void:
	if joystick != null:
		joystick.reset_stick()
	for btn in _combat_buttons:
		if btn != null:
			btn.force_release()
	if btn_dev_tools != null:
		btn_dev_tools.force_release()
	if _player != null and is_instance_valid(_player) and _player.input_controller != null:
		_player.input_controller.clear_virtual_inputs()


func _refresh_visibility() -> void:
	var show_now := should_show_controls()
	visible = show_now
	if root_control != null:
		root_control.visible = show_now
	if not show_now:
		reset_all_inputs()
	_sync_player_touch_state()


func _sync_player_touch_state() -> void:
	if _player == null or not is_instance_valid(_player) or _player.input_controller == null:
		return
	_player.input_controller.touch_controls_active = visible


func _on_joystick_direction_changed(direction: Vector2) -> void:
	if not visible or _player == null or not is_instance_valid(_player):
		return
	_player.input_controller.set_virtual_move_input(direction)


func _on_action_button_pressed(action_name: StringName) -> void:
	if not visible or _player == null or not is_instance_valid(_player):
		return
	_player.input_controller.press_virtual_action(action_name)


func _on_action_button_released(action_name: StringName) -> void:
	if _player == null or not is_instance_valid(_player):
		return
	_player.input_controller.release_virtual_action(action_name)


func _on_dev_tools_button_pressed(_action_name: StringName) -> void:
	if not visible:
		return
	dev_tools_toggled.emit()
