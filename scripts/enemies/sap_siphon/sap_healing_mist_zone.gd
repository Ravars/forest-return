class_name SapHealingMistZone
extends Area3D
## Luminous Bio-Mint (#2CF2B3) healing mist dropped when The Sap-Siphon shatters on death.
## Rewards aggressive diving: heals the player once when they step or dash through the mist.
## Soft petal edge, a big plus and rising plus signs: it must never look like a danger zone.

signal player_healed(player: Node3D, amount: float)

const COLOR_BIO_MINT := Color("#2CF2B3")
const COLOR_LIGHT := Color("#D9FFF0")
const MIST_SHADER := preload("res://assets/enemies/sap_siphon/vfx/fx_healing_mist.gdshader")
const FADE_TIME := 0.8

var heal_amount: float = 20.0
var radius: float = 2.6
var lifetime: float = 5.5

var _elapsed: float = 0.0
var _consumed: bool = false
var _disc: MeshInstance3D
var _disc_mat: ShaderMaterial
var _clouds: Array[CPUParticles3D] = []


static func spawn_at(
	parent: Node,
	world_pos: Vector3,
	p_heal_amount: float = 20.0,
	p_radius: float = 2.6,
	p_lifetime: float = 5.5
) -> SapHealingMistZone:
	var zone := SapHealingMistZone.new()
	zone.name = "SapHealingMistZone"
	zone.heal_amount = p_heal_amount
	zone.radius = p_radius
	zone.lifetime = p_lifetime
	zone.position = Vector3(world_pos.x, 0.05, world_pos.z)
	parent.add_child(zone)
	zone.global_position = Vector3(world_pos.x, 0.05, world_pos.z)
	return zone


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2 # Player body layer
	monitoring = true
	monitorable = false

	var col := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = radius
	cyl.height = 1.6
	col.shape = cyl
	col.position = Vector3(0.0, 0.8, 0.0)
	add_child(col)

	_build_visuals()
	body_entered.connect(_on_body_entered)


func _build_visuals() -> void:
	_disc = CentipedeFx.ground_quad(self, global_position + Vector3(0.0, 0.03, 0.0), radius, MIST_SHADER)
	_disc_mat = _disc.material_override as ShaderMaterial
	_disc_mat.set_shader_parameter(&"color", COLOR_BIO_MINT)
	CentipedeFx.tween_param(_disc.create_tween(), _disc_mat, &"grow", 0.1, 1.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_add_cloud(SapSiphonVfx.make_plus_particles(COLOR_LIGHT, 9, 1.5, 0.42, 1.3), 0.75)
	_add_cloud(CentipedeFx.make_particles(CentipedeFx.PUFF, Color(COLOR_BIO_MINT, 0.22), 9, 0.4, 1.8, 1.1, -0.25), 0.8)
	_add_cloud(CentipedeFx.make_particles(CentipedeFx.GLOW, COLOR_BIO_MINT, 10, 0.8, 1.4, 0.24, -0.5), 0.9)


func _add_cloud(p: CPUParticles3D, spread_part: float) -> void:
	p.explosiveness = 0.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_height = 0.2
	p.emission_ring_radius = radius * spread_part
	p.emission_ring_inner_radius = 0.0
	p.position.y = 0.25
	add_child(p)
	p.emitting = true
	_clouds.append(p)


## The whole pool is drawn into the healed player.
func _play_gather(player: Node3D) -> void:
	var host := get_parent()
	var disc := CentipedeFx.ground_quad(host, player.global_position + Vector3(0.0, 0.09, 0.0), radius, MIST_SHADER)
	var mat := disc.material_override as ShaderMaterial
	mat.set_shader_parameter(&"color", COLOR_BIO_MINT)
	CentipedeFx.animate(disc, &"grow", 1.0, 0.05, 0.28, true)
	var signs := SapSiphonVfx.make_plus_particles(COLOR_LIGHT, 9, 0.9, 0.4, 2.6)
	signs.one_shot = true
	signs.explosiveness = 0.7
	signs.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	signs.emission_sphere_radius = 0.7
	host.add_child(signs)
	signs.global_position = player.global_position + Vector3(0.0, 0.7, 0.0)
	signs.emitting = true
	CentipedeFx.free_after(signs, 1.4)
	CentipedeFx.column(host, player.global_position, 0.8, 0.55, 2.2, COLOR_BIO_MINT, 0.0, 0.45)


func _process(delta: float) -> void:
	_elapsed += delta
	if not _consumed:
		_check_player_overlap_fallback()

	if _elapsed >= lifetime:
		queue_free()
	elif _elapsed >= lifetime - FADE_TIME:
		_disc_mat.set_shader_parameter(&"alpha", clampf((lifetime - _elapsed) / FADE_TIME, 0.0, 1.0))
		for cloud in _clouds:
			cloud.emitting = false


func _check_player_overlap_fallback() -> void:
	var tree := get_tree()
	if tree == null:
		return
	for node in tree.get_nodes_in_group(&"player"):
		if node is Node3D:
			var p := node as Node3D
			var diff := p.global_position - global_position
			diff.y = 0.0
			if diff.length() <= radius:
				_try_heal_player(p)
				return


func _on_body_entered(body: Node3D) -> void:
	if _consumed or body == null:
		return
	if body.is_in_group(&"player"):
		_try_heal_player(body)


func _try_heal_player(player: Node3D) -> void:
	if _consumed or player == null:
		return
	var hc := player.get_node_or_null("HealthComponent") as HealthComponent
	if hc == null or hc.is_dead:
		return
	var gained := hc.heal(heal_amount)
	if gained > 0.0:
		_consumed = true
		player_healed.emit(player, gained)
		if get_parent() != null:
			FloatingDamageNumber3D.spawn_text(
				get_parent(),
				player.global_position + Vector3(0.0, 2.2, 0.0),
				"+%d HP" % int(roundf(gained)),
				COLOR_BIO_MINT,
				1.15
			)
			_play_gather(player)
		queue_free()
