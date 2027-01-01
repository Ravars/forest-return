extends VBoxContainer
## Visual "Powers" page for DevConsole (replaces F2 PowerTestPanel).
## Build presets, toggles, icon reward dropper, Rat/Hub shortcuts, and grouped power rows with live trigger counts.

const EXAMPLE_BUILDS: Array[Dictionary] = [
	{
		"name": "Swamp Briar",
		"hint": "Thorn + Sludge + Swamp Briar combined synergy",
		"powers": {
			&"bramble_blow": 2, &"thorn_step": 2, &"thornskin": 2,
			&"slick_step": 2, &"caustic": 2, &"swamp_briar": 1,
		},
	},
	{
		"name": "Hungry Thorns",
		"hint": "Thorn + Sap + Hungry Thorns combined synergy",
		"powers": {
			&"bramble_blow": 2, &"thorn_step": 2, &"thornskin": 2,
			&"sweet_escape": 2, &"sap_harvest": 2, &"hungry_thorns": 1,
		},
	},
	{
		"name": "Rooting Spores",
		"hint": "Spore + Root + Rooting Spores combined synergy",
		"powers": {
			&"wall_bloom": 2, &"last_breath": 2,
			&"deep_roots": 2, &"root_grip": 2, &"quick_growth": 2, &"rooting_spores": 1,
		},
	},
]

var console: Node = null
var _player_index: int = 0
var _player_button: Button = null
var _keep_check: CheckBox = null
var _calm_check: CheckBox = null
var _god_check: CheckBox = null
var _hitbox_check: CheckBox = null
var _freecam_check: CheckBox = null
var _pause_check: CheckBox = null
var _render_option: OptionButton = null
var _hub_row: HFlowContainer = null
var _status: Label = null
var _list: VBoxContainer = null

var _body: BoxContainer = null
var _controls_scroll: ScrollContainer = null
var _controls_box: VBoxContainer = null
var _vsep: VSeparator = null
var _powers_scroll: ScrollContainer = null
var _compact_layout: bool = false

var _rows: Dictionary = {} # power id -> {"buttons": Array[Button], "count": Label, "title": Label}
var _counts: Dictionary = {} # power id -> int
var _powers: PlayerPowers = null
var _seen_revision: int = -1


func setup(p_console: Node) -> void:
	console = p_console
	add_theme_constant_override("separation", 5)

	_body = BoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	add_child(_body)

	_controls_scroll = ScrollContainer.new()
	_controls_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_controls_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_controls_scroll.size_flags_stretch_ratio = 0.45
	_controls_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(_controls_scroll)

	_controls_box = VBoxContainer.new()
	_controls_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_controls_box.add_theme_constant_override("separation", 5)
	_controls_scroll.add_child(_controls_box)

	# Row 1: Build actions + P1/P2 switch
	var build := _flow(_controls_box)
	_player_button = _action_btn(build, "Player 1", func() -> void:
		_player_index = 1 - _player_index
		_player_button.text = "Player %d" % (_player_index + 1)
		_seen_revision = -1
		_refresh_levels())
	_player_button.visible = false
	_btn(build, "Random build", "build 5")
	_btn(build, "All at max", "power all max")
	_btn(build, "Remove all", "power none")
	_action_btn(build, "Reset counts", reset_counts)

	# Row 2: Example synergy builds
	var presets := _flow(_controls_box)
	_label(presets, "Example builds:", 12, UITokens.TEXT_SECONDARY)
	for preset: Dictionary in EXAMPLE_BUILDS:
		var pname := String(preset["name"])
		var b := _action_btn(presets, pname, func() -> void: apply_example_build(pname))
		b.tooltip_text = String(preset["hint"])

	# Row 3: Live toggles
	var options := _flow(_controls_box)
	_keep_check = _toggle(options, "Keep powers after death", RunPowers.keep_between_runs, func(on: bool) -> void:
		_exec("keep on" if on else "keep off"))
	_calm_check = _toggle(options, "Enemies don't attack", false, func(on: bool) -> void:
		_exec("calm on" if on else "calm off"))
	_god_check = _toggle(options, "God mode", false, func(on: bool) -> void:
		_exec("god on" if on else "god off"))
	_hitbox_check = _toggle(options, "Show hitboxes", false, func(on: bool) -> void:
		_exec("hitboxes on" if on else "hitboxes off"))
	_freecam_check = _toggle(options, "Free camera", false, func(on: bool) -> void:
		_exec("freecam on" if on else "freecam off"))
	_pause_check = _toggle(options, "Freeze game", false, func(on: bool) -> void:
		_exec("pause on" if on else "pause off"))
	_btn(options, "Step 1f", "step 1")
	_label(options, "Render:", 12, UITokens.TEXT_SECONDARY)
	_render_option = OptionButton.new()
	_render_option.focus_mode = Control.FOCUS_NONE
	_render_option.add_theme_font_size_override("font_size", 12)
	for pair: Array in [
		["Normal", "normal"], ["Clay (Lighting)", "lighting"], ["Unshaded", "unshaded"],
		["Wireframe", "wireframe"], ["Overdraw", "overdraw"], ["Normals", "normals"],
	]:
		_render_option.add_item(String(pair[0]))
		_render_option.set_item_metadata(_render_option.item_count - 1, String(pair[1]))
	_render_option.item_selected.connect(func(idx: int) -> void:
		_exec("render " + String(_render_option.get_item_metadata(idx))))
	options.add_child(_render_option)

	# Row 4: Drop reward icons + Clear room
	var drop := _flow(_controls_box)
	_label(drop, "Drop reward:", 12, UITokens.TEXT_SECONDARY)
	for id: StringName in RunRewards.INFO:
		var info: Dictionary = RunRewards.INFO[id]
		var button := _action_btn(drop, "", func() -> void: _exec("reward " + String(id)))
		button.custom_minimum_size = Vector2(40, 34)
		var icon := TextureRect.new()
		icon.texture = info["icon"]
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
		button.add_child(icon)
		button.tooltip_text = String(info["title"]).capitalize()
	_btn(drop, "Clear room", "win")

	# Row 5: Rats & Run shortcuts
	var rats := _flow(_controls_box)
	_label(rats, "Rats:", 12, UITokens.TEXT_SECONDARY)
	_btn(rats, "+100 scrap", "scrap 100")
	_btn(rats, "+10 seeds", "seeds 10")
	_btn(rats, "Go to a hideout", "door hideout")
	_btn(rats, "Garden", "door garden")
	_btn(rats, "Lose half health", "hurt 50%")
	_btn(rats, "Heal", "heal")
	_btn(rats, "Drop charms", "charm none")

	# Row 6: Forms + Hub controls
	var forms := _flow(_controls_box)
	_label(forms, "Form:", 12, UITokens.TEXT_SECONDARY)
	for pair: Array in [["Sprout", "sprout"], ["Tank", "tank"], ["Tank (artist test)", "artist"], ["Stalker", "stalker"], ["Rose", "rose"]]:
		_btn(forms, String(pair[0]), "form " + String(pair[1]))

	_hub_row = _flow(_controls_box)
	_label(_hub_row, "Hub:", 12, UITokens.TEXT_SECONDARY)
	_btn(_hub_row, "Clear next area", "area next")
	_btn(_hub_row, "Plant all beds", "plant")
	_btn(_hub_row, "A run goes by", "grow 1")
	_action_btn(_hub_row, "Bury it again", func() -> void:
		HubGarden.reset()
		if get_tree() != null:
			get_tree().reload_current_scene())

	_status = _label(_controls_box, "Pick a level, an example build, or press Try to see a power work.", 12, UITokens.ACCENT_LANTERN_GLOW)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_vsep = VSeparator.new()
	_body.add_child(_vsep)

	_powers_scroll = ScrollContainer.new()
	_powers_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_powers_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_powers_scroll.size_flags_stretch_ratio = 0.55
	_powers_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(_powers_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 3)
	_powers_scroll.add_child(_list)

	_build_power_list()
	set_compact_layout(bool(console.is_pinned) if console != null and &"is_pinned" in console else false)
	refresh()


func set_compact_layout(compact: bool) -> void:
	_compact_layout = compact
	if _body == null or _controls_box == null or _controls_scroll == null or _vsep == null or _powers_scroll == null:
		return
	_body.vertical = compact
	_vsep.visible = not compact
	if compact:
		_controls_scroll.visible = false
		if _controls_box.get_parent() != _body:
			_controls_box.reparent(_body, false)
		_body.move_child(_controls_box, 0)
		_controls_box.size_flags_vertical = Control.SIZE_FILL
	else:
		_controls_scroll.visible = true
		if _controls_box.get_parent() != _controls_scroll:
			_controls_box.reparent(_controls_scroll, false)
		_controls_box.size_flags_vertical = Control.SIZE_EXPAND_FILL


func _exit_tree() -> void:
	if _powers != null and is_instance_valid(_powers):
		if _powers.power_triggered.is_connected(_on_power_triggered):
			_powers.power_triggered.disconnect(_on_power_triggered)
	_powers = null
	console = null
	_rows.clear()
	_counts.clear()


func _process(_delta: float) -> void:
	var player := _get_player()
	var powers := PlayerPowers.of(player) if player != null else null
	if powers != _powers:
		if _powers != null and is_instance_valid(_powers) and _powers.power_triggered.is_connected(_on_power_triggered):
			_powers.power_triggered.disconnect(_on_power_triggered)
		_powers = powers
		if _powers != null and not _powers.power_triggered.is_connected(_on_power_triggered):
			_powers.power_triggered.connect(_on_power_triggered)
	if not is_visible_in_tree():
		return
	if _player_button != null:
		_player_button.visible = CoopPlayerSpawner.get_all_players(self).size() > 1
	if _seen_revision != RunPowers.revision:
		_seen_revision = RunPowers.revision
		_refresh_levels()


func refresh() -> void:
	if _list == null or console == null:
		return
	if _keep_check != null:
		_keep_check.set_pressed_no_signal(RunPowers.keep_between_runs)
	if _calm_check != null and console.tryout != null:
		_calm_check.set_pressed_no_signal(bool(console.tryout.hold_attacks))
	if _god_check != null:
		var p := _get_player()
		_god_check.set_pressed_no_signal(p != null and p.hurtbox != null and p.hurtbox.ignores_hits)
	if _hitbox_check != null and console.hitbox_visualizer != null:
		_hitbox_check.set_pressed_no_signal(bool(console.hitbox_visualizer.get(&"enabled")))
	if _freecam_check != null and console.free_camera != null:
		_freecam_check.set_pressed_no_signal(bool(console.free_camera.get(&"enabled")))
	if _pause_check != null:
		_pause_check.set_pressed_no_signal(bool(console.dev_paused))
	if _render_option != null:
		var cur_render := String(console.render_mode)
		for i in range(_render_option.item_count):
			if String(_render_option.get_item_metadata(i)) == cur_render:
				_render_option.select(i)
				break
	if _hub_row != null and get_tree() != null:
		_hub_row.visible = get_tree().get_first_node_in_group(&"hub_life") != null
	if _player_button != null:
		_player_button.visible = CoopPlayerSpawner.get_all_players(self).size() > 1
	_seen_revision = RunPowers.revision
	_refresh_levels()


func apply_example_build(preset_name: String) -> bool:
	for preset: Dictionary in EXAMPLE_BUILDS:
		if String(preset["name"]).to_lower() == preset_name.to_lower():
			for pd in PowerCatalog.all() + PowerCatalog.all_grafts():
				RunPowers.set_level(_player_index, pd.id, 0)
			var powers_map: Dictionary = preset["powers"]
			for pid: StringName in powers_map.keys():
				RunPowers.set_level(_player_index, pid, int(powers_map[pid]))
			_seen_revision = -1
			_refresh_levels()
			if _status != null:
				_status.text = "Applied example build: %s (%s)." % [preset["name"], preset["hint"]]
			return true
	return false


func reset_counts() -> void:
	_counts.clear()
	for id: StringName in _rows:
		((_rows[id] as Dictionary)["count"] as Label).text = ""
	if _status != null:
		_status.text = "Power trigger counts reset."


func get_count(id: StringName) -> int:
	return int(_counts.get(id, 0))


func _get_player() -> PlayerBase:
	return CoopPlayerSpawner.find_player_by_index(self, _player_index)


func _on_power_triggered(id: StringName) -> void:
	_counts[id] = get_count(id) + 1
	if not _rows.has(id):
		return
	var label: Label = (_rows[id] as Dictionary)["count"] as Label
	label.text = "×%d" % int(_counts[id])
	if is_visible_in_tree():
		label.modulate = Color(2.0, 2.0, 2.0)
		create_tween().tween_property(label, ^"modulate", Color.WHITE, 0.4)


func _build_power_list() -> void:
	var section := ""
	for power in PowerCatalog.all() + PowerCatalog.all_grafts():
		var name_of := "COMBINED" if power.is_combined() else power.family.to_upper()
		if power.is_graft():
			name_of = "GRAFTS · " + PlayerForms.get_title(power.form).to_upper()
		if name_of != section:
			section = name_of
			var col: Color = UITokens.ACCENT_SEED if power.is_combined() else RunRewards.info_of(power)["color"]
			_label(_list, section, 13, col)
		_add_power_row(power)


func _add_power_row(power: PowerData) -> void:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 5)
	_list.add_child(line)

	var title := _label(line, power.title.capitalize(), 14, UITokens.TEXT_PRIMARY)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var count := _label(line, "", 13, UITokens.ACCENT_BRASS_GLOW)
	var buttons: Array[Button] = []
	for level in range(power.max_level() + 1):
		var button := _action_btn(line, "Off" if level == 0 else str(level), func() -> void:
			RunPowers.set_level(_player_index, power.id, level)
			_seen_revision = -1
			_refresh_levels())
		button.toggle_mode = true
		button.custom_minimum_size = Vector2(36, 0)
		buttons.append(button)
	_btn(line, "Try", "try " + String(power.id))

	var about := _label(_list, power.describe(1) if power.max_level() == 1 else _all_levels(power), 11, UITokens.TEXT_SECONDARY)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rows[power.id] = {"buttons": buttons, "count": count, "title": title}


func _all_levels(power: PowerData) -> String:
	var parts: Array[String] = []
	for value in power.values:
		parts.append(String.num(value, 1).trim_suffix(".0"))
	return power.description.replace("{v}", "/".join(parts))


func _refresh_levels() -> void:
	for id: StringName in _rows:
		var level := RunPowers.level_of(_player_index, id)
		var entry: Dictionary = _rows[id]
		var buttons: Array = entry["buttons"]
		for i in buttons.size():
			(buttons[i] as Button).set_pressed_no_signal(i == level)
		(entry["title"] as Label).modulate.a = 1.0 if level > 0 else 0.6


func _flow(parent: Control) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 5)
	f.add_theme_constant_override("v_separation", 4)
	parent.add_child(f)
	return f


func _label(parent: Control, text: String, size: int, color: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)
	parent.add_child(lbl)
	return lbl


func _action_btn(parent: Control, label: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = label
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 12)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _btn(parent: Control, label: String, cmd: String) -> Button:
	return _action_btn(parent, label, func() -> void: _exec(cmd))


func _toggle(parent: Control, text: String, on: bool, action: Callable) -> CheckBox:
	var check := CheckBox.new()
	check.text = text
	check.button_pressed = on
	check.focus_mode = Control.FOCUS_NONE
	check.add_theme_font_size_override("font_size", 12)
	check.toggled.connect(action)
	parent.add_child(check)
	return check


func _exec(cmd: String) -> void:
	if console == null:
		return
	var target_prefix := ("@2 " if _player_index == 1 else "")
	var final_cmd := cmd
	if not target_prefix.is_empty() and (cmd.begins_with("power ") or cmd.begins_with("build ") or cmd.begins_with("try ") or cmd.begins_with("charm ") or cmd.begins_with("form ") or cmd.begins_with("god") or cmd.begins_with("heal") or cmd.begins_with("hurt ")):
		final_cmd = target_prefix + cmd
	var res: Dictionary = console.run_line(final_cmd)
	if _status != null:
		_status.text = String(res.get("text", "")).split("\n")[0]
	refresh()
