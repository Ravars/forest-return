class_name LotusTenderVfx
extends Node3D
## Every visual effect of The Lotus-Tender; holds no gameplay.
## Mint light mends enemies, gold light means the player holds the ring.

const RING_SHADER := preload("res://assets/vfx/enemies/shaders/fx_sanctuary.gdshader")
const COLOR_MINT := Color("#4DFFBE")
const COLOR_GOLD := Color("#FFD24A")
const COLOR_WATER := Color("#58B4D1")
const COLOR_GLASS := Color("#BFE9F5")
const COLOR_PETAL := Color("#FFFDF2")
const COLOR_POLLEN := Color("#FFE07A")

var tender: LotusTenderEnemy
var fan := SweepFan.new()
var _ring: MeshInstance3D
var _ring_material := ShaderMaterial.new()
var _motes: CPUParticles3D
var _parts: Dictionary = {}
var _color := COLOR_MINT
var _open: float = 0.0
var _wanted: float = 0.0


func setup(p_tender: LotusTenderEnemy) -> void:
	tender = p_tender
	for id: String in ["Tender_Water", "Tender_Glass", "Tender_Broken"]:
		_parts[id] = tender.model_root.find_child(id, true, false)
	(_parts["Tender_Broken"] as Node3D).visible = false
	_ring = MeshInstance3D.new()
	var quad := PlaneMesh.new()
	quad.size = Vector2(2.0, 2.0)
	_ring.mesh = quad
	_ring_material.shader = RING_SHADER
	_ring.material_override = _ring_material
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.position.y = 0.065
	_ring.visible = false
	add_child(_ring)
	add_child(fan)
	_motes = CentipedeFx.make_particles(CentipedeFx.GLOW, COLOR_POLLEN, 8, 0.4, 2.2, 0.16, 0.25)
	_motes.explosiveness = 0.0
	_motes.position.y = 1.9
	add_child(_motes)
	_motes.emitting = true
	tender.combat_vfx_event.connect(_on_vfx_event)


func open_ring(is_open: bool) -> void:
	_wanted = 1.0 if is_open else 0.0


func is_ring_visible() -> bool:
	return _ring.visible


func pulse_ring() -> void:
	var tw := create_tween()
	CentipedeFx.tween_param(tw, _ring_material, &"pulse", 0.0, 1.0, 0.7)


func show_heal(who: Node3D, is_player: bool) -> void:
	var host := tender.get_parent()
	CentipedeFx.burst(host, who.global_position + Vector3(0.0, 0.5, 0.0), CentipedeFx.GLOW, COLOR_GOLD if is_player else COLOR_MINT, 6, 1.6, 0.7, 0.35, -1.5)
	CentipedeFx.burst(host, who.global_position + Vector3(0.0, 1.0, 0.0), CentipedeFx.PETAL, COLOR_PETAL, 3, 1.8, 0.8, 0.18, 0.5)


func show_swipe(progress: float) -> void:
	var half := deg_to_rad(tender.tender_data.swipe_arc_degrees * 0.5)
	var eye := tender.global_position + Vector3(0.0, 0.7, 0.0)
	fan.show_fan(tender, eye, tender.movement.get_forward(), half, -half, tender.tender_data.swipe_reach, progress, 1.0 if progress > 0.75 else 0.0, LightPainter.COLOR_WARN if progress <= 0.75 else LightPainter.COLOR_HOT)


func show_broken() -> void:
	(_parts["Tender_Water"] as Node3D).visible = false
	(_parts["Tender_Glass"] as Node3D).visible = false
	(_parts["Tender_Broken"] as Node3D).visible = true
	var host := tender.get_parent()
	var at := tender.global_position + Vector3(0.0, 1.35, 0.0)
	CentipedeFx.burst(host, at, CentipedeFx.SHARD, COLOR_GLASS, 18, 6.0, 0.8, 0.22, 13.0)
	CentipedeFx.burst(host, at, CentipedeFx.DROP, COLOR_WATER, 20, 5.5, 0.8, 0.24, 14.0)
	CentipedeFx.shockwave(host, tender.global_position + Vector3(0.0, 0.08, 0.0), 2.4, COLOR_WATER, 0.4)
	CentipedeFx.puddle(host, tender.global_position, 1.5, 4.0, COLOR_WATER, Color("#1E5F78"), 0.7)


func _process(delta: float) -> void:
	if tender == null:
		return
	_open = move_toward(_open, _wanted, delta * (2.2 if _wanted > 0.0 else 4.0))
	_ring.visible = _open > 0.01
	if not _ring.visible:
		return
	var radius := tender.get_ring_radius()
	_ring.scale = Vector3(radius, 1.0, radius)
	_color = _color.lerp(COLOR_GOLD if tender.is_ring_players() else COLOR_MINT, clampf(delta * 10.0, 0.0, 1.0))
	_ring_material.set_shader_parameter(&"grow", smoothstep(0.0, 1.0, _open))
	_ring_material.set_shader_parameter(&"alpha", _open)
	_ring_material.set_shader_parameter(&"color", _color)


func _on_vfx_event(event_name: StringName, _payload: Dictionary) -> void:
	var host := tender.get_parent()
	if host == null:
		return
	var forward := tender.movement.get_forward()
	match event_name:
		&"swipe":
			var frame := Transform3D(tender.global_basis.orthonormalized(), tender.global_position + Vector3(0.0, 0.8, 0.0))
			CentipedeFx.slash(host, frame, 0.6, tender.tender_data.swipe_reach, -70.0, 140.0, COLOR_POLLEN, 0.22, 0.2)
			CentipedeFx.burst(host, tender.global_position + Vector3(0.0, 0.8, 0.0) + forward * 1.4, CentipedeFx.PUFF, Color(COLOR_POLLEN, 0.7), 10, 3.2, 0.7, 0.7, -0.4, forward, 65.0)
		&"tender_death":
			_motes.emitting = false
			CentipedeFx.burst(host, tender.global_position + Vector3(0.0, 1.8, 0.0), CentipedeFx.PETAL, COLOR_PETAL, 20, 3.6, 1.6, 0.28, 0.8)
			CentipedeFx.burst(host, tender.global_position + Vector3(0.0, 1.8, 0.0), CentipedeFx.GLOW, COLOR_POLLEN, 12, 2.4, 1.2, 0.5, -0.5)
		&"tender_crash":
			CentipedeFx.dust_ring(host, tender.global_position + Vector3(0.0, 0.08, 0.0), 0.7, Color(0.8, 0.78, 0.7, 0.6), 8, 2.4)
