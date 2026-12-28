extends VBoxContainer
## Visual "Audio" page for DevConsole (replaces F4 AudioAuditPanel).
## Shows live AudioMonitor coverage, filter buttons (All / Played / Unplayed), and clip Preview buttons.

var console: Node = null
var _summary: Label = null
var _list: VBoxContainer = null
var _filter: String = "all" # "all" | "played" | "unplayed"


func setup(p_console: Node) -> void:
	console = p_console
	add_theme_constant_override("separation", 6)

	var top := HFlowContainer.new()
	top.add_theme_constant_override("h_separation", 6)
	top.add_theme_constant_override("v_separation", 4)
	add_child(top)
	_action_btn(top, "Refresh", func() -> void: refresh())
	_action_btn(top, "Stop", func() -> void: console.run_line("audio stop"))
	_action_btn(top, "Reset", func() -> void:
		console.run_line("audio reset")
		refresh())
	_action_btn(top, "All", func() -> void:
		_filter = "all"
		refresh())
	_action_btn(top, "Played", func() -> void:
		_filter = "played"
		refresh())
	_action_btn(top, "Unplayed", func() -> void:
		_filter = "unplayed"
		refresh())

	_summary = Label.new()
	_summary.add_theme_font_size_override("font_size", 13)
	_summary.add_theme_color_override("font_color", UITokens.ACCENT_LANTERN_GLOW)
	add_child(_summary)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 2)
	scroll.add_child(_list)
	refresh()


func refresh() -> void:
	if _list == null or console == null or console.get_tree() == null:
		return
	var mon: Node = console.get_tree().root.get_node_or_null("AudioMonitor")
	if mon == null:
		_summary.text = "AudioMonitor autoload not available."
		return
	var played: int = int(mon.call(&"get_played_unique_count"))
	var total: int = int(mon.call(&"get_catalog_count"))
	var plays: int = int(mon.call(&"get_total_plays"))
	_summary.text = "AudioMonitor [%s]: %d / %d unique clips played (%d total plays)" % [_filter, played, total, plays]

	for child in _list.get_children():
		child.queue_free()
	var catalog: Array = mon.get(&"catalog") if &"catalog" in mon else []
	var shown := 0
	for raw_rel in catalog:
		var rel := String(raw_rel)
		var count: int = int(mon.call(&"get_count", rel))
		if _filter == "played" and count == 0:
			continue
		if _filter == "unplayed" and count > 0:
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		_list.add_child(row)
		var cnt := Label.new()
		cnt.text = "%3dx" % count
		cnt.add_theme_font_size_override("font_size", 12)
		cnt.add_theme_color_override("font_color", UITokens.ACCENT_VITAL_HP if count > 0 else UITokens.TEXT_SECONDARY)
		row.add_child(cnt)
		var lbl := Label.new()
		lbl.text = rel
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", UITokens.TEXT_PRIMARY if count > 0 else UITokens.TEXT_SECONDARY)
		row.add_child(lbl)
		_action_btn(row, "Play", func() -> void: console.run_line("audio play " + rel))
		shown += 1
		if shown >= 80:
			var more := Label.new()
			more.text = "... showing first 80 matching clips (use Console 'audio missing <group>' for specific groups)"
			more.add_theme_font_size_override("font_size", 12)
			more.add_theme_color_override("font_color", UITokens.TEXT_SECONDARY)
			_list.add_child(more)
			break


func _action_btn(parent: Control, label: String, action: Callable) -> void:
	var b := Button.new()
	b.text = label
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 12)
	b.pressed.connect(action)
	parent.add_child(b)
