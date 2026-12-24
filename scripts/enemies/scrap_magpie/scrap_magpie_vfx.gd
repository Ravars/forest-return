class_name ScrapMagpieVfx
extends Node3D
## Every visual effect of The Scrap-Magpie; holds no gameplay.
## Amber to crimson is danger for the player; the gold glint says "hit me now, this will hurt my friends".

const COLOR_WARN := Color("#FF9E2C")
const COLOR_HOT := Color("#FF2A1C")
const COLOR_GOLD := Color("#FFD24A")
const COLOR_TIN := Color("#9FB0B8")
const COLOR_RUST := Color("#8A5A34")
const COLOR_DUST := Color(0.66, 0.60, 0.52, 0.75)

var magpie: ScrapMagpieEnemy
var _eyes: StandardMaterial3D = null
var _shadow: MeshInstance3D = null
var _glint: Sprite3D = null
var _disc: MeshInstance3D = null
var _state: StringName = &""
var _clock: float = 0.0
var _next_puff: float = 0.0


func setup(p_magpie: ScrapMagpieEnemy) -> void:
	magpie = p_magpie
	_collect_eyes(magpie.model_root)
	_shadow = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 1.9
	quad.orientation = PlaneMesh.FACE_Y
	_shadow.mesh = quad
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = CentipedeFx.GLOW
	mat.albedo_color = Color(0.02, 0.018, 0.015, 0.75)
	_shadow.material_override = mat
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shadow.position.y = 0.06
	add_child(_shadow)
	_glint = Sprite3D.new()
	_glint.texture = CentipedeFx.STAR
	_glint.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_glint.modulate = COLOR_GOLD
	_glint.no_depth_test = true
	_glint.visible = false
	add_child(_glint)
	magpie.combat_vfx_event.connect(_on_vfx_event)
	magpie.state_machine.state_changed.connect(_on_state_changed)


## Landing disc of the bomb; follows until `locked`.
func show_disc(at: Vector3, locked: bool) -> void:
	var data := magpie.magpie_data
	if not is_instance_valid(_disc):
		_disc = CentipedeFx.telegraph(magpie.get_parent(), at, data.bomb_radius, data.bomb_windup + data.bomb_flight, COLOR_WARN)
	_disc.global_position = at + Vector3(0.0, 0.08, 0.0)
	(_disc.material_override as ShaderMaterial).set_shader_parameter(&"color", COLOR_HOT if locked else COLOR_WARN)


func clear_disc(delay: float = 0.0) -> void:
	if is_instance_valid(_disc):
		if delay > 0.0:
			CentipedeFx.free_after(_disc, delay)
		else:
			_disc.queue_free()
	_disc = null


static func bomb_impact(host: Node, at: Vector3, radius: float) -> void:
	var ground := at + Vector3(0.0, 0.08, 0.0)
	CentipedeFx.shockwave(host, ground, radius, COLOR_HOT, 0.28)
	CentipedeFx.dust_ring(host, ground, radius * 0.5, COLOR_DUST, 10, 3.0)
	CentipedeFx.burst(host, at + Vector3(0.0, 0.3, 0.0), CentipedeFx.SHARD, COLOR_RUST, 12, 6.0, 0.6, 0.24, 15.0)


func _exit_tree() -> void:
	clear_disc()


func _process(delta: float) -> void:
	if magpie == null:
		return
	_clock += delta
	if _eyes != null:
		var glow := 1.5
		var color := COLOR_WARN
		match _state:
			&"Bomb_Windup":
				glow = 3.2 if fmod(_clock, 0.16) < 0.09 else 0.8
				color = COLOR_HOT
			&"Beak_Stuck", &"Hit_React":
				glow = 1.8 if fmod(_clock, 0.4) < 0.1 else 0.3
			&"Death":
				glow = 0.0
		_eyes.emission = _eyes.emission.lerp(color, clampf(delta * 10.0, 0.0, 1.0))
		_eyes.emission_energy_multiplier = lerpf(_eyes.emission_energy_multiplier, glow, clampf(delta * 18.0, 0.0, 1.0))
	_shadow.visible = _state != &"Death"
	_glint.visible = magpie.is_loaded
	if _glint.visible:
		var beat := pow(maxf(sin(_clock * 5.0), 0.0), 3.0)
		_glint.global_position = magpie.get_load_position() + Vector3(0.0, 0.15, 0.0)
		_glint.pixel_size = 0.0025 + 0.0045 * beat
		_glint.modulate.a = 0.25 + 0.75 * beat
	if _clock >= _next_puff:
		_puff()


func _puff() -> void:
	var host := magpie.get_parent()
	_next_puff = _clock + 0.2
	match _state:
		&"Scratch":
			_next_puff = _clock + 0.15
			var claws := magpie.global_position + magpie.global_transform.basis.z * 0.25 + Vector3(0.0, 0.1, 0.0)
			CentipedeFx.burst(host, claws, CentipedeFx.SHARD, COLOR_RUST, 3, 3.6, 0.45, 0.16, 11.0, magpie.global_transform.basis.z + Vector3.UP, 28.0)
			CentipedeFx.burst(host, claws, CentipedeFx.PUFF, Color(COLOR_DUST, 0.45), 1, 1.0, 0.5, 0.4, -0.5)
		&"Beak_Stuck":
			CentipedeFx.burst(host, magpie.get_load_position(), CentipedeFx.SPARK, COLOR_WARN, 3, 4.0, 0.22, 0.14, 8.0)
			CentipedeFx.burst(host, magpie.global_position + Vector3(0.0, 1.0, 0.0), CentipedeFx.SHARD, COLOR_TIN, 1, 2.6, 0.7, 0.2, 5.0)


func _on_state_changed(_from: StringName, to: StringName) -> void:
	_state = to
	_next_puff = _clock


func _on_vfx_event(event_name: StringName, payload: Dictionary) -> void:
	var host := magpie.get_parent()
	if host == null:
		return
	var beak := magpie.get_load_position()
	match event_name:
		&"magnet_pull":
			var pile: Vector3 = payload.get("position", beak)
			for i in 3:
				CentipedeFx.arc(host, beak, pile + Vector3(randf_range(-0.3, 0.3), 0.15, randf_range(-0.3, 0.3)), COLOR_WARN, 0.035, 0.14)
		&"grabbed":
			_star(beak, COLOR_WARN, 1.2)
			CentipedeFx.burst(host, beak, CentipedeFx.SHARD, COLOR_RUST, 6, 3.0, 0.4, 0.16, 12.0)
		&"fed":
			var at: Vector3 = payload.get("position", beak)
			CentipedeFx.burst(host, at + Vector3(0.0, 0.9, 0.0), CentipedeFx.SHARD, COLOR_RUST, 10, 3.4, 0.5, 0.2, 13.0)
			_star(at + Vector3(0.0, 0.8, 0.0), COLOR_WARN, 1.6)
		&"bomb_locked":
			_star(beak, Color.WHITE, 1.2)
		&"load_burst":
			clear_disc()
			var ground := magpie.global_position + Vector3(0.0, 0.08, 0.0)
			_star(beak, COLOR_GOLD, 2.4)
			CentipedeFx.shockwave(host, ground, magpie.magpie_data.burst_radius, COLOR_GOLD, 0.35)
			CentipedeFx.burst(host, beak, CentipedeFx.SHARD, COLOR_GOLD, 16, 8.0, 0.6, 0.24, 13.0)
			CentipedeFx.burst(host, beak, CentipedeFx.SPARK, COLOR_GOLD, 14, 9.0, 0.32, 0.2, 8.0)
			CentipedeFx.dust_ring(host, ground, 0.8, COLOR_DUST, 10, 3.4)
			_trauma(0.14)
		&"beak_caught":
			_star(beak, Color.WHITE, 1.8)
			CentipedeFx.burst(host, beak, CentipedeFx.SPARK, COLOR_WARN, 14, 7.0, 0.3, 0.2, 8.0)
			CentipedeFx.dust_ring(host, magpie.global_position + Vector3(0.0, 0.1, 0.0), 0.5, COLOR_DUST, 8, 2.2)
			_trauma(0.08)
		&"beak_free":
			CentipedeFx.burst(host, beak, CentipedeFx.SPARK, COLOR_WARN, 8, 5.0, 0.25, 0.16, 8.0)
		&"magpie_death":
			clear_disc()
			var hull := magpie.global_position + Vector3(0.0, 0.8 + magpie.model_root.position.y, 0.0)
			CentipedeFx.burst(host, hull, CentipedeFx.SHARD, COLOR_TIN, 18, 6.0, 0.9, 0.26, 8.0)
			CentipedeFx.burst(host, hull, CentipedeFx.SPARK, COLOR_WARN, 12, 8.0, 0.3, 0.2, 8.0)
			CentipedeFx.burst(host, hull, CentipedeFx.PUFF, Color(0.12, 0.115, 0.11, 0.8), 6, 2.2, 0.8, 0.8, -1.0)
			_trauma(0.12)
		&"magpie_crash":
			CentipedeFx.dust_ring(host, magpie.global_position + Vector3(0.0, 0.1, 0.0), 0.5, COLOR_DUST, 10, 2.8)


func _star(at: Vector3, color: Color, size: float) -> void:
	var star := CentipedeFx.burst(magpie.get_parent(), at, CentipedeFx.STAR, color, 1, 0.01, 0.18, size, 0.0)
	star.scale_amount_min = 1.0


func _trauma(amount: float) -> void:
	var cam := get_tree().get_first_node_in_group(&"main_camera") if is_inside_tree() else null
	if cam != null and cam.has_method(&"add_trauma"):
		cam.call(&"add_trauma", amount)


## Own copy of the eye material, so each bird blinks by itself.
func _collect_eyes(node: Node) -> void:
	var mi := node as MeshInstance3D
	if mi != null and mi.mesh != null:
		for i in range(mi.mesh.get_surface_count()):
			var mat := mi.get_active_material(i) as StandardMaterial3D
			if mat == null or not mat.resource_name.contains("EyeGlow"):
				continue
			if _eyes == null:
				_eyes = mat.duplicate() as StandardMaterial3D
				_eyes.emission_enabled = true
				_eyes.emission = COLOR_WARN
			mi.set_surface_override_material(i, _eyes)
	for child in node.get_children():
		_collect_eyes(child)
