extends VBoxContainer
## Visual "Story" page for DevConsole (replaces F3 StoryPanel).
## Displays live facts, seed film buttons, and every StoryBeat with Stage / Play / Forget buttons.

var console: Node = null
var _status: Label = null
var _facts: Label = null
var _list: VBoxContainer = null


func setup(p_console: Node) -> void:
	console = p_console
	add_theme_constant_override("separation", 6)

	var top := HFlowContainer.new()
	top.add_theme_constant_override("h_separation", 6)
	top.add_theme_constant_override("v_separation", 4)
	add_child(top)
	_btn(top, "Trigger Hub", "arrive")
	_btn(top, "Refresh", "")
	_btn(top, "Reset Story", "reset story")
	var film_lbl := Label.new()
	film_lbl.text = "Seed film:"
	film_lbl.add_theme_font_size_override("font_size", 13)
	film_lbl.add_theme_color_override("font_color", UITokens.TEXT_SECONDARY)
	top.add_child(film_lbl)
	for f: String in ["tank", "stalker", "rose"]:
		_btn(top, f.capitalize(), "film " + f)

	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 13)
	_status.add_theme_color_override("font_color", UITokens.ACCENT_LANTERN_GLOW)
	add_child(_status)

	_facts = Label.new()
	_facts.add_theme_font_size_override("font_size", 13)
	_facts.add_theme_color_override("font_color", UITokens.TEXT_SECONDARY)
	_facts.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_facts)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 4)
	scroll.add_child(_list)
	refresh()


func refresh() -> void:
	if _list == null or console == null:
		return
	var facts := StoryState.get_facts()
	var keys := facts.keys()
	keys.sort()
	_facts.text = "No facts recorded." if keys.is_empty() else "  ·  ".join(keys.map(func(k: String) -> String: return "%s %d" % [k, int(facts[k])]))

	for child in _list.get_children():
		child.queue_free()
	for beat in StoryCatalog.all():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		_list.add_child(row)
		var told := StoryState.was_told(beat.id)
		var missing := beat.what_is_missing()
		var id_lbl := Label.new()
		id_lbl.text = String(beat.id)
		id_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		id_lbl.add_theme_font_size_override("font_size", 14)
		id_lbl.add_theme_color_override("font_color", UITokens.ACCENT_VITAL_HP if told else (UITokens.ACCENT_LANTERN_GLOW if missing.is_empty() else UITokens.TEXT_PRIMARY))
		row.add_child(id_lbl)
		_btn(row, "Stage", "beat stage " + String(beat.id))
		_btn(row, "Play", "beat play " + String(beat.id))
		if told:
			_btn(row, "Forget", "beat forget " + String(beat.id))
		var info := Label.new()
		var moment := (StoryBeat.Moment.keys()[beat.moment] as String).to_lower().replace("_", " ")
		info.text = "%s%s  ·  %s" % [moment, " " + beat.about if beat.about != "" else "", "READY" if missing.is_empty() else ", ".join(missing)]
		info.add_theme_font_size_override("font_size", 12)
		info.add_theme_color_override("font_color", UITokens.TEXT_SECONDARY)
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_list.add_child(info)


func _btn(parent: Control, label: String, cmd: String) -> void:
	var b := Button.new()
	b.text = label
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 13)
	b.pressed.connect(func() -> void:
		if cmd.is_empty():
			refresh()
			return
		var res: Dictionary = console.run_line(cmd)
		if _status != null:
			_status.text = String(res.get("text", "")).split("\n")[0]
		refresh())
	parent.add_child(b)
