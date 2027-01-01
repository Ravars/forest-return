class_name PressureScreen
extends CanvasLayer
## The valves of the Pressure Gauge. Each press opens one a level further, and after the last shuts it again.
## HubGaugeSpot opens it.

signal valve_turned(valve: StringName)
signal left

## Presses are ignored for this long after opening, so a swing still being mashed turns nothing.
const INPUT_GUARD := 0.35
const ROW_HEIGHT := 92.0

@onready var _panel: PanelContainer = $Root/Panel
@onready var _total: Label = $Root/Panel/Column/Header/Total
@onready var _rows: VBoxContainer = $Root/Panel/Column/Rows
@onready var _pay: Label = $Root/Panel/Column/Pay
@onready var _leave_button: Button = $Root/Panel/Column/Leave

var _guard: float = 0.0
var _forms: Array[StringName] = []
var _buttons: Array[Button] = [] # in the order of RunPressure.ORDER


func _ready() -> void:
	_leave_button.pressed.connect(_leave)
	for valve in RunPressure.ORDER:
		_add_row(valve)
	visible = false


func present(forms: Array[StringName], touch: bool) -> void:
	_forms = forms
	_leave_button.custom_minimum_size.y = RatTradeScreen.TOUCH_BUTTON_HEIGHT if touch else 60.0
	_guard = INPUT_GUARD
	visible = true
	refresh()
	_buttons[0].grab_focus()
	_panel.modulate.a = 0.0
	create_tween().tween_property(_panel, ^"modulate:a", 1.0, 0.2)


func refresh() -> void:
	_total.text = "Pressure %d" % RunPressure.total()
	for i in _buttons.size():
		var valve := RunPressure.ORDER[i]
		var info: Dictionary = RunPressure.INFO[valve]
		var level := RunPressure.level(valve)
		var button := _buttons[i]
		(button.get_node(^"Row/Words/About") as Label).text = info["about"][maxi(level - 1, 0)]
		var state := button.get_node(^"Row/State") as Label
		state.text = "Shut" if level == 0 else ("Open" if RunPressure.most(valve) == 1 else "Level %d of %d" % [level, RunPressure.most(valve)])
		state.add_theme_color_override(&"font_color", RunPressure.COLOR if level > 0 else UITokens.TEXT_DISABLED)
		var worth := button.get_node(^"Row/Worth") as Label
		worth.text = "+%d" % (maxi(level, 1) * int(info["worth"]))
		worth.add_theme_color_override(&"font_color", RunPressure.COLOR if level > 0 else UITokens.TEXT_DISABLED)
		button.modulate = Color.WHITE if level > 0 else Color(0.8, 0.78, 0.74)
		button.remove_theme_stylebox_override(&"normal")
		if level > 0:
			button.add_theme_stylebox_override(&"normal", button.get_theme_stylebox(&"hover"))
	var lines: Array[String] = ["+%d%% scrap in every run" % roundi(RunPressure.scrap_bonus() * 100.0)]
	for form in _forms:
		if form in PlayerForms.ORDER:
			lines.append("Winning with %s: %s" % [UITokens.as_name(PlayerForms.get_title(form).get_slice(" ·", 0)), _prize(form)])
	_pay.text = "\n".join(lines)


func _prize(form: StringName) -> String:
	var seeds := RunPressure.seeds_for(form)
	var best := HubGarden.best_pressure(form)
	return "%d seeds" % seeds if seeds > 0 else "more than %d pressure pays seeds" % best


func _add_row(valve: StringName) -> void:
	var info: Dictionary = RunPressure.INFO[valve]
	var button := Button.new()
	button.theme_type_variation = &"CardButton"
	button.custom_minimum_size.y = ROW_HEIGHT
	button.focus_entered.connect(func() -> void: UIAudioHelper.play(self, UIAudioHelper.SFX_HOVER, -6.0))
	button.pressed.connect(func() -> void:
		if _guard <= 0.0:
			valve_turned.emit(valve))
	_rows.add_child(button)
	_buttons.append(button)
	var row := HBoxContainer.new()
	row.name = "Row"
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 14)
	row.add_theme_constant_override(&"separation", 18)
	button.add_child(row)
	var icon := TextureRect.new()
	icon.texture = info["icon"]
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(54, 54)
	row.add_child(icon)
	var words := VBoxContainer.new()
	words.name = "Words"
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override(&"separation", 0)
	row.add_child(words)
	_label(words, "Title", &"BoldLabel", 25).text = UITokens.as_name(info["title"])
	_label(words, "About", &"MutedLabel", 20)
	_label(row, "State", &"BoldLabel", 22)
	var worth := _label(row, "Worth", &"NumberLabel", 30)
	worth.custom_minimum_size.x = 64.0
	worth.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for part: Control in [row, icon, words]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _label(parent: Control, node_name: String, style: StringName, font_size: int) -> Label:
	var label := Label.new()
	label.name = node_name
	label.theme_type_variation = style
	label.add_theme_font_size_override(&"font_size", font_size)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	left.emit()
