class_name SapHealingMistZone
extends Area3D
## Luminous Bio-Mint (#2CF2B3) healing mist dropped when The Sap-Siphon shatters on death.
## Rewards aggressive diving: heals the player once when they step or dash through the mist.

signal player_healed(player: Node3D, amount: float)

const COLOR_BIO_MINT := Color(0.172549, 0.94902, 0.701961, 0.42)
const COLOR_MINT_RING := Color(0.301961, 1.0, 0.745098, 0.85)

var heal_amount: float = 20.0
var radius: float = 2.6
var lifetime: float = 5.5

var _elapsed: float = 0.0
var _consumed: bool = false
var _disc_mat: StandardMaterial3D
var _ring_mat: StandardMaterial3D
var _ring_mesh: MeshInstance3D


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
	_disc_mat = StandardMaterial3D.new()
	_disc_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_disc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_disc_mat.albedo_color = COLOR_BIO_MINT

	var disc := MeshInstance3D.new()
	var cyl_mesh := CylinderMesh.new()
	cyl_mesh.top_radius = radius
	cyl_mesh.bottom_radius = radius
	cyl_mesh.height = 0.04
	cyl_mesh.radial_segments = 24
	cyl_mesh.material = _disc_mat
	disc.mesh = cyl_mesh
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(disc)

	_ring_mat = StandardMaterial3D.new()
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.albedo_color = COLOR_MINT_RING

	_ring_mesh = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = maxf(radius - 0.14, 0.2)
	torus.outer_radius = radius
	torus.rings = 24
	torus.ring_segments = 10
	torus.material = _ring_mat
	_ring_mesh.mesh = torus
	_ring_mesh.position.y = 0.04
	_ring_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring_mesh)


func _process(delta: float) -> void:
	_elapsed += delta
	if _ring_mesh != null:
		var pulse := 1.0 + sin(_elapsed * 5.0) * 0.05
		_ring_mesh.scale = Vector3(pulse, 1.0, pulse)

	if not _consumed:
		_check_player_overlap_fallback()

	if _elapsed >= lifetime:
		queue_free()
	elif _elapsed >= lifetime - 0.8:
		var fade := clampf((lifetime - _elapsed) / 0.8, 0.0, 1.0)
		if _disc_mat != null:
			_disc_mat.albedo_color.a = COLOR_BIO_MINT.a * fade
		if _ring_mat != null:
			_ring_mat.albedo_color.a = COLOR_MINT_RING.a * fade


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
				Color(0.172549, 0.94902, 0.701961, 1.0),
				1.15
			)
		queue_free()
