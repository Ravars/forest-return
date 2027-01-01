class_name WeaponRootsScreen
extends CanvasLayer
## Three cards: the weapon this form was born with and its two other roots, each with what the two attacks do. One that
## is not earned yet says what to do for it. HubRootSpot opens it.

## The WeaponRoots id, empty for the first card, or null to leave.
signal root_picked(pick: Variant)

## Presses are ignored for this long after opening, so a swing still being mashed picks nothing.
const INPUT_GUARD := 0.35
const COLOR_WORN := Color("#B8FF9E")
const COLOR_ASLEEP := Color(0.10, 0.12, 0.10)
const PICTURE := 176.0

@onready var _panel: PanelContainer = $Root/Panel
@onready var _heading: Label = $Root/Panel/Column/Header/Heading
@onready var _cards: HBoxContainer = $Root/Panel/Column/Cards
@onready var _leave_button: Button = $Root/Panel/Column/Leave

var _player_index: int = 0
var _form: StringName = &""
var _guard: float = 0.0
var _buttons: Array[Button] = []


func _ready() -> void:
	_leave_button.pressed.connect(_leave)
	visible = false


func present(player_index: int, form: StringName, coop: bool, touch: bool) -> void:
	_player_index = player_index
	_form = form
	_heading.text = "Weapon Roots  ·  %s" % UITokens.as_name(PlayerForms.INFO[form]["title"]) + ("  ·  Player %d" % (player_index + 1) if coop else "")
	_leave_button.custom_minimum_size.y = RatTradeScreen.TOUCH_BUTTON_HEIGHT if touch else 60.0
	_guard = INPUT_GUARD
	for button in _buttons:
		button.queue_free()
	_buttons.clear()
	for root in _ids():
		var button := _card(root)
		button.pressed.connect(_on_card_pressed.bind(root))
		_cards.add_child(button)
		_buttons.append(button)
	visible = true
	refresh()
	_buttons[_ids().find(WeaponRoots.worn(_player_index, _form))].grab_focus()
	_panel.modulate.a = 0.0
	create_tween().tween_property(_panel, ^"modulate:a", 1.0, 0.2)


func refresh() -> void:
	var worn := WeaponRoots.worn(_player_index, _form)
	for i in _buttons.size():
		var root := _ids()[i]
		var button := _buttons[i]
		var is_worn := root == worn
		var is_open := root == &"" or WeaponRoots.is_open(root)
		(button.get_node(^"Column/Title") as Label).add_theme_color_override(&"font_color", COLOR_WORN if is_worn else UITokens.TEXT_PRIMARY)
		(button.get_node(^"Column/State") as Label).text = "IN YOUR HANDS" if is_worn else ("PRESS TO GROW" if is_open else "NOT EARNED YET")
		(button.get_node(^"Column/State") as Label).add_theme_color_override(&"font_color", COLOR_WORN if is_worn else UITokens.TEXT_SECONDARY)
		(button.get_node(^"Column/Picture") as TextureRect).modulate = Color.WHITE if is_open else COLOR_ASLEEP
		button.remove_theme_stylebox_override(&"normal")
		if is_worn:
			button.add_theme_stylebox_override(&"normal", button.get_theme_stylebox(&"hover"))


func _ids() -> Array[StringName]:
	var ids: Array[StringName] = [&""]
	ids.append_array(WeaponRoots.ORDER[_form])
	return ids


func _card(root: StringName) -> Button:
	var info := WeaponRoots.info(_form, root)
	var button := Button.new()
	button.theme_type_variation = &"CardButton"
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.size_flags_vertical = Control.SIZE_EXPAND_FILL
	button.focus_entered.connect(func() -> void: UIAudioHelper.play(self, UIAudioHelper.SFX_HOVER, -6.0))
	var column := VBoxContainer.new()
	column.name = "Column"
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 22)
	column.add_theme_constant_override(&"separation", 8)
	button.add_child(column)
	var picture := TextureRect.new()
	picture.name = "Picture"
	picture.texture = info["icon"]
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size.y = PICTURE
	column.add_child(picture)
	var title := _label(column, UITokens.as_name(info["title"]), &"NameLabel")
	title.name = "Title"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var state := _label(column, "", &"MicroLabel")
	state.name = "State"
	state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label(column, "Attack", &"BoldLabel")
	_label(column, info["light"], &"MutedLabel")
	_label(column, "Heavy attack", &"BoldLabel")
	_label(column, info["heavy"], &"MutedLabel")
	if root != &"" and not WeaponRoots.is_open(root):
		var gap := Control.new()
		gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
		column.add_child(gap)
		_label(column, "To earn it  ·  %d / %d" % [WeaponRoots.progress(root), info["goal"]], &"BoldLabel").add_theme_color_override(&"font_color", UITokens.ACCENT_SEED)
		_label(column, info["feat"], &"BodyLabel")
	for part in [column] + column.get_children():
		(part as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	return button


func _label(parent: Control, text: String, style: StringName) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = style
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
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
	root_picked.emit(null)


func _on_card_pressed(root: StringName) -> void:
	if _guard <= 0.0:
		root_picked.emit(root)
