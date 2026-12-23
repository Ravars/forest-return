class_name MulchSpitterVfx
extends Node3D
## Visual effects of The Mulch-Spitter's body. Listens to its combat_vfx_event; holds no gameplay.
## Globs and puddles draw themselves. Amber to crimson is danger for the player, gold is the player's doing.

const COLOR_WARN := Color("#FF9E2C")
const COLOR_SLUDGE := Color("#B8E827")
const COLOR_MOSS := Color("#6E9E2A")
const COLOR_GLASS := Color("#DDF3EC")
const COLOR_GOLD := Color("#FFD24A")
const COLOR_SMOKE := Color(0.16, 0.16, 0.14, 0.7)
const COLOR_SCREEN := Color("#45D9FF")
const COLOR_ANGRY := Color("#FF3B30")

var spitter: MulchSpitterEnemy
var _reticle_material: ShaderMaterial
var _panic_discs: Array[MeshInstance3D] = []
var _screen: StandardMaterial3D
var _state: StringName = &""
var _clock: float = 0.0
var _state_time: float = 0.0
var _next_puff: float = 0.0


func setup(p_spitter: MulchSpitterEnemy) -> void:
	spitter = p_spitter
	# The scene's plain ring becomes the shared danger disc; the glob takes it over in flight.
	var plane := PlaneMesh.new()
	plane.size = Vector2(2.0, 2.0)
	_reticle_material = ShaderMaterial.new()
	_reticle_material.shader = CentipedeFx.TELEGRAPH_SHADER
	_reticle_material.set_shader_parameter(&"color", COLOR_WARN)
	spitter.landing_reticle.mesh = plane
	spitter.landing_reticle.material_override = _reticle_material
	_collect_screen(spitter.model_root)
	spitter.combat_vfx_event.connect(_on_vfx_event)
	spitter.state_machine.state_changed.connect(func(_from: StringName, to: StringName) -> void:
		_state = to
		_state_time = 0.0
	)


func _process(delta: float) -> void:
	if spitter == null:
		return
	_clock += delta
	_state_time += delta
	var winding := _state == &"Attack_Windup" or _state == &"Panic_Splash"
	if _state == &"Attack_Windup":
		_reticle_material.set_shader_parameter(&"progress", 0.5 * clampf(_state_time / spitter.lob_attack.telegraph_duration, 0.0, 1.0))
	if _screen != null:
		_screen.emission = COLOR_ANGRY if winding and fmod(_clock, 0.16) < 0.1 else COLOR_SCREEN
		_screen.emission_energy_multiplier = 0.0 if _state == &"Death" else 1.6
	if _clock < _next_puff:
		return
	match _state:
		&"Move_Glide", &"Move_Retreat", &"Idle_Hover":
			_next_puff = _clock + 0.22
			_burst(0.2, CentipedeFx.PUFF, Color(COLOR_SCREEN, 0.35), 1, 0.8, 0.35, 0.3, 1.0, Vector3.DOWN)
		&"Move_GroundedHobble":
			_next_puff = _clock + 0.2
			_burst(0.9, CentipedeFx.DROP, COLOR_SLUDGE, 2, 1.8, 0.4, 0.16, 9.0)
			_burst(0.2, CentipedeFx.SPARK, COLOR_WARN, 2, 3.0, 0.2, 0.12, 6.0)
		&"Attack_Windup":
			_next_puff = _clock + 0.08
			_burst(1.1, CentipedeFx.BUBBLE, COLOR_SLUDGE, 1, 1.2, 0.4, 0.2, -1.0)


func _on_vfx_event(event_name: StringName, payload: Dictionary) -> void:
	var host := spitter.get_parent()
	if host == null:
		return
	match event_name:
		&"sludge_lob_released", &"panic_thrown":
			_burst(1.0, CentipedeFx.DROP, COLOR_SLUDGE, 8, 4.5, 0.4, 0.2, 9.0, spitter.movement.get_forward() + Vector3.UP, 35.0)
			_clear_panic_discs()
		&"sludge_reload_bubble":
			_burst(1.1, CentipedeFx.BUBBLE, COLOR_SLUDGE, 4, 1.4, 0.5, 0.2, -1.2)
		&"led_flicker":
			_star(0.8, COLOR_GOLD, 0.9)
			_burst(0.8, CentipedeFx.SPARK, COLOR_WARN, 6, 5.5, 0.22, 0.15, 8.0)
		&"dome_shatter":
			_star(1.2, COLOR_GOLD, 1.5)
			_burst(1.2, CentipedeFx.SHARD, COLOR_GLASS, 18, 7.0, 0.7, 0.2, 13.0)
			_burst(1.2, CentipedeFx.PETAL, COLOR_MOSS, 10, 4.0, 0.9, 0.2, 5.0)
			CentipedeFx.shockwave(host, _ground(), 1.4, COLOR_GOLD, 0.3)
			_trauma(0.16)
		&"dome_break_stagger":
			CentipedeFx.dust_ring(host, _ground(), 0.5, Color(0.66, 0.60, 0.52, 0.7), 8, 2.0, 0.45, 0.45)
		&"panic_windup":
			_clear_panic_discs()
			var attack := spitter.lob_attack
			for spot: Vector3 in payload["spots"]:
				var disc := CentipedeFx.ground_quad(host, spot + Vector3(0.0, 0.08, 0.0), attack.panic_puddle_radius, CentipedeFx.TELEGRAPH_SHADER)
				(disc.material_override as ShaderMaterial).set_shader_parameter(&"color", COLOR_WARN)
				CentipedeFx.animate(disc, &"progress", 0.0, 0.5, attack.panic_windup, false)
				CentipedeFx.free_after(disc, attack.panic_windup + 0.1)
				_panic_discs.append(disc)
		&"panic_cancelled":
			_clear_panic_discs()
		&"botanical_liberation_death":
			_burst(0.8, CentipedeFx.PUFF, COLOR_SMOKE, 6, 2.0, 0.7, 0.7, -1.0)
			_burst(1.0, CentipedeFx.PETAL, COLOR_MOSS, 14, 3.6, 1.2, 0.2, 1.5)
			_burst(1.0, CentipedeFx.GLOW, Color("#C8F070"), 12, 1.6, 1.4, 0.24, -1.2)


func _clear_panic_discs() -> void:
	for disc in _panic_discs:
		if is_instance_valid(disc):
			disc.queue_free()
	_panic_discs.clear()


func _ground() -> Vector3:
	return spitter.global_position + Vector3(0.0, 0.08, 0.0)


func _burst(height: float, tex: Texture2D, color: Color, amount: int, speed: float, life: float, size: float, gravity: float, dir: Vector3 = Vector3.UP, spread: float = 75.0) -> void:
	CentipedeFx.burst(spitter.get_parent(), spitter.global_position + Vector3.UP * height, tex, color, amount, speed, life, size, gravity, dir.normalized(), spread)


func _star(height: float, color: Color, size: float) -> void:
	var star := CentipedeFx.burst(spitter.get_parent(), spitter.global_position + Vector3.UP * height, CentipedeFx.STAR, color, 1, 0.01, 0.18, size, 0.0)
	star.scale_amount_min = 1.0


func _trauma(amount: float) -> void:
	var cam := get_tree().get_first_node_in_group(&"main_camera") if is_inside_tree() else null
	if cam != null and cam.has_method(&"add_trauma"):
		cam.call(&"add_trauma", amount)


## Own copy of the screen material, so each spitter blinks by itself.
func _collect_screen(node: Node) -> void:
	var mi := node as MeshInstance3D
	if mi != null and mi.mesh != null:
		for i in range(mi.mesh.get_surface_count()):
			var mat := mi.get_active_material(i) as StandardMaterial3D
			if mat == null or not mat.resource_name.contains("LEDCyan"):
				continue
			if _screen == null:
				_screen = mat.duplicate() as StandardMaterial3D
				_screen.emission_enabled = true
			mi.set_surface_override_material(i, _screen)
	for child in node.get_children():
		_collect_screen(child)
