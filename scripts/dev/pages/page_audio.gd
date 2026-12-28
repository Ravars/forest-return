extends VBoxContainer
## Visual "Audio" page for DevConsole (replaces F4 AudioAuditPanel).
## Live AudioMonitor coverage: group dropdown, status toggles (All / Played / Unplayed),
## text search filter, grouped section headers, live play feed, Copy Report, and clip Preview.

const COLOR_PLAYED := Color("#6EE77A")
const COLOR_UNPLAYED := Color("#7D8580")

var console: Node = null
var _monitor: Node = null

var _summary_label: Label = null
var _live_feed_label: Label = null
var _group_option: OptionButton = null
var _search_input: LineEdit = null
var _list: VBoxContainer = null
var _status_buttons: Dictionary = {} # "all" | "played" | "unplayed" -> Button

var _rows: Dictionary = {} # rel_path -> {"row": HBoxContainer, "dot": Label, "name": Label, "count": Label, "group": String}
var _section_headers: Dictionary = {} # group_name -> {"label": Label, "total": int}

var _selected_group: String = "All"
var _status_filter: String = "all" # "all" | "played" | "unplayed"
var _search_query: String = ""


func setup(p_console: Node) -> void:
	console = p_console
	add_theme_constant_override("separation", 6)

	var top := HFlowContainer.new()
	top.add_theme_constant_override("h_separation", 6)
	top.add_theme_constant_override("v_separation", 4)
	add_child(top)
	_action_btn(top, "Stop", func() -> void:
		if console != null:
			console.run_line("audio stop"))
	_action_btn(top, "Reset counts", func() -> void:
		if console != null:
			console.run_line("audio reset"))
	_action_btn(top, "Copy report", _copy_report)
	_action_btn(top, "Refresh", func() -> void: refresh())

	_summary_label = _label(self, "Played: 0 / 0", 13, UITokens.ACCENT_BRASS_GLOW)
	_live_feed_label = _label(self, "Play the game to watch audios trigger live (Pin tab to keep open while playing).", 12, UITokens.TEXT_SECONDARY)

	var filters := HBoxContainer.new()
	filters.add_theme_constant_override("separation", 6)
	add_child(filters)

	_group_option = OptionButton.new()
	_group_option.focus_mode = Control.FOCUS_NONE
	_group_option.custom_minimum_size = Vector2(210, 0)
	_group_option.add_theme_font_size_override("font_size", 12)
	_group_option.item_selected.connect(func(idx: int) -> void:
		_selected_group = _group_option.get_item_text(idx)
		_apply_filters())
	filters.add_child(_group_option)

	for pair: Array in [["all", "All"], ["played", "Played"], ["unplayed", "Unplayed"]]:
		var key := String(pair[0])
		var btn := _action_btn(filters, String(pair[1]), set_status_filter.bind(key))
		btn.toggle_mode = true
		btn.set_pressed_no_signal(key == _status_filter)
		_status_buttons[key] = btn

	_search_input = LineEdit.new()
	_search_input.placeholder_text = "Filter clip..."
	_search_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search_input.add_theme_font_size_override("font_size", 12)
	_search_input.text_changed.connect(func(new_text: String) -> void:
		_search_query = new_text
		_apply_filters())
	_search_input.text_submitted.connect(func(_text: String) -> void:
		_search_input.release_focus())
	filters.add_child(_search_input)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)

	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 2)
	scroll.add_child(_list)

	_bind_monitor()
	refresh()


func _exit_tree() -> void:
	if _monitor != null and is_instance_valid(_monitor):
		if _monitor.has_signal(&"audio_played") and _monitor.is_connected(&"audio_played", _on_audio_played):
			_monitor.disconnect(&"audio_played", _on_audio_played)
		if _monitor.has_signal(&"counts_reset") and _monitor.is_connected(&"counts_reset", _on_counts_reset):
			_monitor.disconnect(&"counts_reset", _on_counts_reset)
		if _monitor.has_signal(&"catalog_updated") and _monitor.is_connected(&"catalog_updated", _on_catalog_updated):
			_monitor.disconnect(&"catalog_updated", _on_catalog_updated)
	_monitor = null
	console = null
	_rows.clear()
	_section_headers.clear()
	_status_buttons.clear()


func refresh() -> void:
	if _list == null:
		return
	_bind_monitor()
	if _monitor == null:
		if _summary_label != null:
			_summary_label.text = "AudioMonitor autoload not available."
		return
	if _group_option != null and _group_option.item_count == 0:
		_populate_groups()
	if _rows.is_empty():
		_rebuild_list()
	else:
		_sync_row_counts()
		_refresh_summary()
		_apply_filters()


func set_group_filter(group_name: String) -> void:
	_selected_group = group_name
	if _group_option != null:
		for i in range(_group_option.item_count):
			if _group_option.get_item_text(i) == group_name:
				_group_option.select(i)
				break
	_apply_filters()


func set_status_filter(mode: String) -> void:
	_status_filter = mode
	for key: String in _status_buttons.keys():
		(_status_buttons[key] as Button).set_pressed_no_signal(key == mode)
	_apply_filters()


func set_search_query(query: String) -> void:
	_search_query = query
	if _search_input != null and _search_input.text != query:
		_search_input.text = query
	_apply_filters()


func get_visible_row_count() -> int:
	var n := 0
	for rel: String in _rows.keys():
		if ((_rows[rel] as Dictionary)["row"] as Control).visible:
			n += 1
	return n


func _bind_monitor() -> void:
	if _monitor != null and is_instance_valid(_monitor):
		return
	if console == null or console.get_tree() == null:
		return
	_monitor = console.get_tree().root.get_node_or_null("AudioMonitor")
	if _monitor == null:
		return
	if _monitor.has_signal(&"audio_played") and not _monitor.is_connected(&"audio_played", _on_audio_played):
		_monitor.connect(&"audio_played", _on_audio_played)
	if _monitor.has_signal(&"counts_reset") and not _monitor.is_connected(&"counts_reset", _on_counts_reset):
		_monitor.connect(&"counts_reset", _on_counts_reset)
	if _monitor.has_signal(&"catalog_updated") and not _monitor.is_connected(&"catalog_updated", _on_catalog_updated):
		_monitor.connect(&"catalog_updated", _on_catalog_updated)


func _on_catalog_updated() -> void:
	_populate_groups()
	_rebuild_list()
	_refresh_summary()


func _on_audio_played(rel_path: String, count: int, bus: StringName, source_name: String) -> void:
	if _monitor == null or not is_instance_valid(_monitor):
		return
	if not _rows.has(rel_path):
		_rebuild_list()
	if _rows.has(rel_path):
		var info: Dictionary = _rows[rel_path]
		var dot: Label = info["dot"] as Label
		var name_lbl: Label = info["name"] as Label
		var count_lbl: Label = info["count"] as Label
		dot.text = "●"
		dot.add_theme_color_override("font_color", COLOR_PLAYED)
		name_lbl.modulate.a = 1.0
		count_lbl.text = "×%d" % count
		if is_visible_in_tree():
			count_lbl.modulate = Color(2.0, 2.0, 2.0)
			create_tween().tween_property(count_lbl, ^"modulate", Color.WHITE, 0.35)
		if _status_filter != "all":
			_apply_filters()
	_update_section_header(String(_monitor.call(&"get_group_of", rel_path)))
	_refresh_summary()
	if _live_feed_label != null:
		var src_tag := ("  from " + source_name) if not source_name.is_empty() else ""
		_live_feed_label.text = "▶ %s  [%s]%s  (×%d)" % [rel_path.get_file(), String(bus), src_tag, count]
		_live_feed_label.add_theme_color_override("font_color", COLOR_PLAYED)


func _on_counts_reset() -> void:
	for rel: String in _rows.keys():
		var info: Dictionary = _rows[rel]
		(info["dot"] as Label).text = "○"
		(info["dot"] as Label).add_theme_color_override("font_color", COLOR_UNPLAYED)
		(info["name"] as Label).modulate.a = 0.65
		(info["count"] as Label).text = ""
	for g: String in _section_headers.keys():
		_update_section_header(g)
	_refresh_summary()
	if _live_feed_label != null:
		_live_feed_label.text = "Counts reset. Play the game to watch audios trigger live."
		_live_feed_label.add_theme_color_override("font_color", UITokens.TEXT_SECONDARY)
	_apply_filters()


func _sync_row_counts() -> void:
	if _monitor == null:
		return
	for rel: String in _rows.keys():
		var info: Dictionary = _rows[rel]
		var count: int = int(_monitor.call(&"get_count", rel))
		var played := count > 0
		(info["dot"] as Label).text = "●" if played else "○"
		(info["dot"] as Label).add_theme_color_override("font_color", COLOR_PLAYED if played else COLOR_UNPLAYED)
		(info["name"] as Label).modulate.a = 1.0 if played else 0.65
		(info["count"] as Label).text = ("×%d" % count) if played else ""
	for g: String in _section_headers.keys():
		_update_section_header(g)


func _refresh_summary() -> void:
	if _summary_label == null or _monitor == null:
		return
	var played: int = int(_monitor.call(&"get_played_unique_count"))
	var total: int = int(_monitor.call(&"get_catalog_count"))
	var plays: int = int(_monitor.call(&"get_total_plays"))
	var pct := (100.0 * float(played) / float(total)) if total > 0 else 0.0
	_summary_label.text = "Played: %d / %d (%.1f%%)  ·  %d total plays" % [played, total, pct, plays]


func _populate_groups() -> void:
	if _group_option == null or _monitor == null:
		return
	var previous := _selected_group
	_group_option.clear()
	_group_option.add_item("All")
	var groups: Array = _monitor.get(&"groups") if &"groups" in _monitor else []
	for raw_g in groups:
		_group_option.add_item(String(raw_g))
	var selected_idx := 0
	for i in range(_group_option.item_count):
		if _group_option.get_item_text(i) == previous:
			selected_idx = i
			break
	_group_option.select(selected_idx)
	_selected_group = _group_option.get_item_text(selected_idx)


func _rebuild_list() -> void:
	if _list == null or _monitor == null:
		return
	for child in _list.get_children():
		child.queue_free()
	_rows.clear()
	_section_headers.clear()

	var catalog: Array = _monitor.get(&"catalog") if &"catalog" in _monitor else []
	var group_totals: Dictionary = {}
	for raw_rel in catalog:
		var rel := String(raw_rel)
		var g := String(_monitor.call(&"get_group_of", rel))
		group_totals[g] = int(group_totals.get(g, 0)) + 1

	var current_group := ""
	for raw_rel in catalog:
		var rel := String(raw_rel)
		var g := String(_monitor.call(&"get_group_of", rel))
		if g != current_group:
			current_group = g
			var hdr := _label(_list, "", 12, UITokens.ACCENT_LANTERN_GLOW)
			_section_headers[g] = {"label": hdr, "total": int(group_totals[g])}
		_add_audio_row(rel, g)

	for g: String in _section_headers.keys():
		_update_section_header(g)
	_refresh_summary()
	_apply_filters()


func _add_audio_row(rel: String, group_name: String) -> void:
	var count: int = int(_monitor.call(&"get_count", rel))
	var played := count > 0
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_list.add_child(row)

	var dot := _label(row, "●" if played else "○", 12, COLOR_PLAYED if played else COLOR_UNPLAYED)
	dot.custom_minimum_size = Vector2(14, 0)
	var name_lbl := _label(row, rel.get_file(), 13, UITokens.TEXT_PRIMARY)
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.modulate.a = 1.0 if played else 0.65
	name_lbl.tooltip_text = rel
	var count_lbl := _label(row, ("×%d" % count) if played else "", 13, UITokens.ACCENT_BRASS_GLOW)
	count_lbl.custom_minimum_size = Vector2(46, 0)
	count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var play_btn := _action_btn(row, "▶", func() -> void:
		if console != null:
			console.run_line("audio play " + rel))
	play_btn.custom_minimum_size = Vector2(28, 22)
	play_btn.tooltip_text = "Preview (does not increment count)"
	_rows[rel] = {
		"row": row,
		"dot": dot,
		"name": name_lbl,
		"count": count_lbl,
		"group": group_name,
	}


func _update_section_header(group_name: String) -> void:
	if not _section_headers.has(group_name) or _monitor == null:
		return
	var entry: Dictionary = _section_headers[group_name]
	var total: int = int(entry["total"])
	var played_n := 0
	for rel: String in _rows.keys():
		if String((_rows[rel] as Dictionary)["group"]) == group_name and int(_monitor.call(&"get_count", rel)) > 0:
			played_n += 1
	var lbl: Label = entry["label"] as Label
	lbl.text = "%s  (%d / %d)" % [group_name.to_upper(), played_n, total]
	lbl.add_theme_color_override("font_color", COLOR_PLAYED if played_n == total and total > 0 else UITokens.ACCENT_LANTERN_GLOW)


func _apply_filters() -> void:
	var query := _search_query.strip_edges().to_lower()
	var visible_per_group: Dictionary = {}
	for rel: String in _rows.keys():
		var info: Dictionary = _rows[rel]
		var g: String = String(info["group"])
		var c: int = int(_monitor.call(&"get_count", rel)) if _monitor != null else 0
		var show := true
		if _selected_group != "All" and g != _selected_group:
			show = false
		elif _status_filter == "played" and c == 0:
			show = false
		elif _status_filter == "unplayed" and c > 0:
			show = false
		elif not query.is_empty() and not rel.to_lower().contains(query):
			show = false
		(info["row"] as Control).visible = show
		if show:
			visible_per_group[g] = int(visible_per_group.get(g, 0)) + 1
	for g: String in _section_headers.keys():
		((_section_headers[g] as Dictionary)["label"] as Control).visible = int(visible_per_group.get(g, 0)) > 0


func _copy_report() -> void:
	if _monitor == null:
		return
	var text := String(_monitor.call(&"export_report_text", _selected_group))
	DisplayServer.clipboard_set(text)
	if _live_feed_label != null:
		_live_feed_label.text = "Copied report for [%s] to clipboard!" % _selected_group
		_live_feed_label.add_theme_color_override("font_color", UITokens.ACCENT_BRASS_GLOW)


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
