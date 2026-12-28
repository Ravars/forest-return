extends VBoxContainer
## Visual "Powers" page for DevConsole (replaces F2 PowerTestPanel).
## Quick combat/run/hub actions + per-power Off/1/2/3/Try controls, all backed by console commands.

var console: Node = null
var _status: Label = null
var _list: VBoxContainer = null


func setup(p_console: Node) -> void:
	console = p_console
	add_theme_constant_override("separation", 6)

	var actions := HFlowContainer.new()
	actions.add_theme_constant_override("h_separation", 5)
	actions.add_theme_constant_override("v_separation", 4)
	add_child(actions)
	_btn(actions, "Build 5", "build 5")
	_btn(actions, "Clear Powers", "power none")
	_btn(actions, "+100 Scrap", "scrap 100")
	_btn(actions, "+10 Seeds", "seeds 10")
	_btn(actions, "Hideout", "door hideout")
	_btn(actions, "Garden", "door garden")
	_btn(actions, "God", "god")
	_btn(actions, "Heal", "heal")
	_btn(actions, "Calm", "calm")
	_btn(actions, "Keep", "keep")
	_btn(actions, "Win Room", "win")

	var forms_and_hub := HFlowContainer.new()
	forms_and_hub.add_theme_constant_override("h_separation", 5)
	forms_and_hub.add_theme_constant_override("v_separation", 4)
	add_child(forms_and_hub)
	for pair: Array in [["Sprout", "sprout"], ["Tank", "tank"], ["Stalker", "stalker"], ["Rose", "rose"]]:
		_btn(forms_and_hub, String(pair[0]), "form " + String(pair[1]))
	_btn(forms_and_hub, "Clear Area", "area next")
	_btn(forms_and_hub, "Plant All", "plant")
	_btn(forms_and_hub, "Grow +1", "grow 1")

	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 13)
	_status.add_theme_color_override("font_color", UITokens.ACCENT_LANTERN_GLOW)
	add_child(_status)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 3)
	scroll.add_child(_list)
	refresh()


func refresh() -> void:
	if _list == null or console == null:
		return
	for child in _list.get_children():
		child.queue_free()
	for pd in PowerCatalog.all():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		_list.add_child(row)
		var cur_lvl := RunPowers.level_of(0, pd.id)
		var lbl := Label.new()
		lbl.text = pd.title
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", UITokens.ACCENT_VITAL_HP if cur_lvl > 0 else UITokens.TEXT_PRIMARY)
		row.add_child(lbl)
		for lvl in range(4):
			var b := Button.new()
			b.text = "Off" if lvl == 0 else str(lvl)
			b.focus_mode = Control.FOCUS_NONE
			b.add_theme_font_size_override("font_size", 12)
			if lvl == cur_lvl:
				b.add_theme_color_override("font_color", UITokens.ACCENT_LANTERN_GLOW)
			var cmd := "power %s %d" % [String(pd.id), lvl]
			b.pressed.connect(func() -> void: _exec(cmd))
			row.add_child(b)
		_btn(row, "Try", "try " + String(pd.id))


func _btn(parent: Control, label: String, cmd: String) -> void:
	var b := Button.new()
	b.text = label
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 12)
	b.pressed.connect(func() -> void: _exec(cmd))
	parent.add_child(b)


func _exec(cmd: String) -> void:
	if console == null:
		return
	var res: Dictionary = console.run_line(cmd)
	if _status != null:
		_status.text = String(res.get("text", "")).split("\n")[0]
	refresh()
