class_name ValveMonkVfx
extends Node3D
## Every visual effect of The Valve-Monk; holds no gameplay.
## Orange is danger for the player, gold is the order the player turned round.

const COLOR_WARN := Color("#FF7A2A")
const COLOR_HOT := Color("#FF3A1C")
const COLOR_GOLD := Color("#FFD24A")
const COLOR_CALM := Color("#4DFFBE")
const COLOR_STEAM := Color(0.86, 0.97, 0.94, 0.7)
const COLOR_CLOTH := Color("#3B4A6B")
const HEAD_HEIGHT := 1.95

const SFX_BLAST := preload("res://assets/audio/enemies_f2/valve_monk/valvemonk_vent_blast.wav")

var monk: ValveMonkEnemy
var _eye: StandardMaterial3D = null
var _state: StringName = &""
var _clock: float = 0.0
var _next_puff: float = 0.0


func setup(p_monk: ValveMonkEnemy) -> void:
	monk = p_monk
	_collect_eye()
	monk.combat_vfx_event.connect(_on_vfx_event)
	monk.state_machine.state_changed.connect(_on_state_changed)


static func steam_blast(host: Node3D, at: Vector3, radius: float, gold: bool) -> void:
	var tint := COLOR_GOLD if gold else COLOR_WARN
	var ground := at + Vector3(0.0, 0.12, 0.0)
	CentipedeFx.burst(host, ground, CentipedeFx.PUFF, COLOR_STEAM, 11, 8.0, 0.6, 1.2, -1.0, Vector3.UP, 11.0)
	CentipedeFx.burst(host, ground, CentipedeFx.PUFF, COLOR_STEAM.lerp(tint, 0.4), 6, 4.0, 0.7, 1.0, -1.0, Vector3.UP, 28.0)
	CentipedeFx.shockwave(host, at + Vector3(0.0, 0.08, 0.0), radius, tint, 0.26, 0.18)
	var sound := AudioStreamPlayer3D.new()
	sound.stream = SFX_BLAST
	sound.volume_db = -3.0
	sound.pitch_scale = randf_range(0.94, 1.06)
	sound.bus = &"Impacts"
	host.add_child(sound)
	sound.global_position = at
	sound.finished.connect(sound.queue_free)
	sound.play()


func _process(delta: float) -> void:
	if monk == null:
		return
	_clock += delta
	if _eye != null:
		var glow := 1.5
		var color := COLOR_CALM
		match _state:
			&"Valve_Grab", &"Valve_Crank":
				glow = 3.2 if fmod(_clock, 0.2) < 0.12 else 1.4
				color = COLOR_HOT
			&"Valve_Reverse":
				glow = 3.6
				color = COLOR_GOLD
			&"Wheel_Spin":
				glow = 1.5 if fmod(_clock, 0.4) < 0.12 else 0.2
			&"Death":
				glow = 0.0
		_eye.emission = _eye.emission.lerp(color, clampf(delta * 12.0, 0.0, 1.0))
		_eye.albedo_color = _eye.emission * 0.4
		_eye.emission_energy_multiplier = lerpf(_eye.emission_energy_multiplier, glow, clampf(delta * 18.0, 0.0, 1.0))
	if _clock >= _next_puff:
		_puff()


func _puff() -> void:
	_next_puff = _clock + 0.25
	var host := monk.get_parent()
	var pipes := monk.global_position + monk.global_transform.basis.z * 0.38 + Vector3(0.0, 1.9, 0.0)
	match _state:
		&"Valve_Crank", &"Valve_Grab":
			CentipedeFx.burst(host, pipes, CentipedeFx.PUFF, COLOR_STEAM, 2, 3.2, 0.5, 0.4, -1.5, Vector3.UP, 14.0)
		&"Valve_Reverse":
			_next_puff = _clock + 0.08
			CentipedeFx.burst(host, _head(), CentipedeFx.SPARK, COLOR_GOLD, 3, 6.0, 0.25, 0.18, 6.0)
			CentipedeFx.burst(host, pipes, CentipedeFx.PUFF, COLOR_STEAM, 2, 4.0, 0.5, 0.5, -1.0, Vector3.UP, 30.0)
		&"Wheel_Spin":
			CentipedeFx.burst(host, _head() + Vector3(0.0, 0.35, 0.0), CentipedeFx.STAR, COLOR_GOLD, 1, 1.4, 0.5, 0.28, 0.0)
		&"Idle", &"Walk":
			_next_puff = _clock + 0.9
			CentipedeFx.burst(host, pipes, CentipedeFx.PUFF, Color(COLOR_STEAM, 0.3), 1, 1.0, 0.7, 0.28, -0.8)


func _on_state_changed(_from: StringName, to: StringName) -> void:
	_state = to
	_next_puff = _clock


func _on_vfx_event(event_name: StringName, _payload: Dictionary) -> void:
	var host := monk.get_parent()
	if host == null:
		return
	match event_name:
		&"sequence_opened":
			_star(_head(), COLOR_WARN, 1.8)
		&"turned_back":
			_star(_head(), COLOR_GOLD, 2.6)
			CentipedeFx.burst(host, _head(), CentipedeFx.SPARK, COLOR_GOLD, 18, 8.0, 0.35, 0.22, 7.0)
			_trauma(0.18)
		&"monk_death":
			CentipedeFx.burst(host, _head(), CentipedeFx.SPARK, COLOR_CALM, 12, 7.0, 0.35, 0.2, 8.0)
			CentipedeFx.burst(host, monk.global_position + Vector3(0.0, 1.0, 0.0), CentipedeFx.PUFF, COLOR_STEAM, 10, 2.6, 0.9, 1.0, -1.2)
			CentipedeFx.burst(host, monk.global_position + Vector3(0.0, 1.0, 0.0), CentipedeFx.SHARD, COLOR_CLOTH, 10, 5.0, 0.7, 0.2, 13.0)
			_trauma(0.12)


func _head() -> Vector3:
	return monk.global_position + Vector3(0.0, HEAD_HEIGHT, 0.0)


func _star(at: Vector3, color: Color, size: float) -> void:
	var star := CentipedeFx.burst(monk.get_parent(), at, CentipedeFx.STAR, color, 1, 0.01, 0.2, size, 0.0)
	star.scale_amount_min = 1.0


func _trauma(amount: float) -> void:
	var cam := get_tree().get_first_node_in_group(&"main_camera") if is_inside_tree() else null
	if cam != null and cam.has_method(&"add_trauma"):
		cam.call(&"add_trauma", amount)


## Own copy of the eye material, so each monk glows by itself.
func _collect_eye() -> void:
	for found in monk.model_root.find_children("*", "MeshInstance3D", true, false):
		var mi := found as MeshInstance3D
		for i in range(mi.mesh.get_surface_count()):
			var mat := mi.get_active_material(i) as StandardMaterial3D
			if mat == null or not mat.resource_name.contains("EyeGlow"):
				continue
			if _eye == null:
				_eye = mat.duplicate() as StandardMaterial3D
				_eye.emission_enabled = true
				_eye.emission = COLOR_CALM
			mi.set_surface_override_material(i, _eye)
