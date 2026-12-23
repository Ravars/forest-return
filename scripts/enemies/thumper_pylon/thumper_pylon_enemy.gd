class_name ThumperPylonEnemy
extends EnemyBase
## N8 — The Thumper-Pylon (Floor 1 — Seismic Stomper).
## Plants itself and pounds the floor on an unchanging beat; every slam sends two rings outwards.
## Broken off mid-hoist, the weight jams in the floor and its ring turns on the other enemies.

signal slammed(hit_player: bool)
signal jammed

@export var beat_data: ThumperPylonData
@export var free_on_death: bool = false

@onready var ai: ThumperPylonAIController = $ThumperPylonAIController

var vfx: ThumperPylonVfx = null
var died_pounding: bool = false
var _hoist_damage: float = 0.0
var _rings_due: Array[float] = []
var _struck: Array = []


func _on_enemy_ready() -> void:
	if beat_data == null:
		beat_data = ThumperPylonData.new()
	ai.setup(self)
	vfx = ThumperPylonVfx.new()
	vfx.name = "ThumperPylonVfx"
	add_child(vfx)
	vfx.setup(self)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	for i in range(_rings_due.size() - 1, -1, -1):
		_rings_due[i] -= delta
		if _rings_due[i] <= 0.0:
			_rings_due.remove_at(i)
			ThumperRing.launch(self, global_position, _struck, false)


func begin_hoist() -> void:
	_hoist_damage = 0.0


## The weight lands: hurts whoever stands under it, then the rings leave one after another.
func slam() -> void:
	_struck = []
	for node in get_tree().get_nodes_in_group(&"player"):
		var player := node as Node3D
		var target := player.get_node_or_null(^"Hurtbox3D") as Hurtbox3D if player != null else null
		if target == null:
			continue
		var offset := player.global_position - global_position
		if absf(offset.y) > 1.5:
			continue
		offset.y = 0.0
		if offset.length() > beat_data.slam_radius:
			continue
		var away := offset.normalized() if offset.length() > 0.05 else movement.get_forward()
		var hit := HitData.create(beat_data.slam_damage, HitData.HitStrength.MID, 8.0, away, self, 25.0)
		hit.hit_position = player.global_position + Vector3(0.0, 0.8, 0.0)
		if target.receive_hit(hit):
			_struck.append(player)
	ThumperRing.launch(self, global_position, _struck, true)
	for i in range(1, beat_data.ring_count):
		_rings_due.append(beat_data.ring_interval * i)
	slammed.emit(not _struck.is_empty())
	emit_vfx_event(&"slam_impact", {})


func cancel_rings() -> void:
	_rings_due.clear()
	for node in get_tree().get_nodes_in_group(ThumperRing.GROUP):
		var ring := node as ThumperRing
		if ring != null and not ring.is_gold and ring.belongs_to(self):
			ring.queue_free()


## The weight comes down crooked: one gold ring for the other enemies, credited to `by`.
func drop_weight(by: Node) -> void:
	cancel_rings()
	ThumperRing.launch_gold(self, global_position, by)
	emit_vfx_event(&"weight_jammed", {})


## True when this hit breaks off the hoist or the landing.
func breaks_beat(hit_data: HitData) -> bool:
	_hoist_damage += hit_data.damage
	return hit_data.is_heavy() or _hoist_damage >= beat_data.jam_damage


func is_pounding() -> bool:
	return state_machine.get_current_state_name() in [&"Slam_HoistWindup", &"Slam_ImpactRing"]


func _on_health_died(killing_hit: HitData) -> void:
	died_pounding = is_pounding()
	super._on_health_died(killing_hit)


func _handle_non_lethal_hit(hit_data: HitData) -> void:
	ai.route_hit_reaction(hit_data)
