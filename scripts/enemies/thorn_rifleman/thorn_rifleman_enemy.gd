class_name ThornRiflemanEnemy
extends EnemyBase
## N10 — The Thorn-Rifleman (Floor 2/3 — Precision Laser Sniper).
## Walks to a far sightline, braces its tripod, sweeps a slowing crimson laser over the player,
## locks for a blink and fires a piercing rail-thorn. Walls stop the shot; other enemies do not,
## so it can be baited into its own allies. Never dashes and never chases.
## A Mirror-Lily's glass bends the line, for the player or against them.

signal rail_locked(direction: Vector3)
signal rail_fired(direction: Vector3, length: float)
signal rail_hit(target: Node3D)
signal aim_broken

const MUZZLE_HEIGHT := 1.49
const MUZZLE_FORWARD := 1.81
const MUZZLE_SIDE := 0.19
const WORLD_LAYER := 1
## Added to the shot's half width so grazing the drawn strip counts.
const TARGET_MARGIN := 0.15
const SHOT_ACTIVE_TIME := 0.05
const COLOR_RAIL := Color("#FF2442")
const COLOR_HOT := Color("#FFE3DC")
const COLOR_SMOKE := Color(0.62, 0.60, 0.58, 0.75)
const COLOR_PETAL := Color("#8E1F30")
const COLOR_LEAF := Color("#83AE4A")

@export var rail_data: ThornRiflemanRailData
@export var free_on_death: bool = false

@onready var ai: ThornRiflemanAIController = $ThornRiflemanAIController

var sight: ThornRailSight = null
## The mirror this shot goes by way of, or null for a straight one.
var bank: MirrorLilyEnemy = null
## 0..1 while the laser settles; 1 once it has locked.
var aim_progress: float = 0.0
var _aim_poise_taken: float = 0.0
var _shot_time_left: float = 0.0
var _shot_legs: Array[MirrorPath.Leg] = []
var _shot_resolved: Array[Node3D] = []


func _on_enemy_ready() -> void:
	if rail_data == null:
		rail_data = ThornRiflemanRailData.new()
	ai.setup(self)
	sight = ThornRailSight.new()
	sight.name = "RailSight"
	add_child(sight)
	sight.position = Vector3(MUZZLE_SIDE, MUZZLE_HEIGHT, -MUZZLE_FORWARD)
	sight.setup(rail_data.shot_half_width)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if _shot_time_left > 0.0:
		_shot_time_left -= delta
		_sweep_shot()


func clear_all_cooldowns() -> void:
	_attack_cooldown_remaining = 0.0
	_state_delay_remaining = 0.0


func get_muzzle_position() -> Vector3:
	return global_transform * Vector3(MUZZLE_SIDE, MUZZLE_HEIGHT, -MUZZLE_FORWARD)


## Direction that puts the barrel line, not the body, on the target.
func get_aim_direction() -> Vector3:
	if not sensor.has_valid_target():
		return movement.get_forward()
	return get_aim_direction_to(bank if is_banking() else sensor.target)


func get_aim_direction_to(target: Node3D) -> Vector3:
	var to_target := target.global_position - global_position
	to_target.y = 0.0
	var distance := to_target.length()
	if distance < 0.1:
		return movement.get_forward()
	return to_target.normalized().rotated(Vector3.UP, asin(clampf(MUZZLE_SIDE / maxf(distance, 1.0), -0.5, 0.5)))


## Turns at a fixed angular speed so the laser visibly slows to a crawl.
func turn_towards(direction: Vector3, max_radians: float) -> void:
	rotation.y = rotate_toward(rotation.y, atan2(-direction.x, -direction.z), max_radians)


func is_banking() -> bool:
	return is_instance_valid(bank) and not bank.health.is_dead


func is_aiming() -> bool:
	return state_machine.get_current_state_name() in [&"Aim_LaserTrack", &"Rail_LockFlash"]


## The rail's whole way, bounces included. It starts at the body, so standing inside the barrel is not safe.
func trace_rail() -> Array[MirrorPath.Leg]:
	var from := global_transform * Vector3(MUZZLE_SIDE, MUZZLE_HEIGHT, 0.0)
	return MirrorPath.trace(get_tree(), from, movement.get_forward(), rail_data.shot_length)


func update_sight(track: float, lock_amount: float) -> void:
	aim_progress = maxf(track, lock_amount)
	sight.show_path(trace_rail(), MUZZLE_HEIGHT, MUZZLE_FORWARD - 0.4, MUZZLE_FORWARD)
	sight.set_progress(track, lock_amount)


func reset_aim_poise() -> void:
	_aim_poise_taken = 0.0


## Returns true once enough poise damage landed during this aim to knock the shot out.
func absorb_aim_poise(hit_data: HitData) -> bool:
	_aim_poise_taken += hit_data.poise_damage
	return hit_data.is_heavy() or _aim_poise_taken >= rail_data.aim_break_poise


func set_vented(vented: bool) -> void:
	health.damage_multiplier = rail_data.vent_damage_multiplier if vented else 1.0


func fire_rail() -> void:
	_shot_legs = trace_rail()
	_shot_resolved.clear()
	_shot_time_left = SHOT_ACTIVE_TIME
	_sweep_shot()
	rail_fired.emit(_shot_legs[0].direction, _shot_legs[0].length)
	_spawn_shot_vfx()
	MirrorPath.notify_bounces(_shot_legs)
	bank = null
	aim_progress = 0.0


func _sweep_shot() -> void:
	for leg in _shot_legs:
		_sweep_leg(leg)


func _sweep_leg(leg: MirrorPath.Leg) -> void:
	var reach := rail_data.shot_half_width + TARGET_MARGIN
	for node in get_tree().get_nodes_in_group(&"player"):
		var player := node as Node3D
		if player != null and not leg.is_players and not _shot_resolved.has(player) and leg.is_near(player.global_position + Vector3.UP * MUZZLE_HEIGHT, reach):
			_shot_resolved.append(player)
			_deliver_shot(player, leg.direction, rail_data.damage, -1.0)
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var ally := node as EnemyBase
		if ally == null or _shot_resolved.has(ally) or ally.health.is_dead or ally == leg.mirror or ally == leg.came_from:
			continue
		if not leg.is_near(ally.global_position + Vector3.UP * MUZZLE_HEIGHT, reach):
			continue
		if leg.is_players:
			_shot_resolved.append(ally)
			var damage := rail_data.friendly_fire_damage * leg.came_from.lily_data.turned_damage_multiplier
			if MirrorPath.strike_enemy(leg, ally, damage, rail_data.friendly_fire_poise, rail_data.knockback):
				rail_hit.emit(ally)
				CentipedeFx.burst(get_parent(), ally.global_position + Vector3.UP, CentipedeFx.SPARK, MirrorLilyVfx.COLOR_GOLD, 18, 9.0, 0.35, 0.24, 6.0, leg.direction, 40.0)
			continue
		# The Aegis wall is one-way: shots from behind pass through its projector untouched.
		if ally == self or ally is AegisCanisterEnemy:
			continue
		_shot_resolved.append(ally)
		_deliver_shot(ally, leg.direction, rail_data.friendly_fire_damage, rail_data.friendly_fire_poise)


func _deliver_shot(target: Node3D, direction: Vector3, damage: float, poise: float) -> void:
	var target_hurtbox := target.get_node_or_null(^"Hurtbox3D") as Hurtbox3D
	if target_hurtbox == null:
		return
	var hit := HitData.create(damage, HitData.HitStrength.HEAVY, rail_data.knockback, direction, self, poise)
	hit.hit_position = target.global_position + Vector3(0.0, 1.0, 0.0)
	if target_hurtbox.receive_hit(hit):
		rail_hit.emit(target)
		CentipedeFx.burst(get_parent(), hit.hit_position, CentipedeFx.SPARK, COLOR_RAIL, 12, 9.0, 0.3, 0.20, 6.0, direction, 32.0)


func spawn_lock_vfx() -> void:
	rail_locked.emit(movement.get_forward())
	var star := CentipedeFx.burst(self, get_muzzle_position(), CentipedeFx.STAR, COLOR_HOT, 1, 0.01, 0.30, 1.15, 0.0)
	star.scale_amount_min = 1.0


func _spawn_shot_vfx() -> void:
	var host := get_parent()
	if host == null:
		return
	var muzzle := get_muzzle_position()
	var direction := _shot_legs[0].direction
	ThornRailSight.fire_beam(host, muzzle, direction, maxf(_shot_legs[0].length - MUZZLE_FORWARD, 0.2))
	CentipedeFx.burst(host, muzzle, CentipedeFx.GLOW, COLOR_RAIL, 3, 0.4, 0.22, 1.5, 0.0)
	CentipedeFx.burst(host, muzzle, CentipedeFx.SPARK, COLOR_HOT, 14, 11.0, 0.24, 0.20, 0.0, direction, 38.0)
	CentipedeFx.burst(host, muzzle, CentipedeFx.PUFF, COLOR_SMOKE, 5, 1.6, 0.55, 0.55, -0.8, direction, 60.0)
	for i in range(1, _shot_legs.size()):
		var leg := _shot_legs[i]
		ThornRailSight.fire_beam(host, leg.from, leg.direction, leg.length, MirrorLilyVfx.COLOR_GOLD if leg.is_players else COLOR_RAIL)
	var last := _shot_legs[-1]
	CentipedeFx.burst(host, last.get_end(), CentipedeFx.SHARD, COLOR_RAIL, 10, 5.5, 0.5, 0.20, 12.0, -last.direction, 65.0)
	CentipedeFx.burst(host, last.get_end(), CentipedeFx.PUFF, COLOR_SMOKE, 4, 1.2, 0.6, 0.7, -0.6)
	add_camera_trauma(0.24)


## Hot smoke from the open breech: the "hit me now" cue.
func spawn_vent_vfx() -> void:
	var breech := global_transform * Vector3(MUZZLE_SIDE, 1.62, -0.2)
	CentipedeFx.burst(self, breech, CentipedeFx.PUFF, COLOR_SMOKE, 4, 1.9, 0.6, 0.50, -1.4)


func spawn_aim_break_vfx() -> void:
	aim_broken.emit()
	CentipedeFx.burst(get_parent(), get_muzzle_position(), CentipedeFx.SHARD, COLOR_RAIL, 12, 5.0, 0.55, 0.20, 13.0)
	CentipedeFx.burst(get_parent(), global_position + Vector3(0.0, 1.5, 0.0), CentipedeFx.SPARK, Color("#FFE14D"), 12, 7.0, 0.3, 0.18, 8.0)


func spawn_death_vfx() -> void:
	var host := get_parent()
	var chest := global_position + Vector3(0.0, 0.9, 0.0)
	CentipedeFx.burst(host, chest, CentipedeFx.PUFF, Color(0.12, 0.115, 0.11, 0.8), 6, 2.0, 0.7, 0.8, -0.6)
	CentipedeFx.burst(host, chest, CentipedeFx.SHARD, COLOR_RAIL, 12, 5.0, 0.6, 0.20, 13.0)
	CentipedeFx.burst(host, chest, CentipedeFx.PETAL, COLOR_PETAL, 8, 2.6, 1.4, 0.24, -0.5)
	CentipedeFx.burst(host, chest, CentipedeFx.PETAL, COLOR_LEAF, 8, 2.8, 1.5, 0.22, -0.6)


func add_camera_trauma(amount: float) -> void:
	var cam := get_tree().get_first_node_in_group(&"main_camera") if is_inside_tree() else null
	if cam != null and cam.has_method(&"add_trauma"):
		cam.call(&"add_trauma", amount)


func _handle_non_lethal_hit(hit_data: HitData) -> void:
	if state_machine.current_state != null and state_machine.current_state.on_hit_received(hit_data):
		return
	if hit_data.knockback_force > 0.0:
		movement.apply_knockback(hit_data.knockback_direction, hit_data.knockback_force * stats.light_hit_knockback_scale)
	state_machine.transition_to(&"Hit_React", {"hit_data": hit_data}, true)
