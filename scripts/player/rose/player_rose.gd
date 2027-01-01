class_name PlayerRose
extends PlayerBase
## Playable Form #2: The Briar Rose ("Fast Form" - rapier duelist).
## Shares PlayerBase's coordinator and adds two dash charges, rosebuds planted by every hit
## and the blooms that set them off.

@export_group("Briar Rose")
@export_range(1, 4, 1) var dash_charges: int = 2
@export_range(1.0, 40.0, 0.5) var bud_damage: float = 6.0
@export_range(1.0, 3.0, 0.05) var full_bloom_multiplier: float = 1.4
@export_range(0.5, 6.0, 0.1) var bloom_radius: float = 2.6
## Share of the bloom's damage that splashes onto everyone standing near a full bloom.
@export_range(0.0, 1.0, 0.05) var bloom_splash: float = 0.5
@export_range(0.0, 20.0, 0.5) var full_bloom_heal: float = 3.0

const SELF_BLOOM := &"self_bloom"
const THIRD_PETAL := &"third_petal"
const SECOND_LANCE := &"second_lance"
const SELF_BLOOM_DELAY := 0.18
## With five, most robots fell before they bloomed.
const SELF_BLOOM_BUDS := 3
const LANCE_SPEED := 22.0
const LANCE_AHEAD := 6.0
## The Hornet Thorn's stab turns to the nearest enemy within this, even one behind, and plants this many buds.
const HORNET_REACH := 5.5
const HORNET_BUDS := 2
## Its lance jumps on to budded enemies within this. A tap jumps once, a full charge five times.
const HOP_REACH := 7.5
const MOST_HOPS := 5
## The Bramble Whip's crack reaches this far on a tap and on a full charge, and the blooms follow each other.
const CRACK_SHORT := 4.5
const CRACK_LONG := 8.5
const CRACK_GAP := 0.05

var _charges: int = 2
var _recharge: float = 0.0


func _supports_shockwave() -> bool:
	return true


func _ready() -> void:
	super()
	_charges = most_charges()
	perfect_dodge_performed.connect(func() -> void: _charges = mini(_charges + 1, most_charges()))


func most_charges() -> int:
	return dash_charges + int(has_graft(THIRD_PETAL)) + int(has_second_step())


func _process(delta: float) -> void:
	super(delta)
	_charges = mini(_charges, most_charges()) # A ring may have been turned.
	if _charges < most_charges():
		_recharge -= delta
		if _recharge <= 0.0:
			_charges += 1
			_recharge = stats.dash_cooldown


func can_dash() -> bool:
	return _charges > 0


func start_dash_cooldown() -> void:
	super()
	if _charges >= most_charges():
		_recharge = stats.dash_cooldown
	_charges = maxi(_charges - 1, 0)


func get_dash_pips() -> Vector2i:
	return Vector2i(_charges, most_charges())


# --- Roots ------------------------------------------------------------------

## The Hornet Thorn flies through whoever it stabs.
func on_swing(is_starting: bool) -> void:
	if root == WeaponRoots.HORNET_THORN:
		set_ghosting(is_starting)


## After a stab the enemy is behind, so the next one turns around by itself.
func get_assisted_aim(raw_direction: Vector3) -> Vector3:
	var aimed := super(raw_direction)
	if root != WeaponRoots.HORNET_THORN or not state_machine.get_current_state_name() == &"Combo_Attack" or _is_anyone_ahead(aimed):
		return aimed
	var nearest := _nearest_enemy(HORNET_REACH, func(_enemy: EnemyBase) -> bool: return true)
	if nearest == null:
		return aimed
	var offset := nearest.global_position - global_position
	offset.y = 0.0
	return offset.normalized() if offset.length() > 0.05 else aimed


func _is_anyone_ahead(direction: Vector3) -> bool:
	return _nearest_enemy(HORNET_REACH, func(enemy: EnemyBase) -> bool:
		var offset := enemy.global_position - global_position
		offset.y = 0.0
		return rad_to_deg(direction.angle_to(offset)) <= stats.aim_assist_half_angle) != null


func _nearest_enemy(reach: float, wanted: Callable) -> EnemyBase:
	var best: EnemyBase = null
	for enemy in PlayerPowers.of(self).enemies_near(global_position, reach):
		if wanted.call(enemy) and (best == null or enemy.global_position.distance_to(global_position) < best.global_position.distance_to(global_position)):
			best = enemy
	return best


## Whom the Hornet Thorn's lance jumps to next.
func next_hop(struck: Array[EnemyBase]) -> EnemyBase:
	return _nearest_enemy(HOP_REACH, func(enemy: EnemyBase) -> bool: return not enemy in struck and RoseBudMark.find(enemy) != null)


## Bramble Whip: every bud within reach blooms, the nearest first.
func crack_whip(charge: float, scale: float) -> void:
	var reach := lerpf(CRACK_SHORT, CRACK_LONG, charge)
	var budded := PlayerPowers.of(self).enemies_near(global_position, reach).filter(func(enemy: EnemyBase) -> bool: return RoseBudMark.find(enemy) != null)
	budded.sort_custom(func(a: EnemyBase, b: EnemyBase) -> bool: return a.global_position.distance_squared_to(global_position) < b.global_position.distance_squared_to(global_position))
	emit_vfx_event(&"whip_crack", {"reach": reach, "count": budded.size()})
	for i in budded.size():
		var id: int = budded[i].get_instance_id()
		get_tree().create_timer(CRACK_GAP * (i + 1), false).timeout.connect(func() -> void:
			# Another bloom may have finished it by now.
			var enemy := instance_from_id(id) as EnemyBase
			if is_inside_tree() and enemy != null and not enemy.health.is_dead:
				bloom(enemy, scale))


func plant_buds(target_hurtbox: Hurtbox3D, amount: int) -> void:
	var enemy := target_hurtbox.owner_entity as EnemyBase if target_hurtbox != null else null
	if enemy != null and not enemy.health.is_dead:
		var mark := RoseBudMark.plant(enemy, target_hurtbox, amount, buds_for_full_bloom())
		if mark.is_full() and has_graft(SELF_BLOOM):
			_bloom_soon(enemy)


func buds_for_full_bloom() -> int:
	return SELF_BLOOM_BUDS if has_graft(SELF_BLOOM) else RoseBudMark.MAX_BUDS


## Self-Bloom: the last bud sets them all off.
func _bloom_soon(enemy: EnemyBase) -> void:
	await get_tree().create_timer(SELF_BLOOM_DELAY, false).timeout
	if not is_inside_tree() or not is_instance_valid(enemy):
		return
	var mark := RoseBudMark.find(enemy)
	# Others may have bloomed them in between.
	if mark == null or not mark.is_full() or enemy.health.is_dead:
		return
	note_graft(SELF_BLOOM)
	bloom(enemy, PowerCatalog.find(SELF_BLOOM).value_at(1) / 100.0)


## Second Lance: where the lunge ends, a lance of petals flies back along its line.
func send_second_lance(start: Vector3, hit: HitData) -> void:
	var back := start - global_position
	back.y = 0.0
	if back.length() < 0.5:
		return
	var direction := back.normalized()
	hit.damage *= PowerCatalog.find(SECOND_LANCE).value_at(1) / 100.0
	hit.knockback_direction = direction
	var lance := FlyingStrike.launch(self, hit, global_position, direction, back.length() + 1.5, LANCE_SPEED, 0.9)
	lance.rotation.y = atan2(-direction.x, -direction.z)
	lance.hit_landed.connect(func(struck: Hurtbox3D, landed: HitData) -> void:
		bloom(struck.owner_entity as EnemyBase, 0.75)
		_on_attack_hit_landed(struck, landed))
	RoseFx.thrust(lance, 0.1, 3.2, 1.0, RoseFx.PETAL, 0.45, 0.0, -1.6)
	var trail := lance.create_tween().set_loops()
	trail.tween_callback(func() -> void: RoseFx.petals(lance.get_parent(), lance.global_position, 6, 2.0, direction, 60.0))
	trail.tween_interval(0.05)
	note_graft(SECOND_LANCE)


## Level 3 Anvil weapon trait extends full bloom splash radius from 2.6 m to 3.2 m.
func effective_bloom_radius() -> float:
	return 3.2 if HubGarden.weapon_level(PlayerForms.ROSE) >= HubGarden.WEAPON_MAX_LEVEL else bloom_radius


## Sets off the buds on `target`. A full set of five also splashes, spreads a bud and heals.
func bloom(target: EnemyBase, scale: float = 1.0) -> bool:
	var mark := RoseBudMark.find(target)
	if mark == null:
		return false
	var count := mark.count
	var full := mark.is_full()
	var at := mark.global_position
	var struck := mark.hurtbox if is_instance_valid(mark.hurtbox) else target.hurtbox
	mark.consume()
	var damage := bud_damage * count * scale * (full_bloom_multiplier if full else 1.0)
	struck.receive_hit(_bloom_hit(damage, target, full))
	if full:
		var radius := effective_bloom_radius()
		for node in get_tree().get_nodes_in_group(&"enemies"):
			var other := node as EnemyBase
			if other == null or other == target or other.health.is_dead or other.global_position.distance_to(target.global_position) > radius:
				continue
			other.hurtbox.receive_hit(_bloom_hit(damage * bloom_splash, other, false))
			plant_buds(other.hurtbox, 1)
		# A smaller set heals less, or Self-Bloom would keep the Rose alive by itself.
		_heal(full_bloom_heal * count / RoseBudMark.MAX_BUDS)
	emit_vfx_event(&"rose_bloom", {"position": at, "count": count, "full": full})
	return true


func _bloom_hit(damage: float, target: EnemyBase, full: bool) -> HitData:
	var away := target.global_position - global_position
	away.y = 0.0
	var hit := HitData.create(damage * damage_bonus(), HitData.HitStrength.MID, 3.0, away.normalized(), self, damage * 1.2, full)
	hit.hit_position = target.global_position
	return hit


func _heal(amount: float) -> void:
	if health.is_dead or amount <= 0.0:
		return
	health.current_health = minf(health.current_health + amount, health.max_health)
	health.health_changed.emit(health.current_health, health.max_health)


func _apply_hit_rewards(target_hurtbox: Hurtbox3D) -> void:
	var enemy := target_hurtbox.owner_entity as EnemyBase if target_hurtbox != null else null
	var state := state_machine.current_state
	if state is RoseSpecialTempestState:
		if (state as RoseSpecialTempestState).is_final_burst():
			bloom(enemy, 1.0)
		else:
			plant_buds(target_hurtbox, 1)
		return
	super(target_hurtbox)
	if state is RoseHeavyLanceState:
		(state as RoseHeavyLanceState).note_struck(enemy)
		if not bloom(enemy, (state as RoseHeavyLanceState).bloom_scale()):
			plant_buds(target_hurtbox, 1)
		return
	plant_buds(target_hurtbox, HORNET_BUDS if root == WeaponRoots.HORNET_THORN else 1)


## A light blow shows on the Rose, but only when they are standing still.
func _on_hurtbox_hit_received(hit_data: HitData) -> void:
	super(hit_data)
	if not health.is_dead and state_machine.get_current_state_name() == &"Idle_Combat":
		state_machine.transition_to(&"Idle_Combat", {"recover_clip": &"Hit_Light"}, true)
