class_name LotusTenderEnemy
extends EnemyBase
## 13 — The Lotus-Tender (Floor 3 — Mobile Sanctuary).
## Opens a ring that mends whoever holds it: its friends while any stand inside, the player once they are gone.
## A heavy hit while it channels, or half its health, breaks the water column and halves the ring for good.

signal glass_broken
signal pulsed(healed_enemies: int, healed_player: float)
signal swiped(hit_player: bool)

@export var tender_data: LotusTenderData
@export var free_on_death: bool = false

var vfx: LotusTenderVfx = null
var is_broken: bool = false
var player_heal_left: float = 0.0
var _swipe_wait: float = 0.0


func _on_enemy_ready() -> void:
	if tender_data == null:
		tender_data = LotusTenderData.new()
	player_heal_left = tender_data.player_heal_total
	health.threshold_ratios = [0.5]
	health.threshold_crossed.connect(func(_ratio: float) -> void: break_glass.call_deferred())
	vfx = LotusTenderVfx.new()
	vfx.name = "LotusTenderVfx"
	add_child(vfx)
	vfx.setup(self)


func _physics_process(delta: float) -> void:
	_swipe_wait = maxf(_swipe_wait - delta, 0.0)
	super._physics_process(delta)


func is_engaged() -> bool:
	return sensor.is_aggroed and sensor.has_valid_target()


func get_ring_radius() -> float:
	return tender_data.ring_radius * (tender_data.broken_ring_scale if is_broken else 1.0)


## Other living enemies its light can mend. Bosses and other tenders look after themselves.
func get_ring_guests() -> Array[EnemyBase]:
	var guests: Array[EnemyBase] = []
	for other in find_allies_within(get_ring_radius()):
		if not (other is LotusTenderEnemy) and not (other is HarvesterBoss) and not (other is ConduitCentipedeBoss) and not (other is SovereignGlasshouseBoss):
			guests.append(other)
	return guests


func get_players_in_ring() -> Array[PlayerTank]:
	var inside: Array[PlayerTank] = []
	for node in get_tree().get_nodes_in_group(&"player"):
		var player := node as PlayerTank
		if player != null and not player.health.is_dead and _flat_distance(player) <= get_ring_radius():
			inside.append(player)
	return inside


## The player holds the ring when it stands in it and no other enemy does.
func is_ring_players() -> bool:
	return get_ring_guests().is_empty() and not get_players_in_ring().is_empty()


func pulse() -> void:
	var guests := get_ring_guests()
	var mended := 0
	var given := 0.0
	for guest in guests:
		if guest.health.heal(tender_data.enemy_heal) > 0.0:
			mended += 1
			vfx.show_heal(guest, false)
	if guests.is_empty():
		for player in get_players_in_ring():
			var gained := player.health.heal(minf(tender_data.player_heal, player_heal_left))
			player_heal_left -= gained
			given += gained
			if gained > 0.0:
				vfx.show_heal(player, true)
	vfx.pulse_ring()
	pulsed.emit(mended, given)


## Nearest friend worth standing beside, or null when it is the last one.
func find_ward() -> EnemyBase:
	var best: EnemyBase = null
	var best_score := INF
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var other := node as EnemyBase
		if other == null or other == self or other is LotusTenderEnemy or other.health.is_dead:
			continue
		var score := _flat_distance(other) + other.health.get_health_ratio() * 4.0
		if score < best_score:
			best_score = score
			best = other
	return best


func wants_swipe() -> bool:
	return _swipe_wait <= 0.0 and is_engaged() and sensor.get_distance_to_target() <= tender_data.swipe_trigger_range


func note_swipe() -> void:
	_swipe_wait = tender_data.swipe_cooldown


func swipe() -> bool:
	var hit_player := false
	for node in get_tree().get_nodes_in_group(&"player"):
		var player := node as Node3D
		if player == null:
			continue
		var offset := player.global_position - global_position
		offset.y = 0.0
		if offset.length() > tender_data.swipe_reach + 0.2 or movement.get_forward().angle_to(offset) > deg_to_rad(tender_data.swipe_arc_degrees * 0.5):
			continue
		var target := player.get_node_or_null(^"Hurtbox3D") as Hurtbox3D
		var hit := HitData.create(tender_data.swipe_damage, HitData.HitStrength.MID, 7.0, offset.normalized(), self)
		hit.hit_position = player.global_position + Vector3.UP
		hit_player = target != null and target.receive_hit(hit) or hit_player
	swiped.emit(hit_player)
	return hit_player


func break_glass() -> void:
	if is_broken or health.is_dead:
		return
	is_broken = true
	vfx.show_broken()
	glass_broken.emit()
	state_machine.transition_to(&"Glass_Break", {}, true)


func _handle_non_lethal_hit(hit_data: HitData) -> void:
	var state := state_machine.get_current_state_name()
	if hit_data.is_heavy() and not is_broken and state in [&"Sanctuary_Open", &"Sanctuary_Channel"]:
		break_glass()
		return
	if not state_machine.current_state.can_be_interrupted_by_light_hit():
		return
	if state in [&"Idle", &"Move_Follow", &"Sanctuary_Close"]:
		state_machine.transition_to(&"Hit_React", {"heavy": hit_data.is_heavy(), "direction": hit_data.knockback_direction, "force": hit_data.knockback_force}, true)


func _flat_distance(other: Node3D) -> float:
	return Vector2(other.global_position.x - global_position.x, other.global_position.z - global_position.z).length()


func face_target() -> void:
	if sensor.has_valid_target():
		var to_target := sensor.get_direction_to_target()
		rotation.y = atan2(-to_target.x, -to_target.z)
