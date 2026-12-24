class_name PlayerRose
extends PlayerTank
## Playable Form #2: The Briar Rose ("Fast Form" - rapier duelist).
## Shares the Tank's coordinator and adds two dash charges, rosebuds planted by every hit
## and the blooms that set them off.

const BODY_MASK := 5
const GHOST_MASK := 1
const MAX_GHOST_TIME := 0.5

@export_group("Briar Rose")
@export_range(1, 4, 1) var dash_charges: int = 2
@export_range(1.0, 40.0, 0.5) var bud_damage: float = 6.0
@export_range(1.0, 3.0, 0.05) var full_bloom_multiplier: float = 1.4
@export_range(0.5, 6.0, 0.1) var bloom_radius: float = 2.6
## Share of the bloom's damage that splashes onto everyone standing near a full bloom.
@export_range(0.0, 1.0, 0.05) var bloom_splash: float = 0.5
@export_range(0.0, 20.0, 0.5) var full_bloom_heal: float = 3.0

var _charges: int = 2
var _recharge: float = 0.0
var _ghosting: bool = false
var _ghost_time: float = 0.0


func _ready() -> void:
	super()
	_charges = dash_charges
	perfect_dodge_performed.connect(func() -> void: _charges = mini(_charges + 1, dash_charges))


func _process(delta: float) -> void:
	super(delta)
	if _charges < dash_charges:
		_recharge -= delta
		if _recharge <= 0.0:
			_charges += 1
			_recharge = stats.dash_cooldown


func _physics_process(delta: float) -> void:
	super(delta)
	if _ghost_time > 0.0 and not _ghosting:
		_ghost_time -= delta
		if _ghost_time <= 0.0 or not _touches_enemy():
			_ghost_time = 0.0
			if not health.is_dead:
				collision_mask = BODY_MASK


func can_dash() -> bool:
	return _charges > 0


func start_dash_cooldown() -> void:
	super()
	if _charges == dash_charges:
		_recharge = stats.dash_cooldown
	_charges = maxi(_charges - 1, 0)


func get_dash_pips() -> Vector2i:
	return Vector2i(_charges, dash_charges)


## While ghosting, the Rose slips between enemies as loose petals. Walls still stop them.
func set_ghosting(enabled: bool) -> void:
	_ghosting = enabled
	if health.is_dead:
		return
	if enabled:
		collision_mask = GHOST_MASK
	else:
		_ghost_time = MAX_GHOST_TIME


func _touches_enemy() -> bool:
	collision_mask = BODY_MASK & ~GHOST_MASK
	var touching := test_move(global_transform, Vector3.ZERO)
	collision_mask = GHOST_MASK
	return touching


func plant_buds(target_hurtbox: Hurtbox3D, amount: int) -> void:
	var enemy := target_hurtbox.owner_entity as EnemyBase if target_hurtbox != null else null
	if enemy != null and not enemy.health.is_dead:
		RoseBudMark.plant(enemy, target_hurtbox, amount)


## Sets off the buds on `target`. A full set of five also splashes, spreads a bud and heals.
func bloom(target: EnemyBase, scale: float = 1.0) -> bool:
	var mark := RoseBudMark.find(target)
	if mark == null:
		return false
	var count := mark.count
	var full := count >= RoseBudMark.MAX_BUDS
	var at := mark.global_position
	var struck := mark.hurtbox if is_instance_valid(mark.hurtbox) else target.hurtbox
	mark.consume()
	var damage := bud_damage * count * scale * (full_bloom_multiplier if full else 1.0)
	struck.receive_hit(_bloom_hit(damage, target, full))
	if full:
		for node in get_tree().get_nodes_in_group(&"enemies"):
			var other := node as EnemyBase
			if other == null or other == target or other.health.is_dead or other.global_position.distance_to(target.global_position) > bloom_radius:
				continue
			other.hurtbox.receive_hit(_bloom_hit(damage * bloom_splash, other, false))
			plant_buds(other.hurtbox, 1)
		_heal(full_bloom_heal)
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
	_special_cooldown_remaining = maxf(_special_cooldown_remaining - stats.special_refund_per_hit, 0.0)
	if state is RoseHeavyLanceState:
		if not bloom(enemy, (state as RoseHeavyLanceState).bloom_scale()):
			plant_buds(target_hurtbox, 1)
		return
	plant_buds(target_hurtbox, 1)


## A light blow shows on the Rose, but only when they are standing still.
func _on_hurtbox_hit_received(hit_data: HitData) -> void:
	super(hit_data)
	if not health.is_dead and state_machine.get_current_state_name() == &"Idle_Combat":
		state_machine.transition_to(&"Idle_Combat", {"recover_clip": &"Hit_Light"}, true)


func revive_at(pos: Vector3, hp_ratio: float = 0.5) -> void:
	_ghosting = false
	_ghost_time = 0.0
	super(pos, hp_ratio)
