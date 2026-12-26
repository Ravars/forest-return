class_name TumbleDroneEnemy
extends EnemyBase
## 20 — The Tumble-Drone (Floor 4 — Roller).
## Rolls down a lane it draws first. Any hit while it rolls sends it the way it was struck, through every
## enemy there. Rolling, it flattens saguaros either way (see ShadeCover); walls and rock leave it dizzy.

signal hit_back(direction: Vector3)
signal bowled_over(enemy: EnemyBase)

@export var drone_data: TumbleDroneData
@export var free_on_death: bool = false

var vfx: TumbleDroneVfx = null
var roll_direction: Vector3 = Vector3.FORWARD
var is_hit_back: bool = false
var _credit: Node = null
var _already_hit: Array[Node] = []

static var _last_roll_frame: int = -100000


func _on_enemy_ready() -> void:
	if drone_data == null:
		drone_data = TumbleDroneData.new()
	vfx = TumbleDroneVfx.new()
	add_child(vfx)
	vfx.setup(self)


func should_roll() -> bool:
	return sensor.is_aggroed and sensor.has_valid_target() and is_attack_ready() \
			and sensor.get_distance_to_target() <= drone_data.trigger_range \
			and GroundStrike.gap_since(_last_roll_frame) >= drone_data.roll_stagger


## The way is fixed from here on: what is drawn is what it rolls.
func aim_roll() -> void:
	_last_roll_frame = Engine.get_physics_frames()
	is_hit_back = false
	roll_direction = sensor.get_direction_to_target()
	if roll_direction == Vector3.ZERO:
		roll_direction = movement.get_forward()


## Metres until something it cannot flatten.
func trace_lane(direction: Vector3, limit: float) -> float:
	var from := global_position + Vector3(0.0, 0.5, 0.0)
	var query := PhysicsRayQueryParameters3D.create(from, from + direction * limit, 1)
	var skip: Array[RID] = []
	for _i in 6:
		query.exclude = skip
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty():
			return limit
		var cover := hit["collider"] as ShadeCover
		if cover == null or not cover.breakable:
			return from.distance_to(hit["position"])
		skip.append(hit["rid"])
	return limit


func start_rolling() -> void:
	_already_hit.clear()


## Hurts players on its own roll, enemies once it was hit back.
func strike_around() -> void:
	if not is_hit_back:
		var reach := drone_data.roll_radius
		if GroundStrike.hit_players(self, global_position, drone_data.roll_damage, HitData.HitStrength.MID, 8.0, func(o: Vector3) -> bool: return o.length() <= reach, _already_hit):
			emit_vfx_event(&"struck", {})
		return
	for enemy in find_allies_within(drone_data.hit_back_radius):
		if _already_hit.has(enemy):
			continue
		_already_hit.append(enemy)
		var hit := HitData.create(drone_data.hit_back_damage, HitData.HitStrength.HEAVY, 8.0, roll_direction, _credit if is_instance_valid(_credit) else null, 30.0)
		hit.hit_position = enemy.global_position + Vector3(0.0, 0.7, 0.0)
		enemy.hurtbox.receive_hit(hit)
		emit_vfx_event(&"bowled", {"at": hit.hit_position})
		bowled_over.emit(enemy)


func send_back(hit_data: HitData) -> void:
	var direction := hit_data.knockback_direction
	direction.y = 0.0
	if direction.length() < 0.05 and hit_data.source is Node3D:
		direction = global_position - (hit_data.source as Node3D).global_position
		direction.y = 0.0
	roll_direction = _help_aim(direction.normalized() if direction.length() > 0.05 else -roll_direction)
	is_hit_back = true
	_credit = hit_data.source
	_already_hit.clear()
	emit_vfx_event(&"hit_back", {})
	if audio_controller != null:
		audio_controller.play_cue("res://assets/audio/enemies_f4/tumble_drone/tumble_hit_back.wav", 1.5)
	hit_back.emit(roll_direction)
	state_machine.transition_to(&"Roll_AttackLoop", {"sent": true}, true)


func _help_aim(direction: Vector3) -> Vector3:
	var best := direction
	var widest := deg_to_rad(drone_data.aim_help_degrees)
	for enemy in find_allies_within(drone_data.hit_back_distance, direction):
		var to_enemy := enemy.global_position - global_position
		to_enemy.y = 0.0
		if to_enemy.length() < 0.1:
			continue
		var angle := direction.angle_to(to_enemy.normalized())
		if angle < widest:
			widest = angle
			best = to_enemy.normalized()
	return best


func _handle_non_lethal_hit(hit_data: HitData) -> void:
	match state_machine.get_current_state_name():
		&"Roll_AttackLoop":
			send_back(hit_data)
		&"Roll_Windup":
			if hit_data.is_heavy():
				send_back(hit_data)
		&"Dizzy":
			movement.apply_knockback(hit_data.knockback_direction, hit_data.knockback_force)
		_:
			movement.apply_knockback(hit_data.knockback_direction, hit_data.knockback_force)
			state_machine.transition_to(&"Hit_React", {}, true)
