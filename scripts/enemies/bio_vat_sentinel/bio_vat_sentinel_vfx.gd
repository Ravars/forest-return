class_name BioVatSentinelVfx
extends Node3D
## Every visual effect of The Bio-Vat Sentinel; holds no gameplay.

const COLOR_WATER := Color("#66FFCC")
const COLOR_GLASS := Color("#C8FFEC")
const COLOR_ARC := Color("#40C4FF")
const COLOR_STEAM := Color(0.86, 0.95, 0.92, 0.6)

var sentinel: BioVatSentinelEnemy
var painter := LightPainter.new()
var fan := SweepFan.new()
var _parts: Dictionary = {}
var _eye: Array[StandardMaterial3D] = []
var _state: StringName = &""
var _clock: float = 0.0
var _next_puff: float = 0.0
var _next_spark: float = 0.0


func setup(p_sentinel: BioVatSentinelEnemy) -> void:
	sentinel = p_sentinel
	for id: String in ["Vat_Water", "Vat_Glass", "Vat_Broken"]:
		_parts[id] = sentinel.model_root.find_child(id, true, false)
	(_parts["Vat_Broken"] as Node3D).visible = false
	var eye := sentinel.model_root.find_child("Vat_Eye", true, false) as MeshInstance3D
	for i in eye.get_surface_override_material_count():
		var own := eye.get_active_material(i).duplicate() as StandardMaterial3D
		eye.set_surface_override_material(i, own)
		_eye.append(own)
	add_child(painter)
	add_child(fan)
	sentinel.combat_vfx_event.connect(_on_vfx_event)
	sentinel.state_machine.state_changed.connect(func(_from: StringName, to: StringName) -> void: _state = to)


func show_charge(progress: float, locked: bool) -> void:
	var color := LightPainter.COLOR_HOT if locked else LightPainter.COLOR_WARN
	var eye := sentinel.global_position + Vector3(0.0, BioVatSentinelEnemy.EYE_HEIGHT, 0.0)
	fan.show_fan(sentinel, eye, sentinel.movement.get_forward(), sentinel.get_sweep_yaw(0.0), sentinel.get_sweep_yaw(1.0), sentinel.sentinel_data.beam_range, progress, 1.0 if locked else 0.0, color)
	# A thin line rests on the edge where the beam will begin, split pieces included.
	painter.paint(sentinel.trace_beam(sentinel.get_sweep_yaw(0.0) if locked else 0.0), sentinel.global_position.y, color, sentinel.sentinel_data.beam_half_width, progress, 0.0)


func show_beam(stretches: Array[GlassLight.Stretch], t: float) -> void:
	painter.paint(stretches, sentinel.global_position.y, LightPainter.COLOR_HOT, sentinel.sentinel_data.beam_half_width, 1.0, 1.0)
	fan.set_head(t)
	if _clock < _next_spark:
		return
	_next_spark = _clock + 0.045
	var host := sentinel.get_parent()
	for stretch in stretches:
		var color := LightPainter.COLOR_GOLD if stretch.is_players else LightPainter.COLOR_HOT
		if stretch.splitter != null:
			CentipedeFx.burst(host, stretch.get_end() + Vector3(0.0, 0.3, 0.0), CentipedeFx.STAR, color, 1, 0.01, 0.12, 1.2, 0.0)
			continue
		CentipedeFx.burst(host, stretch.get_end(), CentipedeFx.SPARK, color, 3, 5.0, 0.28, 0.18, 9.0, -stretch.direction, 60.0)
		_scorch(stretch)


func hide_all() -> void:
	painter.clear()
	fan.clear()


func show_broken() -> void:
	(_parts["Vat_Water"] as Node3D).visible = false
	(_parts["Vat_Glass"] as Node3D).visible = false
	(_parts["Vat_Broken"] as Node3D).visible = true
	var host := sentinel.get_parent()
	var at := sentinel.global_position + Vector3(0.0, 1.6, 0.0)
	CentipedeFx.burst(host, at, CentipedeFx.SHARD, COLOR_GLASS, 26, 7.0, 0.9, 0.28, 14.0)
	CentipedeFx.burst(host, at, CentipedeFx.DROP, COLOR_WATER, 30, 7.0, 0.9, 0.3, 14.0)
	CentipedeFx.column(host, sentinel.global_position, 1.1, 1.8, 2.6, COLOR_WATER, 0.0, 0.4)


func _process(delta: float) -> void:
	if sentinel == null:
		return
	_clock += delta
	var glow := 1.4
	var color := LightPainter.COLOR_HOT
	match _state:
		&"Laser_Charge":
			glow = 3.4 if fmod(_clock, 0.12) < 0.06 else 1.6
		&"Laser_Sweep":
			glow = 4.5
		&"Laser_Cooldown":
			glow = 0.4
		&"Vat_Break":
			glow = 1.6 if fmod(_clock, 0.31) < 0.05 else 0.1
			color = COLOR_ARC
		&"Death":
			glow = 0.0
	for mat in _eye:
		mat.emission = mat.emission.lerp(color, clampf(delta * 16.0, 0.0, 1.0))
		mat.emission_energy_multiplier = lerpf(mat.emission_energy_multiplier, glow, clampf(delta * 16.0, 0.0, 1.0))
	if _clock < _next_puff:
		return
	var host := sentinel.get_parent()
	var top := sentinel.global_position + Vector3(0.0, 1.9, 0.0)
	if _state == &"Laser_Cooldown":
		_next_puff = _clock + 0.12
		CentipedeFx.burst(host, top, CentipedeFx.PUFF, COLOR_STEAM, 2, 1.6, 0.7, 0.5, -2.0)
	elif _state == &"Vat_Break":
		_next_puff = _clock + 0.16
		var side := Vector3(randf_range(-0.9, 0.9), randf_range(-1.2, 0.1), randf_range(-0.9, 0.9))
		CentipedeFx.arc(host, top + Vector3(0.0, -0.7, 0.0), top + side, COLOR_ARC, 0.05, 0.1)


func _scorch(stretch: GlassLight.Stretch) -> void:
	var end := stretch.get_end()
	var mark := CentipedeFx.burst(sentinel.get_parent(), Vector3(end.x, sentinel.global_position.y + 0.12, end.z), CentipedeFx.PUFF, Color(0.10, 0.07, 0.05, 0.55), 1, 0.05, 0.8, 0.5, -0.8)
	mark.scale_amount_min = 1.0


func _on_vfx_event(event_name: StringName, _payload: Dictionary) -> void:
	var host := sentinel.get_parent()
	if host == null:
		return
	match event_name:
		&"beam_start":
			CentipedeFx.burst(host, sentinel.get_eye_position(sentinel.get_sweep_yaw(0.0)), CentipedeFx.STAR, LightPainter.COLOR_HOT, 1, 0.01, 0.2, 2.2, 0.0)
		&"vat_death":
			hide_all()
			if not sentinel.is_broken:
				show_broken()
		&"vat_crash":
			CentipedeFx.dust_ring(host, sentinel.global_position + Vector3(0.0, 0.08, 0.0), 0.8, Color(0.78, 0.8, 0.76, 0.6), 10, 2.8)
			CentipedeFx.puddle(host, sentinel.global_position, 1.8, 4.0, COLOR_WATER, Color("#17604B"), 0.7)
