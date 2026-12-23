class_name CarePodVfx
extends Node3D
## Every visual effect of The Care-Pod. Listens to its combat_vfx_event and state changes; holds no gameplay.
## Amber to crimson is danger for the player, gold is damage the player caused.

const POP_SOUND := preload("res://assets/audio/enemies_f1/care_pod/carepod_nova_burst.wav")
const COLOR_WARN := Color("#FF9E2C")
const COLOR_HOT := Color("#FF4522")
const COLOR_GOLD := Color("#FFD24A")
const COLOR_LEAF := Color("#689938")
const COLOR_STEAM := Color(0.90, 0.90, 0.84, 0.55)
const COLOR_DUST := Color(0.66, 0.60, 0.52, 0.7)
const LANE_WIDTH := 0.62

var pod: CarePodEnemy
var _lanes: Array[MeshInstance3D] = []
var _root_rings: Array[MeshInstance3D] = []
var _landing_disc: MeshInstance3D
var _trail: FloorRibbonTrail
var _lens: StandardMaterial3D
var _state: StringName = &""
var _clock: float = 0.0
var _next_puff: float = 0.0


func setup(p_pod: CarePodEnemy) -> void:
	pod = p_pod
	_trail = FloorRibbonTrail.new(10, 0.34)
	add_child(_trail)
	_collect_lens(pod.model_root)
	pod.combat_vfx_event.connect(_on_vfx_event)
	pod.state_machine.state_changed.connect(_on_state_changed)


func _process(delta: float) -> void:
	if pod == null:
		return
	_clock += delta
	var glow := 1.2
	match _state:
		&"Nova_PlantWindup", &"Nova_Burst":
			glow = 3.0 + 1.2 * sin(_clock * 40.0)
		&"Steam_Out":
			glow = 0.2 if fmod(_clock, 0.3) < 0.2 else 0.9
		&"Death":
			glow = 0.0
	if _lens != null:
		_lens.emission_energy_multiplier = lerpf(_lens.emission_energy_multiplier, glow, clampf(delta * 16.0, 0.0, 1.0))
	_trail.advance(Vector3(pod.global_position.x, 0.0, pod.global_position.z) + Vector3(0.0, pod.floor_height, 0.0), _state == &"Kicked", COLOR_GOLD)
	if _clock < _next_puff:
		return
	match _state:
		&"Nova_PlantWindup":
			_next_puff = _clock + 0.09
			var side := pod.global_transform.basis.x * (1.0 if randf() > 0.5 else -1.0)
			_burst(0.75, CentipedeFx.PUFF, COLOR_STEAM, 2, 3.2, 0.35, 0.28, -0.6, side, 18.0)
		&"Steam_Out":
			_next_puff = _clock + 0.16
			_burst(1.25, CentipedeFx.PUFF, COLOR_STEAM, 2, 1.3, 0.8, 0.42, -1.4, Vector3.UP, 30.0)


func _on_state_changed(from: StringName, to: StringName) -> void:
	_state = to
	_next_puff = _clock
	if from == &"Nova_PlantWindup" and not to in [&"Nova_PlantWindup", &"Nova_Burst"] or to == &"Death":
		_clear_lanes()
	if from == &"Nova_PlantWindup" and not to in [&"Nova_PlantWindup", &"Nova_Burst"]:
		_clear_rings()
	if from == &"Kicked" and is_instance_valid(_landing_disc):
		_landing_disc.queue_free()


func _on_vfx_event(event_name: StringName, payload: Dictionary) -> void:
	var host := pod.get_parent()
	if host == null:
		return
	var ground := pod.global_position + Vector3(0.0, 0.08, 0.0)
	match event_name:
		&"nova_lines":
			_clear_lanes()
			var tint := COLOR_HOT if payload["second"] else COLOR_WARN
			var directions: Array[Vector3] = payload["directions"]
			for i in range(directions.size()):
				var direction := directions[i]
				var reach := pod.get_seed_reach(i, direction)
				if reach < 1.0:
					continue
				var points := PackedVector3Array([ground + direction * 0.45, ground + direction * reach])
				_lanes.append(CentipedeFx.lane(host, points, LANE_WIDTH, payload["duration"], tint))
				CentipedeFx.free_after(_lanes.back(), payload["duration"] + 0.1)
			for spot: Vector3 in payload.get("root_spots", []):
				# Stays until the seed gets there, then ThornSprout fills its own disc.
				var ring := CentipedeFx.ground_quad(host, spot + Vector3(0.0, 0.08, 0.0), pod.nova_attack.sprout_radius, CentipedeFx.TELEGRAPH_SHADER)
				(ring.material_override as ShaderMaterial).set_shader_parameter(&"color", tint)
				CentipedeFx.free_after(ring, payload["duration"] + spot.distance_to(pod.global_position) / pod.nova_attack.projectile_speed)
				_root_rings.append(ring)
		&"nova_burst_flash":
			_star(0.95, COLOR_HOT, 1.2)
			CentipedeFx.shockwave(host, ground, 1.3, COLOR_HOT, 0.26)
			_burst(1.2, CentipedeFx.PETAL, COLOR_LEAF, 8, 4.0, 0.8, 0.2, 5.0)
			_burst(1.2, CentipedeFx.PUFF, COLOR_STEAM, 5, 2.4, 0.5, 0.5, -0.8)
		&"hop_takeoff_dust":
			CentipedeFx.dust_ring(host, ground, 0.35, COLOR_DUST, 6, 1.8, 0.4, 0.4)
		&"hop_land_tap":
			CentipedeFx.dust_ring(host, ground, 0.45, COLOR_DUST, 8, 2.0, 0.45, 0.45)
			CentipedeFx.burst(host, ground, CentipedeFx.SPARK, COLOR_WARN, 5, 4.0, 0.2, 0.13, 8.0)
		&"care_pod_leaf_flakes":
			_star(0.8, COLOR_GOLD, 0.9)
			_burst(1.1, CentipedeFx.PETAL, COLOR_LEAF, 6, 3.0, 0.7, 0.18, 4.0)
		&"pod_kicked":
			_star(0.7, COLOR_GOLD, 1.3)
			_burst(0.7, CentipedeFx.SPARK, COLOR_GOLD, 12, 8.0, 0.28, 0.18, 6.0, payload["direction"], 40.0)
			_landing_disc = CentipedeFx.telegraph(host, payload["target"] + Vector3(0.0, 0.08, 0.0), pod.nova_attack.pop_radius, payload["duration"], COLOR_GOLD)
			CentipedeFx.free_after(_landing_disc, payload["duration"] + 0.1)
			_trauma(0.12)
		&"kicked_pop":
			ground.y = pod.floor_height + 0.08
			CentipedeFx.shockwave(host, ground, pod.nova_attack.pop_radius, COLOR_GOLD, 0.36, 0.3)
			_star(0.8, COLOR_GOLD, 1.7)
			_burst(0.8, CentipedeFx.PETAL, COLOR_LEAF, 14, 6.0, 0.9, 0.22, 5.0)
			_burst(0.8, CentipedeFx.PUFF, COLOR_STEAM, 8, 3.2, 0.6, 0.8, -0.8)
			_play_pop(host)
			_trauma(0.24)
		&"steam_out":
			_burst(1.2, CentipedeFx.PUFF, COLOR_STEAM, 8, 2.6, 0.8, 0.6, -1.2, Vector3.UP, 45.0)
		&"seed_pod_liberation_death":
			_burst(1.0, CentipedeFx.PETAL, COLOR_LEAF, 18, 4.5, 1.3, 0.22, 1.5)
			_burst(1.0, CentipedeFx.GLOW, Color("#FFE08A"), 10, 1.6, 1.3, 0.22, -0.8)
			_burst(0.8, CentipedeFx.PUFF, COLOR_STEAM, 5, 1.8, 0.7, 0.6, -0.9)


func _clear_lanes() -> void:
	for lane in _lanes:
		if is_instance_valid(lane):
			lane.queue_free()
	_lanes.clear()


func _clear_rings() -> void:
	for ring in _root_rings:
		if is_instance_valid(ring):
			ring.queue_free()
	_root_rings.clear()


func _burst(height: float, tex: Texture2D, color: Color, amount: int, speed: float, life: float, size: float, gravity: float, dir: Vector3 = Vector3.UP, spread: float = 75.0) -> void:
	CentipedeFx.burst(pod.get_parent(), pod.global_position + Vector3.UP * height, tex, color, amount, speed, life, size, gravity, dir, spread)


func _star(height: float, color: Color, size: float) -> void:
	var star := CentipedeFx.burst(pod.get_parent(), pod.global_position + Vector3.UP * height, CentipedeFx.STAR, color, 1, 0.01, 0.18, size, 0.0)
	star.scale_amount_min = 1.0


func _play_pop(host: Node) -> void:
	var player := AudioStreamPlayer3D.new()
	player.stream = POP_SOUND
	player.pitch_scale = 0.85
	player.bus = &"Impacts"
	host.add_child(player)
	player.global_position = pod.global_position
	player.finished.connect(player.queue_free)
	player.play()


func _trauma(amount: float) -> void:
	var cam := get_tree().get_first_node_in_group(&"main_camera") if is_inside_tree() else null
	if cam != null and cam.has_method(&"add_trauma"):
		cam.call(&"add_trauma", amount)


## Own copy of the lens material, so each pod lights up by itself.
func _collect_lens(node: Node) -> void:
	var mi := node as MeshInstance3D
	if mi != null and mi.mesh != null:
		for i in range(mi.mesh.get_surface_count()):
			var mat := mi.get_active_material(i) as StandardMaterial3D
			if mat == null or not mat.resource_name.contains("CyclopsLens"):
				continue
			if _lens == null:
				_lens = mat.duplicate() as StandardMaterial3D
				_lens.emission_enabled = true
				_lens.emission = COLOR_HOT
			mi.set_surface_override_material(i, _lens)
	for child in node.get_children():
		_collect_lens(child)
