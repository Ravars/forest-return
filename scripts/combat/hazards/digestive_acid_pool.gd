class_name DigestiveAcidPool
extends Node3D
## Wide, sizzling crimson-rimmed (#B82334) digestive acid pool (#D4FF33) spawned by
## 10 — The Pitcher-Mortar. Deals periodic acid damage and applies Armor Melt (1.35x incoming
## damage vulnerability) to players standing inside, restoring cleanly on exit or expiry.

const COLOR_ACID_CORE := Color(0.831373, 1.0, 0.2, 0.42) # #D4FF33
const COLOR_CRIMSON_RIM := Color(0.721569, 0.137255, 0.203922, 0.88) # #B82334

var radius: float = 2.4
var lifetime: float = 5.5
var tick_interval: float = 0.75
var tick_damage: float = 7.0
var armor_melt_multiplier: float = 1.35
var source_entity: Node = null

var _elapsed: float = 0.0
var _tick_timer: float = 0.2
var _melted_players: Dictionary = {} # instance_id -> { "health": HealthComponent, "orig_mult": float }
var _disc_mat: StandardMaterial3D
var _rim_mat: StandardMaterial3D
var _rim_mesh: MeshInstance3D


static func spawn_at(
	parent: Node,
	world_pos: Vector3,
	p_radius: float = 2.4,
	p_lifetime: float = 5.5,
	p_tick_damage: float = 7.0,
	p_armor_melt_mult: float = 1.35,
	p_source: Node = null
) -> DigestiveAcidPool:
	var pool := DigestiveAcidPool.new()
	pool.name = "DigestiveAcidPool"
	pool.radius = maxf(p_radius, 0.8)
	pool.lifetime = maxf(p_lifetime, 0.5)
	pool.tick_damage = maxf(p_tick_damage, 1.0)
	pool.armor_melt_multiplier = maxf(p_armor_melt_mult, 1.0)
	pool.source_entity = p_source
	pool.position = Vector3(world_pos.x, 0.05, world_pos.z)
	parent.add_child(pool)
	pool.global_position = Vector3(world_pos.x, 0.05, world_pos.z)
	return pool


func _ready() -> void:
	_build_visuals()


func _exit_tree() -> void:
	_restore_all_melted_players()


func _build_visuals() -> void:
	_disc_mat = StandardMaterial3D.new()
	_disc_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_disc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_disc_mat.albedo_color = COLOR_ACID_CORE

	var disc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = 0.05
	cyl.radial_segments = 24
	cyl.material = _disc_mat
	disc.mesh = cyl
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(disc)

	_rim_mat = StandardMaterial3D.new()
	_rim_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_rim_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_rim_mat.albedo_color = COLOR_CRIMSON_RIM

	_rim_mesh = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = maxf(radius - 0.18, 0.25)
	torus.outer_radius = radius
	torus.rings = 24
	torus.ring_segments = 8
	torus.material = _rim_mat
	_rim_mesh.mesh = torus
	_rim_mesh.position.y = 0.04
	_rim_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_rim_mesh)


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if _rim_mesh != null:
		var pulse := 1.0 + sin(_elapsed * 6.0) * 0.035
		_rim_mesh.scale = Vector3(pulse, 1.0, pulse)

	_update_armor_melt_presence()

	_tick_timer -= delta
	if _tick_timer <= 0.0:
		_tick_timer = tick_interval
		_apply_acid_tick()

	if _elapsed >= lifetime:
		_restore_all_melted_players()
		queue_free()
	elif _elapsed >= lifetime - 0.8:
		var fade := clampf((lifetime - _elapsed) / 0.8, 0.0, 1.0)
		if _disc_mat != null:
			_disc_mat.albedo_color.a = COLOR_ACID_CORE.a * fade
		if _rim_mat != null:
			_rim_mat.albedo_color.a = COLOR_CRIMSON_RIM.a * fade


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
					_melted_players[pid] = {"health": hc, "orig_mult": hc.damage_multiplier}
					hc.damage_multiplier = maxf(hc.damage_multiplier, armor_melt_multiplier)

	# Restore any player who stepped out of the acid pool
	for pid in _melted_players.keys():
		if not still_inside.has(pid):
			var info: Dictionary = _melted_players[pid]
			var hc := info.get("health") as HealthComponent
			if is_instance_valid(hc):
				hc.damage_multiplier = float(info.get("orig_mult", 1.0))
			_melted_players.erase(pid)


func _restore_all_melted_players() -> void:
	for pid in _melted_players.keys():
		var info: Dictionary = _melted_players[pid]
		var hc := info.get("health") as HealthComponent
		if is_instance_valid(hc):
			hc.damage_multiplier = float(info.get("orig_mult", 1.0))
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
