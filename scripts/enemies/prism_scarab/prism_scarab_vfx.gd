class_name PrismScarabVfx
extends Node3D
## Every visual effect of The Prism-Scarab; holds no gameplay.
## Its cross is crimson-edged violet while hostile and gold once the player has turned it.

const SHELL_SHADER := preload("res://assets/vfx/enemies/shaders/fx_scarab_shell.gdshader")
const COLOR_CYAN := Color("#30D8FF")
const COLOR_VIOLET := Color("#8A4FFF")

var scarab: PrismScarabEnemy
var painter := LightPainter.new()
var _shell := ShaderMaterial.new()
var _glows: Array[StandardMaterial3D] = []
var _base: Array[Color] = []
var _turned: float = 0.0
var _dull: float = 0.0
var _clock: float = 0.0
var _next_spark: float = 0.0


func setup(p_scarab: PrismScarabEnemy) -> void:
	scarab = p_scarab
	_shell.shader = SHELL_SHADER
	for node in scarab.model_root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		for i in mesh.get_surface_override_material_count():
			var mat := mesh.get_active_material(i) as StandardMaterial3D
			if mat == null:
				continue
			if mat.resource_name.contains("BeetleShell"):
				mesh.set_surface_override_material(i, _shell)
			elif mat.resource_name.contains("Glow") or mat.resource_name.contains("PrismViolet"):
				var own := mat.duplicate() as StandardMaterial3D
				mesh.set_surface_override_material(i, own)
				_glows.append(own)
				_base.append(own.emission)
	add_child(painter)
	scarab.combat_vfx_event.connect(_on_vfx_event)


func show_warning(progress: float) -> void:
	painter.paint(scarab.get_cross(), scarab.global_position.y, LightPainter.COLOR_WARN, scarab.scarab_data.beam_half_width, progress, 0.0)


func show_cross(arms: Array[GlassLight.Stretch]) -> void:
	painter.paint(arms, scarab.global_position.y, LightPainter.COLOR_HOT, scarab.scarab_data.beam_half_width, 1.0, 0.85)
	if _clock < _next_spark:
		return
	_next_spark = _clock + 0.07
	for arm in arms:
		CentipedeFx.burst(scarab.get_parent(), arm.get_end(), CentipedeFx.SPARK, LightPainter.COLOR_GOLD if arm.is_players else [COLOR_CYAN, COLOR_VIOLET].pick_random(), 2, 3.6, 0.25, 0.16, 6.0, Vector3.UP, 80.0)


func _process(delta: float) -> void:
	if scarab == null:
		return
	_clock += delta
	var dead := scarab.health.is_dead
	_turned = move_toward(_turned, 1.0 if scarab.is_turned and not dead and not scarab.is_exposed() else 0.0, delta * 6.0)
	_dull = move_toward(_dull, 1.0 if dead or scarab.is_exposed() else 0.0, delta * 4.0)
	_shell.set_shader_parameter(&"turned", _turned)
	_shell.set_shader_parameter(&"dull", _dull)
	var energy := 0.1 if dead else (2.6 if scarab.is_open else 1.2)
	for i in _glows.size():
		_glows[i].emission = _base[i].lerp(LightPainter.COLOR_GOLD, _turned)
		_glows[i].emission_energy_multiplier = lerpf(_glows[i].emission_energy_multiplier, energy, clampf(delta * 10.0, 0.0, 1.0))


func _on_vfx_event(event_name: StringName, payload: Dictionary) -> void:
	var host := scarab.get_parent()
	if host == null:
		return
	var heart := scarab.global_position + Vector3(0.0, 1.0, 0.0)
	match event_name:
		&"deflect":
			var toward: Vector3 = payload.get("direction", Vector3.UP)
			var at := heart + toward.normalized() * 0.7
			for color: Color in [COLOR_CYAN, COLOR_VIOLET, LightPainter.COLOR_GOLD]:
				CentipedeFx.burst(host, at, CentipedeFx.SPARK, color, 4, 7.0, 0.26, 0.18, 6.0, toward + Vector3.UP * 0.5, 45.0)
		&"turned":
			CentipedeFx.burst(host, heart, CentipedeFx.STAR, LightPainter.COLOR_GOLD, 1, 0.01, 0.26, 2.0, 0.0)
			CentipedeFx.shockwave(host, scarab.global_position + Vector3(0.0, 0.08, 0.0), 1.7, LightPainter.COLOR_GOLD, 0.3)
		&"flipped":
			CentipedeFx.burst(host, heart, CentipedeFx.SHARD, COLOR_CYAN, 14, 6.0, 0.7, 0.2, 13.0)
			CentipedeFx.burst(host, heart, CentipedeFx.STAR, LightPainter.COLOR_GOLD, 1, 0.01, 0.25, 2.4, 0.0)
		&"cross_start":
			CentipedeFx.burst(host, heart, CentipedeFx.STAR, COLOR_VIOLET, 1, 0.01, 0.22, 2.4, 0.0)
		&"scarab_death":
			painter.clear()
			for color: Color in [COLOR_CYAN, COLOR_VIOLET, Color("#00D67F")]:
				CentipedeFx.burst(host, heart, CentipedeFx.SHARD, color, 12, 6.0, 1.1, 0.24, 9.0)
		&"scarab_crash":
			CentipedeFx.dust_ring(host, scarab.global_position + Vector3(0.0, 0.08, 0.0), 0.8, Color(0.7, 0.76, 0.74, 0.6), 9, 2.6)
