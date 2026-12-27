class_name StoryPanel
extends CanvasLayer
## Test panel for the story, in every gameplay scene. F3 opens it: what was counted, which beats were told,
## and what the others are waiting for.

## The film of a seed on its way to the Mother Tree. Nothing is unlocked by it.
signal film_requested(form: StringName)
## Emitted whenever a preset, Stage, Forget, or reset changes StoryState.
signal state_changed

const DevPresets := preload("res://scripts/story/story_dev_presets.gd")

var director: StoryDirector

var _panel: PanelContainer
var _facts: Label
var _list: VBoxContainer


func _ready() -> void:
	layer = 49
	var root := Control.new()
	root.theme = load("res://resources/ui/forest_return_theme.tres")
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	_panel.offset_left = 16.0
	_panel.offset_right = 776.0
	_panel.offset_top = 72.0
	_panel.offset_bottom = -150.0
	_panel.add_theme_stylebox_override("panel", UITokens.make_panel_style(Color(0.10, 0.11, 0.10, 0.95), UITokens.ACCENT_BRASS, 2, 6, 14, 10))
	root.add_child(_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	_panel.add_child(column)
	var top := HBoxContainer.new()
	column.add_child(top)
	_label(top, "STORY", 18, UITokens.ACCENT_LANTERN_GLOW).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(top, "Refresh", _fill)
	_button(top, "Trigger Hub", _trigger_hub)
	_button(top, "Before the rescue", func() -> void:
		IntroState.finish()
		StoryState.forget(IntroState.RESCUED)
		_notify_state_changed())
	_button(top, "Rescue done", func() -> void:
		IntroState.finish()
		IntroState.finish_rescue()
		_notify_state_changed())
	_button(top, "Forget everything", func() -> void:
		StoryState.reset()
		_notify_state_changed())
	_button(top, "Close  F3", toggle)
	var missions_box := HFlowContainer.new()
	missions_box.add_theme_constant_override("h_separation", 6)
	missions_box.add_theme_constant_override("v_separation", 4)
	column.add_child(missions_box)
	_label(missions_box, "Missions", 15, UITokens.ACCENT_LANTERN_GLOW)
	for preset: Dictionary in DevPresets.PRESETS:
		var preset_id: StringName = preset["id"]
		_button(missions_box, preset["label"], func() -> void:
			DevPresets.apply_preset(preset_id)
			_notify_state_changed())
	var films := HBoxContainer.new()
	column.add_child(films)
	_label(films, "Watch the seed of", 15, UITokens.TEXT_SECONDARY)
	for form: StringName in PlayerForms.ORDER:
		_button(films, UITokens.as_name(PlayerForms.INFO[form]["title"]), func() -> void:
			toggle()
			film_requested.emit(form))
	_facts = _label(column, "", 15, UITokens.TEXT_SECONDARY)
	_facts.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	_panel.visible = false


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_F3:
		toggle()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	_panel.visible = not _panel.visible
	if _panel.visible:
		_fill()


func _fill() -> void:
	var facts := StoryState.get_facts()
	var names := facts.keys()
	names.sort()
	_facts.text = "Nothing has happened yet." if names.is_empty() else "   ".join(names.map(func(key: String) -> String: return "%s %d" % [key, facts[key]]))
	for child in _list.get_children():
		child.queue_free()
	for beat in StoryCatalog.all():
		var row := HBoxContainer.new()
		_list.add_child(row)
		var told := StoryState.was_told(beat.id)
		_label(row, beat.id, 17, UITokens.ACCENT_VITAL_HP if told else UITokens.TEXT_PRIMARY).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_button(row, "Stage", func() -> void:
			DevPresets.stage_beat(beat)
			_notify_state_changed())
		_button(row, "Play", _play.bind(beat))
		if told:
			_button(row, "Forget", func() -> void:
				StoryState.forget(beat.id)
				_notify_state_changed())
		var missing := beat.what_is_missing()
		var moment := (StoryBeat.Moment.keys()[beat.moment] as String).to_lower().replace("_", " ")
		var about := _label(_list, "%s%s  ·  %s" % [moment, " " + beat.about if beat.about != "" else "", "READY" if missing.is_empty() else ", ".join(missing)], 14, UITokens.TEXT_SECONDARY)
		about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


## To read it. Whether it counts as told stays as it was.
func _play(beat: StoryBeat) -> void:
	if director.is_open:
		return
	var told := StoryState.was_told(beat.id)
	toggle()
	await director.play(beat, false)
	if not told:
		StoryState.forget(beat.id)


func _trigger_hub() -> void:
	if director == null or director.is_open:
		return
	toggle()
	director.on_hub_entered()


func _notify_state_changed() -> void:
	_fill()
	state_changed.emit()


func _label(to: Control, text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	to.add_child(label)
	return label


func _button(to: Control, text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 14)
	button.pressed.connect(action)
	to.add_child(button)
