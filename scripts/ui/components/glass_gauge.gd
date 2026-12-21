class_name GlassGauge
extends Control
## Pressed glass bio-fluid gauge with smooth damage-ghost trail, specular sheen,
## optional low-HP danger shift, and vertical phase threshold ticks (e.g. 50% VACUUM).

@export var max_value: float = 100.0:
	set(v):
		max_value = maxf(v, 1.0)
		_refresh()
@export var current_value: float = 100.0:
	set(v):
		var clamped := clampf(v, 0.0, max_value)
		var dropped := clamped < current_value
		current_value = clamped
		if not dropped:
			_ghost_value = clamped
		else:
			_ghost_hold_timer = 0.28
		_refresh()
@export var fill_color: Color = UITokens.ACCENT_VITAL_HP:
	set(v):
		fill_color = v
		_refresh()
@export var danger_color: Color = UITokens.ACCENT_DANGER_HP
@export var low_ratio_threshold: float = 0.30
@export var enable_low_danger_shift: bool = true
@export var label_text: String = ""
@export var show_numeric_text: bool = true
@export var phase_ticks: Array[float] = []
@export var phase_tick_labels: Array[String] = []
@export var left_cap_text: String = ""

@onready var _outer_frame: Panel = $OuterFrame
@onready var _ghost_bar: ProgressBar = $OuterFrame/GhostBar
@onready var _fill_bar: ProgressBar = $OuterFrame/FillBar
@onready var _readout_label: Label = $OuterFrame/ReadoutLabel
@onready var _tick_layer: Control = $OuterFrame/TickLayer
@onready var _cap_label: Label = $OuterFrame/LeftCap

var _ghost_value: float = 100.0
var _ghost_hold_timer: float = 0.0


func _ready() -> void:
	_ghost_value = current_value
	_refresh()


func _process(delta: float) -> void:
	if _ghost_value <= current_value:
		return
	if _ghost_hold_timer > 0.0:
		_ghost_hold_timer -= delta
		return
	_ghost_value = move_toward(_ghost_value, current_value, max_value * 0.65 * delta)
	if is_instance_valid(_ghost_bar):
		_ghost_bar.value = _ghost_value


func set_values(p_current: float, p_max: float) -> void:
	max_value = maxf(p_max, 1.0)
	current_value = p_current


func _refresh() -> void:
	if not is_node_ready():
		return

	var ratio := current_value / max_value if max_value > 0.0 else 0.0
	var in_danger := enable_low_danger_shift and ratio <= low_ratio_threshold and ratio > 0.0
	var active_color := danger_color if in_danger else fill_color

	_outer_frame.add_theme_stylebox_override(
		"panel",
		UITokens.make_panel_style(
			UITokens.SURFACE_OBSIDIAN,
			danger_color if in_danger else UITokens.INK_OUTLINE,
			3 if in_danger else 2,
			3, 0, 0
		)
	)

	_ghost_bar.max_value = max_value
	_ghost_bar.value = _ghost_value
	_ghost_bar.add_theme_stylebox_override("background", StyleBoxEmpty.new())
	_ghost_bar.add_theme_stylebox_override("fill", UITokens.make_bar_style(Color(1.0, 0.92, 0.85, 0.45), Color.TRANSPARENT, 0, 1))

	_fill_bar.max_value = max_value
	_fill_bar.value = current_value
	_fill_bar.add_theme_stylebox_override("background", StyleBoxEmpty.new())
	_fill_bar.add_theme_stylebox_override("fill", UITokens.make_bar_style(active_color, Color.TRANSPARENT, 0, 1))

	if show_numeric_text:
		_readout_label.text = "%d / %d" % [int(round(current_value)), int(round(max_value))]
		_readout_label.visible = true
	elif label_text != "":
		_readout_label.text = label_text
		_readout_label.visible = true
	else:
		_readout_label.visible = false

	_cap_label.visible = left_cap_text != ""
	_cap_label.text = left_cap_text

	_rebuild_ticks()


func _rebuild_ticks() -> void:
	for child in _tick_layer.get_children():
		child.queue_free()
	for i in phase_ticks.size():
		var tick_ratio := clampf(phase_ticks[i], 0.0, 1.0)
		var line := ColorRect.new()
		line.color = UITokens.TEXT_PRIMARY
		line.anchor_left = tick_ratio
		line.anchor_right = tick_ratio
		line.anchor_top = 0.0
		line.anchor_bottom = 1.0
		line.offset_left = -1.5
		line.offset_right = 1.5
		_tick_layer.add_child(line)

		if i < phase_tick_labels.size() and phase_tick_labels[i] != "":
			var lbl := Label.new()
			lbl.text = phase_tick_labels[i]
			lbl.add_theme_font_size_override("font_size", 11)
			lbl.add_theme_color_override("font_color", UITokens.TEXT_SECONDARY)
			lbl.anchor_left = tick_ratio
			lbl.anchor_right = tick_ratio
			lbl.anchor_top = 1.0
			lbl.anchor_bottom = 1.0
			lbl.offset_left = -36
			lbl.offset_right = 36
			lbl.offset_top = 4
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_tick_layer.add_child(lbl)
