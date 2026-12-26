class_name DesertEnemyVfx
extends Node3D
## What the effects of the four Floor 4 enemies share; holds no gameplay.
## Amber to crimson is danger for the player, gold is something the player sent back.

const COLOR_WARN := Color("#FF9E2C")
const COLOR_HOT := Color("#FF2A1C")
const COLOR_GOLD := Color("#FFD24A")
const COLOR_SAND := Color(0.86, 0.76, 0.60, 0.7)
const COLOR_CACTUS := Color("#6FA465")

var _enemy: EnemyBase = null
var _state: StringName = &""
var _clock: float = 0.0
var _next_puff: float = 0.0
var _eyes: StandardMaterial3D = null
var _warnings: Array[MeshInstance3D] = []


func setup(p_enemy: EnemyBase) -> void:
	_enemy = p_enemy
	_collect_eyes()
	_enemy.combat_vfx_event.connect(_on_vfx_event)
	_enemy.state_machine.state_changed.connect(_on_state_changed)


func _process(delta: float) -> void:
	if _enemy == null:
		return
	_clock += delta
	if _eyes != null:
		var look := _eye_look()
		_eyes.emission = _eyes.emission.lerp(look[0], clampf(delta * 12.0, 0.0, 1.0))
		_eyes.emission_energy_multiplier = lerpf(_eyes.emission_energy_multiplier, look[1], clampf(delta * 18.0, 0.0, 1.0))
	if _clock >= _next_puff:
		_next_puff = _clock + _puff(_enemy.get_parent())


## Virtual: [colour, glow] of the eye lamps in the present state.
func _eye_look() -> Array:
	return [COLOR_WARN, 1.5]


## Virtual: small effects that repeat. Returns the seconds until the next one.
func _puff(_host: Node) -> float:
	return 0.2


## Virtual.
func _on_vfx_event(_event_name: StringName, _payload: Dictionary) -> void:
	pass


func _on_state_changed(_from: StringName, to: StringName) -> void:
	_state = to
	_next_puff = _clock
	if not String(to).ends_with("Windup") and to != &"Aim":
		clear_warnings()


func add_warning(shape: MeshInstance3D) -> void:
	_warnings.append(shape)


func clear_warnings() -> void:
	for shape in _warnings:
		if is_instance_valid(shape):
			shape.queue_free()
	_warnings.clear()


func _exit_tree() -> void:
	clear_warnings()


func blinking(fast: bool) -> Array:
	return [COLOR_HOT, 4.0 if fmod(_clock, 0.14) < 0.08 else 1.2] if fast else [COLOR_WARN, 1.8 if fmod(_clock, 0.36) < 0.12 else 0.3]


func ground() -> Vector3:
	return _enemy.global_position + Vector3(0.0, 0.08, 0.0)


func star(at: Vector3, color: Color, size: float) -> void:
	CentipedeFx.burst(_enemy.get_parent(), at, CentipedeFx.STAR, color, 1, 0.01, 0.18, size, 0.0).scale_amount_min = 1.0


func trauma(amount: float) -> void:
	var cam := get_tree().get_first_node_in_group(&"main_camera") if is_inside_tree() else null
	if cam != null and cam.has_method(&"add_trauma"):
		cam.call(&"add_trauma", amount)


## Own copy of the lamp material, so each one blinks by itself.
func _collect_eyes() -> void:
	for found in _enemy.model_root.find_children("*", "MeshInstance3D", true, false):
		var mi := found as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(i) as StandardMaterial3D
			if mat == null or not mat.resource_name.contains("EyeGlow"):
				continue
			if _eyes == null:
				_eyes = mat.duplicate() as StandardMaterial3D
				_eyes.emission_enabled = true
				_eyes.emission = COLOR_WARN
			mi.set_surface_override_material(i, _eyes)
