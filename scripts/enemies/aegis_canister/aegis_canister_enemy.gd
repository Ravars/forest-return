class_name AegisCanisterEnemy
extends EnemyBase
## N11 — The Aegis-Canister (Floor 2 — Mobile Shield Projector).
## A slow tracked cart that rolls between the player and its ranged allies behind a wide shield
## wall. Light hits spark back; circling its slow turn or shattering the wall with heavy hits
## beats it. Shoves whoever leans on the wall for too long. Never dashes.

signal barrier_blocked(hit_data: HitData)
signal barrier_broken
signal pulse_released

const COLOR_BARRIER := Color("#40C4FF")
const COLOR_HOT := Color("#DDF6FF")
const COLOR_SPARK := Color("#FFE14D")
const COLOR_TELEGRAPH := Color("#FF9E2C")
const COLOR_DUST := Color(0.55, 0.60, 0.62, 0.6)
const COLOR_PETAL := Color("#F6D7DE")
const COLOR_LEAF := Color("#86B04E")
## One swing can touch both the wall and the cart behind it; count it once.
const HIT_MERGE_TIME := 0.12

@export var guard_data: AegisCanisterGuardData
@export var free_on_death: bool = false

@onready var ai: AegisCanisterAIController = $AegisCanisterAIController

var barrier: AegisBarrier = null
var guard_damage: float = 0.0
var pulse_cooldown_remaining: float = 0.0
var _since_heavy: float = 99.0
var _since_light: float = 99.0
var _spark_cooldown: float = 0.0
var _hit_react_cooldown: float = 0.0


func _on_enemy_ready() -> void:
	if guard_data == null:
		guard_data = AegisCanisterGuardData.new()
	ai.setup(self)
	barrier = AegisBarrier.new()
	barrier.name = "AegisBarrier"
	add_child(barrier)
	barrier.setup(self, guard_data.shield_width, guard_data.shield_height, guard_data.shield_offset)
	barrier.light_blocked.connect(_on_light_blocked)
	barrier.heavy_struck.connect(_on_heavy_struck)
	hurtbox.hit_deflected.connect(_on_light_blocked)
	raise_barrier()


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_since_heavy += delta
	_since_light += delta
	_spark_cooldown = maxf(_spark_cooldown - delta, 0.0)
	_hit_react_cooldown = maxf(_hit_react_cooldown - delta, 0.0)
	pulse_cooldown_remaining = maxf(pulse_cooldown_remaining - delta, 0.0)
	if guard_damage > 0.0 and barrier.is_up and _since_heavy >= guard_data.strength_regen_delay:
		guard_damage = 0.0
		barrier.set_damage_ratio(0.0)


func clear_all_cooldowns() -> void:
	_attack_cooldown_remaining = 0.0
	_state_delay_remaining = 0.0
	pulse_cooldown_remaining = 0.0


func raise_barrier() -> void:
	guard_damage = 0.0
	hurtbox.deflects_light_frontal = true
	barrier.set_damage_ratio(0.0)
	barrier.set_charge(0.0)
	barrier.raise_wall()


func drop_barrier() -> void:
	hurtbox.deflects_light_frontal = false
	barrier.set_charge(0.0)
	barrier.shatter_wall()


func turn_towards(direction: Vector3, delta: float, scale: float = 1.0) -> void:
	if direction.length_squared() > 0.0001:
		rotation.y = rotate_toward(rotation.y, atan2(-direction.x, -direction.z), guard_data.guard_turn_rate * scale * delta)


## The wall's own hurtbox and the cart's hurtbox both report here.
func _on_light_blocked(hit_data: HitData) -> void:
	if health.is_dead or not barrier.is_up or _since_light < HIT_MERGE_TIME:
		return
	_since_light = 0.0
	barrier_blocked.emit(hit_data)
	var striker := hit_data.source as Node3D
	var at := barrier.get_wall_point(striker.global_position if is_instance_valid(striker) else global_position)
	barrier.flash_at(at)
	CentipedeFx.burst(get_parent(), at, CentipedeFx.SPARK, COLOR_HOT, 10, 7.5, 0.22, 0.18, 4.0, movement.get_forward(), 60.0)
	_spark_back(striker, at)
	if state_machine.get_current_state_name() in [&"Idle", &"Move_GuardRoll"]:
		state_machine.transition_to(&"Shield_BlockFlare")


func _spark_back(striker: Node3D, at: Vector3) -> void:
	if _spark_cooldown > 0.0 or striker == null or not striker.is_in_group(&"player"):
		return
	_spark_cooldown = guard_data.spark_interval
	var target := striker.get_node_or_null(^"Hurtbox3D") as Hurtbox3D
	if target == null:
		return
	var direction := striker.global_position - global_position
	direction.y = 0.0
	target.receive_hit(HitData.create(guard_data.spark_damage, HitData.HitStrength.LIGHT, guard_data.spark_knockback, direction.normalized(), self))
	for i in range(2):
		CentipedeFx.arc(get_parent(), at, striker.global_position + Vector3(0.0, 0.9 + 0.3 * i, 0.0), COLOR_BARRIER, 0.05, 0.12)


func _on_heavy_struck(hit_data: HitData) -> void:
	if health.is_dead or not barrier.is_up or _since_heavy < HIT_MERGE_TIME:
		return
	_since_heavy = 0.0
	guard_damage += hit_data.poise_damage
	barrier.set_damage_ratio(guard_damage / guard_data.shield_strength)
	var at := barrier.get_wall_point(global_position + movement.get_forward() * 3.0)
	CentipedeFx.burst(get_parent(), at, CentipedeFx.SHARD, COLOR_BARRIER, 8, 5.0, 0.5, 0.18, 12.0)
	if guard_damage >= guard_data.shield_strength:
		barrier_broken.emit()
		state_machine.transition_to(&"Shield_BreakStagger", {"hit_data": hit_data})
	elif state_machine.get_current_state_name() in [&"Idle", &"Move_GuardRoll"]:
		state_machine.transition_to(&"Shield_BlockFlare")


func _on_hurtbox_hit_received(hit_data: HitData) -> void:
	# Hits on the exposed fan at its back hurt more; the guard-break bonus is a health multiplier.
	if barrier.is_up and hit_data.knockback_direction.dot(movement.get_forward()) > 0.5:
		var boosted := hit_data.duplicate() as HitData
		boosted.damage *= guard_data.back_damage_multiplier
		super._on_hurtbox_hit_received(boosted)
		return
	super._on_hurtbox_hit_received(hit_data)


func _handle_non_lethal_hit(hit_data: HitData) -> void:
	if state_machine.current_state != null and state_machine.current_state.on_hit_received(hit_data):
		return
	# A heavy blow that reached the cart through the wall also strains the wall.
	if hit_data.is_heavy() and barrier.is_up and hit_data.knockback_direction.dot(movement.get_forward()) < 0.0:
		_on_heavy_struck(hit_data)
		return
	if _hit_react_cooldown <= 0.0:
		_hit_react_cooldown = guard_data.hit_react_interval
		state_machine.transition_to(&"Hit_React", {"hit_data": hit_data})


func show_pulse_telegraph() -> void:
	var forward := movement.get_forward()
	var from := global_position + forward * guard_data.shield_offset + Vector3(0.0, 0.06, 0.0)
	var points := PackedVector3Array()
	for i in range(5):
		points.append(from + forward * guard_data.pulse_reach * i / 4.0)
	CentipedeFx.lane(get_parent(), points, guard_data.shield_width, guard_data.pulse_windup, COLOR_TELEGRAPH)


## Shoves every player inside the telegraphed box in front of the wall.
func release_pulse() -> void:
	pulse_released.emit()
	barrier.play_shove(guard_data.pulse_reach * 0.75)
	var forward := movement.get_forward()
	var front := global_position + forward * (guard_data.shield_offset + 0.4)
	CentipedeFx.burst(get_parent(), front + Vector3(0.0, 0.9, 0.0), CentipedeFx.SPARK, COLOR_HOT, 18, 12.0, 0.28, 0.24, 0.0, forward, 42.0)
	CentipedeFx.burst(get_parent(), front + Vector3(0.0, 0.2, 0.0), CentipedeFx.PUFF, COLOR_DUST, 9, 5.5, 0.55, 0.75, -0.4, forward, 35.0)
	for node in get_tree().get_nodes_in_group(&"player"):
		var player := node as Node3D
		if player == null:
			continue
		var local := to_local(player.global_position)
		if absf(local.x) > guard_data.shield_width * 0.5 + 0.2 or local.z > -0.6 or local.z < -(guard_data.shield_offset + guard_data.pulse_reach + 0.2):
			continue
		var target := player.get_node_or_null(^"Hurtbox3D") as Hurtbox3D
		if target != null and target.receive_hit(HitData.create(guard_data.pulse_damage, HitData.HitStrength.MID, 6.0, forward, self)):
			if player.has_method(&"apply_external_launch"):
				player.call(&"apply_external_launch", forward, guard_data.pulse_launch)
	add_camera_trauma(0.22)


func spawn_shield_break_vfx() -> void:
	var host := get_parent()
	var front := global_position + movement.get_forward() * guard_data.shield_offset + Vector3(0.0, 1.0, 0.0)
	CentipedeFx.burst(host, front, CentipedeFx.SHARD, COLOR_BARRIER, 26, 8.0, 0.8, 0.26, 14.0)
	CentipedeFx.burst(host, front, CentipedeFx.SPARK, COLOR_SPARK, 14, 9.0, 0.32, 0.22, 6.0)
	CentipedeFx.shockwave(host, global_position + Vector3(0.0, 0.07, 0.0), 3.0, COLOR_BARRIER, 0.40)
	FloatingDamageNumber3D.spawn_text(host, global_position + Vector3(0.0, 2.6, 0.0), "SHIELD BROKEN!", COLOR_SPARK, 1.25)
	add_camera_trauma(0.32)


## Short-circuit arcs around the dead emitters while it reboots.
func spawn_short_circuit_vfx() -> void:
	var a := global_transform * Vector3(-0.85, 0.7, -0.8)
	var b := global_transform * Vector3(0.0, 1.2, -0.1)
	CentipedeFx.arc(get_parent(), a, b, COLOR_SPARK, 0.045, 0.10)
	CentipedeFx.arc(get_parent(), global_transform * Vector3(0.85, 0.7, -0.8), b, COLOR_BARRIER, 0.045, 0.10)
	CentipedeFx.burst(get_parent(), b, CentipedeFx.PUFF, Color(0.12, 0.115, 0.11, 0.7), 2, 1.0, 0.7, 0.55, -1.2)


func spawn_death_vfx() -> void:
	var host := get_parent()
	var drum := global_position + Vector3(0.0, 1.1, 0.0)
	CentipedeFx.burst(host, drum, CentipedeFx.PUFF, Color(0.12, 0.115, 0.11, 0.85), 8, 2.6, 0.8, 1.0, -0.6)
	CentipedeFx.burst(host, drum, CentipedeFx.SHARD, COLOR_BARRIER, 18, 6.5, 0.7, 0.22, 13.0)
	CentipedeFx.burst(host, drum, CentipedeFx.DROP, COLOR_BARRIER, 12, 5.0, 0.6, 0.20, 13.0)
	CentipedeFx.burst(host, drum, CentipedeFx.PETAL, COLOR_PETAL, 9, 2.8, 1.5, 0.24, -0.6)
	CentipedeFx.burst(host, drum, CentipedeFx.PETAL, COLOR_LEAF, 7, 2.6, 1.5, 0.22, -0.6)
	CentipedeFx.shockwave(host, global_position + Vector3(0.0, 0.07, 0.0), 2.6, COLOR_BARRIER, 0.38)
	add_camera_trauma(0.30)


func add_camera_trauma(amount: float) -> void:
	var cam := get_tree().get_first_node_in_group(&"main_camera") if is_inside_tree() else null
	if cam != null and cam.has_method(&"add_trauma"):
		cam.call(&"add_trauma", amount)
