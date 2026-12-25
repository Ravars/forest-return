class_name DigestiveAcidPool
extends Node3D
## Wide, sizzling crimson-rimmed (#B82334) digestive acid pool (#D4FF33) spawned by
## 10 — The Pitcher-Mortar. Deals periodic acid damage and applies Armor Melt (1.35x incoming
## damage vulnerability) to players standing inside, restoring cleanly on exit or expiry.

const COLOR_ACID := Color("#D4FF33")
const COLOR_STEAM := Color(0.80, 0.92, 0.45, 0.26)
const POOL_SHADER := preload("res://assets/enemies/pitcher_mortar/vfx/fx_acid_pool.gdshader")
const FADE_TIME := 0.8

var radius: float = 2.4
var lifetime: float = 5.5
var tick_interval: float = 0.75
var tick_damage: float = 7.0
var armor_melt_multiplier: float = 1.35
var source_entity: Node = null

var _elapsed: float = 0.0
var _tick_timer: float = 0.2
var _melted_players: Dictionary = {} # instance_id -> HealthComponent
var _heat: float = 1.0
var _disc_mat: ShaderMaterial
var _clouds: Array[CPUParticles3D] = []


static func spawn_at(
	parent: Node,
	world_pos: Vector3,
	p_radius: float = 2.4,
	p_lifetime: float = 5.5,
	p_tick_damage: float = 7.0,
	p_armor_melt_mult: float = 1.35,
	p_source: Variant = null # May be gone already.
) -> DigestiveAcidPool:
	var pool := DigestiveAcidPool.new()
	pool.name = "DigestiveAcidPool"
	pool.radius = maxf(p_radius, 0.8)
	pool.lifetime = maxf(p_lifetime, 0.5)
	pool.tick_damage = maxf(p_tick_damage, 1.0)
	pool.armor_melt_multiplier = maxf(p_armor_melt_mult, 1.0)
	pool.source_entity = p_source if is_instance_valid(p_source) else null
	pool.position = Vector3(world_pos.x, 0.05, world_pos.z)
	parent.add_child(pool)
	pool.global_position = Vector3(world_pos.x, 0.05, world_pos.z)
	return pool


func _ready() -> void:
	_build_visuals()


func _exit_tree() -> void:
	_restore_all_melted_players()


func _build_visuals() -> void:
	var disc := CentipedeFx.ground_quad(self, global_position + Vector3(0.0, 0.02, 0.0), radius, POOL_SHADER)
	_disc_mat = disc.material_override as ShaderMaterial
	_disc_mat.set_shader_parameter(&"seed", fposmod(position.x * 3.7 + position.z * 1.9, 10.0))
	CentipedeFx.tween_param(disc.create_tween(), _disc_mat, &"grow", 0.55, 1.0, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_add_cloud(CentipedeFx.make_particles(CentipedeFx.BUBBLE, COLOR_ACID, 7, 0.9, 0.7, 0.3, -0.4), 0.8)
	_add_cloud(CentipedeFx.make_particles(CentipedeFx.DROP, COLOR_ACID, 6, 2.6, 0.45, 0.13, 8.0), 0.85)
	_add_cloud(CentipedeFx.make_particles(CentipedeFx.PUFF, COLOR_STEAM, 6, 0.7, 1.5, 0.9, -0.5), 0.75)


## Bubbles, sizzling drops and steam all over the pool.
func _add_cloud(p: CPUParticles3D, spread_part: float) -> void:
	p.explosiveness = 0.0
	p.spread = 20.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_height = 0.05
	p.emission_ring_radius = radius * spread_part
	p.emission_ring_inner_radius = 0.0
	p.position.y = 0.12
	add_child(p)
	p.emitting = true
	_clouds.append(p)


func _physics_process(delta: float) -> void:
	_elapsed += delta
	_heat = maxf(_heat - delta * 3.5, 0.0)
	_disc_mat.set_shader_parameter(&"heat", _heat)

	_update_armor_melt_presence()

	_tick_timer -= delta
	if _tick_timer <= 0.0:
		_tick_timer = tick_interval
		_apply_acid_tick()

	if _elapsed >= lifetime:
		_restore_all_melted_players()
		queue_free()
	elif _elapsed >= lifetime - FADE_TIME:
		_disc_mat.set_shader_parameter(&"alpha", clampf((lifetime - _elapsed) / FADE_TIME, 0.0, 1.0))
		for cloud in _clouds:
			cloud.emitting = false


func _update_armor_melt_presence() -> void:
	if get_tree() == null:
		return
	var still_inside: Dictionary = {}
	for node in get_tree().get_nodes_in_group(&"player"):
		if not (node is Node3D):
			continue
		var p := node as Node3D
		var diff := p.global_position - global_position
		if Vector2(diff.x, diff.z).length() <= radius:
			var pid := p.get_instance_id()
			still_inside[pid] = true
			if not _melted_players.has(pid):
				var hc := p.get_node_or_null("HealthComponent") as HealthComponent
				if hc != null and not hc.is_dead:
					_melted_players[pid] = hc
					hc.set_damage_modifier(self, &"armor_melt", armor_melt_multiplier)

	# Restore any player who stepped out of the acid pool
	for pid in _melted_players.keys():
		if not still_inside.has(pid):
			if is_instance_valid(_melted_players[pid]):
				(_melted_players[pid] as HealthComponent).clear_damage_modifier(self)
			_melted_players.erase(pid)


func _restore_all_melted_players() -> void:
	for pid in _melted_players.keys():
		if is_instance_valid(_melted_players[pid]):
			(_melted_players[pid] as HealthComponent).clear_damage_modifier(self)
	_melted_players.clear()


func _apply_acid_tick() -> void:
	if get_tree() == null:
		return
	for node in get_tree().get_nodes_in_group(&"player"):
		if not (node is Node3D):
			continue
		var p := node as Node3D
		var diff := p.global_position - global_position
		if Vector2(diff.x, diff.z).length() <= radius:
			var hurtbox := p.get_node_or_null("Hurtbox3D") as Hurtbox3D
			if hurtbox != null and not hurtbox.invulnerable:
				var hd := HitData.create(tick_damage, HitData.HitStrength.LIGHT, 0.0, Vector3.ZERO, source_entity, 0.0, false)
				hurtbox.receive_hit(hd)
				_heat = 1.0
				CentipedeFx.burst(self, p.global_position + Vector3(0.0, 0.25, 0.0), CentipedeFx.DROP, COLOR_ACID, 7, 3.6, 0.4, 0.18, 10.0)
				CentipedeFx.burst(self, p.global_position + Vector3(0.0, 0.4, 0.0), CentipedeFx.PUFF, COLOR_STEAM, 3, 1.2, 0.6, 0.6, -1.0)
