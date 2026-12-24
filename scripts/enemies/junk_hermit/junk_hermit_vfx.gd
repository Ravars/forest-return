class_name JunkHermitVfx
extends Node3D
## Every visual effect of The Junk-Hermit; holds no gameplay.
## Amber to crimson is danger for the player, gold is a shell the player sent flying.

const COLOR_WARN := Color("#FF9E2C")
const COLOR_HOT := Color("#FF2A1C")
const COLOR_GOLD := Color("#FFD24A")
const COLOR_RUST := Color("#B4512C")
const COLOR_DUST := Color(0.62, 0.55, 0.46, 0.75)

var hermit: JunkHermitEnemy
var _eyes: StandardMaterial3D = null
var _disc: MeshInstance3D = null
var _state: StringName = &""
var _clock: float = 0.0
var _next_puff: float = 0.0


func setup(p_hermit: JunkHermitEnemy) -> void:
	hermit = p_hermit
	_collect_eyes(hermit.model_root)
	hermit.combat_vfx_event.connect(_on_vfx_event)
	hermit.state_machine.state_changed.connect(_on_state_changed)
	hermit.shell_lost.connect(_on_shell_lost)


func show_disc() -> void:
	clear_disc()
	_disc = CentipedeFx.telegraph(hermit.get_parent(), _ground(), hermit.hermit_data.slam_radius, hermit.hermit_data.windup_duration, COLOR_WARN)


func clear_disc() -> void:
	if is_instance_valid(_disc):
		_disc.queue_free()
	_disc = null


func _exit_tree() -> void:
	clear_disc()


func _process(delta: float) -> void:
	if hermit == null:
		return
	_clock += delta
	if _eyes != null:
		# Never fully dark: the two lamps are how the player tells it from clutter.
		var glow := 1.5
		var color := COLOR_WARN
		match _state:
			&"Hidden":
				glow = 1.1 + 0.5 * sin(_clock * 3.0)
			&"Slam_Windup":
				glow = 4.0 if fmod(_clock, 0.14) < 0.08 else 1.2
				color = COLOR_HOT
			&"Slam_Recover", &"Wear_Struggle", &"Shell_Off", &"Hit_React":
				glow = 1.8 if fmod(_clock, 0.36) < 0.12 else 0.3
			&"Death":
				glow = 0.0
		_eyes.emission = _eyes.emission.lerp(color, clampf(delta * 12.0, 0.0, 1.0))
		_eyes.emission_energy_multiplier = lerpf(_eyes.emission_energy_multiplier, glow, clampf(delta * 18.0, 0.0, 1.0))
	if _clock >= _next_puff:
		_puff()


func _puff() -> void:
	_next_puff = _clock + 0.16
	var host := hermit.get_parent()
	match _state:
		&"Hidden":
			# A glint over the rim: gives it away from behind too.
			_next_puff = _clock + 1.7
			_star(hermit.global_position + Vector3(0.0, 1.15, 0.0), COLOR_WARN, 0.75)
		&"Walk":
			_next_puff = _clock + 0.28
			CentipedeFx.burst(host, _ground(), CentipedeFx.PUFF, Color(COLOR_DUST, 0.4), 2, 1.0, 0.4, 0.35, -0.4)
		&"Naked_Run":
			CentipedeFx.burst(host, _ground(), CentipedeFx.PUFF, Color(COLOR_DUST, 0.55), 2, 1.4, 0.4, 0.4, -0.4)
			CentipedeFx.burst(host, hermit.global_position + Vector3(0.0, 1.1, 0.0), CentipedeFx.DROP, Color("#BFE8FF"), 1, 3.0, 0.45, 0.16, 9.0)
		&"Dig":
			CentipedeFx.burst(host, _ground() + hermit.movement.get_forward() * 0.6, CentipedeFx.SHARD, COLOR_RUST, 3, 4.5, 0.5, 0.2, 13.0)
			CentipedeFx.burst(host, _ground() + hermit.movement.get_forward() * 0.6, CentipedeFx.PUFF, COLOR_DUST, 2, 1.6, 0.5, 0.5, -0.5)
		&"Wear_Struggle":
			CentipedeFx.burst(host, hermit.global_position + Vector3(0.0, 0.6, 0.0), CentipedeFx.SPARK, COLOR_WARN, 2, 4.0, 0.25, 0.15, 9.0)


func _on_state_changed(_from: StringName, to: StringName) -> void:
	_state = to
	_next_puff = _clock
	if to != &"Slam_Windup":
		clear_disc()


func _on_shell_lost(flying: JunkHermitShell) -> void:
	# Gold trail behind whatever the player sent away.
	var trail := CentipedeFx.make_particles(CentipedeFx.GLOW, COLOR_GOLD, 16, 0.4, 0.35, 0.7, 0.0)
	trail.local_coords = false
	trail.position.y = 0.4
	flying.add_child(trail)
	trail.emitting = true


func _on_vfx_event(event_name: StringName, payload: Dictionary) -> void:
	var host := hermit.get_parent()
	if host == null:
		return
	var middle := hermit.global_position + Vector3(0.0, 0.7, 0.0)
	match event_name:
		&"slam":
			CentipedeFx.shockwave(host, _ground(), hermit.hermit_data.slam_radius, COLOR_HOT, 0.32)
			CentipedeFx.dust_ring(host, _ground(), 0.9, COLOR_DUST, 16, 4.6)
			CentipedeFx.burst(host, _ground(), CentipedeFx.SHARD, Color("#8A7A66"), 12, 5.5, 0.55, 0.2, 14.0)
			_trauma(0.22)
		&"shell_dented":
			CentipedeFx.burst(host, middle, CentipedeFx.SPARK, Color.WHITE, 7, 6.0, 0.22, 0.16, 8.0)
			_shake_model(payload["direction"])
		&"shell_off":
			_star(middle, COLOR_GOLD, 2.4)
			CentipedeFx.burst(host, middle, CentipedeFx.SPARK, COLOR_GOLD, 16, 8.0, 0.3, 0.2, 8.0)
			_trauma(0.15)
		&"shell_on":
			_star(middle, COLOR_WARN, 1.5)
			CentipedeFx.dust_ring(host, _ground(), 0.6, COLOR_DUST, 8, 2.4)
		&"hermit_death":
			CentipedeFx.burst(host, middle, CentipedeFx.SHARD, COLOR_RUST, 14, 6.5, 0.7, 0.22, 14.0)
			CentipedeFx.burst(host, middle, CentipedeFx.PUFF, COLOR_DUST, 7, 2.2, 0.8, 0.8, -0.8)
			_trauma(0.1)


func _shake_model(direction: Vector3) -> void:
	var root := hermit.model_root
	var tw := root.create_tween()
	tw.tween_property(root, ^"position", hermit.global_basis.inverse() * direction * 0.14, 0.04)
	tw.tween_property(root, ^"position", Vector3.ZERO, 0.22).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _ground() -> Vector3:
	return hermit.global_position + Vector3(0.0, 0.08, 0.0)


func _star(at: Vector3, color: Color, size: float) -> void:
	var star := CentipedeFx.burst(hermit.get_parent(), at, CentipedeFx.STAR, color, 1, 0.01, 0.18, size, 0.0)
	star.scale_amount_min = 1.0


func _trauma(amount: float) -> void:
	var cam := get_tree().get_first_node_in_group(&"main_camera") if is_inside_tree() else null
	if cam != null and cam.has_method(&"add_trauma"):
		cam.call(&"add_trauma", amount)


## Own copy of the lamp material, so each hermit blinks by itself.
func _collect_eyes(node: Node) -> void:
	for found in node.find_children("*", "MeshInstance3D", true, false):
		var mi := found as MeshInstance3D
		for i in range(mi.mesh.get_surface_count()):
			var mat := mi.get_active_material(i) as StandardMaterial3D
			if mat == null or not mat.resource_name.contains("EyeGlow"):
				continue
			if _eyes == null:
				_eyes = mat.duplicate() as StandardMaterial3D
				_eyes.emission_enabled = true
				_eyes.emission = COLOR_WARN
			mi.set_surface_override_material(i, _eyes)
