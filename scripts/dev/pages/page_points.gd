extends VBoxContainer
## Visual "Points" page for DevConsole (also the default mobile entry page).
## Every button executes a standard console command via console.run_line().

const DevPoints := preload("res://scripts/dev/dev_points.gd")

var console: Node = null
var _status: Label = null
var _list: VBoxContainer = null


func setup(p_console: Node) -> void:
	console = p_console
	add_theme_constant_override("separation", 6)

	var top := HFlowContainer.new()
	top.add_theme_constant_override("h_separation", 6)
	top.add_theme_constant_override("v_separation", 4)
	add_child(top)
	_btn(top, "Next Point", "point next")
	_btn(top, "Sandbox On", "sandbox on")
	_btn(top, "Sandbox Off", "sandbox off")
	_btn(top, "Undo", "undo")
	_btn(top, "Missions", "missions")
	_btn(top, "Where", "where")

	var places := HFlowContainer.new()
	places.add_theme_constant_override("h_separation", 5)
	places.add_theme_constant_override("v_separation", 4)
	add_child(places)
	var pl_lbl := Label.new()
	pl_lbl.text = "Go to:"
	pl_lbl.add_theme_font_size_override("font_size", 13)
	pl_lbl.add_theme_color_override("font_color", UITokens.TEXT_SECONDARY)
	places.add_child(pl_lbl)
	for pair: Array in [
		["Hub", "hub"], ["F1", "f1"], ["F2", "f2"], ["F3", "f3"], ["F4", "f4"],
		["B1", "b1"], ["B2", "b2"], ["B3", "b3"], ["B4", "b4"], ["Menu", "menu"],
		["Intro", "intro"], ["Rescue", "rescue"], ["Enemy Arena", "arena.enemy"],
		["Power Arena", "arena.power"], ["Audio Lab", "lab.audio"],
	]:
		_btn(places, String(pair[0]), "goto " + String(pair[1]))

	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 13)
	_status.add_theme_color_override("font_color", UITokens.ACCENT_LANTERN_GLOW)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_status)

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
	for child in _list.get_children():
		child.queue_free()
	var active: StringName = console.sandbox.active_point
	for p: StringName in DevPoints.ORDER:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_list.add_child(row)
		var is_cur := p == active
		var b := Button.new()
		b.text = ("▸ " if is_cur else "") + String(p)
		b.custom_minimum_size = Vector2(180, 0)
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 14)
		if is_cur:
			b.add_theme_color_override("font_color", UITokens.ACCENT_VITAL_HP)
		b.pressed.connect(func() -> void: _exec("point " + String(p)))
		row.add_child(b)
		var desc := Label.new()
		desc.text = String(DevPoints.POINTS[p].get("about", ""))
		desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		desc.add_theme_font_size_override("font_size", 13)
		desc.add_theme_color_override("font_color", UITokens.TEXT_SECONDARY)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(desc)


func _btn(parent: Control, label: String, cmd: String) -> void:
	var b := Button.new()
	b.text = label
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 13)
	b.pressed.connect(func() -> void: _exec(cmd))
	parent.add_child(b)


func _exec(cmd: String) -> void:
	if console == null:
		return
	var res: Dictionary = console.run_line(cmd)
	if _status != null:
		_status.text = String(res.get("text", "")).split("\n")[0]
	refresh()
