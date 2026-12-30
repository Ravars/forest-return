class_name SovereignWard
extends Node3D
## While flytrap tendrils stand, they feed the throne: a mint shell takes every blow, and a glowing root runs
## from each of them to the boss. Cut them all and the shell bursts.

const COLOR := Color("#4DFFBE")
const COLOR_CORE := Color("#E4FFF4")
const SIZE := Vector3(3.1, 3.4, 3.1)
const TETHER_HEIGHT := 1.1
## Seconds between two "WARDED" callouts.
const CALLOUT_GAP := 1.6

var is_up: bool = false

var _boss: SovereignGlasshouseBoss = null
var _shell: MeshInstance3D = null
var _material: ShaderMaterial = null
var _tethers: Array[MeshInstance3D] = []
var _tether_material: StandardMaterial3D = null
var _callout_rest: float = 0.0
var _clock: float = 0.0


func setup(boss: SovereignGlasshouseBoss) -> void:
	_boss = boss
	_shell = BossGuard.make_shell(SIZE, COLOR, COLOR_CORE)
	_material = _shell.material_override as ShaderMaterial
	add_child(_shell)
	_tether_material = StandardMaterial3D.new()
	_tether_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tether_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_tether_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD


func _process(delta: float) -> void:
	if _boss == null:
		return
	_clock += delta
	_callout_rest = maxf(_callout_rest - delta, 0.0)
	var feeding: Array[SovereignTendril] = []
	if not _boss.health.is_dead and _boss.get_living_tendril_count() > 0:
		feeding.assign(_boss.tendrils)
	if feeding.is_empty() == is_up:
		_switch(not is_up)
	_draw_tethers(feeding)


func _switch(up: bool) -> void:
	is_up = up
	if up:
		_shell.visible = true
		_material.set_shader_parameter(&"shatter", 0.0)
		SharedFx.tween_param(create_tween(), _material, &"power", 0.0, 1.0, 0.4)
		_boss.show_callout("CUT THE ROOTS", COLOR)
		return
	var tw := create_tween()
	SharedFx.tween_param(tw, _material, &"shatter", 0.0, 1.0, 0.45)
	tw.tween_callback(func() -> void: _shell.visible = is_up)
	if not _boss.health.is_dead:
		_boss.show_callout("WARD BROKEN", COLOR)
		SharedFx.shockwave(_boss.get_parent(), _boss.global_position + Vector3.UP * 0.08, 6.0, COLOR, 0.5)


func absorb(hit: HitData) -> void:
	SharedFx.tween_param(create_tween(), _material, &"hit", 1.0, 0.0, 0.22)
	SharedFx.burst(_boss.get_parent(), hit.hit_position, SharedFx.SPARK, COLOR, 6, 5.0, 0.3, 0.24, 6.0)
	if _callout_rest <= 0.0:
		_callout_rest = CALLOUT_GAP
		_boss.show_callout("WARDED", COLOR)


func _draw_tethers(feeding: Array[SovereignTendril]) -> void:
	while _tethers.size() < feeding.size():
		var line := MeshInstance3D.new()
		var tube := CylinderMesh.new()
		tube.top_radius = 0.09
		tube.bottom_radius = 0.16
		tube.height = 1.0
		tube.radial_segments = 6
		tube.rings = 1
		tube.material = _tether_material
		line.mesh = tube
		line.top_level = true
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(line)
		_tethers.append(line)
	_tether_material.albedo_color = Color(COLOR, 0.55 + 0.3 * sin(_clock * 7.0))
	for i in _tethers.size():
		_tethers[i].visible = i < feeding.size()
		if i >= feeding.size():
			continue
		var from := feeding[i].global_position + Vector3.UP * 0.5
		var to := _boss.global_position + Vector3.UP * TETHER_HEIGHT
		var along := to - from
		var side := along.cross(Vector3.UP).normalized()
		var width := 1.0 + 0.25 * sin(_clock * 11.0 + i)
		_tethers[i].global_transform = Transform3D(Basis(side * width, along, side.cross(along.normalized()) * width), (from + to) * 0.5)
