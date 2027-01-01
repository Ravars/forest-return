class_name PowerTryout
extends Node
## Test helper behind the "Try" buttons of the F2 panel: sets up dummies around the player and does
## whatever makes the chosen power go off, through the real moves and the real damage code.

const DUMMY_SCENE := preload("res://scenes/enemies/compactor/compactor.tscn")
const DUMMY_HEALTH := 400.0
const HOLD_TIME := 0.5

## Living enemies keep moving but start no attacks.
var hold_attacks: bool = false

var _dummies: Array[EnemyBase] = []
var _hold_until: float = 0.0
var _clock: float = 0.0


func _physics_process(delta: float) -> void:
	_clock += delta
	if not hold_attacks and _clock > _hold_until:
		return
	for node in get_tree().get_nodes_in_group(&"enemies"):
		if node is EnemyBase:
			(node as EnemyBase).start_state_delay(HOLD_TIME)


## Gives the power (and whatever it depends on) and triggers it.
func try_power(player: PlayerBase, id: StringName) -> void:
	if player == null or player.health.is_dead:
		return
	# The last dummies must be gone before the power is given, or they could still set it off.
	clear_dummies()
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_instance_valid(player) or not player.is_inside_tree() or player.health.is_dead:
		return
	equip(player, id)
	_hold_until = _clock + 4.0
	player.state_machine.transition_to(&"Idle_Combat", {}, true)
	player._special_cooldown_remaining = 0.0
	var forward := player.movement.get_forward()
	match id:
		&"wall_bloom":
			forward = _face_nearest_wall(player)
			_add_dummy(player, forward, 1.7, 0.0)
		&"slick_step", &"caustic", &"swamp_briar", &"quicksand":
			_add_dummy(player, -forward, 1.5)
			_add_dummy(player, -forward.rotated(Vector3.UP, 0.9), 1.6)
		&"root_hedge":
			for distance: float in [2.2, 3.4, 4.6]:
				_add_dummy(player, forward, distance)
		&"root_thread": # One in reach of the special, one only in reach of the thread.
			_add_dummy(player, forward, 1.8)
			_add_dummy(player, forward, 6.4)
		&"undertow":
			for turn: float in [-0.9, 0.0, 0.9]:
				_add_dummy(player, forward.rotated(Vector3.UP, turn), 4.5)
		&"third_petal", &"second_thrust":
			_add_dummy(player, forward, 2.2)
			_add_dummy(player, forward, 4.0)
		_:
			_add_dummy(player, forward, 1.6)
			_add_dummy(player, forward.rotated(Vector3.UP, 1.1), 1.9)
			_add_dummy(player, forward.rotated(Vector3.UP, -1.1), 1.9)
	await get_tree().create_timer(0.25, false).timeout
	if not is_instance_valid(player) or player.health.is_dead or _dummies.is_empty():
		return
	match id:
		&"undertow":
			for dummy in _dummies:
				PlayerPowers.of(player)._slow(dummy, 30.0, 2.0)
			_do(player, &"Special_RootSlam")
		&"overflow":
			player.health.heal(player.health.max_health + PlayerPowers.MOST_OVERFLOW)
			_do(player, &"Heavy_ReleaseSlam", {"charge_ratio": 1.0, "aim_direction": forward})
		&"drifting_spore":
			pass # It comes by itself.
		&"bramble_blow", &"hungry_thorns", &"wall_bloom", &"flung_maul", &"second_lance":
			if id == &"hungry_thorns":
				_wound(player)
			_do(player, &"Heavy_ReleaseSlam", {"charge_ratio": 1.0, "aim_direction": forward})
		&"thorn_step", &"slick_step", &"caustic", &"swamp_briar", &"quicksand", &"third_petal":
			_do(player, &"Dash_RootStep")
		&"thornskin":
			player.hurtbox.receive_hit(HitData.create(8.0, HitData.HitStrength.LIGHT, 2.0, -forward, _dummies[0]))
		&"sweet_escape":
			_wound(player)
			_do(player, &"Dash_RootStep")
			await get_tree().create_timer(0.06, false).timeout
			player.hurtbox.receive_hit(HitData.create(10.0, HitData.HitStrength.MID, 2.0, -forward, _dummies[0]))
		&"deep_roots", &"root_grip", &"briar_cage", &"deep_sap", &"evergreen", &"root_thread":
			_do(player, &"Special_RootSlam")
		&"barbed_edge", &"needle_fan", &"root_hedge", &"one_great_swing":
			var last := 0 if id == PlayerTank.ONE_GREAT_SWING else player.combo_attacks.size() - 1
			_do(player, &"Combo_Attack", {"combo_index": last})
		&"tar_touch", &"second_thrust":
			_do(player, &"Combo_Attack", {"combo_index": 0})
		&"sweet_sting":
			player._special_cooldown_remaining = 4.0
			_do(player, &"Combo_Attack", {"combo_index": 0})
		&"ripe_spores", &"rank_bloom", &"seed_thorns", &"pollen_gift":
			_wound(player)
			PlayerPowers.of(player)._ripe = PlayerPowers.RIPE_HITS - 1
			_do(player, &"Combo_Attack", {"combo_index": 0})
		&"grasping_blows":
			PlayerPowers.of(player)._mark(_dummies[0])["hits"] = PlayerPowers.GRASP_HITS - 1
			_do(player, &"Combo_Attack", {"combo_index": 0})
		&"honeyed_tar", &"tar_grave":
			_wound(player)
			PlayerPowers.of(player)._slow(_dummies[0], 30.0, 2.0)
			_dummies[0].health.current_health = 1.0
			_do(player, &"Combo_Attack", {"combo_index": 0})
		&"self_bloom":
			(player as PlayerRose).plant_buds(_dummies[0].hurtbox, PlayerRose.SELF_BLOOM_BUDS - 1)
			_do(player, &"Combo_Attack", {"combo_index": 0})
		&"planted_pole":
			var stalker := player as PlayerStalker
			stalker.plant_pole(player.global_position - forward)
			_do(player, &"Heavy_ReleaseSlam", {"charge_ratio": 1.0, "aim_direction": forward})
		_: # Everything that starts with a kill.
			_wound(player)
			player._special_cooldown_remaining = 4.0
			_dummies[0].health.current_health = 1.0
			_do(player, &"Combo_Attack", {"combo_index": 0})


static func equip(player: PlayerBase, id: StringName) -> void:
	var index := player.player_index
	var power := PowerCatalog.find(id)
	if RunPowers.level_of(index, id) == 0:
		RunPowers.set_level(index, id, 1)
	if power.needs_any.is_empty() or player.stats.form_id in power.forms_without_needs:
		return
	if not power.needs_any.any(func(need: StringName) -> bool: return RunPowers.level_of(index, need) > 0):
		RunPowers.set_level(index, power.needs_any.back() if id == &"rooting_spores" else power.needs_any[0], 1)


func clear_dummies() -> void:
	for dummy in _dummies:
		if is_instance_valid(dummy):
			dummy.queue_free()
	_dummies.clear()


func _do(player: PlayerBase, state: StringName, context: Dictionary = {}) -> void:
	player.state_machine.transition_to(state, context, true)


## Room to show a heal.
func _wound(player: PlayerBase) -> void:
	player.health.current_health = minf(player.health.current_health, player.health.max_health - 30.0)
	player.health.health_changed.emit(player.health.current_health, player.health.max_health)


func _add_dummy(player: PlayerBase, dir: Vector3, distance: float, weight: float = 0.75) -> void:
	var dummy := DUMMY_SCENE.instantiate() as EnemyBase
	# They stand still and, unless a wall is part of the test, stay on screen when hit.
	dummy.stats = dummy.stats.duplicate() as EnemyStats
	dummy.stats.move_speed = 0.0
	dummy.stats.knockback_resistance = weight
	var host := player.get_parent() as Node3D
	# Placed first: a dummy appearing inside the player would shove them away.
	dummy.position = host.to_local(player.global_position + dir * distance + Vector3.UP * 0.05)
	host.add_child(dummy)
	dummy.health.initialize(DUMMY_HEALTH)
	dummy.sensor.set_target(player, true)
	_dummies.append(dummy)


## Moves the player so that a dummy in front of them stands just before a wall.
func _face_nearest_wall(player: PlayerBase) -> Vector3:
	var space := player.get_world_3d().direct_space_state
	var from := player.global_position + Vector3.UP * 0.6
	var best_dir := player.movement.get_forward()
	var best := INF
	for i in range(8):
		var dir := Vector3.FORWARD.rotated(Vector3.UP, TAU * float(i) / 8.0)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + dir * 40.0, 1))
		if hit.is_empty():
			continue
		var distance: float = (hit["position"] as Vector3).distance_to(from)
		# Straight walls only, so the dummy flies flat against it.
		if (hit["normal"] as Vector3).dot(-dir) > 0.9 and distance < best:
			best = distance
			best_dir = dir
	if best < INF:
		player.global_position += best_dir * (best - 3.4)
	player.movement.snap_face_direction(best_dir)
	return best_dir
