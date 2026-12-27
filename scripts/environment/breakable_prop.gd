class_name BreakableProp
extends StaticBody3D
## Smashable clutter of the floors. Anything with a plant in it gives seeds. Breaks when a player hits it or dashes into it, or when a charging
## or rolling enemy ploughs through it.

signal broken(by: Node3D)

enum Kind { CRATE, BARREL, TERRARIUM, PILE, FLASK_CRATE, SAP_CANISTER, SEED_POD, HERB_SHELF, TEST_POT, SPROUT_GARDEN, GRAFT_RIG, CLAY_POT, DRY_SHRUB, WATER_BARREL, PRICKLY_PEAR }

const FAST_STATES: Array[StringName] = [&"Dash_RootStep", &"Heavy_ReleaseSlam", &"Charge_Run", &"Roll_AttackLoop", &"Spin_Attack"]
## Centre to centre; a little more than a Weed-Wacker and a crate touching.
const RAM_DISTANCE := 2.1
const SFX_WOOD := preload("res://assets/audio/shared/shared_maul_impact_light.wav")
const SFX_METAL := preload("res://assets/audio/shared/shared_maul_impact_mid.wav")
const SFX_GLASS := preload("res://assets/audio/shared/shared_glass_shatter.wav")
## Seeds that come out of what the robots locked in glass and pots. RunPowers.seeds counts them.
const SEEDS := {
	Kind.TERRARIUM: 1, Kind.SEED_POD: 1, Kind.HERB_SHELF: 2,
	Kind.PRICKLY_PEAR: 1, Kind.TEST_POT: 2, Kind.GRAFT_RIG: 3, Kind.SPROUT_GARDEN: 4,
}
const COLOR_SAP := Color("#7CF5D0")
## The canister's spill: the sludge puddle in its gold, player-friendly form. It never hurts players.
const SPILL_DATA: MulchSpitterAttackData = preload("res://resources/powers/slick_step_puddle.tres")
const COLOR_WATER := Color("#A8ECF0")
const COLOR_DUST := Color(0.55, 0.48, 0.40, 0.8)
const COLOR_SMOKE := Color(0.10, 0.09, 0.08, 0.9)

@export var kind: Kind = Kind.CRATE
@export_group("Oil Barrel")
@export var blast_radius: float = 2.8
@export var blast_damage: float = 18.0
@export_group("Terrarium")
@export var heal_amount: float = 8.0
@export_group("Sap Canister")
@export var spill_radius: float = 2.3
@export var spill_duration: float = 4.5
@export var spill_burst_damage: float = 10.0
@export_group("Water Barrel")
@export var splash_radius: float = 2.5
@export var splash_damage: float = 10.0

@onready var _hurtbox: Hurtbox3D = $Hurtbox3D
@onready var _touch: Area3D = $Touch
@onready var _model: Node3D = $Model

var is_broken: bool = false
## An enemy its own oil barrel does not hurt, such as the drone that dropped it.
var blast_spares: EnemyBase = null
var _ram_check_tick: int = 0


func _ready() -> void:
	_ram_check_tick = get_instance_id() % 3
	_hurtbox.owner_entity = self
	_hurtbox.hit_received.connect(func(hit: HitData) -> void: shatter(hit.source as Node3D if is_instance_valid(hit.source) else null))
	for chunk in _model.find_children("Chunk_*", "MeshInstance3D", true, false):
		(chunk as MeshInstance3D).visible = false
	var sprout := _model.find_child("Sprout", true, false) as Node3D
	if sprout != null:
		sprout.visible = false
	if kind == Kind.TERRARIUM or kind == Kind.SEED_POD:
		var sway := create_tween().set_loops()
		var body := _model.find_child("Leaves" if kind == Kind.SEED_POD else "Body", true, false) as Node3D
		sway.tween_property(body, ^"scale", Vector3(1.02, 1.05, 1.02), 1.1).set_trans(Tween.TRANS_SINE)
		sway.tween_property(body, ^"scale", Vector3.ONE, 1.1).set_trans(Tween.TRANS_SINE)


func _physics_process(_delta: float) -> void:
	if is_broken:
		return
	for body in _touch.get_overlapping_bodies():
		if body is PlayerBase and (body as PlayerBase).state_machine.get_current_state_name() in FAST_STATES:
			shatter(body)
			return
	# Charging enemies leave their collision layer, so the area cannot see them: measure instead.
	# Stagger at 20 Hz (every 3rd physics tick) so dozens of props don't scan enemies every single tick.
	_ram_check_tick += 1
	if _ram_check_tick % 3 != 0:
		return
	var ram_dist_sq := RAM_DISTANCE * RAM_DISTANCE
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as EnemyBase
		if enemy == null or enemy.global_position.distance_squared_to(global_position) > ram_dist_sq:
			continue
		if enemy.state_machine != null and enemy.state_machine.get_current_state_name() in FAST_STATES:
			shatter(enemy)
			return


func shatter(by: Node3D = null) -> void:
	if is_broken:
		return
	is_broken = true
	set_physics_process(false)
	_hurtbox.set_active(false)
	set_deferred(&"collision_layer", 0)
	for node in _model.find_children("*", "MeshInstance3D", true, false):
		if not String(node.name).begins_with("Chunk_"):
			(node as MeshInstance3D).visible = false
	_throw_chunks(by)
	_effects()
	_free_the_plant()
	match kind:
		Kind.BARREL:
			_blast(by, blast_radius, blast_damage)
		Kind.SAP_CANISTER:
			_blast(by, spill_radius, spill_burst_damage)
			AcidMossPuddle.spawn(get_parent(), global_position, SPILL_DATA, spill_radius, spill_duration, true)
		Kind.WATER_BARREL:
			_blast(by, splash_radius, splash_damage)
			_soak()
		Kind.TERRARIUM, Kind.SEED_POD, Kind.PRICKLY_PEAR:
			_heal_nearest(by)
	broken.emit(by)
	SharedFx.free_after(self, 1.6)


## Broken, the plant is free: its seeds go with the players, and a sprout takes root where it stood.
func _free_the_plant() -> void:
	if not SEEDS.has(kind):
		return
	RunPowers.find_seeds(SEEDS[kind])
	PickupDrop.spawn(get_parent(), global_position, SEEDS[kind], PickupDrop.Look.SEED)
	var sprout := _model.find_child("Sprout", true, false) as Node3D
	if sprout == null:
		return
	sprout.reparent(get_parent())
	sprout.global_position = global_position
	sprout.visible = true
	sprout.scale = Vector3.ONE * 0.05
	sprout.create_tween().tween_property(sprout, ^"scale", Vector3.ONE * 1.3, 0.9).set_delay(0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _throw_chunks(by: Node3D) -> void:
	var away := Vector3.ZERO
	if by != null:
		away = global_position - by.global_position
		away.y = 0.0
		away = away.normalized()
	for node in _model.find_children("Chunk_*", "MeshInstance3D", true, false):
		var chunk := node as MeshInstance3D
		chunk.visible = true
		var start := Vector3(randf_range(-0.25, 0.25), randf_range(0.3, 0.8), randf_range(-0.25, 0.25))
		var a := randf() * TAU
		var velocity := away * randf_range(1.5, 4.0) + Vector3(cos(a), 0.0, sin(a)) * randf_range(0.8, 2.4)
		var lift := randf_range(2.5, 5.0)
		var spin := Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
		var land := (lift + sqrt(lift * lift + 2.0 * 15.0 * start.y)) / 15.0
		var tw := chunk.create_tween()
		tw.tween_method(func(t: float) -> void:
			var air := minf(t, land)
			chunk.global_position = global_position + start + velocity * air + Vector3.UP * (lift * air - 7.5 * air * air + 0.06)
			chunk.rotation = spin * air, 0.0, 1.1, 1.1)
		tw.tween_property(chunk, ^"scale", Vector3.ZERO, 0.3)


func _effects() -> void:
	var host := get_parent()
	var at := global_position + Vector3.UP * 0.5
	match kind:
		Kind.CRATE:
			_play(SFX_WOOD, -4.0, 1.25)
			SharedFx.burst(host, at, SharedFx.SHARD, Color("#9A7B52"), 12, 5.0, 0.5, 0.22, 14.0)
			SharedFx.dust_ring(host, global_position + Vector3.UP * 0.1, 0.4, COLOR_DUST, 7, 2.0)
		Kind.PILE:
			_play(SFX_METAL, -5.0, 1.1)
			SharedFx.burst(host, at, SharedFx.SHARD, Color("#8A6A50"), 14, 6.0, 0.6, 0.26, 14.0)
			SharedFx.dust_ring(host, global_position + Vector3.UP * 0.1, 0.7, COLOR_DUST, 9, 2.6)
		Kind.BARREL:
			_play(SFX_METAL, 0.0, 0.8)
			SharedFx.burst(host, at, SharedFx.PUFF, COLOR_SMOKE, 12, 3.6, 0.9, 1.1, -1.0)
			SharedFx.burst(host, at, SharedFx.SPARK, Color("#FFD9A0"), 12, 9.0, 0.35, 0.3, 9.0)
			SharedFx.shockwave(host, global_position + Vector3.UP * 0.07, blast_radius, Color("#EFE6D2"), 0.28, 0.14)
		Kind.TERRARIUM:
			_play(SFX_GLASS, -2.0, 1.0)
			SharedFx.burst(host, at, SharedFx.SHARD, Color("#D8FFF0"), 16, 5.5, 0.6, 0.2, 13.0)
			SharedFx.burst(host, at, SharedFx.GLOW, Color("#A8F070"), 12, 1.4, 1.3, 0.24, -1.6)
		Kind.FLASK_CRATE:
			_play(SFX_GLASS, -5.0, 1.25)
			SharedFx.burst(host, at, SharedFx.SHARD, Color("#C8FFF0"), 14, 5.5, 0.55, 0.2, 14.0)
			SharedFx.burst(host, at, SharedFx.DROP, COLOR_SAP, 8, 4.0, 0.5, 0.2, 12.0)
		Kind.SAP_CANISTER:
			_play(SFX_GLASS, 0.0, 0.8)
			SharedFx.burst(host, at, SharedFx.SHARD, Color("#D8FFF0"), 14, 7.0, 0.6, 0.24, 14.0)
			SharedFx.burst(host, at, SharedFx.DROP, Color("#FFD24A"), 16, 6.5, 0.6, 0.26, 13.0)
			SharedFx.shockwave(host, global_position + Vector3.UP * 0.07, spill_radius, Color("#FFE9A8"), 0.28, 0.14)
		Kind.SEED_POD:
			_play(SFX_GLASS, -2.0, 1.1)
			SharedFx.burst(host, at, SharedFx.SHARD, Color("#D8FFF0"), 16, 5.5, 0.6, 0.2, 13.0)
			SharedFx.burst(host, at, SharedFx.PETAL, Color("#D8FFB0"), 14, 2.2, 1.4, 0.26, -1.2)
			SharedFx.burst(host, at, SharedFx.GLOW, Color("#A8F070"), 10, 1.2, 1.3, 0.24, -1.6)
		Kind.TEST_POT, Kind.SPROUT_GARDEN, Kind.GRAFT_RIG:
			_play(SFX_GLASS if kind == Kind.GRAFT_RIG else SFX_METAL, -4.0, 1.25)
			SharedFx.burst(host, at, SharedFx.SHARD, Color("#A87858"), 12, 5.0, 0.55, 0.22, 14.0)
			SharedFx.burst(host, at, SharedFx.SPARK, Color("#FFD9A0"), 7, 6.0, 0.3, 0.22, 9.0)
			SharedFx.burst(host, at, SharedFx.PETAL, Color("#F0A8D0"), 14, 2.6, 1.4, 0.26, -0.8)
			SharedFx.burst(host, at, SharedFx.GLOW, Color("#A8F070"), 10, 1.2, 1.3, 0.24, -1.6)
			SharedFx.dust_ring(host, global_position + Vector3.UP * 0.1, 0.6, COLOR_DUST, 7, 2.2)
		Kind.CLAY_POT:
			_play(SFX_GLASS, -6.0, 0.7)
			SharedFx.burst(host, at, SharedFx.SHARD, Color("#C98C60"), 14, 5.0, 0.55, 0.24, 14.0)
			SharedFx.dust_ring(host, global_position + Vector3.UP * 0.1, 0.5, COLOR_DUST, 7, 2.2)
		Kind.DRY_SHRUB:
			_play(SFX_WOOD, -8.0, 1.6)
			SharedFx.burst(host, at, SharedFx.SHARD, Color("#B89464"), 14, 4.0, 0.7, 0.16, 8.0)
			SharedFx.dust_ring(host, global_position + Vector3.UP * 0.1, 0.4, COLOR_DUST, 5, 1.8)
		Kind.WATER_BARREL:
			_play(SFX_METAL, -2.0, 1.2)
			SharedFx.burst(host, at, SharedFx.DROP, COLOR_WATER, 22, 6.5, 0.7, 0.28, 13.0)
			SharedFx.burst(host, at, SharedFx.PUFF, Color(COLOR_WATER, 0.5), 8, 3.0, 0.7, 0.9, -0.6)
			SharedFx.shockwave(host, global_position + Vector3.UP * 0.07, splash_radius, COLOR_WATER, 0.28, 0.14)
		Kind.PRICKLY_PEAR:
			_play(SFX_WOOD, -4.0, 0.9)
			SharedFx.burst(host, at, SharedFx.DROP, Color("#FF5FA2"), 12, 4.5, 0.6, 0.22, 12.0)
			SharedFx.burst(host, at, SharedFx.PETAL, Color("#86BC68"), 12, 2.6, 1.2, 0.26, 1.0)
			SharedFx.burst(host, at, SharedFx.GLOW, Color("#A8F070"), 10, 1.2, 1.3, 0.24, -1.6)
		Kind.HERB_SHELF:
			_play(SFX_METAL, -6.0, 1.3)
			SharedFx.burst(host, at, SharedFx.SHARD, Color("#A87858"), 12, 5.0, 0.55, 0.22, 14.0)
			SharedFx.burst(host, at, SharedFx.PETAL, Color("#6FB04E"), 14, 3.0, 1.0, 0.26, 3.0)
			SharedFx.dust_ring(host, global_position + Vector3.UP * 0.1, 0.6, COLOR_DUST, 7, 2.2)


## Wet bodies, on either side, shrug off the next Noon.
func _soak() -> void:
	for body in get_tree().get_nodes_in_group(&"enemies") + get_tree().get_nodes_in_group(&"player"):
		var offset := (body as Node3D).global_position - global_position
		offset.y = 0.0
		if offset.length() <= splash_radius:
			get_tree().call_group(NoonCycle.GROUP, &"soak", body)


func _blast(by: Node3D, radius: float, damage: float) -> void:
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as EnemyBase
		if enemy == null or enemy == blast_spares or enemy.health.is_dead:
			continue
		var away := enemy.global_position - global_position
		away.y = 0.0
		if away.length() > radius:
			continue
		var hit := HitData.create(damage, HitData.HitStrength.MID, 7.0, away.normalized(), by if by is PlayerBase else null, 30.0, false)
		hit.hit_position = enemy.global_position
		enemy.hurtbox.receive_hit(hit)


func _heal_nearest(by: Node3D) -> void:
	var player := by as PlayerBase
	if player == null:
		return
	var gained := player.health.heal(heal_amount)
	if gained > 0.0:
		FloatingDamageNumber3D.spawn_text(get_parent(), player.global_position + Vector3.UP * 2.2, "+%d" % roundi(gained), Color("#A8F070"), 1.0)


func _play(stream: AudioStream, volume_db: float, pitch: float) -> void:
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch * randf_range(0.95, 1.05)
	player.bus = &"Impacts"
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
