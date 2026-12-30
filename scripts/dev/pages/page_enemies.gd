extends VBoxContainer
## Visual "Enemies" (Spawner & Live Balance) page for Forest Return's DevConsole.
## Lets you search and spawn any enemy (x1 / x3), tweak its EnemyStats live via sliders
## (updating spawned instances immediately), and save tuning changes back to its .tres file.

const SLIDER_SPECS: Array[Dictionary] = [
	{"prop": &"max_health", "label": "Max HP", "min": 5.0, "max": 2000.0, "step": 5.0, "fmt": "%.0f"},
	{"prop": &"move_speed", "label": "Move Speed", "min": 0.0, "max": 18.0, "step": 0.1, "fmt": "%.1f"},
	{"prop": &"detection_range", "label": "Detect Range", "min": 2.0, "max": 35.0, "step": 0.5, "fmt": "%.1f"},
	{"prop": &"leash_range", "label": "Leash Range", "min": 4.0, "max": 45.0, "step": 0.5, "fmt": "%.1f"},
	{"prop": &"pack_aggro_radius", "label": "Pack Aggro", "min": 0.0, "max": 20.0, "step": 0.5, "fmt": "%.1f"},
	{"prop": &"poise_threshold", "label": "Poise", "min": 0.0, "max": 250.0, "step": 5.0, "fmt": "%.0f"},
	{"prop": &"knockback_resistance", "label": "KB Resist", "min": 0.0, "max": 1.0, "step": 0.05, "fmt": "%.2f"},
	{"prop": &"state_transition_delay", "label": "Attack Delay", "min": 0.0, "max": 2.5, "step": 0.05, "fmt": "%.2fs"},
]

var console: Node = null
var _status: Label = null
var _search_input: LineEdit = null
var _enemy_list: VBoxContainer = null
var _body: BoxContainer = null
var _left_col: VBoxContainer = null
var _vsep: VSeparator = null
var _right_scroll: ScrollContainer = null
var _tweak_title: Label = null
var _tweak_path: Label = null
var _sliders_box: VBoxContainer = null
var _save_btn: Button = null
var _revert_btn: Button = null

var _enemy_ids: Array[String] = []
var _enemy_rows: Dictionary = {} # enemy_id -> HBoxContainer
var _selected_id: String = ""
var _selected_stats: EnemyStats = null
var _selected_stats_path: String = ""
var _original_values: Dictionary = {}
var _slider_controls: Dictionary = {} # prop -> {"slider": HSlider, "val": Label, "fmt": String}


func setup(p_console: Node) -> void:
	console = p_console
	add_theme_constant_override("separation", 6)

	var top := HFlowContainer.new()
	top.add_theme_constant_override("h_separation", 5)
	top.add_theme_constant_override("v_separation", 4)
	add_child(top)
	_cmd_btn(top, "Kill All", "kill all")
	_cmd_btn(top, "Kill Boss", "kill boss")
	_cmd_btn(top, "Calm", "calm")
	_cmd_btn(top, "Hitboxes", "hitboxes")
	_cmd_btn(top, "God", "god")
	_cmd_btn(top, "Heal", "heal")

	_status = _label(self, "Click an enemy to tune its stats live, or press +1 / +3 to spawn.", 12, UITokens.ACCENT_LANTERN_GLOW)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_body = BoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	add_child(_body)

	# Left column: Search + Spawner list
	_left_col = VBoxContainer.new()
	_left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_left_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_left_col.size_flags_stretch_ratio = 0.45
	_left_col.add_theme_constant_override("separation", 5)
	_body.add_child(_left_col)

	_search_input = LineEdit.new()
	_search_input.placeholder_text = "Filter enemy..."
	_search_input.add_theme_font_size_override("font_size", 12)
	_search_input.text_changed.connect(_apply_search)
	_search_input.text_submitted.connect(func(_t: String) -> void: _search_input.release_focus())
	_left_col.add_child(_search_input)

	var left_scroll := ScrollContainer.new()
	left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_left_col.add_child(left_scroll)
	_enemy_list = VBoxContainer.new()
	_enemy_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_enemy_list.add_theme_constant_override("separation", 3)
	left_scroll.add_child(_enemy_list)

	_vsep = VSeparator.new()
	_body.add_child(_vsep)

	# Right column: Live Balance Tweaker
	_right_scroll = ScrollContainer.new()
	_right_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right_scroll.size_flags_stretch_ratio = 0.55
	_right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(_right_scroll)

	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.add_theme_constant_override("separation", 6)
	_right_scroll.add_child(right_col)

	_tweak_title = _label(right_col, "Select an enemy to tune", 15, UITokens.ACCENT_LANTERN_GLOW)
	_tweak_path = _label(right_col, "", 11, UITokens.TEXT_SECONDARY)
	_tweak_path.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var tweak_actions := HFlowContainer.new()
	tweak_actions.add_theme_constant_override("h_separation", 6)
	tweak_actions.add_theme_constant_override("v_separation", 4)
	right_col.add_child(tweak_actions)
	_action_btn(tweak_actions, "Spawn x1", func() -> void:
		if not _selected_id.is_empty():
			_exec("spawn %s 1" % _selected_id))
	_action_btn(tweak_actions, "Spawn x3", func() -> void:
		if not _selected_id.is_empty():
			_exec("spawn %s 3" % _selected_id))
	_save_btn = _action_btn(tweak_actions, "Save .tres", save_selected_stats)
	_revert_btn = _action_btn(tweak_actions, "Revert", revert_selected_stats)
	_save_btn.disabled = true
	_revert_btn.disabled = true

	_sliders_box = VBoxContainer.new()
	_sliders_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sliders_box.add_theme_constant_override("separation", 4)
	right_col.add_child(_sliders_box)
	_build_sliders()

	_populate_enemies()
	set_compact_layout(bool(console.is_pinned) if console != null and &"is_pinned" in console else false)
	if not _enemy_ids.is_empty():
		select_enemy(_enemy_ids[0])


func set_compact_layout(compact: bool) -> void:
	if _body == null or _vsep == null:
		return
	_body.vertical = compact
	_vsep.visible = not compact


func refresh() -> void:
	if _selected_stats != null:
		_sync_sliders_from_stats()


func get_enemy_count() -> int:
	return _enemy_ids.size()


func select_enemy(enemy_id: String) -> bool:
	_selected_id = enemy_id
	_selected_stats = null
	_selected_stats_path = _find_stats_path(enemy_id)
	_original_values.clear()
	if not _selected_stats_path.is_empty():
		_selected_stats = load(_selected_stats_path) as EnemyStats
	if _selected_stats != null:
		_tweak_title.text = "%s (%s)" % [_selected_stats.display_name, enemy_id]
		_tweak_path.text = _selected_stats_path
		for spec: Dictionary in SLIDER_SPECS:
			var prop: StringName = spec["prop"]
			_original_values[prop] = float(_selected_stats.get(prop))
		_sync_sliders_from_stats()
		_save_btn.disabled = false
		_revert_btn.disabled = false
		return true
	_tweak_title.text = "%s (no EnemyStats .tres found)" % enemy_id
	_tweak_path.text = ""
	_save_btn.disabled = true
	_revert_btn.disabled = true
	return false


func save_selected_stats() -> bool:
	if _selected_stats == null or _selected_stats_path.is_empty():
		return false
	var err := ResourceSaver.save(_selected_stats, _selected_stats_path)
	if err == OK:
		for spec: Dictionary in SLIDER_SPECS:
			var prop: StringName = spec["prop"]
			_original_values[prop] = float(_selected_stats.get(prop))
		_status.text = "Saved %s!" % _selected_stats_path.get_file()
		return true
	_status.text = "Failed to save %s (error %d)." % [_selected_stats_path.get_file(), err]
	return false


func revert_selected_stats() -> void:
	if _selected_stats == null or _original_values.is_empty():
		return
	for prop: StringName in _original_values.keys():
		_selected_stats.set(prop, float(_original_values[prop]))
	_sync_live_enemies(_selected_stats)
	_sync_sliders_from_stats()
	_status.text = "Reverted %s to last saved values." % _selected_id


func _populate_enemies() -> void:
	_enemy_ids.clear()
	_enemy_rows.clear()
	for child in _enemy_list.get_children():
		child.queue_free()
	for entry: String in ResourceLoader.list_directory("res://scenes/enemies"):
		if entry.ends_with("/"):
			var folder := entry.trim_suffix("/")
			if ResourceLoader.exists("res://scenes/enemies/%s/%s.tscn" % [folder, folder]):
				_enemy_ids.append(folder)
	_enemy_ids.sort()
	for eid: String in _enemy_ids:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		_enemy_list.add_child(row)
		var sel_btn := _action_btn(row, eid.replace("_", " ").capitalize(), func() -> void: select_enemy(eid))
		sel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sel_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_action_btn(row, "+1", func() -> void:
			select_enemy(eid)
			_exec("spawn %s 1" % eid))
		_action_btn(row, "+3", func() -> void:
			select_enemy(eid)
			_exec("spawn %s 3" % eid))
		_enemy_rows[eid] = row


func _apply_search(query: String) -> void:
	var q := query.strip_edges().to_lower()
	for eid: String in _enemy_rows.keys():
		var row := _enemy_rows[eid] as Control
		row.visible = q.is_empty() or eid.contains(q) or eid.replace("_", " ").contains(q)


func _build_sliders() -> void:
	_slider_controls.clear()
	for spec: Dictionary in SLIDER_SPECS:
		var prop: StringName = spec["prop"]
		var fmt := String(spec["fmt"])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		_sliders_box.add_child(row)

		var lbl := _label(row, String(spec["label"]), 12, UITokens.TEXT_PRIMARY)
		lbl.custom_minimum_size = Vector2(96, 0)

		var slider := HSlider.new()
		slider.min_value = float(spec["min"])
		slider.max_value = float(spec["max"])
		slider.step = float(spec["step"])
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.focus_mode = Control.FOCUS_NONE
		row.add_child(slider)

		var val_lbl := _label(row, "0", 12, UITokens.ACCENT_BRASS_GLOW)
		val_lbl.custom_minimum_size = Vector2(54, 0)
		val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

		slider.value_changed.connect(func(v: float) -> void:
			val_lbl.text = fmt % v
			if _selected_stats != null:
				_selected_stats.set(prop, v)
				_sync_live_enemies(_selected_stats))
		_slider_controls[prop] = {"slider": slider, "val": val_lbl, "fmt": fmt}


func _sync_sliders_from_stats() -> void:
	if _selected_stats == null:
		return
	for prop: StringName in _slider_controls.keys():
		var ctrl: Dictionary = _slider_controls[prop]
		var v := float(_selected_stats.get(prop))
		var sl := ctrl["slider"] as HSlider
		if v > sl.max_value:
			sl.max_value = v * 1.5
		sl.set_value_no_signal(v)
		(ctrl["val"] as Label).text = String(ctrl["fmt"]) % v


func _sync_live_enemies(stats: EnemyStats) -> void:
	if get_tree() == null:
		return
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as EnemyBase
		if enemy == null or enemy.stats != stats:
			continue
		if enemy.health != null and not is_equal_approx(enemy.health.max_health, stats.max_health):
			var ratio := enemy.health.current_health / maxf(enemy.health.max_health, 1.0)
			enemy.health.max_health = stats.max_health
			enemy.health.current_health = clampf(stats.max_health * ratio, 1.0, stats.max_health)
			enemy.health.health_changed.emit(enemy.health.current_health, enemy.health.max_health)


func _find_stats_path(enemy_id: String) -> String:
	var direct := "res://resources/enemies/%s/%s_stats.tres" % [enemy_id, enemy_id]
	if ResourceLoader.exists(direct):
		return direct
	var folder := "res://resources/enemies/%s" % enemy_id
	if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(folder)):
		for entry: String in ResourceLoader.list_directory(folder):
			if entry.ends_with("_stats.tres"):
				return folder.path_join(entry)
	return ""


func _label(parent: Control, text: String, size: int, color: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)
	parent.add_child(lbl)
	return lbl


func _action_btn(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 12)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _cmd_btn(parent: Control, text: String, cmd: String) -> Button:
	return _action_btn(parent, text, func() -> void: _exec(cmd))


func _exec(cmd: String) -> void:
	if console == null:
		return
	var res: Dictionary = console.run_line(cmd)
	if _status != null:
		_status.text = String(res.get("text", "")).split("\n")[0]
