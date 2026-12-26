class_name AudioAuditPanel
extends CanvasLayer
## Live Audio Coverage & Play-Count Monitor overlay, modeled after PowerTestPanel (F2).
## Press F4 in any scene to inspect which audios have played, how many times (xN),
## filter by group or unplayed status, and audition clips without polluting play counts.
## All buttons use FOCUS_NONE so you can play the game normally while watching counts update.

const WIDTH := 700.0
const COLOR_PLAYED := Color("#6EE77A")
const COLOR_UNPLAYED := Color("#7D8580")

const AUDIO_ROOT := "res://assets/audio"
const PREVIEW_META := &"audio_monitor_ignore"

var _monitor: Node = null
var _panel: PanelContainer
var _summary_label: Label
var _live_feed_label: Label
var _group_option: OptionButton
var _search_input: LineEdit
var _list: VBoxContainer
var _status_buttons: Dictionary = {} # "all" | "played" | "unplayed" -> Button

var _preview_player: AudioStreamPlayer
var _rows: Dictionary = {} # rel_path -> {"row": HBoxContainer, "dot": Label, "name": Label, "count": Label, "group": String}
var _section_headers: Dictionary = {} # group_name -> {"label": Label, "total": int}

var _selected_group: String = "All"
var _status_filter: String = "all" # "all" | "played" | "unplayed"
var _search_query: String = ""


func setup(monitor: Node) -> void:
	_monitor = monitor
	if not _monitor.audio_played.is_connected(_on_audio_played):
		_monitor.audio_played.connect(_on_audio_played)
	if not _monitor.counts_reset.is_connected(_on_counts_reset):
		_monitor.counts_reset.connect(_on_counts_reset)
	if not _monitor.catalog_updated.is_connected(_rebuild_list):
		_monitor.catalog_updated.connect(_rebuild_list)
	_populate_groups()
	_rebuild_list()
	_refresh_summary()


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_preview_player = AudioStreamPlayer.new()
	_preview_player.name = "AuditPreviewPlayer"
	_preview_player.set_meta(PREVIEW_META, true)
	add_child(_preview_player)

	_build()
	_panel.visible = false


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_F4:
		toggle()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	_panel.visible = not _panel.visible
	if _panel.visible:
		_refresh_summary()
		_apply_filters()


func is_open() -> bool:
	return _panel.visible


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


func _on_audio_played(rel_path: String, count: int, bus: StringName, source_name: String) -> void:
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
		if _panel.visible:
			count_lbl.modulate = Color(2.0, 2.0, 2.0)
			create_tween().tween_property(count_lbl, ^"modulate", Color.WHITE, 0.35)
		if _status_filter != "all":
			_apply_filters()
	_update_section_header(_monitor.get_group_of(rel_path))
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


func _refresh_summary() -> void:
	if _summary_label == null or _monitor == null:
		return
	var played: int = int(_monitor.get_played_unique_count())
	var total: int = int(_monitor.get_catalog_count())
	var plays: int = int(_monitor.get_total_plays())
	var pct := (100.0 * float(played) / float(total)) if total > 0 else 0.0
	_summary_label.text = "Played: %d / %d (%.1f%%)  ·  %d total plays" % [played, total, pct, plays]


func _populate_groups() -> void:
	if _group_option == null or _monitor == null:
		return
	_group_option.clear()
	_group_option.add_item("All")
	for g: String in _monitor.groups:
		_group_option.add_item(g)
	_group_option.select(0)


func _rebuild_list() -> void:
	if _list == null or _monitor == null:
		return
	for child in _list.get_children():
		child.queue_free()
	_rows.clear()
	_section_headers.clear()

	var current_group := ""
	var group_totals: Dictionary = {}
	for rel: String in _monitor.catalog:
		var g: String = String(_monitor.get_group_of(rel))
		group_totals[g] = int(group_totals.get(g, 0)) + 1

	for rel: String in _monitor.catalog:
		var g: String = String(_monitor.get_group_of(rel))
		if g != current_group:
			current_group = g
			var hdr := _label(_list, "", 12, UITokens.ACCENT_LANTERN_GLOW)
			_section_headers[g] = {"label": hdr, "total": int(group_totals[g])}
			_update_section_header(g)
		_add_audio_row(rel, g)
	_apply_filters()


func _add_audio_row(rel: String, group_name: String) -> void:
	var count: int = int(_monitor.get_count(rel))
	var played := count > 0
	var row := _row(_list)
	var dot := _label(row, "●" if played else "○", 12, COLOR_PLAYED if played else COLOR_UNPLAYED)
	dot.custom_minimum_size = Vector2(14, 0)
	var name_lbl := _label(row, rel.get_file(), 13, UITokens.TEXT_PRIMARY)
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.modulate.a = 1.0 if played else 0.65
	var count_lbl := _label(row, ("×%d" % count) if played else "", 13, UITokens.ACCENT_BRASS_GLOW)
	count_lbl.custom_minimum_size = Vector2(46, 0)
	count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var play_btn := _button(row, "▶", _preview_clip.bind(rel))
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
	if not _section_headers.has(group_name):
		return
	var entry: Dictionary = _section_headers[group_name]
	var total: int = int(entry["total"])
	var played_n := 0
	for rel: String in _rows.keys():
		if String(_rows[rel]["group"]) == group_name and int(_monitor.get_count(rel)) > 0:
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
		var c: int = int(_monitor.get_count(rel)) if _monitor != null else 0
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


func _preview_clip(rel: String) -> void:
	var full := AUDIO_ROOT + "/" + rel
	if not ResourceLoader.exists(full):
		return
	var stream := load(full) as AudioStream
	if stream == null:
		return
	_preview_player.stop()
	_preview_player.stream = stream
	_preview_player.bus = &"SFX" if AudioServer.get_bus_index(&"SFX") >= 0 else &"Master"
	_preview_player.play()


func _copy_report() -> void:
	if _monitor == null:
		return
	var text: String = String(_monitor.export_report_text(_selected_group))
	DisplayServer.clipboard_set(text)
	if _live_feed_label != null:
		_live_feed_label.text = "Copied report for [%s] to clipboard!" % _selected_group
		_live_feed_label.add_theme_color_override("font_color", UITokens.ACCENT_BRASS_GLOW)


func _build() -> void:
	var root := Control.new()
	root.theme = load("res://resources/ui/forest_return_theme.tres")
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_panel.offset_left = -WIDTH - 16.0
	_panel.offset_right = -16.0
	_panel.offset_top = 72.0
	_panel.offset_bottom = -90.0
	_panel.add_theme_stylebox_override("panel", UITokens.make_panel_style(Color(0.09, 0.10, 0.09, 0.95), UITokens.ACCENT_BRASS, 2, 6, 14, 10))
	root.add_child(_panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	_panel.add_child(col)

	var top := _row(col)
	var title := _label(top, "AUDIO MONITOR", 18, UITokens.ACCENT_LANTERN_GLOW)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(top, "Reset counts", func() -> void:
		if _monitor != null:
			_monitor.reset_counts())
	_button(top, "Copy report", _copy_report)
	_button(top, "Close  F4", toggle)

	_summary_label = _label(col, "Played: 0 / 0", 13, UITokens.ACCENT_BRASS_GLOW)
	_live_feed_label = _label(col, "Play the game to watch audios trigger live (F4 to toggle).", 12, UITokens.TEXT_SECONDARY)

	var filters := _row(col)
	_group_option = OptionButton.new()
	_group_option.focus_mode = Control.FOCUS_NONE
	_group_option.custom_minimum_size = Vector2(230, 0)
	_group_option.add_theme_font_size_override("font_size", 12)
	_group_option.item_selected.connect(func(idx: int) -> void:
		_selected_group = _group_option.get_item_text(idx)
		_apply_filters())
	filters.add_child(_group_option)

	for pair in [["all", "All"], ["played", "Played"], ["unplayed", "Unplayed"]]:
		var btn := _button(filters, pair[1], set_status_filter.bind(pair[0]))
		btn.toggle_mode = true
		btn.set_pressed_no_signal(pair[0] == "all")
		_status_buttons[pair[0]] = btn

	_search_input = LineEdit.new()
	_search_input.placeholder_text = "Filter clip..."
	_search_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search_input.add_theme_font_size_override("font_size", 12)
	_search_input.text_changed.connect(func(new_text: String) -> void:
		_search_query = new_text
		_apply_filters())
	filters.add_child(_search_input)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)

	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 2)
	scroll.add_child(_list)


func _row(to: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	to.add_child(row)
	return row


func _label(to: Control, text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	to.add_child(label)
	return label


func _button(to: Control, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 12)
	button.pressed.connect(action)
	to.add_child(button)
	return button
