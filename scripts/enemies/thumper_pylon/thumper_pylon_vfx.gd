class_name ThumperPylonVfx
extends Node3D
## Every visual effect of The Thumper-Pylon; holds no gameplay.
## Amber to crimson is danger for the player, gold is a slam the player turned around.

const COLOR_WARN := Color("#FFAE33")
const COLOR_HOT := Color("#FF2A1C")
const COLOR_RING := Color("#FF7A1C")
const COLOR_GOLD := Color("#FFD24A")
const COLOR_STEEL := Color("#C9BBA0")
const COLOR_DUST := Color(0.62, 0.57, 0.50, 0.6)
const COLOR_SMOKE := Color(0.12, 0.115, 0.11, 0.8)

var pylon: ThumperPylonEnemy
var _glow: StandardMaterial3D = null
var _disc: MeshInstance3D = null
var _state: StringName = &""
var _clock: float = 0.0
var _state_time: float = 0.0
var _next_puff: float = 0.0


func setup(p_pylon: ThumperPylonEnemy) -> void:
	pylon = p_pylon
	_collect_glow(pylon.model_root)
	pylon.combat_vfx_event.connect(_on_vfx_event)
	pylon.state_machine.state_changed.connect(_on_state_changed)


func clear_disc() -> void:
	if is_instance_valid(_disc):
		_disc.queue_free()
	_disc = null


func _exit_tree() -> void:
	clear_disc()


func _process(delta: float) -> void:
	if pylon == null:
		return
	_clock += delta
	_state_time += delta
	var color := COLOR_WARN
	var glow := 1.1 + 0.3 * sin(_clock * 3.0)
	match _state:
		&"Slam_HoistWindup":
			var f := clampf(_state_time / pylon.beat_data.hoist_duration, 0.0, 1.0)
			color = COLOR_WARN.lerp(COLOR_HOT, f)
			glow = 1.2 + 2.6 * f
			if is_instance_valid(_disc):
				(_disc.material_override as ShaderMaterial).set_shader_parameter(&"color", color)
		&"Slam_ImpactRing":
			color = Color.WHITE
			glow = 4.0
		&"Slam_Retract":
			glow = 0.35
		&"Jammed":
			color = COLOR_GOLD
			glow = 2.2 if fmod(_clock, 0.4) < 0.12 else 0.2
		&"Death":
			glow = 0.0
	if _glow != null:
		_glow.emission = _glow.emission.lerp(color, clampf(delta * 16.0, 0.0, 1.0))
		_glow.emission_energy_multiplier = lerpf(_glow.emission_energy_multiplier, glow, clampf(delta * 18.0, 0.0, 1.0))
	if _clock >= _next_puff:
		_puff()


func _puff() -> void:
	var host := pylon.get_parent()
	var stack := pylon.global_transform * Vector3(0.72, 2.35, -0.26)
	match _state:
		&"Slam_HoistWindup":
			_next_puff = _clock + 0.13
			CentipedeFx.burst(host, stack, CentipedeFx.PUFF, COLOR_SMOKE, 1, 1.6, 0.5, 0.35, -1.6)
		&"Slam_Retract":
			_next_puff = _clock + 0.14
			CentipedeFx.burst(host, pylon.global_position + Vector3(randf_range(-0.5, 0.5), 1.2, randf_range(-0.5, 0.5)), CentipedeFx.PUFF, Color(0.85, 0.83, 0.78, 0.5), 2, 1.8, 0.45, 0.4, -1.2)
		&"Jammed":
			_next_puff = _clock + 0.16
			CentipedeFx.burst(host, pylon.global_position + Vector3(0.0, 2.05, 0.0), CentipedeFx.SPARK, COLOR_GOLD, 4, 5.0, 0.3, 0.18, 10.0)
			CentipedeFx.burst(host, stack, CentipedeFx.PUFF, COLOR_SMOKE, 1, 1.0, 0.8, 0.6, -1.4)
		_:
			_next_puff = _clock + 0.5
			if _state != &"Death":
				CentipedeFx.burst(host, stack, CentipedeFx.PUFF, Color(COLOR_SMOKE, 0.45), 1, 0.9, 0.7, 0.3, -1.2)


func _on_state_changed(_from: StringName, to: StringName) -> void:
	_state = to
	_state_time = 0.0
	_next_puff = _clock
	clear_disc()
	if to == &"Slam_HoistWindup":
		_disc = CentipedeFx.telegraph(pylon.get_parent(), pylon.global_position + Vector3(0.0, 0.06, 0.0), pylon.beat_data.slam_radius, pylon.beat_data.hoist_duration, COLOR_WARN)


func _on_vfx_event(event_name: StringName, _payload: Dictionary) -> void:
	var host := pylon.get_parent()
	if host == null:
		return
	var ground := pylon.global_position + Vector3(0.0, 0.1, 0.0)
	match event_name:
		&"footfall":
			CentipedeFx.dust_ring(host, ground, 0.9, Color(COLOR_DUST, 0.4), 6, 1.0, 0.45, 0.4)
		&"slam_impact":
			CentipedeFx.dust_ring(host, ground, 0.8, COLOR_DUST, 14, 3.2)
			CentipedeFx.burst(host, ground, CentipedeFx.SHARD, COLOR_STEEL, 12, 7.5, 0.6, 0.24, 16.0)
			CentipedeFx.burst(host, ground, CentipedeFx.SPARK, COLOR_WARN, 10, 8.0, 0.28, 0.2, 9.0)
			_trauma(0.16)
		&"weight_jammed":
			CentipedeFx.dust_ring(host, ground, 0.8, COLOR_DUST, 16, 3.6)
			CentipedeFx.burst(host, ground, CentipedeFx.SHARD, COLOR_STEEL, 14, 8.0, 0.7, 0.26, 16.0)
			CentipedeFx.burst(host, ground + Vector3(0.0, 1.8, 0.0), CentipedeFx.SPARK, COLOR_GOLD, 16, 9.0, 0.32, 0.22, 8.0)
			var star := CentipedeFx.burst(host, ground + Vector3(0.0, 1.8, 0.0), CentipedeFx.STAR, COLOR_GOLD, 1, 0.01, 0.2, 2.6, 0.0)
			star.scale_amount_min = 1.0
			_trauma(0.22)
		&"pylon_crash":
			CentipedeFx.dust_ring(host, ground, 1.0, COLOR_DUST, 16, 3.4)
			CentipedeFx.burst(host, ground + Vector3(0.0, 1.0, 0.0), CentipedeFx.PUFF, COLOR_SMOKE, 9, 2.8, 1.0, 1.0, -1.0)
			CentipedeFx.burst(host, ground + Vector3(0.0, 1.0, 0.0), CentipedeFx.SHARD, Color("#B88635"), 14, 7.0, 0.8, 0.26, 14.0)
			_trauma(0.18)


func _trauma(amount: float) -> void:
	var cam := get_tree().get_first_node_in_group(&"main_camera") if is_inside_tree() else null
	if cam != null and cam.has_method(&"add_trauma"):
		cam.call(&"add_trauma", amount)


## Own copy of the beacon material, so each pylon blinks by itself.
func _collect_glow(node: Node) -> void:
	var mi := node as MeshInstance3D
	if mi != null and mi.mesh != null:
		for i in range(mi.mesh.get_surface_count()):
			var mat := mi.get_active_material(i) as StandardMaterial3D
			if mat == null or not mat.resource_name.contains("BeaconGlow"):
				continue
			if _glow == null:
				_glow = mat.duplicate() as StandardMaterial3D
				_glow.emission_enabled = true
				_glow.emission = COLOR_WARN
			mi.set_surface_override_material(i, _glow)
	for child in node.get_children():
		_collect_glow(child)
