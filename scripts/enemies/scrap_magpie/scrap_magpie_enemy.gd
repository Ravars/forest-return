class_name ScrapMagpieEnemy
extends EnemyBase
## N13 — The Scrap-Magpie (Floor 1 — Thief).
## Steals the scrap Compactors leave behind and feeds it to another one, or drops it on the player.
## Any hit while it carries scrap makes the load burst among its friends.
## The body stays on the floor under the bird; only the visuals fly.

signal scrap_taken
signal compactor_fed(compactor: CompactorEnemy)
signal scrap_burst(victims: int)
signal bomb_landed(hit_player: bool)

## Middle of the magnet's gap, in the model's own space.
const BEAK_TIP := Vector3(0.0, 1.02, 0.98)

@export var magpie_data: ScrapMagpieData
@export var free_on_death: bool = false

@onready var ai: ScrapMagpieAIController = $ScrapMagpieAIController

var vfx: ScrapMagpieVfx = null
var is_loaded: bool = false
var last_bomb_hit: bool = false
var _target_height: float = 0.0
var _load: Node3D = null


func _on_enemy_ready() -> void:
	if magpie_data == null:
		magpie_data = ScrapMagpieData.new()
	# Flies over the player and other enemies, but not over dumpsters: those catch its beak.
	set_player_body_passthrough(true)
	set_ally_body_passthrough(true)
	_hang_load()
	ai.setup(self)
	vfx = ScrapMagpieVfx.new()
	vfx.name = "ScrapMagpieVfx"
	add_child(vfx)
	vfx.setup(self)
	fly()
	model_root.position.y = _target_height


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	model_root.position.y = lerpf(model_root.position.y, _target_height, clampf(delta * 9.0, 0.0, 1.0))


func fly() -> void:
	_target_height = magpie_data.flight_height


func land(height: float = 0.0) -> void:
	_target_height = height


func get_load_position() -> Vector3:
	return _load.global_position


func take_scrap() -> void:
	is_loaded = true
	_load.visible = true
	scrap_taken.emit()


func empty_beak() -> void:
	is_loaded = false
	_load.visible = false


## Drops the load into a Compactor, or on the floor when that one is gone.
func feed(compactor: CompactorEnemy) -> void:
	if not is_loaded:
		return
	empty_beak()
	if is_instance_valid(compactor) and not compactor.health.is_dead and not compactor.is_crammed:
		compactor.cram()
		compactor_fed.emit(compactor)
		emit_vfx_event(&"fed", {"position": compactor.global_position})
	elif get_parent() != null:
		CompactorScrapPile.drop(get_parent(), global_position)


func toss_bomb(landing: Vector3) -> void:
	if not is_loaded or get_parent() == null:
		return
	var from := get_load_position()
	empty_beak()
	last_bomb_hit = false
	var bomb := ScrapMagpieBomb.toss(self, from, landing)
	bomb.landed.connect(func(hit_player: bool) -> void:
		last_bomb_hit = hit_player
		bomb_landed.emit(hit_player))


## The player knocked the load loose: it hurts every other enemy near by. False with an empty beak.
func burst_load(source: Node) -> bool:
	if not is_loaded:
		return false
	var at := get_load_position()
	empty_beak()
	emit_vfx_event(&"load_burst", {"position": at})
	var victims := find_allies_within(magpie_data.burst_radius)
	for other in victims:
		var away := other.global_position - global_position
		away.y = 0.0
		away = away.normalized() if away.length() > 0.05 else movement.get_forward()
		var hit := HitData.create(magpie_data.burst_damage, HitData.HitStrength.HEAVY, 8.0, away, source, 30.0)
		hit.hit_position = other.global_position + Vector3(0.0, 0.6, 0.0)
		other.hurtbox.receive_hit(hit)
	scrap_burst.emit(victims.size())
	return true


func is_vulnerable() -> bool:
	return state_machine.get_current_state_name() == &"Beak_Stuck"


func _handle_non_lethal_hit(hit_data: HitData) -> void:
	ai.route_hit_reaction(hit_data)


## Hangs a heap of scrap between the poles of the magnet.
func _hang_load() -> void:
	_load = Node3D.new()
	var heap := Node3D.new()
	heap.position.y = -0.2
	_load.add_child(heap)
	_load.scale = Vector3.ONE * 0.85
	_load.visible = false
	CompactorScrapPile.build_cubes(heap)
	var skeleton := model_root.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var beak := BoneAttachment3D.new()
	beak.bone_name = "Head"
	skeleton.add_child(beak)
	beak.add_child(_load)
	_load.position = skeleton.get_bone_global_rest(skeleton.find_bone("Head")).affine_inverse() * BEAK_TIP
