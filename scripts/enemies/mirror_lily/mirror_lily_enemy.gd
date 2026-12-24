class_name MirrorLilyEnemy
extends EnemyBase
## N19 — The Mirror-Lily (Floor 2 — Angle Maker).
## Floats to a spot from which it can bend a sniper's rail round cover onto the player.
## Hitting it spins the glass to face away from the player: shots that bounce then hurt its friends.
## The glass stands across the body's forward axis and works on both sides.

signal bounced(count: int)
signal turned
signal glass_cracked
signal glare_fired(hit_player: bool)

const MIRROR_GROUP := &"shot_mirrors"
const GLASS_HEIGHT := 1.49
const GLARE_START := 0.15

@export var lily_data: MirrorLilyData
@export var free_on_death: bool = false

@onready var ai: MirrorLilyAIController = $MirrorLilyAIController

var vfx: MirrorLilyVfx = null
var is_turned: bool = false
var bounce_count: int = 0
var _since_bounce: float = 99.0


func _on_enemy_ready() -> void:
	if lily_data == null:
		lily_data = MirrorLilyData.new()
	add_to_group(MIRROR_GROUP)
	ai.setup(self)
	vfx = MirrorLilyVfx.new()
	vfx.name = "MirrorLilyVfx"
	add_child(vfx)
	vfx.setup(self)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_since_bounce += delta


func get_glass_position() -> Vector3:
	return global_position + Vector3(0.0, GLASS_HEIGHT, 0.0)


func is_glass_up() -> bool:
	return not health.is_dead and not state_machine.get_current_state_name() in [&"Crack_Daze", &"Mend", &"Death"]


## Distance along the line at which it meets the glass, or -1.
func get_crossing(from: Vector3, direction: Vector3) -> float:
	if not is_glass_up():
		return -1.0
	var normal := movement.get_forward()
	var facing := direction.dot(normal)
	if absf(facing) < 0.06:
		return -1.0
	var offset := global_position - from
	offset.y = 0.0
	var distance := offset.dot(normal) / facing
	if distance < 0.02:
		return -1.0
	return distance if (direction * distance - offset).length() <= lily_data.mirror_half_width else -1.0


func reflect(direction: Vector3) -> Vector3:
	var out := direction.bounce(movement.get_forward())
	out.y = 0.0
	return out.normalized()


func face(direction: Vector3) -> void:
	rotation.y = atan2(-direction.x, -direction.z)


func turn_towards(direction: Vector3, max_radians: float) -> void:
	if direction.length_squared() > 0.0001:
		rotation.y = rotate_toward(rotation.y, atan2(-direction.x, -direction.z), max_radians)


func register_bounce(at: Vector3, out: Vector3) -> void:
	emit_vfx_event(&"bounce", {"position": at, "direction": out, "gold": is_turned})
	if _since_bounce < lily_data.bounce_merge_time:
		return
	_since_bounce = 0.0
	bounce_count += 1
	vfx.show_cracks(bounce_count)
	bounced.emit(bounce_count)
	if bounce_count >= lily_data.bounces_to_crack:
		glass_cracked.emit()
		# Later in the frame: the shot that broke it still has to leave the glass.
		_give_way.call_deferred()
	elif state_machine.get_current_state_name() in [&"Mirror_Hold", &"Turned"]:
		anim_controller.play(&"Mirror_Bounce", 0.02)


func _give_way() -> void:
	if is_glass_up():
		state_machine.transition_to(&"Crack_Daze", {"cracked": true}, true)


func mend() -> void:
	bounce_count = 0
	vfx.show_cracks(0)


## Lets go of everything the glare can reach. True when the player was hit.
func fire_glare() -> bool:
	var legs := trace_glare()
	var struck: Array[Node3D] = [self]
	var hit_player := false
	for leg in legs:
		if leg.is_players:
			for node in get_tree().get_nodes_in_group(&"enemies"):
				var other := node as EnemyBase
				if other == null or struck.has(other) or other.health.is_dead or other == leg.mirror or other == leg.came_from:
					continue
				if leg.is_near(other.global_position, lily_data.glare_half_width + 0.35):
					struck.append(other)
					MirrorPath.strike_enemy(leg, other, lily_data.glare_turned_damage, 30.0, 8.0)
			continue
		for node in get_tree().get_nodes_in_group(&"player"):
			var player := node as Node3D
			if player == null or struck.has(player) or not leg.is_near(player.global_position, lily_data.glare_half_width + 0.15):
				continue
			struck.append(player)
			var target := player.get_node_or_null(^"Hurtbox3D") as Hurtbox3D
			var hit := HitData.create(lily_data.glare_damage, HitData.HitStrength.MID, 5.0, leg.direction, self)
			hit.hit_position = player.global_position + Vector3(0.0, 1.0, 0.0)
			hit_player = target != null and target.receive_hit(hit) or hit_player
	vfx.fire_glare(legs)
	MirrorPath.notify_bounces(legs)
	glare_fired.emit(hit_player)
	return hit_player


func trace_glare() -> Array[MirrorPath.Leg]:
	var legs := MirrorPath.trace(get_tree(), get_glass_position() + movement.get_forward() * GLARE_START, movement.get_forward(), lily_data.glare_range, self)
	if is_turned:
		for leg in legs:
			leg.is_players = true
	return legs


func set_open(multiplier: float) -> void:
	health.damage_multiplier = multiplier


func is_vulnerable() -> bool:
	return state_machine.get_current_state_name() == &"Crack_Daze"


func _handle_non_lethal_hit(hit_data: HitData) -> void:
	ai.route_hit_reaction(hit_data)
