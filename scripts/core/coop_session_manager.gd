extends Node
## Global Local Couch Co-op Session & Input Device Manager (Autoload).
## Manages Player 1 & Player 2 device bindings (Keyboard+Mouse or Joypad IDs),
## builds isolated runtime InputMap actions (p1_* / p2_*), monitors controller
## connect/disconnect events, and hosts the global CoopDisconnectOverlay.

enum DeviceType {
	NONE,
	KEYBOARD_MOUSE,
	JOYPAD,
}

signal slots_changed
signal joypad_list_changed
signal player_device_disconnected(player_index: int, device_id: int, device_name: String)
signal player_device_reconnected(player_index: int, device_id: int, device_name: String)

const DISCONNECT_OVERLAY_SCENE := "res://scenes/ui/coop_disconnect_overlay.tscn"
const COLOR_P1 := Color(0.384314, 0.909804, 0.509804, 1.0) # #62E882 Bio-Green
const COLOR_P2 := Color(0.290196, 0.784314, 0.850980, 1.0) # #4AC8D9 Spirit-Cyan
const BASE_ACTIONS: Array[StringName] = [
	&"move_up",
	&"move_down",
	&"move_left",
	&"move_right",
	&"attack_light",
	&"attack_heavy",
	&"dash",
	&"special",
]

var slots: Array[Dictionary] = [
	{
		"active": true,
		"device_type": DeviceType.KEYBOARD_MOUSE,
		"joypad_id": -1,
		"device_name": "Keyboard + Mouse",
		"connected": true,
		"ring_color": COLOR_P1,
	},
	{
		"active": false,
		"device_type": DeviceType.NONE,
		"joypad_id": -1,
		"device_name": "Not Joined",
		"connected": false,
		"ring_color": COLOR_P2,
	},
]

var disconnect_overlay: CanvasLayer = null
## Whether the last button or stick used was on a joypad, for the hints on the screen.
var last_input_was_joypad: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not Input.joy_connection_changed.is_connected(_on_joy_connection_changed):
		Input.joy_connection_changed.connect(_on_joy_connection_changed)
	_add_menu_buttons()
	rebuild_input_map()
	call_deferred(&"_ensure_disconnect_overlay")


## Godot moves the focus with a joypad, but has no button to choose or go back with. Any joypad may use the menus.
func _add_menu_buttons() -> void:
	for pair: Array in [[&"ui_accept", JOY_BUTTON_A], [&"ui_cancel", JOY_BUTTON_B]]:
		var event := _make_joy_btn(-1, pair[1])
		if not InputMap.action_has_event(pair[0], event):
			InputMap.action_add_event(pair[0], event)


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.35):
		last_input_was_joypad = true
	elif event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch:
		last_input_was_joypad = false


## Whether to show this player joypad buttons in hints. Alone, a joypad works without choosing it anywhere.
func shows_joypad_hints(player_index: int = 0) -> bool:
	return not is_slot_using_keyboard(player_index) or (not is_coop_enabled() and last_input_was_joypad)


func _ensure_disconnect_overlay() -> void:
	if disconnect_overlay != null and is_instance_valid(disconnect_overlay):
		return
	if ResourceLoader.exists(DISCONNECT_OVERLAY_SCENE):
		var packed := load(DISCONNECT_OVERLAY_SCENE) as PackedScene
		if packed != null:
			disconnect_overlay = packed.instantiate() as CanvasLayer
			if disconnect_overlay != null:
				add_child(disconnect_overlay)


func is_coop_enabled() -> bool:
	return bool(slots[0]["active"]) and bool(slots[1]["active"])


func get_active_player_count() -> int:
	var count := 0
	for s in slots:
		if bool(s["active"]):
			count += 1
	return maxi(count, 1)


func get_slot(player_index: int) -> Dictionary:
	var idx := clampi(player_index, 0, slots.size() - 1)
	return slots[idx]


func is_slot_using_keyboard(player_index: int) -> bool:
	var s := get_slot(player_index)
	return bool(s["active"]) and int(s["device_type"]) == DeviceType.KEYBOARD_MOUSE


func get_slot_joypad_id(player_index: int) -> int:
	var s := get_slot(player_index)
	if bool(s["active"]) and int(s["device_type"]) == DeviceType.JOYPAD:
		return int(s["joypad_id"])
	return -1


func get_slot_ring_color(player_index: int) -> Color:
	return get_slot(player_index)["ring_color"] as Color


func get_action_name(player_index: int, base_action: StringName) -> StringName:
	var prefix := "p1_" if player_index <= 0 else "p2_"
	var full := StringName(prefix + String(base_action))
	if InputMap.has_action(full):
		return full
	return base_action


func get_connected_joypads() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for joy_id in Input.get_connected_joypads():
		var assigned := -1
		for i in range(slots.size()):
			if bool(slots[i]["active"]) and int(slots[i]["device_type"]) == DeviceType.JOYPAD and int(slots[i]["joypad_id"]) == joy_id:
				assigned = i
				break
		var joy_name := Input.get_joy_name(joy_id)
		if joy_name.is_empty():
			joy_name = "Controller %d" % joy_id
		result.append({
			"id": joy_id,
			"name": joy_name,
			"guid": Input.get_joy_guid(joy_id),
			"assigned_to_player": assigned,
		})
	return result


func get_mode_summary() -> String:
	if not is_coop_enabled():
		return "MODE: 1P SOLO  ·  P1: %s" % String(slots[0]["device_name"])
	return "MODE: 2P CO-OP  ·  P1: %s  |  P2: %s" % [
		String(slots[0]["device_name"]),
		String(slots[1]["device_name"]),
	]


func assign_slot(player_index: int, device_type: DeviceType, joypad_id: int = -1, custom_name: String = "") -> bool:
	if player_index < 0 or player_index >= slots.size():
		return false

	# Clearing P2 returns cleanly to Solo mode; P1 always stays active.
	if device_type == DeviceType.NONE:
		if player_index == 0:
			return false
		slots[1]["active"] = false
		slots[1]["device_type"] = DeviceType.NONE
		slots[1]["joypad_id"] = -1
		slots[1]["device_name"] = "Not Joined"
		slots[1]["connected"] = false
		rebuild_input_map()
		slots_changed.emit()
		return true

	# Prevent duplicate assignment to the other slot.
	var other_idx := 1 - player_index
	if bool(slots[other_idx]["active"]):
		var same_kb := device_type == DeviceType.KEYBOARD_MOUSE and int(slots[other_idx]["device_type"]) == DeviceType.KEYBOARD_MOUSE
		var same_joy := device_type == DeviceType.JOYPAD and int(slots[other_idx]["device_type"]) == DeviceType.JOYPAD and int(slots[other_idx]["joypad_id"]) == joypad_id
		if same_kb or same_joy:
			return false

	var label := custom_name
	var is_conn := true
	if device_type == DeviceType.KEYBOARD_MOUSE:
		if label.is_empty():
			label = "Keyboard + Mouse"
		joypad_id = -1
		is_conn = true
	else:
		if joypad_id < 0:
			return false
		var connected_ids := Input.get_connected_joypads()
		is_conn = connected_ids.has(joypad_id) or not custom_name.is_empty()
		if label.is_empty():
			var hw_name := Input.get_joy_name(joypad_id)
			label = "Joypad %d (%s)" % [joypad_id, hw_name] if not hw_name.is_empty() else "Joypad %d" % joypad_id

	slots[player_index]["active"] = true
	slots[player_index]["device_type"] = device_type
	slots[player_index]["joypad_id"] = joypad_id
	slots[player_index]["device_name"] = label
	slots[player_index]["connected"] = is_conn

	rebuild_input_map()
	slots_changed.emit()
	return true


func clear_slot(player_index: int) -> void:
	if player_index == 1:
		assign_slot(1, DeviceType.NONE)
	elif player_index == 0:
		# Reset P1 to Keyboard+Mouse if P2 isn't using it
		if is_slot_using_keyboard(1):
			slots[1]["active"] = false
			slots[1]["device_type"] = DeviceType.NONE
			slots[1]["joypad_id"] = -1
			slots[1]["device_name"] = "Not Joined"
			slots[1]["connected"] = false
		assign_slot(0, DeviceType.KEYBOARD_MOUSE)


func swap_players() -> void:
	if not is_coop_enabled():
		return
	var keys := ["device_type", "joypad_id", "device_name", "connected"]
	for k in keys:
		var tmp: Variant = slots[0][k]
		slots[0][k] = slots[1][k]
		slots[1][k] = tmp
	rebuild_input_map()
	slots_changed.emit()


func reset_to_solo() -> void:
	slots[1]["active"] = false
	slots[1]["device_type"] = DeviceType.NONE
	slots[1]["joypad_id"] = -1
	slots[1]["device_name"] = "Not Joined"
	slots[1]["connected"] = false
	slots[0]["active"] = true
	slots[0]["device_type"] = DeviceType.KEYBOARD_MOUSE
	slots[0]["joypad_id"] = -1
	slots[0]["device_name"] = "Keyboard + Mouse"
	slots[0]["connected"] = true
	rebuild_input_map()
	slots_changed.emit()


func is_device_assigned(device_type: DeviceType, joypad_id: int = -1) -> int:
	for i in range(slots.size()):
		if not bool(slots[i]["active"]):
			continue
		if int(slots[i]["device_type"]) != device_type:
			continue
		if device_type == DeviceType.KEYBOARD_MOUSE or int(slots[i]["joypad_id"]) == joypad_id:
			return i
	return -1


func get_disconnected_player_index() -> int:
	for i in range(slots.size()):
		if bool(slots[i]["active"]) and int(slots[i]["device_type"]) == DeviceType.JOYPAD and not bool(slots[i]["connected"]):
			return i
	return -1


func simulate_disconnect(player_index: int) -> void:
	if player_index < 0 or player_index >= slots.size():
		return
	var s := slots[player_index]
	if not bool(s["active"]):
		return
	s["connected"] = false
	slots_changed.emit()
	player_device_disconnected.emit(player_index, int(s["joypad_id"]), String(s["device_name"]))


func simulate_reconnect(player_index: int) -> void:
	if player_index < 0 or player_index >= slots.size():
		return
	var s := slots[player_index]
	if not bool(s["active"]):
		return
	s["connected"] = true
	rebuild_input_map()
	slots_changed.emit()
	player_device_reconnected.emit(player_index, int(s["joypad_id"]), String(s["device_name"]))


func _on_joy_connection_changed(device_id: int, connected: bool) -> void:
	joypad_list_changed.emit()
	if not connected:
		for i in range(slots.size()):
			var s := slots[i]
			if bool(s["active"]) and int(s["device_type"]) == DeviceType.JOYPAD and int(s["joypad_id"]) == device_id:
				s["connected"] = false
				slots_changed.emit()
				player_device_disconnected.emit(i, device_id, String(s["device_name"]))
				return
	else:
		# Re-bind if a player slot was waiting for this joypad_id or any disconnected joypad.
		for i in range(slots.size()):
			var s := slots[i]
			if bool(s["active"]) and int(s["device_type"]) == DeviceType.JOYPAD and not bool(s["connected"]):
				var hw_name := Input.get_joy_name(device_id)
				s["joypad_id"] = device_id
				s["device_name"] = "Joypad %d (%s)" % [device_id, hw_name] if not hw_name.is_empty() else "Joypad %d" % device_id
				s["connected"] = true
				rebuild_input_map()
				slots_changed.emit()
				player_device_reconnected.emit(i, device_id, String(s["device_name"]))
				return


func rebuild_input_map() -> void:
	var coop := is_coop_enabled()
	for p_idx in range(slots.size()):
		var prefix := "p1_" if p_idx == 0 else "p2_"
		var s := slots[p_idx]
		for base_act in BASE_ACTIONS:
			var act_name := StringName(prefix + String(base_act))
			if InputMap.has_action(act_name):
				InputMap.action_erase_events(act_name)
			else:
				InputMap.add_action(act_name, 0.22)

			if not bool(s["active"]):
				continue

			var dev_type := int(s["device_type"])
			if dev_type == DeviceType.KEYBOARD_MOUSE:
				_add_keyboard_events(act_name, base_act)
				# Alone, any joypad plays too: the only one plugged in is not always number 0.
				if not coop and p_idx == 0:
					_add_joypad_events(act_name, base_act, -1)
			elif dev_type == DeviceType.JOYPAD:
				_add_joypad_events(act_name, base_act, int(s["joypad_id"]))


func _add_keyboard_events(act_name: StringName, base_act: StringName) -> void:
	# Copy existing keyboard/mouse events from the base action in project.godot.
	if InputMap.has_action(base_act):
		for ev in InputMap.action_get_events(base_act):
			if ev is InputEventKey or ev is InputEventMouseButton:
				InputMap.action_add_event(act_name, ev.duplicate())


func _add_joypad_events(act_name: StringName, base_act: StringName, device_id: int) -> void:
	match base_act:
		&"move_left":
			InputMap.action_add_event(act_name, _make_joy_axis(device_id, JOY_AXIS_LEFT_X, -1.0))
			InputMap.action_add_event(act_name, _make_joy_btn(device_id, JOY_BUTTON_DPAD_LEFT))
		&"move_right":
			InputMap.action_add_event(act_name, _make_joy_axis(device_id, JOY_AXIS_LEFT_X, 1.0))
			InputMap.action_add_event(act_name, _make_joy_btn(device_id, JOY_BUTTON_DPAD_RIGHT))
		&"move_up":
			InputMap.action_add_event(act_name, _make_joy_axis(device_id, JOY_AXIS_LEFT_Y, -1.0))
			InputMap.action_add_event(act_name, _make_joy_btn(device_id, JOY_BUTTON_DPAD_UP))
		&"move_down":
			InputMap.action_add_event(act_name, _make_joy_axis(device_id, JOY_AXIS_LEFT_Y, 1.0))
			InputMap.action_add_event(act_name, _make_joy_btn(device_id, JOY_BUTTON_DPAD_DOWN))
		&"attack_light":
			InputMap.action_add_event(act_name, _make_joy_btn(device_id, JOY_BUTTON_X))
			InputMap.action_add_event(act_name, _make_joy_btn(device_id, JOY_BUTTON_RIGHT_SHOULDER))
		&"attack_heavy":
			InputMap.action_add_event(act_name, _make_joy_btn(device_id, JOY_BUTTON_Y))
			InputMap.action_add_event(act_name, _make_joy_axis(device_id, JOY_AXIS_TRIGGER_RIGHT, 1.0))
		&"dash":
			InputMap.action_add_event(act_name, _make_joy_btn(device_id, JOY_BUTTON_A))
			InputMap.action_add_event(act_name, _make_joy_btn(device_id, JOY_BUTTON_B))
		&"special":
			InputMap.action_add_event(act_name, _make_joy_btn(device_id, JOY_BUTTON_LEFT_SHOULDER))
			InputMap.action_add_event(act_name, _make_joy_axis(device_id, JOY_AXIS_TRIGGER_LEFT, 1.0))


func _make_joy_btn(device_id: int, btn: JoyButton) -> InputEventJoypadButton:
	var ev := InputEventJoypadButton.new()
	ev.device = device_id
	ev.button_index = btn
	return ev


func _make_joy_axis(device_id: int, axis: JoyAxis, axis_value: float) -> InputEventJoypadMotion:
	var ev := InputEventJoypadMotion.new()
	ev.device = device_id
	ev.axis = axis
	ev.axis_value = axis_value
	return ev
