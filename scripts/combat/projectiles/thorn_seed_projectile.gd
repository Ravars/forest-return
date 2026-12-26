class_name ThornSeedProjectile
extends Node3D
## Slow-moving glowing orange-green thorn-seed fired in a 6-spoke radial nova by The Care-Pod.
## Damages overlapping PlayerHurtbox via Hitbox3D and despawns on player hit, wall hit, or expiry.

signal hit_player(hurtbox: Hurtbox3D)
signal expired

const COLOR_GOLD := Color("#FFD24A")
const COLOR_SEED := Color("#FF6B2B")
const SPROUT_DISTANCE := 0.75

static var _gold_material: StandardMaterial3D

@onready var hitbox: Hitbox3D = $Hitbox3D
@onready var wall_detector: Area3D = $WallDetector

var _direction: Vector3 = Vector3.FORWARD
var _speed: float = 5.2
var _lifetime: float = 3.5
var _elapsed: float = 0.0
var _active: bool = false
var _serves_player: bool = false
var _root_distance: float = INF
var _root_attack: CarePodAttackData = null
var _planter: Node3D = null
var _travelled: float = 0.0


func _ready() -> void:
	add_to_group(ProjectileReflector.REFLECTABLE_GROUP)
	if hitbox != null and not hitbox.hit_landed.is_connected(_on_hit_landed):
		hitbox.hit_landed.connect(_on_hit_landed)
	if wall_detector != null and not wall_detector.body_entered.is_connected(_on_wall_body_entered):
		wall_detector.body_entered.connect(_on_wall_body_entered)


func launch(
	p_origin: Vector3,
	p_direction: Vector3,
	p_speed: float,
	p_lifetime: float,
	p_hit_data: HitData,
	p_owner: Node
) -> void:
	global_position = p_origin
	var flat := Vector3(p_direction.x, 0.0, p_direction.z)
	_direction = flat.normalized() if flat.length_squared() > 0.0001 else Vector3.FORWARD
	_speed = maxf(p_speed, 0.5)
	_lifetime = maxf(p_lifetime, 0.1)
	_elapsed = 0.0
	_active = true

	rotation.y = atan2(-_direction.x, -_direction.z)
	if hitbox != null:
		hitbox.owner_entity = p_owner
		hitbox.activate(p_hit_data)


## This seed comes down after `distance` metres and grows a thorn bush there.
func take_root_at(distance: float, attack: CarePodAttackData, planter: Node3D) -> void:
	_root_distance = distance
	_root_attack = attack
	_planter = planter


## Call before launch(): the seed turns gold and hurts enemies instead of the player.
func serve_player() -> void:
	_serves_player = true
	hitbox.collision_layer = 8
	hitbox.collision_mask = 64
	var mesh := $SeedMesh as MeshInstance3D
	if _gold_material == null:
		_gold_material = mesh.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
		_gold_material.albedo_color = COLOR_GOLD
		_gold_material.emission = COLOR_GOLD
	mesh.material_override = _gold_material


func _physics_process(delta: float) -> void:
	if not _active:
		return

	global_position += _direction * _speed * delta
	_elapsed += delta
	_travelled += _speed * delta
	# A seed the player reflected flies on instead.
	if _travelled >= _root_distance and hitbox.owner_entity == _planter:
		var floor_y := _planter.global_position.y if is_instance_valid(_planter) else global_position.y - 0.85
		ThornSprout.plant(get_parent(), Vector3(global_position.x, floor_y, global_position.z), _root_attack, _planter)
		_despawn(true)
		return
	if _try_sprout():
		return
	if _elapsed >= _lifetime:
		_despawn(false)


## A seed that lands on Compactor scrap takes root there.
func _try_sprout() -> bool:
	for node in get_tree().get_nodes_in_group(CompactorScrapPile.GROUP):
		var pile := node as CompactorScrapPile
		if pile == null or pile.is_queued_for_deletion() or pile.is_claimed():
			continue
		var offset := pile.global_position - global_position
		if Vector2(offset.x, offset.z).length() > SPROUT_DISTANCE:
			continue
		if ThornBush.grow(pile.get_parent(), pile.global_position) == null:
			continue
		pile.queue_free()
		_despawn(true)
		return true
	return false


func reflect_from_slam(player: Node3D, origin: Vector3) -> bool:
	if hitbox == null or hitbox.owner_entity == player:
		return false
	var shooter := hitbox.owner_entity as Node3D
	var dir := ProjectileReflector.compute_return_direction(self, shooter, origin)
	var hit := hitbox._current_hit_data
	if hit != null:
		hit = hit.duplicate() as HitData
		hit.knockback_direction = dir
	_direction = dir
	_speed *= 1.3
	hitbox.owner_entity = player
	hitbox.collision_mask = ProjectileReflector.ENEMY_HURTBOX_LAYER
	hitbox.activate(hit)
	rotation.y = atan2(-dir.x, -dir.z)
	ProjectileReflector.lift_toward_shooter(self, shooter)
	_elapsed = minf(_elapsed, 0.0) - ProjectileReflector.REFLECTED_LIFETIME_BONUS
	return true


func _on_hit_landed(hurtbox: Hurtbox3D, _hit_data: HitData) -> void:
	hit_player.emit(hurtbox)
	_despawn(true)


func _on_wall_body_entered(_body: Node3D) -> void:
	_despawn(false)


func _despawn(was_hit: bool) -> void:
	if not _active:
		return
	_active = false
	if hitbox != null:
		hitbox.deactivate()
	CentipedeFx.burst(get_parent(), global_position, CentipedeFx.SHARD, COLOR_GOLD if _serves_player else COLOR_SEED, 5, 3.5, 0.3, 0.13, 9.0)
	if not was_hit:
		expired.emit()
	queue_free()
