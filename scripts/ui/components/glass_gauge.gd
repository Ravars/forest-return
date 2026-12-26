class_name GlassGauge
extends Control
## A glass tube of sap: player and boss health. Lost health lingers as a pale trail, and low health
## boils red. `phase_ticks` marks where a boss changes, from 0 to 1.

@export var max_value: float = 100.0:
	set(v):
		max_value = maxf(v, 1.0)
		_refresh()
@export var current_value: float = 100.0:
	set(v):
		var clamped := clampf(v, 0.0, max_value)
		if clamped < current_value and trail:
			_ghost_hold = 0.35
			_flash = 1.0
			set_process(true)
		else:
			_ghost = clamped
		current_value = clamped
		_refresh()
@export var fill_color: Color = UITokens.ACCENT_VITAL_HP:
	set(v):
		fill_color = v
		_refresh()
@export var danger_color: Color = UITokens.ACCENT_DANGER_HP
@export var low_ratio_threshold: float = 0.30
@export var enable_low_danger_shift: bool = true
## Show what was just lost. Off for progress bars.
@export var trail: bool = true
@export var show_numeric_text: bool = true:
	set(v):
		show_numeric_text = v
		_refresh()
@export var phase_ticks: Array[float] = []:
	set(v):
		phase_ticks = v
		_rebuild_ticks()
@export var phase_tick_labels: Array[String] = []:
	set(v):
		phase_tick_labels = v
		_rebuild_ticks()

@onready var _tube: ColorRect = $Tube
@onready var _tick_layer: Control = $TickLayer
@onready var _readout: Label = $Readout

var _material: ShaderMaterial = null
var _ghost: float = 100.0
var _ghost_hold: float = 0.0
var _flash: float = 0.0


func _ready() -> void:
	_material = _tube.material.duplicate() as ShaderMaterial
	_tube.material = _material
	_ghost = current_value
	set_process(false)
	resized.connect(_refresh)
	_rebuild_ticks()
	_refresh()


func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash = maxf(_flash - delta * 5.0, 0.0)
		_material.set_shader_parameter(&"flash", _flash)
	if _ghost <= current_value:
		if _flash <= 0.0:
			set_process(false)
		return
	if _ghost_hold > 0.0:
		_ghost_hold -= delta
		return
	_ghost = move_toward(_ghost, current_value, max_value * 0.65 * delta)
	_material.set_shader_parameter(&"ghost", _ghost / max_value)


func set_values(p_current: float, p_max: float) -> void:
	max_value = p_max
	current_value = p_current


func is_in_danger() -> bool:
	return enable_low_danger_shift and current_value > 0.0 and current_value / max_value <= low_ratio_threshold


func _refresh() -> void:
	if _material == null:
		return
	var danger := is_in_danger()
	_material.set_shader_parameter(&"size", _tube.size)
	_material.set_shader_parameter(&"level", current_value / max_value)
	_material.set_shader_parameter(&"ghost", maxf(_ghost, current_value) / max_value)
	_material.set_shader_parameter(&"sap", danger_color if danger else fill_color)
	_material.set_shader_parameter(&"alarm", 1.0 if danger else 0.0)
	_readout.visible = show_numeric_text
	_readout.text = "%d / %d" % [ceili(current_value), roundi(max_value)]


func _rebuild_ticks() -> void:
	if not is_node_ready():
		return
	for child in _tick_layer.get_children():
		child.queue_free()
	for i in phase_ticks.size():
		var at := clampf(phase_ticks[i], 0.0, 1.0)
		var notch := Panel.new()
		notch.add_theme_stylebox_override("panel", UITokens.make_bar_style(UITokens.TEXT_PRIMARY, UITokens.INK_OUTLINE, 2, 3))
		notch.anchor_left = at
		notch.anchor_right = at
		notch.anchor_bottom = 1.0
		notch.offset_left = -4.0
		notch.offset_right = 4.0
		notch.offset_top = -3.0
		notch.offset_bottom = 3.0
		_tick_layer.add_child(notch)
