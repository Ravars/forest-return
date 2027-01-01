class_name PlayerStalker
extends PlayerBase
## Playable Form #3: The Bamboo Stalker ("Balanced Form" - spear, mid range).
## Rewards keeping the right distance: a hit with the outer part of the spear is stronger and lights a sap joint.
## Vault Strike and Grove Burst use the lit joints up.

signal joints_changed(count: int)

const MAX_JOINTS := 3
## Two strikes of one swing count as one tip hit when they land this close together.
const JOINT_GAP := 0.08
const SECOND_THRUST := &"second_thrust"
const PLANTED_POLE := &"planted_pole"
const EVERGREEN := &"evergreen"
const ECHO_REACH := 5.5
const ECHO_SPEED := 26.0

@export_group("Bamboo Stalker")
## From here on, measured to the near side of the enemy, the spear hits with its tip.
@export_range(0.5, 2.5, 0.05) var tip_distance: float = 1.2
@export_range(1.0, 3.0, 0.05) var tip_multiplier: float = 1.4
## The lunge of a swing stops this far from the enemy, so the tip lands.
@export_range(0.5, 2.5, 0.05) var keep_distance: float = 1.6
## Lit joints go out after this long without another tip hit.
@export_range(1.0, 20.0, 0.5) var joint_time: float = 7.0
## What each joint adds to the vault.
@export_range(0.0, 1.0, 0.05) var joint_damage: float = 0.2
@export_group("Bamboo")
@export_range(1.0, 100.0, 1.0) var burst_damage: float = 20.0
@export_range(0.5, 6.0, 0.1) var burst_radius: float = 2.8
@export_range(1.0, 10.0, 0.1) var grove_time: float = 3.0
@export_range(0.0, 3.0, 0.1) var grove_time_per_joint: float = 0.8

var joints: int = 0

var _joint_left: float = 0.0
var _since_joint: float = 1.0
var _grove: BambooGrove = null
var _pole: BambooPole = null
var _echo_wait: float = 0.0


func _supports_shockwave() -> bool:
	return true


func _ready() -> void:
	super()
	maul_hitbox.adjust_hit = _strengthen_tip_hit
	radial_slam_hitbox.adjust_hit = _strengthen_tip_hit


func _process(delta: float) -> void:
	super(delta)
	_since_joint += delta
	_echo_wait = maxf(_echo_wait - delta, 0.0)
	if joints > 0:
		_joint_left -= delta
		if _joint_left <= 0.0:
			take_joints()


## Returns how many joints were lit, and puts them out.
func take_joints() -> int:
	var spent := joints
	joints = 0
	if spent > 0:
		joints_changed.emit(0)
	return spent


func light_joint() -> void:
	_joint_left = joint_time
	if _since_joint < JOINT_GAP or joints >= MAX_JOINTS:
		return
	_since_joint = 0.0
	joints += 1
	joints_changed.emit(joints)
	emit_vfx_event(&"stalker_joint", {"count": joints})


## Level 3 Anvil weapon trait: start combat rooms with one bamboo joint already lit.
func grant_starting_joint_if_upgraded() -> void:
	if HubGarden.weapon_level(PlayerForms.STALKER) >= HubGarden.WEAPON_MAX_LEVEL and joints < 1:
		_since_joint = JOINT_GAP
		light_joint()


## From the player to the near side of what was hit.
func gap_to(target: Hurtbox3D) -> float:
	var offset := target.global_position - global_position
	return Vector2(offset.x, offset.z).length() - _half_width(target)


func lunge_speed(attack: PlayerAttackData, direction: Vector3) -> float:
	var enemy := nearest_ahead(direction, stats.aim_assist_range, stats.aim_assist_half_angle)
	if enemy == null:
		return attack.forward_lunge_speed
	var room := gap_to(enemy.hurtbox) - keep_distance
	return minf(attack.forward_lunge_speed, sqrt(2.0 * attack.lunge_friction * maxf(room, 0.0)))


func nearest_ahead(direction: Vector3, reach: float, half_angle: float) -> EnemyBase:
	var best: EnemyBase = null
	var best_distance := reach
	for enemy in _living_enemies():
		var offset := enemy.global_position - global_position
		offset.y = 0.0
		var distance := offset.length()
		if distance < best_distance and (distance < 0.05 or rad_to_deg(direction.angle_to(offset)) <= half_angle):
			best = enemy
			best_distance = distance
	return best


## Bamboo shoots out of the ground around `at` and hits everyone standing there.
func burst_bamboo(at: Vector3) -> void:
	for enemy in _living_enemies():
		var offset := enemy.global_position - at
		if absf(offset.y) > 2.0 or Vector2(offset.x, offset.z).length() - _half_width(enemy.hurtbox) > burst_radius:
			continue
		offset.y = 0.0
		var hit := HitData.create(burst_damage * damage_bonus(), HitData.HitStrength.MID, 5.0, offset.normalized(), self, burst_damage)
		hit.hit_position = enemy.global_position
		enemy.hurtbox.receive_hit(hit)
	emit_vfx_event(&"stalker_bamboo_burst", {"position": at})


func grow_grove(at: Vector3, spent: int) -> void:
	if is_instance_valid(_grove):
		_grove.wither()
	# An evergreen grove stands as long as its room does.
	var room := PlayerPowers.of(self).room_node()
	_grove = BambooGrove.grow(room, at, self, 3600.0 if has_graft(EVERGREEN) else grove_time + grove_time_per_joint * spent)
	if has_graft(EVERGREEN):
		note_graft(EVERGREEN)


## Beside a planted pole the vault is ready at once.
func charge_head_start() -> float:
	return stats.heavy_max_charge_time if _has_pole() else 0.0


## Uses the pole up: bamboo bursts out of it. False when none is near.
func take_pole() -> bool:
	if not _has_pole():
		return false
	var at := _pole.global_position
	_pole.queue_free()
	_pole = null
	burst_bamboo(at)
	note_graft(PLANTED_POLE)
	return true


func plant_pole(at: Vector3) -> void:
	if not has_graft(PLANTED_POLE):
		return
	if is_instance_valid(_pole):
		_pole.queue_free()
	_pole = BambooPole.plant(PlayerPowers.of(self).room_node(), at)


func _has_pole() -> bool:
	return is_instance_valid(_pole) and not _pole.is_queued_for_deletion() and _pole.is_near(self)


## A tip hit sends a ghost of the thrust on through everyone behind.
func _send_second_thrust(hit: HitData) -> void:
	if not has_graft(SECOND_THRUST) or _echo_wait > 0.0:
		return
	_echo_wait = JOINT_GAP
	var direction := hit.hit_position - global_position
	direction.y = 0.0
	direction = direction.normalized()
	var damage := hit.damage * PowerCatalog.find(SECOND_THRUST).value_at(1) / 100.0
	var echo_hit := HitData.create(damage, HitData.HitStrength.LIGHT, 2.0, direction, self, damage)
	echo_hit.attack = hit.attack
	var echo := FlyingStrike.launch(self, echo_hit, global_position + direction, direction, ECHO_REACH, ECHO_SPEED, 0.6)
	echo.hit_landed.connect(_on_attack_hit_landed)
	echo.rotation.y = atan2(-direction.x, -direction.z)
	RoseFx.thrust(echo, 0.1, 3.0, 0.8, StalkerFx.SAP, 0.3, 0.0, -1.5)
	note_graft(SECOND_THRUST)


func _living_enemies() -> Array[EnemyBase]:
	var found: Array[EnemyBase] = []
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as EnemyBase
		if enemy != null and enemy.health != null and not enemy.health.is_dead and not enemy.hurtbox.invulnerable:
			found.append(enemy)
	return found


static func _half_width(target: Hurtbox3D) -> float:
	for child in target.get_children():
		var part := child as CollisionShape3D
		if part == null or part.shape == null:
			continue
		var scale := part.global_basis.get_scale().x
		if part.shape is BoxShape3D:
			return (part.shape.size.x + part.shape.size.z) * 0.25 * scale
		if &"radius" in part.shape:
			return part.shape.get(&"radius") * scale
	return 0.4


func _strengthen_tip_hit(target: Hurtbox3D, hit: HitData) -> void:
	if not state_machine.current_state is TankComboAttackState or gap_to(target) < tip_distance:
		return
	hit.damage *= tip_multiplier
	hit.poise_damage *= tip_multiplier
	hit.set_meta(&"tip", true)


func _on_attack_hit_landed(target_hurtbox: Hurtbox3D, hit_data: HitData) -> void:
	super(target_hurtbox, hit_data)
	if hit_data != null and hit_data.has_meta(&"tip"):
		emit_vfx_event(&"stalker_tip_hit", {"position": hit_data.hit_position})
		light_joint()
		_send_second_thrust(hit_data)


func _apply_hit_rewards(target_hurtbox: Hurtbox3D) -> void:
	if state_machine.current_state is StalkerSpecialGroveState:
		return
	super(target_hurtbox)


## A light blow shows, but only when they are standing still.
func _on_hurtbox_hit_received(hit_data: HitData) -> void:
	super(hit_data)
	if not health.is_dead and state_machine.get_current_state_name() == &"Idle_Combat":
		state_machine.transition_to(&"Idle_Combat", {"recover_clip": &"Hit_Light"}, true)


func revive_at(pos: Vector3, hp_ratio: float = 0.5) -> void:
	take_joints()
	super(pos, hp_ratio)
