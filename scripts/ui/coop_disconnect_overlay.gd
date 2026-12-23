class_name CoopDisconnectOverlay
extends CanvasLayer
## Global controller-disconnect recovery overlay (PROCESS_MODE_ALWAYS).
## Automatically pauses gameplay when an active player's controller disconnects,
## lets them reconnect, reassign another controller/keyboard, or drop P2 to Solo.

@onready var _root: Control = $Root
@onready var _panel: PanelContainer = $Root/Center/Panel
@onready var _title_label: Label = $Root/Center/Panel/Margin/VBox/TitleLabel
@onready var _detail_label: Label = $Root/Center/Panel/Margin/VBox/DetailLabel
@onready var _joy_option: OptionButton = $Root/Center/Panel/Margin/VBox/ReassignRow/JoyOption
@onready var _btn_assign_joy: Button = $Root/Center/Panel/Margin/VBox/ReassignRow/BtnAssignJoy
@onready var _btn_use_keyboard: Button = $Root/Center/Panel/Margin/VBox/ActionRow/BtnUseKeyboard
@onready var _btn_drop_p2: Button = $Root/Center/Panel/Margin/VBox/ActionRow/BtnDropP2
@onready var _btn_resume_anyway: Button = $Root/Center/Panel/Margin/VBox/BtnResumeAnyway

var _disconnected_player: int = -1
var _was_paused_before: bool = false
var _available_joy_ids: Array[int] = []


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_panel.add_theme_stylebox_override(
		"panel",
		UITokens.make_panel_style(Color(0.11, 0.09, 0.09, 0.97), Color("#FF2A5F"), 3, 8, 22, 18)
	)
	_root.visible = false

	_btn_assign_joy.pressed.connect(_on_assign_joy_pressed)
	_btn_use_keyboard.pressed.connect(_on_use_keyboard_pressed)
	_btn_drop_p2.pressed.connect(_on_drop_p2_pressed)
	_btn_resume_anyway.pressed.connect(_on_resume_anyway_pressed)

	var csm := _get_csm()
	if csm != null:
		csm.player_device_disconnected.connect(_on_player_device_disconnected)
		csm.player_device_reconnected.connect(_on_player_device_reconnected)
		csm.joypad_list_changed.connect(_refresh_available_joypads)


func is_overlay_open() -> bool:
	return _root != null and _root.visible


func _on_player_device_disconnected(player_index: int, _device_id: int, device_name: String) -> void:
	_disconnected_player = player_index
	if not _root.visible and get_tree() != null:
		_was_paused_before = get_tree().paused
		get_tree().paused = true
	_root.visible = true
	_title_label.text = "PLAYER %d CONTROLLER DISCONNECTED" % (player_index + 1)
	_detail_label.text = "Lost connection to %s.\nReconnect the controller or choose a fallback device below." % device_name
	_refresh_available_joypads()


func _on_player_device_reconnected(player_index: int, _device_id: int, _device_name: String) -> void:
	if _disconnected_player == player_index or _get_next_disconnected() < 0:
		_close_and_resume()


func _refresh_available_joypads() -> void:
	if not _root.visible:
		return
	var csm := _get_csm()
	if csm == null:
		return

	_joy_option.clear()
	_available_joy_ids.clear()
	for info in csm.get_connected_joypads():
		var assigned := int(info["assigned_to_player"])
		if assigned == -1 or assigned == _disconnected_player:
			var jid := int(info["id"])
			_available_joy_ids.append(jid)
			_joy_option.add_item("Joypad %d — %s" % [jid, String(info["name"])])

	var has_joy := not _available_joy_ids.is_empty()
	_joy_option.disabled = not has_joy
	_btn_assign_joy.disabled = not has_joy
	if not has_joy:
		_joy_option.add_item("(No unassigned controllers detected)")

	var other_idx := 1 - _disconnected_player
	var kb_free: bool = not bool(csm.is_slot_using_keyboard(other_idx))
	_btn_use_keyboard.disabled = not kb_free
	_btn_drop_p2.visible = (_disconnected_player == 1)


func _on_assign_joy_pressed() -> void:
	var csm := _get_csm()
	if csm == null or _disconnected_player < 0:
		return
	var sel := _joy_option.selected
	if sel >= 0 and sel < _available_joy_ids.size():
		if csm.assign_slot(_disconnected_player, csm.DeviceType.JOYPAD, _available_joy_ids[sel]):
			_close_and_resume()


func _on_use_keyboard_pressed() -> void:
	var csm := _get_csm()
	if csm == null or _disconnected_player < 0:
		return
	if csm.assign_slot(_disconnected_player, csm.DeviceType.KEYBOARD_MOUSE):
		_close_and_resume()


func _on_drop_p2_pressed() -> void:
	var csm := _get_csm()
	if csm != null:
		csm.clear_slot(1)
	_close_and_resume()


func _on_resume_anyway_pressed() -> void:
	_close_and_resume()


func _close_and_resume() -> void:
	_disconnected_player = -1
	_root.visible = false
	if get_tree() != null:
		get_tree().paused = _was_paused_before


func _get_next_disconnected() -> int:
	var csm := _get_csm()
	return csm.get_disconnected_player_index() if csm != null else -1


func _get_csm() -> Node:
	if get_tree() == null:
		return null
	return get_tree().root.get_node_or_null("CoopSessionManager")
