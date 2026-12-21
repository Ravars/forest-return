class_name MobileControlsOverlay
extends CanvasLayer
## Android-only on-screen touch controls overlay using Kenney Mobile Controls (Style A).
## Automatically hidden on non-Android platforms (Windows, Linux, macOS, Web) unless
## explicitly enabled via force_show_in_editor (in-editor) or set_forced_visible(true) (tests).

signal dev_tools_toggled

@export var force_show_in_editor: bool = false

@onready var root_control: Control = $Root
@onready var joystick: MobileVirtualJoystick = $Root/LeftZone/VirtualJoystick
@onready var btn_attack: TouchActionButton = $Root/RightZone/BtnAttack
@onready var btn_heavy: TouchActionButton = $Root/RightZone/BtnHeavy
@onready var btn_dash: TouchActionButton = $Root/RightZone/BtnDash
@onready var btn_special: TouchActionButton = $Root/RightZone/BtnSpecial
@onready var btn_dev_tools: TouchActionButton = $Root/TopRightZone/BtnDevTools

var _player: PlayerTank = null
var _forced_visible: bool = false
var _suppressed: bool = false
var _combat_buttons: Array[TouchActionButton] = []


func _ready() -> void:
	layer = 35
	_combat_buttons = [btn_attack, btn_heavy, btn_dash, btn_special]

	joystick.direction_changed.connect(_on_joystick_direction_changed)
	for btn in _combat_buttons:
		btn.action_pressed.connect(_on_action_button_pressed)
		btn.action_released.connect(_on_action_button_released)
	btn_dev_tools.action_pressed.connect(_on_dev_tools_button_pressed)

	_refresh_visibility()


func is_android_platform() -> bool:
	return OS.has_feature("android")


func should_show_controls() -> bool:
	if _suppressed:
		return false
	if is_android_platform():
		return true
	if _forced_visible:
		return true
	return force_show_in_editor and OS.has_feature("editor")


func set_forced_visible(forced: bool) -> void:
	_forced_visible = forced
	_refresh_visibility()


func set_suppressed(suppressed: bool) -> void:
	_suppressed = suppressed
	_refresh_visibility()


func bind_player(player: PlayerTank) -> void:
	_player = player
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
