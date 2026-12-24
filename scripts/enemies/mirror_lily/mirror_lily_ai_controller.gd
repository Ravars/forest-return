class_name MirrorLilyAIController
extends Node
## Where The Mirror-Lily floats, whose shots it bends, and which way a hit turns it.

const RING_POINTS := 16
## The sniper, the glass and the player must form a real corner.
const MIN_CORNER := deg_to_rad(35.0)
const MAX_CORNER := deg_to_rad(155.0)
const MAX_BANK_ERROR := deg_to_rad(15.0)

var lily: MirrorLilyEnemy
## No corner in reach links it to the sniper, so it fights with its own light for now.
var is_alone: bool = false

## Physics frame on which any lily last began a glare; keeps them from firing together.
static var _last_glare_frame: int = -100000


func setup(p_lily: MirrorLilyEnemy) -> void:
	lily = p_lily


func is_engaged() -> bool:
	return lily.sensor.is_aggroed and lily.sensor.has_valid_target()


## Nearest living sniper it can work for.
func find_shooter() -> ThornRiflemanEnemy:
	var best: ThornRiflemanEnemy = null
	var best_distance := INF
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var rifleman := node as ThornRiflemanEnemy
		if rifleman == null or rifleman.health.is_dead:
			continue
		var distance := lily.global_position.distance_squared_to(rifleman.global_position)
		if rifleman.bank == lily:
			return rifleman
		if distance < best_distance:
			best_distance = distance
			best = rifleman
	return best


## The sniper it is working with at the moment, or null.
func find_partner() -> ThornRiflemanEnemy:
	return null if is_alone else find_shooter()


## The sniper whose laser rests on this glass right now, or null.
func find_aiming_shooter() -> ThornRiflemanEnemy:
	var shooter := find_shooter()
	return shooter if shooter != null and shooter.bank == lily and shooter.is_aiming() else null


## True when `shooter` can reach the player by way of this glass.
func can_bank_for(shooter: ThornRiflemanEnemy) -> bool:
	if not is_engaged() or lily.is_turned or lily.state_machine.get_current_state_name() != &"Mirror_Hold":
		return false
	# The sniper waits until the glass is nearly right, so the drawn line starts close to the player.
	if lily.movement.get_forward().angle_to(get_bank_normal(shooter)) > MAX_BANK_ERROR:
		return false
	return _makes_corner(lily.global_position, shooter.global_position, lily.sensor.target.global_position)


## Which way the glass has to face to send the sniper's shot into the player.
func get_bank_normal(shooter: ThornRiflemanEnemy) -> Vector3:
	# Along the barrel, not from the body: the bounce doubles any error.
	var to_shooter := -shooter.get_aim_direction_to(lily)
	var to_player := _flat(lily.sensor.target.global_position - lily.global_position).normalized()
	var normal := to_shooter + to_player
	return normal.normalized() if normal.length() > 0.1 else lily.movement.get_forward()


func is_spot_good() -> bool:
	return _is_good(lily.global_position, find_partner())


## Nearest place it can work from, or Vector3.INF.
func find_spot() -> Vector3:
	if not is_engaged():
		return Vector3.INF
	var shooter := find_shooter()
	var spot := _search(shooter)
	is_alone = shooter != null and spot == Vector3.INF
	return _search(null) if is_alone else spot


func _search(shooter: ThornRiflemanEnemy) -> Vector3:
	var here := lily.global_position
	var target := lily.sensor.target.global_position
	var start := randf() * TAU
	var best := Vector3.INF
	var best_score := -INF
	for radius: float in [lily.lily_data.keep_distance, lily.lily_data.keep_distance * 1.35, lily.lily_data.keep_distance * 0.75]:
		for i in RING_POINTS:
			var angle := start + TAU * float(i) / float(RING_POINTS)
			var point := target + Vector3(cos(angle), 0.0, sin(angle)) * radius
			point.y = here.y
			var score := -here.distance_to(point) - absf(radius - lily.lily_data.keep_distance)
			for node in get_tree().get_nodes_in_group(MirrorLilyEnemy.MIRROR_GROUP):
				if node != lily:
					score -= maxf(4.0 - (node as Node3D).global_position.distance_to(point), 0.0) * 1.5
			if score > best_score and _is_reachable(here, point) and _is_good(point, shooter):
				best = point
				best_score = score
	return best


## Alone, it burns the player with its own light. With a sniper to work with it leaves the shooting to that one.
func should_start_glare() -> bool:
	if not is_engaged() or not lily.is_attack_ready() or find_partner() != null:
		return false
	var shooter := find_shooter()
	if shooter != null and shooter.is_aiming():
		return false
	if lily.sensor.get_distance_to_target() > lily.lily_data.glare_range - 1.0:
		return false
	var since := float(Engine.get_physics_frames() - _last_glare_frame) / float(Engine.physics_ticks_per_second)
	return since >= lily.lily_data.glare_windup and _sees(lily.global_position, lily.sensor.target.global_position)


func note_glare_started() -> void:
	_last_glare_frame = Engine.get_physics_frames()


func route_hit_reaction(hit_data: HitData) -> void:
	var by := hit_data.source as Node3D if is_instance_valid(hit_data.source) else null
	if by == null or not by.is_in_group(&"player") or not lily.is_glass_up():
		return
	lily.face(_get_turned_normal(by))
	lily.is_turned = true
	lily.turned.emit()
	lily.emit_vfx_event(&"turned", {})
	if lily.state_machine.get_current_state_name() != &"Flash_Windup":
		lily.state_machine.transition_to(&"Turned", {}, true)


## Straight away from the player, or the nearest angle that would land a shot on somebody.
func _get_turned_normal(player: Node3D) -> Vector3:
	var away := _flat(lily.global_position - player.global_position)
	away = away.normalized() if away.length() > 0.05 else lily.movement.get_forward()
	var shooter: ThornRiflemanEnemy = null
	if lily.state_machine.get_current_state_name() != &"Flash_Windup":
		shooter = find_shooter()
	var best := away
	var best_angle := deg_to_rad(lily.lily_data.aim_help_degrees)
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var other := node as EnemyBase
		if other == null or other == lily or other.health.is_dead:
			continue
		var normal := _flat(other.global_position - lily.global_position).normalized()
		if shooter != null:
			normal = normal + _flat(shooter.global_position - lily.global_position).normalized()
			if normal.length() < 0.2:
				continue
			normal = normal.normalized()
		# The glass has two sides, so either way round will do for a bounce.
		if shooter != null and normal.dot(away) < 0.0:
			normal = -normal
		var angle := normal.angle_to(away)
		if angle < best_angle:
			best_angle = angle
			best = normal
	return best


func _is_good(point: Vector3, shooter: ThornRiflemanEnemy) -> bool:
	if not is_engaged():
		return true
	var target := lily.sensor.target.global_position
	if _flat(target - point).length() > lily.lily_data.max_distance:
		return false
	if shooter != null:
		return _makes_corner(point, shooter.global_position, target)
	return _sees(point, target)


func _makes_corner(point: Vector3, shooter: Vector3, target: Vector3) -> bool:
	var corner := _flat(shooter - point).angle_to(_flat(target - point))
	return corner > MIN_CORNER and corner < MAX_CORNER and _sees(point, shooter) and _sees(point, target)


func _is_reachable(here: Vector3, point: Vector3) -> bool:
	var knee := Vector3(0.0, 0.6, 0.0)
	if not MirrorPath.is_clear(lily, here + knee, point + knee + (point - here).normalized() * 0.9):
		return false
	return not MirrorPath.is_clear(lily, point + Vector3.UP, point + Vector3.DOWN)


func _sees(from: Vector3, to: Vector3) -> bool:
	var lift := Vector3(0.0, MirrorLilyEnemy.GLASS_HEIGHT, 0.0)
	return MirrorPath.is_clear(lily, from + lift, to + lift)


func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)
