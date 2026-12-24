class_name CoopLobbyScreen
extends Control
## Local Couch Co-op Setup, Player 1 / Player 2 Device Selector & Controller Diagnostics.
## Supports Press-to-Join (Keyboard or Joypad), explicit device dropdowns, P1 <-> P2 swap,
## live per-player input verification, and disconnect testing.

const MAIN_MENU_SCENE := "res://scenes/temp_playtest/playtest_main_menu.tscn"
const BASE_HUB_SCENE := "res://scenes/rooms/base_level.tscn"
const FLOOR1_RUN_SCENE := "res://scenes/rooms/floor1_run.tscn"
const FLOOR2_RUN_SCENE := "res://scenes/rooms/floor2_run.tscn"
const FLOOR3_RUN_SCENE := "res://scenes/rooms/floor3_run.tscn"
const ENEMY_TEST_ARENA_SCENE := "res://scenes/test/enemy_test_arena.tscn"

@onready var _mode_badge: Label = $Margin/VBox/HeaderRow/ModeBadge
@onready var _btn_swap: Button = $Margin/VBox/HeaderRow/BtnSwap
@onready var _btn_solo: Button = $Margin/VBox/HeaderRow/BtnSolo
@onready var _btn_back: Button = $Margin/VBox/HeaderRow/BtnBack

@onready var _p1_panel: PanelContainer = $Margin/VBox/CardsRow/P1Card
@onready var _p1_status: Label = $Margin/VBox/CardsRow/P1Card/Margin/VBox/P1Status
@onready var _p1_option: OptionButton = $Margin/VBox/CardsRow/P1Card/Margin/VBox/P1DeviceOption
@onready var _p1_input_lbl: Label = $Margin/VBox/CardsRow/P1Card/Margin/VBox/P1InputDiag

@onready var _p2_panel: PanelContainer = $Margin/VBox/CardsRow/P2Card
@onready var _p2_status: Label = $Margin/VBox/CardsRow/P2Card/Margin/VBox/P2Status
@onready var _p2_option: OptionButton = $Margin/VBox/CardsRow/P2Card/Margin/VBox/P2DeviceOption
@onready var _p2_input_lbl: Label = $Margin/VBox/CardsRow/P2Card/Margin/VBox/P2InputDiag

@onready var _diag_panel: PanelContainer = $Margin/VBox/DiagPanel
@onready var _hardware_label: Label = $Margin/VBox/DiagPanel/Margin/VBox/HardwareRow/HardwareLabel
@onready var _btn_test_disconnect: Button = $Margin/VBox/DiagPanel/Margin/VBox/HardwareRow/BtnTestDisconnect

@onready var _btn_launch_base: Button = $Margin/VBox/LaunchRow/BtnLaunchBase
@onready var _btn_launch_f1: Button = $Margin/VBox/LaunchRow/BtnLaunchF1
@onready var _btn_launch_f2: Button = $Margin/VBox/LaunchRow/BtnLaunchF2
@onready var _btn_launch_arena: Button = $Margin/VBox/LaunchRow/BtnLaunchArena

var _p1_choices: Array[Dictionary] = []
var _p2_choices: Array[Dictionary] = []
var _rebuilding_ui: bool = false


func _ready() -> void:
	_p1_panel.add_theme_stylebox_override(
		"panel",
		UITokens.make_panel_style(Color(0.11, 0.14, 0.11, 0.96), Color("#62E882"), 3, 8, 18, 16)
	)
	_p2_panel.add_theme_stylebox_override(
		"panel",
		UITokens.make_panel_style(Color(0.10, 0.13, 0.14, 0.96), Color("#4AC8D9"), 3, 8, 18, 16)
	)
	_diag_panel.add_theme_stylebox_override(
		"panel",
		UITokens.make_panel_style(Color(0.12, 0.12, 0.11, 0.95), UITokens.ACCENT_BRASS, 2, 6, 14, 10)
	)

	_btn_swap.pressed.connect(_on_swap_pressed)
	_btn_solo.pressed.connect(_on_solo_pressed)
	_btn_back.pressed.connect(func() -> void: _load_scene(MAIN_MENU_SCENE))
	_btn_test_disconnect.pressed.connect(_on_test_disconnect_pressed)

	for i in 2:
		var form_button := FormSelectButton.new()
		form_button.player_index = i
		form_button.name = "BtnFormP%d" % (i + 1)
		(_p1_option if i == 0 else _p2_option).add_sibling(form_button)

	_p1_option.item_selected.connect(_on_p1_option_selected)
	_p2_option.item_selected.connect(_on_p2_option_selected)

	_btn_launch_base.pressed.connect(func() -> void: _load_scene(BASE_HUB_SCENE))
	_btn_launch_f1.pressed.connect(func() -> void: _load_scene(FLOOR1_RUN_SCENE))
	_btn_launch_f2.pressed.connect(func() -> void: _load_scene(FLOOR2_RUN_SCENE))
	($Margin/VBox/LaunchRow/BtnLaunchF3 as Button).pressed.connect(func() -> void: _load_scene(FLOOR3_RUN_SCENE))
	_btn_launch_arena.pressed.connect(func() -> void: _load_scene(ENEMY_TEST_ARENA_SCENE))

	var csm := _get_csm()
	if csm != null:
		csm.slots_changed.connect(refresh_ui)
		csm.joypad_list_changed.connect(refresh_ui)

	refresh_ui()


func _input(event: InputEvent) -> void:
	# Press-to-Join: pressing Space/Enter on Keyboard or A/Start on an unassigned Joypad joins P2!
	var csm := _get_csm()
	if csm == null or csm.is_coop_enabled():
		return
	if event is InputEventJoypadButton and event.pressed:
		var jb := event as InputEventJoypadButton
		if jb.button_index in [JOY_BUTTON_A, JOY_BUTTON_START]:
			if csm.is_device_assigned(csm.DeviceType.JOYPAD, jb.device) < 0:
				csm.assign_slot(1, csm.DeviceType.JOYPAD, jb.device)
				get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		var ke := event as InputEventKey
		if ke.keycode in [KEY_SPACE, KEY_ENTER]:
			if csm.is_device_assigned(csm.DeviceType.KEYBOARD_MOUSE) < 0:
				csm.assign_slot(1, csm.DeviceType.KEYBOARD_MOUSE)
				get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	_update_live_input_diagnostics()


func refresh_ui() -> void:
	var csm := _get_csm()
	if csm == null:
		return
	_rebuilding_ui = true

	var coop: bool = bool(csm.is_coop_enabled())
	_mode_badge.text = "2P COUCH CO-OP ACTIVE" if coop else "1P SOLO MODE"
	_mode_badge.add_theme_color_override("font_color", Color("#62E882") if coop else UITokens.ACCENT_LANTERN)
	_btn_swap.disabled = not coop

	_rebuild_slot_dropdown(0, _p1_option, _p1_choices)
	_rebuild_slot_dropdown(1, _p2_option, _p2_choices)

	var s1: Dictionary = csm.get_slot(0)
	_p1_status.text = "CONNECTED · %s" % String(s1["device_name"]) if bool(s1["connected"]) else "DISCONNECTED · %s" % String(s1["device_name"])

	var s2: Dictionary = csm.get_slot(1)
	if not bool(s2["active"]):
		_p2_status.text = "NOT JOINED — Press [A / Start] on a Joystick or pick below"
	elif bool(s2["connected"]):
		_p2_status.text = "CONNECTED · %s" % String(s2["device_name"])
	else:
		_p2_status.text = "DISCONNECTED · %s" % String(s2["device_name"])

	var joys: Array[Dictionary] = csm.get_connected_joypads()
	if joys.is_empty():
		_hardware_label.text = "Detected Controllers: 0  (Plug in 1 joystick for KB+Joypad co-op, or 2 joysticks for Dual-Gamepad co-op)"
	else:
		var names: Array[String] = []
		for j in joys:
			var tag := ""
			var assigned := int(j["assigned_to_player"])
			if assigned >= 0:
				tag = " [P%d]" % (assigned + 1)
			names.append("#%d %s%s" % [int(j["id"]), String(j["name"]), tag])
		_hardware_label.text = "Detected Controllers (%d):  %s" % [joys.size(), "  |  ".join(names)]

	_btn_test_disconnect.disabled = not coop
	_rebuilding_ui = false


func _rebuild_slot_dropdown(player_idx: int, option: OptionButton, out_choices: Array[Dictionary]) -> void:
	var csm := _get_csm()
	option.clear()
	out_choices.clear()

	if player_idx == 1:
		out_choices.append({"type": csm.DeviceType.NONE, "id": -1})
		option.add_item("Off (1P Solo)")

	var other_idx := 1 - player_idx
	var kb_taken: bool = bool(csm.is_slot_using_keyboard(other_idx))
	out_choices.append({"type": csm.DeviceType.KEYBOARD_MOUSE, "id": -1})
	option.add_item("Keyboard + Mouse" + (" (In use by P%d)" % (other_idx + 1) if kb_taken else ""))
	if kb_taken:
		option.set_item_disabled(option.item_count - 1, true)

	var seen_ids: Dictionary = {}
	for j in csm.get_connected_joypads():
		var jid := int(j["id"])
		seen_ids[jid] = true
		var taken := int(j["assigned_to_player"]) == other_idx
		out_choices.append({"type": csm.DeviceType.JOYPAD, "id": jid})
		option.add_item("Joypad %d — %s%s" % [jid, String(j["name"]), (" (In use by P%d)" % (other_idx + 1) if taken else "")])
		if taken:
			option.set_item_disabled(option.item_count - 1, true)

	# Keep currently assigned joypad visible even if disconnected or simulated in headless tests.
	var cur: Dictionary = csm.get_slot(player_idx)
	if bool(cur["active"]) and int(cur["device_type"]) == csm.DeviceType.JOYPAD:
		var cid := int(cur["joypad_id"])
		if not seen_ids.has(cid):
			out_choices.append({"type": csm.DeviceType.JOYPAD, "id": cid})
			option.add_item("%s (Offline)" % String(cur["device_name"]))

	# Select current item
	var selected_i := 0
	for i in range(out_choices.size()):
		var ch := out_choices[i]
		if int(ch["type"]) == int(cur["device_type"]) and int(ch["id"]) == int(cur["joypad_id"]):
			selected_i = i
			break
	if option.item_count > 0:
		option.select(selected_i)


func _on_p1_option_selected(idx: int) -> void:
	if _rebuilding_ui or idx < 0 or idx >= _p1_choices.size():
		return
	var csm := _get_csm()
	if csm != null:
		csm.assign_slot(0, int(_p1_choices[idx]["type"]), int(_p1_choices[idx]["id"]))


func _on_p2_option_selected(idx: int) -> void:
	if _rebuilding_ui or idx < 0 or idx >= _p2_choices.size():
		return
	var csm := _get_csm()
	if csm != null:
		csm.assign_slot(1, int(_p2_choices[idx]["type"]), int(_p2_choices[idx]["id"]))


func _on_swap_pressed() -> void:
	var csm := _get_csm()
	if csm != null:
		csm.swap_players()


func _on_solo_pressed() -> void:
	var csm := _get_csm()
	if csm != null:
		csm.reset_to_solo()


func _on_test_disconnect_pressed() -> void:
	var csm := _get_csm()
	if csm != null and csm.is_coop_enabled():
		csm.simulate_disconnect(1)


func _update_live_input_diagnostics() -> void:
	var csm := _get_csm()
	if csm == null:
		return
	_p1_input_lbl.text = _format_player_live_input(csm, 0)
	if csm.is_coop_enabled():
		_p2_input_lbl.text = _format_player_live_input(csm, 1)
	else:
		_p2_input_lbl.text = "Live Input Test: (Join P2 to test controls)"


func _format_player_live_input(csm: Node, p_idx: int) -> String:
	var move := Input.get_vector(
		csm.get_action_name(p_idx, &"move_left"),
		csm.get_action_name(p_idx, &"move_right"),
		csm.get_action_name(p_idx, &"move_up"),
		csm.get_action_name(p_idx, &"move_down")
	)
	var active_btns: Array[String] = []
	if Input.is_action_pressed(csm.get_action_name(p_idx, &"attack_light")):
		active_btns.append("[LIGHT]")
	if Input.is_action_pressed(csm.get_action_name(p_idx, &"attack_heavy")):
		active_btns.append("[HEAVY]")
	if Input.is_action_pressed(csm.get_action_name(p_idx, &"dash")):
		active_btns.append("[DASH]")
	if Input.is_action_pressed(csm.get_action_name(p_idx, &"special")):
		active_btns.append("[SPECIAL]")
	var btn_str := " ".join(active_btns) if not active_btns.is_empty() else "—"
	return "Live Move: (%.2f, %.2f)   Buttons: %s" % [move.x, move.y, btn_str]


func _load_scene(path: String) -> void:
	if get_tree() == null:
		return
	var perf := get_tree().root.get_node_or_null("PerformanceDirector")
	if perf != null and perf.has_method(&"change_scene"):
		perf.call(&"change_scene", path)
	else:
		get_tree().change_scene_to_file(path)


func _get_csm() -> Node:
	if get_tree() == null:
		return null
	return get_tree().root.get_node_or_null("CoopSessionManager")
