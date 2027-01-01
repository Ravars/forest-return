class_name TreeRingsScreen
extends CanvasLayer
## The Mother Tree's rings, one row each: what it costs or needs, and its two sides. HubRingSpot opens it.

## {"ring": StringName, "side": int}, or empty to leave.
signal side_picked(pick: Dictionary)

## Presses are ignored for this long after opening, so a swing still being mashed grows nothing.
const INPUT_GUARD := 0.35
const SIDE_HEIGHT := 112.0
const COLOR_WORN := Color("#B8FF9E")

@onready var _panel: PanelContainer = $Root/Panel
@onready var _heading: Label = $Root/Panel/Column/Header/Heading
@onready var _seeds: Label = $Root/Panel/Column/Header/Seeds
@onready var _rows: VBoxContainer = $Root/Panel/Column/Rows
@onready var _grove: Label = $Root/Panel/Column/Grove
@onready var _leave_button: Button = $Root/Panel/Column/Leave

var _player_index: int = 0
var _guard: float = 0.0
var _sides: Array[Button] = [] # two for every ring, in the order of TreeRings.ORDER
var _notes: Array[Label] = []
var _seed_icons: Array[TextureRect] = []


func _ready() -> void:
	_leave_button.pressed.connect(_leave)
	for ring in TreeRings.ORDER:
		_add_row(ring)
	visible = false


func present(player_index: int, coop: bool, touch: bool) -> void:
	_player_index = player_index
	_heading.text = "Her Rings" + ("  ·  Player %d" % (player_index + 1) if coop else "")
	_leave_button.custom_minimum_size.y = RatTradeScreen.TOUCH_BUTTON_HEIGHT if touch else 60.0
	_guard = INPUT_GUARD
	visible = true
	refresh()
	_sides[0].grab_focus()
	_panel.modulate.a = 0.0
	create_tween().tween_property(_panel, ^"modulate:a", 1.0, 0.2)


func refresh() -> void:
	_seeds.text = str(HubGarden.seeds)
	_grove.text = Grove.describe()
	for i in TreeRings.ORDER.size():
		var ring := TreeRings.ORDER[i]
		var info: Dictionary = TreeRings.INFO[ring]
		var worn := HubGarden.ring_side(ring, _player_index)
		var is_open := TreeRings.is_open(ring)
		var affordable := worn >= 0 or TreeRings.can_grow(ring)
		_seed_icons[i].visible = worn < 0 and is_open
		if worn >= 0:
			_notes[i].text = "Grown"
		elif is_open:
			_notes[i].text = str(info["price"])
		else:
			_notes[i].text = TreeRings.STAGE_WORDS[info["stage"]]
		_notes[i].add_theme_font_size_override(&"font_size", 28 if worn < 0 and is_open else 19)
		_notes[i].add_theme_color_override(&"font_color", COLOR_WORN if worn >= 0 else (UITokens.ACCENT_SEED if affordable else UITokens.TEXT_SECONDARY))
		for side in 2:
			var button := _sides[i * 2 + side]
			var is_worn := worn == side
			button.modulate = Color.WHITE if is_worn else (Color(0.82, 0.8, 0.76) if affordable else Color(0.52, 0.51, 0.48))
			(button.get_node(^"Row/Words/Title") as Label).add_theme_color_override(&"font_color", COLOR_WORN if is_worn else UITokens.TEXT_PRIMARY)
			(button.get_node(^"Row/Worn") as Label).visible = is_worn
			button.remove_theme_stylebox_override(&"normal")
			if is_worn:
				button.add_theme_stylebox_override(&"normal", button.get_theme_stylebox(&"hover"))


func _add_row(ring: StringName) -> void:
	var info: Dictionary = TreeRings.INFO[ring]
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 16)
	_rows.add_child(row)
	var about := VBoxContainer.new()
	about.custom_minimum_size.x = 190.0
	about.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(about)
	about.add_child(_label(UITokens.as_name(info["title"]), &"NameLabel"))
	var state := HBoxContainer.new()
	state.add_theme_constant_override(&"separation", 8)
	about.add_child(state)
	var icon := TextureRect.new()
	icon.texture = preload("res://assets/ui/icon_seed.svg")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(30, 30)
	state.add_child(icon)
	_seed_icons.append(icon)
	var note := _label("", &"BoldLabel")
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	state.add_child(note)
	_notes.append(note)
	for side in 2:
		var button := _side_button(info["sides"][side])
		button.pressed.connect(_on_side_pressed.bind(ring, side))
		row.add_child(button)
		_sides.append(button)


func _side_button(side: Dictionary) -> Button:
	var button := Button.new()
	button.theme_type_variation = &"CardButton"
	button.custom_minimum_size = Vector2(0.0, SIDE_HEIGHT)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_entered.connect(func() -> void: UIAudioHelper.play(self, UIAudioHelper.SFX_HOVER, -6.0))
	var row := HBoxContainer.new()
	row.name = "Row"
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 14)
	row.add_theme_constant_override(&"separation", 14)
	button.add_child(row)
	var icon := TextureRect.new()
	icon.texture = side["icon"]
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(58, 58)
	row.add_child(icon)
	var words := VBoxContainer.new()
	words.name = "Words"
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override(&"separation", 0)
	row.add_child(words)
	var title := _label(UITokens.as_name(side["title"]), &"BoldLabel")
	title.name = "Title"
	title.add_theme_font_size_override(&"font_size", 25)
	words.add_child(title)
	var about := _label(side["about"], &"MutedLabel")
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(about)
	var worn := _label("WORN", &"MicroLabel")
	worn.name = "Worn"
	worn.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	worn.add_theme_color_override(&"font_color", COLOR_WORN)
	row.add_child(worn)
	for part: Control in [row, icon, words, title, about, worn]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return button


func _label(text: String, style: StringName) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = style
	return label


func _process(delta: float) -> void:
	_guard = maxf(_guard - delta, 0.0)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_leave()


func _leave() -> void:
	if _guard > 0.0:
		return
	UIAudioHelper.play(self, UIAudioHelper.SFX_BACK, -3.0)
	side_picked.emit({})


func _on_side_pressed(ring: StringName, side: int) -> void:
	if _guard <= 0.0:
		side_picked.emit({"ring": ring, "side": side})
