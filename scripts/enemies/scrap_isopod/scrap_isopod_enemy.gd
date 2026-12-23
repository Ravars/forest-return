class_name ScrapIsopodEnemy
extends EnemyBase
## 04 — The Scrap-Isopod (Armored Roller / Ricochet).
## Thin scene coordinator wiring RollData, RollHitbox3D, frontal deflection armor,
## pinball ricochet session state, and ScrapIsopodAIController.

@warning_ignore("unused_signal")
signal shell_cracked
@warning_ignore("unused_signal")
signal wall_bounced(bounce_count: int, new_direction: Vector3)
signal hit_deflected_clang(hit_data: HitData)
signal batted(direction: Vector3)
signal batted_into(target: EnemyBase)
signal slam_landed(hit_player: bool)

const ENEMY_LAYER := 4

@export var roll_attack: ScrapIsopodRollData
@export var free_on_death: bool = false

@onready var ai: ScrapIsopodAIController = $ScrapIsopodAIController
@onready var roll_hitbox: Hitbox3D = $RollHitbox3D

var is_curled_armored: bool = false
var active_roll_direction: Vector3 = Vector3.FORWARD
var current_bounce_count: int = 0
var roll_elapsed: float = 0.0
## True from a player's frontal hit until the next wall: the ball fights for the player.
var is_batted: bool = false
var slams_in_a_row: int = 0
var rolls_started: int = 0
var vfx: ScrapIsopodVfx = null
var _batter: Node = null


func _on_enemy_ready() -> void:
	if roll_attack == null:
		roll_attack = ScrapIsopodRollData.new()

	roll_hitbox.owner_entity = self
	roll_hitbox.deactivate()
	set_armored_curl(false)

	if not hurtbox.hit_deflected.is_connected(_on_hurtbox_hit_deflected):
		hurtbox.hit_deflected.connect(_on_hurtbox_hit_deflected)

	ai.setup(self)
	vfx = ScrapIsopodVfx.new()
	vfx.name = "ScrapIsopodVfx"
	add_child(vfx)
	vfx.setup(self)


func set_armored_curl(enabled: bool) -> void:
	is_curled_armored = enabled
	hurtbox.deflects_light_frontal = enabled


func reset_roll_session(initial_direction: Vector3) -> void:
	active_roll_direction = initial_direction.normalized() if initial_direction.length_squared() > 0.0001 else movement.get_forward()
	current_bounce_count = 0
	roll_elapsed = 0.0
	is_batted = false
	_batter = null


func get_roll_speed() -> float:
	if is_batted:
		return roll_attack.batted_speed
	return roll_attack.roll_speed * pow(roll_attack.bounce_speed_gain, current_bounce_count)


## 0 cold .. 1 on the last leg before the crash.
func get_heat() -> float:
	return clampf(float(current_bounce_count) / maxf(roll_attack.max_wall_bounces - 1, 1.0), 0.0, 1.0)


## Direction after a wall hit. The first ricochet is a pure reflection, as drawn on the floor;
## later ones bend towards the player, always leaving the wall.
func compute_ricochet(wall_normal: Vector3) -> Vector3:
	var reflected := active_roll_direction.bounce(wall_normal)
	reflected.y = 0.0
	reflected = reflected.normalized() if reflected.length_squared() > 0.0001 else wall_normal
	if current_bounce_count >= 2 and sensor.has_valid_target():
		var wanted := sensor.get_direction_to_target()
		var limit := deg_to_rad(roll_attack.bounce_homing_degrees)
		var bent := reflected.rotated(Vector3.UP, clampf(reflected.signed_angle_to(wanted, Vector3.UP), -limit, limit))
		if bent.dot(wall_normal) > 0.25:
			reflected = bent
	return reflected


func bat_away(hit_data: HitData) -> void:
	var direction := hit_data.knockback_direction
	direction.y = 0.0
	if direction.length_squared() > 0.0001:
		active_roll_direction = direction.normalized()
	is_batted = true
	_batter = hit_data.source
	batted.emit(active_roll_direction)
	emit_vfx_event(&"roll_batted", {"direction": active_roll_direction})


## While batted: crash into the first enemy in the way. Returns true if one was struck.
func sweep_batted_hit() -> bool:
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var ally := node as EnemyBase
		if ally == null or ally == self or ally.health.is_dead:
			continue
		var offset := ally.global_position - global_position
		if absf(offset.y) > 1.5:
			continue
		offset.y = 0.0
		if offset.length() > roll_attack.batted_hit_radius or offset.dot(active_roll_direction) < 0.0:
			continue
		var source: Node = _batter if is_instance_valid(_batter) else self
		var hit := HitData.create(roll_attack.batted_damage, HitData.HitStrength.HEAVY, roll_attack.knockback_force, active_roll_direction, source, roll_attack.batted_poise)
		hit.hit_position = ally.global_position + Vector3(0.0, 0.7, 0.0)
		ally.hurtbox.receive_hit(hit)
		batted_into.emit(ally)
		emit_vfx_event(&"batted_impact", {"position": hit.hit_position})
		return true
	return false


## Rolls over other enemies instead of grinding to a halt against them.
func set_ally_passthrough(enabled: bool) -> void:
	if health.is_dead:
		return
	if enabled:
		collision_mask &= ~ENEMY_LAYER
	else:
		collision_mask |= ENEMY_LAYER


func resolve_slam() -> void:
	var landed := false
	for node in get_tree().get_nodes_in_group(&"player"):
		var player := node as Node3D
		if player == null:
			continue
		var offset := player.global_position - global_position
		if absf(offset.y) > 1.5:
			continue
		offset.y = 0.0
		if offset.length() > roll_attack.slam_radius:
			continue
		var target_hurtbox := player.get_node_or_null(^"Hurtbox3D") as Hurtbox3D
		if target_hurtbox == null:
			continue
		var away := offset.normalized() if offset.length() > 0.05 else movement.get_forward()
		var hit := HitData.create(roll_attack.slam_damage, HitData.HitStrength.MID, roll_attack.knockback_force, away, self, 20.0)
		hit.hit_position = player.global_position + Vector3(0.0, 0.8, 0.0)
		landed = target_hurtbox.receive_hit(hit) or landed
	slam_landed.emit(landed)
	emit_vfx_event(&"slam_impact", {})


func _handle_non_lethal_hit(hit_data: HitData) -> void:
	if state_machine.current_state != null and state_machine.current_state.on_hit_received(hit_data):
		return
	ai.route_hit_reaction(hit_data)


func _on_hurtbox_hit_deflected(hit_data: HitData) -> void:
	hit_deflected_clang.emit(hit_data)
	emit_vfx_event(&"roll_deflect_clang", {"color": Color.html("#E6F0FF")})
	ai.handle_deflected_hit(hit_data)
