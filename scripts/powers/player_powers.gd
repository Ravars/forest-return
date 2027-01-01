class_name PlayerPowers
extends Node
## Makes a player's run powers happen. One sits on every player and reads its build from RunPowers.
## Everything it draws is gold, the colour of danger the player caused.

## Fired every time a power does something. The F2 test panel counts these.
signal power_triggered(id: StringName)

const NODE_NAME := "PlayerPowers"
const COLOR_GOLD := Color("#FFD24A")
const SPORE_RADIUS := 2.4
const DASH_THORN_RADIUS := 2.6
const THORNSKIN_RADIUS := 2.8
const THORNSKIN_COOLDOWN := 1.2
const BRAMBLE_LIFE := 4.0
## The thorns wait for the struck enemy to stop sliding, but never longer than this.
const BRAMBLE_MAX_WAIT := 1.0
const PUDDLE_RADIUS := 1.8
const WALL_WATCH_TIME := 0.6
const ROSE_BIND_BASE := 0.5
const SCAN_INTERVAL := 0.1
const BLEED_TIME := 3.0
const BLEED_TICK := 0.5
const TAR_TIME := 2.0
const RIPE_HITS := 5
const GRASP_HITS := 5
const RANK_SLOW_TIME := 3.0
const SPORE_BRIAR_LIFE := 2.5
const QUICKSAND_DELAY := 2.0
const QUICKSAND_PAUSE := 5.0
const CAGE_TICK := 0.6
const MOST_POLLEN := 4
const SLUDGE: MulchSpitterAttackData = preload("res://resources/powers/slick_step_puddle.tres")

var player: PlayerBase
var _watched: Dictionary = {} # EnemyBase instance id -> true
var _launched: Dictionary = {} # EnemyBase instance id -> seconds left to reach a wall
var _scan: float = 0.0
var _last_heavy_frame: int = -1000
var _thornskin_ready_at: float = 0.0
var _sap_ready_at: float = 0.0
var _clock: float = 0.0
var _charms_revision: int = -1
var _marks: Dictionary = {} # EnemyBase instance id -> what powers left on it, see _mark()
var _ripe: int = 0 # basic hits since the last Ripe Spores burst
var _graft_health: float = 0.0
var _ward := RefCounted.new() # holds Deep Sap's armour apart from the charms'
var _is_warded: bool = false


static func of(p: PlayerBase) -> PlayerPowers:
	return p.get_node_or_null(NODE_NAME) as PlayerPowers


func _init() -> void:
	name = NODE_NAME


func _ready() -> void:
	player = get_parent() as PlayerBase
	player.attack_landed.connect(_on_attack_landed)
	player.combat_vfx_event.connect(_on_player_event)
	player.perfect_dodge_performed.connect(_on_perfect_dodge)
	player.health.damaged.connect(_on_player_damaged)
	_graft_health = RunPowers.graft_health(player.player_index)


func _exit_tree() -> void:
	for id: int in _marks:
		var enemy := instance_from_id(id) as EnemyBase
		if enemy != null and enemy.movement != null:
			enemy.movement.remove_slow(self)


func level(id: StringName) -> int:
	return RunPowers.level_of(player.player_index, id)


func value(id: StringName) -> float:
	return PowerCatalog.find(id).value_at(level(id))


func _physics_process(delta: float) -> void:
	_clock += delta
	if _charms_revision != RunPowers.revision:
		_charms_revision = RunPowers.revision
		_wear_charms()
	_check_walls(delta)
	_scan -= delta
	if _scan > 0.0:
		return
	_scan = SCAN_INTERVAL
	var anyone_rooted := false
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as EnemyBase
		if enemy == null or enemy.health.is_dead:
			continue
		if not _watched.has(enemy.get_instance_id()):
			_watched[enemy.get_instance_id()] = true
			enemy.health.died.connect(_on_enemy_killed.bind(enemy))
		_update_weakness(enemy)
		_tend_marks(enemy)
		anyone_rooted = anyone_rooted or _is_rooted(enemy)
	_update_ward(anyone_rooted and level(&"deep_sap") > 0)


## Whetstones work through PlayerBase.damage_bonus(), Phoenix Seeds through its death.
func _wear_charms() -> void:
	player.movement.speed_bonus = RunPowers.charm_bonus(player.player_index, RunCharms.OILED_ROOTS)
	player.health.set_damage_modifier(self, &"charm", 1.0 - RunPowers.charm_bonus(player.player_index, RunCharms.TAR_BARK))
	var graft_health := RunPowers.graft_health(player.player_index)
	if graft_health != _graft_health and not player.health.is_dead:
		player.health.max_health += graft_health - _graft_health
		player.health.current_health = clampf(player.health.current_health, 1.0, player.health.max_health)
		player.health.health_changed.emit(player.health.current_health, player.health.max_health)
		_graft_health = graft_health


# --- Shared by the powers -------------------------------------------------

func enemies_near(at: Vector3, radius: float, skip: EnemyBase = null) -> Array[EnemyBase]:
	var found: Array[EnemyBase] = []
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as EnemyBase
		if enemy == null or enemy == skip or enemy.health.is_dead or enemy.hurtbox.invulnerable:
			continue
		var offset := enemy.global_position - at
		if absf(offset.y) < 2.0 and Vector2(offset.x, offset.z).length() <= radius:
			found.append(enemy)
	return found


## Thorn damage that does not make the enemy flinch.
func prick(enemy: EnemyBase, damage: float, id: StringName) -> void:
	_drink(enemy)
	sting(enemy, damage, id)


## Damage over time: no flinch, and not from thorns.
func sting(enemy: EnemyBase, damage: float, id: StringName) -> void:
	enemy.health.apply_damage(HitData.create(damage, HitData.HitStrength.LIGHT, 0.0, Vector3.ZERO, player))
	power_triggered.emit(id)


func _strike(enemy: EnemyBase, from: Vector3, damage: float, knockback: float) -> void:
	var away := enemy.global_position - from
	away.y = 0.0
	var hit := HitData.create(damage, HitData.HitStrength.MID, knockback, away.normalized(), player)
	hit.hit_position = enemy.global_position
	enemy.hurtbox.receive_hit(hit)


## Things left on the floor belong to the room, so they go away with it.
func room_node() -> Node:
	var parent := player.get_parent()
	if parent is RoomRunManager and is_instance_valid((parent as RoomRunManager).current_room_instance):
		return (parent as RoomRunManager).current_room_instance
	return parent


func _heal(amount: float) -> void:
	if player.health.heal(amount) > 0.0:
		FloatingDamageNumber3D.spawn_text(player.get_parent(), player.global_position + Vector3.UP * 2.2, "+%d" % ceili(amount), Color("#8CFF7A"), 0.9)


# --- Triggers -------------------------------------------------------------

func _on_player_event(event_name: StringName, _payload: Dictionary) -> void:
	if event_name == &"root_step_dash":
		if level(&"thorn_step") > 0:
			_thorn_step()
		if level(&"slick_step") > 0:
			_slick_step()


func _on_attack_landed(hurtbox: Hurtbox3D, hit: HitData) -> void:
	var enemy := hurtbox.owner_entity as EnemyBase
	if enemy == null:
		return
	# Asked from the hit and not from the player's state: a thrown weapon lands later.
	var move := hit.attack if hit != null else null
	if move != null and move != player.heavy_attack and move != player.special_attack:
		_on_basic_hit(enemy, move)
	if move != null and move == player.heavy_attack and level(&"bramble_blow") > 0:
		var now := Engine.get_physics_frames()
		# One patch per blow, however many enemies it hits.
		if now - _last_heavy_frame > 20:
			_grow_bramble_later(enemy)
		_last_heavy_frame = now
	if move != null and move == player.special_attack and level(&"deep_roots") > 0:
		var base := 0.0 if player is PlayerRose else player.stats.root_bind_duration
		if RootBindEffect.apply(enemy, maxf(base, ROSE_BIND_BASE) + value(&"deep_roots")) != null:
			power_triggered.emit(&"deep_roots")
	if level(&"wall_bloom") > 0 and hit != null and hit.knockback_force > 0.0 and not enemy.health.is_dead:
		_launched[enemy.get_instance_id()] = WALL_WATCH_TIME


func _on_basic_hit(enemy: EnemyBase, move: PlayerAttackData) -> void:
	if level(&"sweet_sting") > 0 and player.refund_special_cooldown(value(&"sweet_sting")):
		power_triggered.emit(&"sweet_sting")
	if level(&"ripe_spores") > 0:
		_ripe += 1
		if _ripe >= RIPE_HITS:
			_ripe = 0
			_spore_burst(enemy.global_position, value(&"ripe_spores"), null, &"ripe_spores")
	if enemy.health.is_dead:
		return
	var mark := _mark(enemy)
	if level(&"tar_touch") > 0:
		_slow(enemy, value(&"tar_touch"), TAR_TIME)
		power_triggered.emit(&"tar_touch")
	if level(&"barbed_edge") > 0 and player.is_finisher(move):
		mark["bleed_until"] = _clock + BLEED_TIME
	if level(&"grasping_blows") > 0 and not _is_rooted(enemy):
		mark["hits"] += 1
		if mark["hits"] >= GRASP_HITS:
			mark["hits"] = 0
			if RootBindEffect.apply(enemy, value(&"grasping_blows")) != null:
				power_triggered.emit(&"grasping_blows")


func _on_perfect_dodge() -> void:
	if level(&"sweet_escape") > 0:
		_heal(value(&"sweet_escape"))
		SharedFx.shockwave(player.get_parent(), player.global_position, 1.4, Color("#8CFF7A"), 0.35)
		power_triggered.emit(&"sweet_escape")


func _on_player_damaged(_amount: float, _hit: HitData) -> void:
	if level(&"thornskin") == 0 or _clock < _thornskin_ready_at or player.health.is_dead:
		return
	_thornskin_ready_at = _clock + THORNSKIN_COOLDOWN
	_thorn_burst(THORNSKIN_RADIUS)
	for enemy in enemies_near(player.global_position, THORNSKIN_RADIUS):
		_drink(enemy)
		_strike(enemy, player.global_position, value(&"thornskin"), 6.0)
	power_triggered.emit(&"thornskin")


## Kills by traps and hazards count too. In co-op, a kill made by the other player does not.
func _on_enemy_killed(hit: HitData, enemy: EnemyBase) -> void:
	_watched.erase(enemy.get_instance_id())
	_marks.erase(enemy.get_instance_id())
	if not is_instance_valid(player) or not player.is_inside_tree() or player.health.is_dead:
		return
	if hit != null and hit.source is PlayerBase and hit.source != player:
		return
	if level(&"sap_harvest") > 0:
		_heal(value(&"sap_harvest"))
		power_triggered.emit(&"sap_harvest")
	if level(&"honeyed_tar") > 0 and enemy.movement.get_slow_multiplier() < 1.0:
		_heal(value(&"honeyed_tar"))
		power_triggered.emit(&"honeyed_tar")
	if level(&"quick_growth") > 0 and player.refund_special_cooldown(value(&"quick_growth")):
		power_triggered.emit(&"quick_growth")
	if level(&"last_breath") > 0:
		# A short wait lets a chain of bursts be seen one by one.
		var tw := create_tween()
		tw.tween_interval(0.14)
		tw.tween_callback(_spore_burst.bind(enemy.global_position, value(&"last_breath"), null, &"last_breath"))


# --- Effects --------------------------------------------------------------

func _thorn_step() -> void:
	_thorn_burst(DASH_THORN_RADIUS)
	for enemy in enemies_near(player.global_position, DASH_THORN_RADIUS):
		_drink(enemy)
		_strike(enemy, player.global_position, value(&"thorn_step"), 5.0)
		power_triggered.emit(&"thorn_step")


func _grow_bramble_later(enemy: EnemyBase) -> void:
	var at := enemy.global_position
	var room := room_node()
	var waited := 0.0
	while waited < BRAMBLE_MAX_WAIT:
		await get_tree().physics_frame
		if not is_inside_tree() or not is_instance_valid(room):
			return
		if get_tree().paused:
			continue
		waited += get_physics_process_delta_time()
		if not is_instance_valid(enemy) or not enemy.is_inside_tree():
			break
		# Measured, because the Rose's lance also pushes enemies along with its body.
		var moved := enemy.global_position.distance_to(at)
		at = enemy.global_position
		if waited > 0.1 and moved < 0.04:
			break
	if room != room_node() or level(&"bramble_blow") == 0:
		return
	BramblePatch.grow(room_node(), _on_floor(at), self, &"bramble_blow", value(&"bramble_blow"), BRAMBLE_LIFE)


func _thorn_burst(radius: float) -> void:
	var at := player.global_position
	SharedFx.shockwave(player.get_parent(), at, radius, COLOR_GOLD, 0.3)
	SharedFx.burst(player.get_parent(), at + Vector3.UP * 0.4, SharedFx.SHARD, BramblePatch.COLOR_THORN, 14, 7.0, 0.35, 0.2, 6.0)


func _slick_step() -> void:
	var life := value(&"slick_step")
	var at := _on_floor(player.global_position)
	AcidMossPuddle.spawn(room_node(), at, SLUDGE, PUDDLE_RADIUS, life, true)
	power_triggered.emit(&"slick_step")
	if level(&"swamp_briar") > 0:
		BramblePatch.grow(room_node(), at, self, &"swamp_briar", value(&"swamp_briar"), life, PUDDLE_RADIUS)


func _spore_burst(at: Vector3, damage: float, skip: EnemyBase, id: StringName) -> void:
	var host := room_node()
	SharedFx.shockwave(host, at, SPORE_RADIUS, COLOR_GOLD, 0.35)
	SharedFx.burst(host, at + Vector3.UP * 0.7, SharedFx.PETAL, COLOR_GOLD, 16, 5.0, 0.6, 0.2, 2.0)
	var struck := enemies_near(at, SPORE_RADIUS, skip)
	for enemy in struck:
		if level(&"rank_bloom") > 0:
			_slow(enemy, value(&"rank_bloom"), RANK_SLOW_TIME)
			power_triggered.emit(&"rank_bloom")
		if level(&"rooting_spores") > 0 and RootBindEffect.apply(enemy, value(&"rooting_spores")) != null:
			power_triggered.emit(&"rooting_spores")
		_strike(enemy, at, damage, 0.0)
	if level(&"seed_thorns") > 0:
		BramblePatch.grow(host, _on_floor(at), self, &"seed_thorns", value(&"seed_thorns"), SPORE_BRIAR_LIFE)
	if level(&"pollen_gift") > 0 and not struck.is_empty() and not player.health.is_dead:
		_heal(value(&"pollen_gift") * mini(struck.size(), MOST_POLLEN))
		power_triggered.emit(&"pollen_gift")
	power_triggered.emit(id)


## Thorn damage feeds the player when Thorn and Sap are combined.
func _drink(_enemy: EnemyBase) -> void:
	if level(&"hungry_thorns") == 0 or _clock < _sap_ready_at:
		return
	_sap_ready_at = _clock + 0.5
	_heal(value(&"hungry_thorns"))
	power_triggered.emit(&"hungry_thorns")


func _check_walls(delta: float) -> void:
	for id: int in _launched.keys():
		var target := instance_from_id(id) as EnemyBase
		if target == null or target.health.is_dead:
			_launched.erase(id)
			continue
		_launched[id] -= delta
		if target.is_on_wall() and _touches_world(target):
			_launched.erase(id)
			_strike(target, target.global_position, value(&"wall_bloom"), 0.0)
			_spore_burst(target.global_position, value(&"wall_bloom"), target, &"wall_bloom")
		elif _launched[id] <= 0.0:
			_launched.erase(id)


## Other enemies and players also count as walls to is_on_wall().
func _touches_world(enemy: EnemyBase) -> bool:
	for i in range(enemy.get_slide_collision_count()):
		var collision := enemy.get_slide_collision(i)
		var body := collision.get_collider() as CollisionObject3D
		if body != null and body.collision_layer & 1 != 0 and absf(collision.get_normal().y) < 0.5:
			return true
	return false


## What lasts on one enemy. Times are on this node's own clock.
func _mark(enemy: EnemyBase) -> Dictionary:
	return _marks.get_or_add(enemy.get_instance_id(), {
		"bleed_until": 0.0, "bleed_next": 0.0, "slow_until": 0.0, "slow": 0.0, "hits": 0,
		"slow_since": -1.0, "quicksand_at": 0.0, "cage_next": 0.0,
	})


## Of two slows from powers, the stronger one counts until both are over.
func _slow(enemy: EnemyBase, percent: float, time: float) -> void:
	var mark := _mark(enemy)
	mark["slow"] = maxf(mark["slow"], percent)
	mark["slow_until"] = maxf(mark["slow_until"], _clock + time)
	enemy.movement.apply_slow(1.0 - float(mark["slow"]) / 100.0, self)


func _is_rooted(enemy: EnemyBase) -> bool:
	return enemy.has_node(NodePath(RootBindEffect.NODE_NAME))


func _tend_marks(enemy: EnemyBase) -> void:
	var mark := _mark(enemy)
	if mark["slow"] > 0.0 and _clock >= mark["slow_until"]:
		mark["slow"] = 0.0
		enemy.movement.remove_slow(self)
	if level(&"quicksand") > 0:
		if enemy.movement.get_slow_multiplier() >= 1.0:
			mark["slow_since"] = -1.0
		elif mark["slow_since"] < 0.0:
			mark["slow_since"] = _clock
		elif _clock - mark["slow_since"] >= QUICKSAND_DELAY and _clock >= mark["quicksand_at"]:
			mark["quicksand_at"] = _clock + QUICKSAND_PAUSE
			if RootBindEffect.apply(enemy, value(&"quicksand")) != null:
				power_triggered.emit(&"quicksand")
	# The damage comes last: it can kill.
	if level(&"briar_cage") > 0 and _clock >= mark["cage_next"] and _is_rooted(enemy):
		mark["cage_next"] = _clock + CAGE_TICK
		prick(enemy, value(&"briar_cage"), &"briar_cage")
	if not enemy.health.is_dead and _clock < mark["bleed_until"] and _clock >= mark["bleed_next"]:
		mark["bleed_next"] = _clock + BLEED_TICK
		SharedFx.burst(enemy.get_parent(), enemy.global_position + Vector3.UP * 0.8, SharedFx.SHARD, BramblePatch.COLOR_THORN, 3, 3.0, 0.3, 0.14, 8.0)
		prick(enemy, value(&"barbed_edge") * BLEED_TICK / BLEED_TIME, &"barbed_edge")


func _update_ward(wanted: bool) -> void:
	if wanted == _is_warded:
		return
	_is_warded = wanted
	if wanted:
		player.health.set_damage_modifier(_ward, &"deep_sap", 1.0 - value(&"deep_sap") / 100.0)
		power_triggered.emit(&"deep_sap")
	else:
		player.health.clear_damage_modifier(_ward)


## Caustic and Root Grip both make an enemy take more damage while it is held up.
func _update_weakness(enemy: EnemyBase) -> void:
	var product := 1.0
	if level(&"caustic") > 0 and enemy.movement.get_slow_multiplier() < 1.0:
		product *= 1.0 + value(&"caustic") / 100.0
		_note_weakness(enemy, &"caustic")
	else:
		enemy.remove_meta(&"weak_caustic")
	if level(&"root_grip") > 0 and _is_rooted(enemy):
		product *= 1.0 + value(&"root_grip") / 100.0
		_note_weakness(enemy, &"root_grip")
	else:
		enemy.remove_meta(&"weak_root_grip")
	if product > 1.0:
		enemy.health.set_damage_modifier(self, &"player_power", product)
	else:
		enemy.health.clear_damage_modifier(self)


func _note_weakness(enemy: EnemyBase, id: StringName) -> void:
	var key := StringName("weak_%s" % id)
	if not enemy.has_meta(key):
		enemy.set_meta(key, true)
		power_triggered.emit(id)


func _on_floor(at: Vector3) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP, at + Vector3.DOWN * 3.0, 1)
	var found := player.get_world_3d().direct_space_state.intersect_ray(query)
	return found["position"] if not found.is_empty() else at
