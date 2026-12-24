class_name MirrorLilyVfx
extends Node3D
## Every visual effect of The Mirror-Lily; holds no gameplay.
## Crimson light is danger for the player; gold light is the player's own doing.

const COLOR_WARN := Color("#FF9E2C")
const COLOR_HOT := Color("#FF2442")
const COLOR_GOLD := Color("#FFD24A")
const COLOR_GLASS := Color("#9FE6F5")
const COLOR_PETAL := Color("#D9A3B4")
const COLOR_SMOKE := Color(0.62, 0.66, 0.66, 0.6)

var lily: MirrorLilyEnemy
var sight: ThornRailSight = null
var _glass: Array[StandardMaterial3D] = []
var _cracks: Array[Node3D] = []
var _shadow: MeshInstance3D = null
var _bar: MeshInstance3D = null
var _state: StringName = &""
var _clock: float = 0.0
var _next_puff: float = 0.0


func setup(p_lily: MirrorLilyEnemy) -> void:
	lily = p_lily
	for node in lily.model_root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if String(mesh.name).begins_with("Lily_Crack"):
			_cracks.append(mesh)
			continue
		for i in mesh.get_surface_override_material_count():
			var mat := mesh.get_active_material(i) as StandardMaterial3D
			if mat != null and (mat.resource_name.begins_with("MirrorGlass") or mat.resource_name.begins_with("EyeGlow")):
				var own := mat.duplicate() as StandardMaterial3D
				mesh.set_surface_override_material(i, own)
				_glass.append(own)
	_cracks.sort_custom(func(a: Node3D, b: Node3D) -> bool: return String(a.name) < String(b.name))
	show_cracks(0)
	_shadow = _floor_quad(Vector2(1.9, 1.9), Color(0.02, 0.03, 0.03, 0.7), CentipedeFx.GLOW)
	# Marks on the floor which way the glass stands.
	_bar = _floor_quad(Vector2(lily.lily_data.mirror_half_width * 2.0, 0.09), COLOR_GLASS, null)
	sight = ThornRailSight.new()
	add_child(sight)
	sight.position = Vector3(0.0, MirrorLilyEnemy.GLASS_HEIGHT, -MirrorLilyEnemy.GLARE_START)
	sight.setup(lily.lily_data.glare_half_width)
	lily.combat_vfx_event.connect(_on_vfx_event)
	lily.state_machine.state_changed.connect(func(_from: StringName, to: StringName) -> void: _state = to)


func show_cracks(count: int) -> void:
	for i in _cracks.size():
		_cracks[i].visible = i < count


func show_glare(progress: float, locked: bool) -> void:
	var color := COLOR_GOLD if lily.is_turned else (COLOR_HOT if locked else COLOR_WARN)
	sight.show_path(lily.trace_glare(), MirrorLilyEnemy.GLASS_HEIGHT, 0.0, 0.0, color)
	sight.set_progress(progress, 0.6 if locked else 0.0)


func hide_glare() -> void:
	sight.hide_line()


func fire_glare(legs: Array[MirrorPath.Leg]) -> void:
	var host := lily.get_parent()
	for leg in legs:
		var color := COLOR_GOLD if leg.is_players else COLOR_HOT
		ThornRailSight.fire_beam(host, leg.from, leg.direction, leg.length, color, 1.5)
		CentipedeFx.burst(host, leg.get_end(), CentipedeFx.SPARK, color, 10, 6.0, 0.35, 0.2, 9.0, -leg.direction, 60.0)
	CentipedeFx.burst(host, legs[0].from, CentipedeFx.GLOW, COLOR_GOLD if lily.is_turned else COLOR_HOT, 3, 0.3, 0.25, 2.2, 0.0)
	CentipedeFx.burst(host, legs[0].from, CentipedeFx.PETAL, COLOR_PETAL, 6, 2.6, 1.0, 0.2, 1.0)


func _process(delta: float) -> void:
	if lily == null:
		return
	_clock += delta
	var color := COLOR_GOLD if lily.is_turned else COLOR_GLASS
	var glow := 0.10
	match _state:
		&"Flash_Windup":
			glow = 1.4 if fmod(_clock, 0.14) < 0.08 else 0.6
			if not lily.is_turned:
				color = COLOR_WARN
		&"Turned":
			glow = 0.55 + 0.25 * sin(_clock * 9.0)
		&"Crack_Daze", &"Mend":
			glow = 0.05
		&"Death":
			glow = 0.0
	for mat in _glass:
		mat.emission = mat.emission.lerp(color, clampf(delta * 14.0, 0.0, 1.0))
		mat.emission_energy_multiplier = lerpf(mat.emission_energy_multiplier, glow, clampf(delta * 14.0, 0.0, 1.0))
	_shadow.visible = _state != &"Death"
	_bar.visible = lily.is_glass_up()
	(_bar.material_override as StandardMaterial3D).albedo_color = Color(color, 0.9 if lily.is_turned else 0.55)
	if _state == &"Crack_Daze" and _clock >= _next_puff:
		_next_puff = _clock + 0.3
		CentipedeFx.burst(lily.get_parent(), lily.get_glass_position(), CentipedeFx.SHARD, COLOR_GLASS, 2, 2.0, 0.6, 0.15, 9.0)
		CentipedeFx.burst(lily.get_parent(), lily.global_position + Vector3(0.0, 1.0, 0.0), CentipedeFx.PUFF, COLOR_SMOKE, 1, 0.8, 0.6, 0.4, -1.2)


func _on_vfx_event(event_name: StringName, payload: Dictionary) -> void:
	var host := lily.get_parent()
	if host == null:
		return
	var glass := lily.get_glass_position()
	match event_name:
		&"bounce":
			var color := COLOR_GOLD if payload.get("gold", false) else COLOR_HOT
			var at: Vector3 = payload.get("position", glass)
			_star(at, color, 1.6)
			CentipedeFx.burst(host, at, CentipedeFx.SPARK, color, 12, 9.0, 0.28, 0.2, 4.0, payload.get("direction", Vector3.UP), 35.0)
			CentipedeFx.burst(host, at, CentipedeFx.SHARD, COLOR_GLASS, 7, 4.0, 0.6, 0.16, 12.0)
		&"turned":
			_star(glass, COLOR_GOLD, 1.2)
			CentipedeFx.shockwave(host, lily.global_position + Vector3(0.0, 0.08, 0.0), 1.3, COLOR_GOLD, 0.25)
			CentipedeFx.burst(host, glass, CentipedeFx.PETAL, COLOR_PETAL, 5, 3.0, 0.9, 0.2, 1.0)
		&"cracked":
			CentipedeFx.burst(host, glass, CentipedeFx.SHARD, COLOR_GLASS, 22, 6.0, 0.8, 0.24, 13.0)
			_star(glass, COLOR_GLASS, 1.8)
		&"mended":
			_star(glass, COLOR_GLASS, 1.0)
		&"lily_death":
			CentipedeFx.burst(host, glass, CentipedeFx.PETAL, COLOR_PETAL, 14, 3.4, 1.4, 0.24, 0.5)
		&"lily_crash":
			var ground := lily.global_position + Vector3(0.0, 0.08, 0.0)
			CentipedeFx.burst(host, ground + Vector3(0.0, 0.5, 0.0), CentipedeFx.SHARD, COLOR_GLASS, 26, 6.5, 0.9, 0.26, 14.0)
			CentipedeFx.dust_ring(host, ground, 0.6, COLOR_SMOKE, 8, 2.4)


func _star(at: Vector3, color: Color, size: float) -> void:
	var star := CentipedeFx.burst(lily.get_parent(), at, CentipedeFx.STAR, color, 1, 0.01, 0.26, size, 0.0)
	star.scale_amount_min = 1.0


func _floor_quad(size: Vector2, color: Color, texture: Texture2D) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = size
	quad.orientation = PlaneMesh.FACE_Y
	mesh.mesh = quad
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = texture
	mat.albedo_color = color
	mesh.material_override = mat
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.position.y = 0.06 if texture != null else 0.09
	add_child(mesh)
	return mesh
