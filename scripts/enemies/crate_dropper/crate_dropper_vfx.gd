class_name CrateDropperVfx
extends Node3D
## Every visual effect of The Crate-Dropper; holds no gameplay.
## Amber to crimson is danger for the player, gold is a load the player shook loose.

const COLOR_WARN := Color("#FF9E2C")
const COLOR_HOT := Color("#FF2A1C")
const COLOR_GOLD := Color("#FFD24A")
const COLOR_STEEL := Color("#A89B82")
const COLOR_DUST := Color(0.66, 0.60, 0.52, 0.75)
const COLOR_SMOKE := Color(0.12, 0.115, 0.11, 0.8)
const HULL_HEIGHT := 1.9

var dropper: CrateDropperEnemy
var _beacon: StandardMaterial3D = null
var _disc: MeshInstance3D = null
var _shadow: MeshInstance3D = null
var _state: StringName = &""
var _clock: float = 0.0
var _next_puff: float = 0.0


func setup(p_dropper: CrateDropperEnemy) -> void:
	dropper = p_dropper
	_collect_beacon(dropper.model_root)
	_shadow = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 2.6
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
	dropper.combat_vfx_event.connect(_on_vfx_event)
	dropper.state_machine.state_changed.connect(_on_state_changed)


## Landing disc under the drop; follows until `locked`.
func show_disc(at: Vector3, locked: bool) -> void:
	if not is_instance_valid(_disc):
		_disc = CentipedeFx.telegraph(dropper.get_parent(), at, dropper.get_drop_radius(), dropper.drop_data.telegraph_duration + dropper.drop_data.fall_duration, COLOR_WARN)
	_disc.global_position = at + Vector3(0.0, 0.08, 0.0)
	(_disc.material_override as ShaderMaterial).set_shader_parameter(&"color", COLOR_HOT if locked else COLOR_WARN)


func clear_disc(delay: float = 0.0) -> void:
	if is_instance_valid(_disc):
		if delay > 0.0:
			CentipedeFx.free_after(_disc, delay)
		else:
			_disc.queue_free()
	_disc = null


func _exit_tree() -> void:
	clear_disc()


func _process(delta: float) -> void:
	if dropper == null:
		return
	_clock += delta
	if _beacon != null:
		var glow := 1.2 + 0.5 * sin(_clock * 4.0)
		var color := COLOR_WARN
		match _state:
			&"Drop_Telegraph":
				glow = 3.0 if fmod(_clock, 0.16) < 0.09 else 0.6
				color = COLOR_HOT
			&"Reload", &"Hit_React":
				glow = 1.6 if fmod(_clock, 0.5) < 0.1 else 0.15
			&"Death":
				glow = 0.0
		_beacon.emission = _beacon.emission.lerp(color, clampf(delta * 10.0, 0.0, 1.0))
		_beacon.emission_energy_multiplier = lerpf(_beacon.emission_energy_multiplier, glow, clampf(delta * 18.0, 0.0, 1.0))
	_shadow.visible = _state != &"Death"
	if _clock >= _next_puff and _state != &"Death":
		_puff()


func _puff() -> void:
	var host := dropper.get_parent()
	var hull := _hull()
	var back := dropper.global_transform.basis.z
	if _state == &"Reload":
		_next_puff = _clock + 0.12
		CentipedeFx.burst(host, hull, CentipedeFx.PUFF, COLOR_SMOKE, 1, 1.0, 0.7, 0.45, -1.4)
		CentipedeFx.burst(host, dropper.global_position + Vector3(randf_range(-0.6, 0.6), 0.1, randf_range(-0.6, 0.6)), CentipedeFx.SHARD, COLOR_STEEL, 2, 3.0, 0.4, 0.16, 9.0)
	else:
		_next_puff = _clock + 0.3
		CentipedeFx.dust_ring(host, dropper.global_position + Vector3(0.0, 0.08, 0.0), 0.5, Color(COLOR_DUST, 0.28), 5, 1.8, 0.4, 0.5)
		CentipedeFx.burst(host, hull + back * 0.4, CentipedeFx.PUFF, Color(COLOR_SMOKE, 0.4), 1, 0.8, 0.6, 0.3, -1.2)


func _on_state_changed(_from: StringName, to: StringName) -> void:
	_state = to
	_next_puff = _clock


func _on_vfx_event(event_name: StringName, _payload: Dictionary) -> void:
	var host := dropper.get_parent()
	if host == null:
		return
	var hull := _hull()
	match event_name:
		&"drop_locked":
			_star(hull + Vector3(0.0, 0.4, 0.0), Color.WHITE, 1.3)
		&"load_released":
			CentipedeFx.burst(host, hull - Vector3(0.0, 0.5, 0.0), CentipedeFx.SPARK, COLOR_WARN, 10, 6.0, 0.26, 0.18, 9.0, Vector3.DOWN, 70.0)
		&"jolted_loose":
			clear_disc()
			_star(hull, COLOR_GOLD, 2.2)
			CentipedeFx.burst(host, hull, CentipedeFx.SPARK, COLOR_GOLD, 14, 8.0, 0.3, 0.2, 8.0)
			_trauma(0.12)
		&"load_taken":
			_star(hull - Vector3(0.0, 0.6, 0.0), COLOR_WARN, 1.3)
			CentipedeFx.burst(host, dropper.global_position + Vector3(0.0, 0.2, 0.0), CentipedeFx.PUFF, COLOR_DUST, 7, 2.2, 0.5, 0.6, -0.5)
		&"drone_death":
			clear_disc()
			CentipedeFx.burst(host, hull, CentipedeFx.PUFF, COLOR_SMOKE, 9, 2.6, 0.9, 0.95, -1.0)
			CentipedeFx.burst(host, hull, CentipedeFx.SHARD, Color("#C88A2E"), 14, 7.0, 0.8, 0.22, 14.0)
			CentipedeFx.burst(host, hull, CentipedeFx.SPARK, COLOR_WARN, 16, 9.0, 0.35, 0.2, 8.0)
			_trauma(0.15)
		&"drone_crash":
			CentipedeFx.dust_ring(host, dropper.global_position + Vector3(0.0, 0.1, 0.0), 0.6, COLOR_DUST, 12, 3.0)
			CentipedeFx.burst(host, dropper.global_position + Vector3(0.0, 0.3, 0.0), CentipedeFx.SHARD, COLOR_STEEL, 10, 5.5, 0.6, 0.2, 14.0)


func _hull() -> Vector3:
	return dropper.global_position + Vector3(0.0, HULL_HEIGHT + dropper.model_root.position.y, 0.0)


func _star(at: Vector3, color: Color, size: float) -> void:
	var star := CentipedeFx.burst(dropper.get_parent(), at, CentipedeFx.STAR, color, 1, 0.01, 0.18, size, 0.0)
	star.scale_amount_min = 1.0


func _trauma(amount: float) -> void:
	var cam := get_tree().get_first_node_in_group(&"main_camera") if is_inside_tree() else null
	if cam != null and cam.has_method(&"add_trauma"):
		cam.call(&"add_trauma", amount)


## Own copy of the beacon material, so each drone blinks by itself.
func _collect_beacon(node: Node) -> void:
	var mi := node as MeshInstance3D
	if mi != null and mi.mesh != null:
		for i in range(mi.mesh.get_surface_count()):
			var mat := mi.get_active_material(i) as StandardMaterial3D
			if mat == null or not mat.resource_name.contains("AmberBeacon"):
				continue
			if _beacon == null:
				_beacon = mat.duplicate() as StandardMaterial3D
				_beacon.emission_enabled = true
				_beacon.emission = COLOR_WARN
			mi.set_surface_override_material(i, _beacon)
	for child in node.get_children():
		_collect_beacon(child)
