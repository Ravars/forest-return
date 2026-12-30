class_name HarvesterAIController
extends Node
## Attack selection, pacing & poise for B1 — The Harvester.
## The boss fights in strings: a few attacks in a row, then it has to vent (`Vent_Winded`).
## Attacks are picked by weight from range, side and phase, and never twice in a row.

var boss: HarvesterBoss
var last_attack: StringName = &""
var string_remaining: int = 0

var _cooldowns: Dictionary[StringName, float] = {}
var _poise_hold: float = 0.0
var _staggers: int = 0


func setup(p_boss: HarvesterBoss) -> void:
	boss = p_boss
	reset_string()
	# Openers are the readable arm swings; the arena-wide attacks join a few seconds in.
	_cooldowns[&"P1_MissileBarrage"] = 2.0
	_cooldowns[&"Tread_Charge"] = 5.0
	_cooldowns[&"Slag_Mortar"] = 8.0


func tick_cooldowns(delta: float) -> void:
	for key: StringName in _cooldowns:
		_cooldowns[key] = maxf(_cooldowns[key] - delta, 0.0)
	_poise_hold = maxf(_poise_hold - delta, 0.0)
	if _poise_hold <= 0.0 and boss.poise_accumulated > 0.0:
		boss.poise_accumulated = maxf(boss.poise_accumulated - boss.boss_data.poise_decay_per_second * delta, 0.0)


func reset_string() -> void:
	string_remaining = HarvesterBossData.for_phase(boss.boss_data.attacks_per_string, boss.current_phase)


## Every attack state calls this on entry.
func begin_attack(attack: StringName, cooldown: float) -> void:
	last_attack = attack
	string_remaining -= 1
	_cooldowns[attack] = cooldown


func is_ready(attack: StringName) -> bool:
	return _cooldowns.get(attack, 0.0) <= 0.0


## State to enter once an attack is over: keep the string going or stop and vent.
func get_state_after_attack() -> StringName:
	if string_remaining <= 0:
		return &"Vent_Winded"
	boss.start_state_delay(HarvesterBossData.for_phase(boss.boss_data.attack_gap, boss.current_phase))
	return &"Idle"


func choose_next_attack() -> StringName:
	if boss == null or not boss.sensor.has_valid_target() or boss._state_delay_remaining > 0.0:
		return &""
	var distance := boss.sensor.get_distance_to_target()
	if boss.guard.wants_room(distance):
		# The furnace slams shut in its face: it cannot be choked while the guard is up.
		boss.guard.raise_for(boss.boss_data.furnace_slam_windup)
		return &"P2_FurnaceSlam_Close"
	var local := boss.to_local(boss.sensor.target.global_position)
	var weights := get_attack_weights(distance, local)
	var total := 0.0
	for attack: StringName in weights:
		total += weights[attack]
	if total <= 0.0:
		return &""
	var roll := randf() * total
	for attack: StringName in weights:
		roll -= weights[attack]
		if roll <= 0.0:
			return attack
	return weights.keys().back()


## `local` is the target in boss space: the crusher arm is at +X, the crane at -X, the front at -Z.
func get_attack_weights(distance: float, local: Vector3) -> Dictionary[StringName, float]:
	var d := boss.boss_data
	var weights: Dictionary[StringName, float] = {}
	if distance <= d.crane_sweep_range:
		weights[&"P1_CraneSweep_Windup"] = 3.6 if local.x < 0.3 else 2.0
	if distance <= d.crusher_slam_range:
		weights[&"P1_CrusherSlam"] = 3.8 if local.x > 0.3 else 1.4
	if distance >= d.missile_trigger_min_range and boss.get_missile_count() > 0:
		weights[&"P1_MissileBarrage"] = 3.0 if boss.is_part_intact(HarvesterBoss.PART_POD) else 1.4
	if distance >= d.charge_min_range:
		weights[&"Tread_Charge"] = 2.6
	weights[&"Slag_Mortar"] = 1.6
	if boss.current_phase >= 2:
		weights[&"P2_VacuumPull_Loop"] = 2.8
		if distance <= d.flame_range:
			weights[&"P2_FlameSweep"] = 2.8
	for attack: StringName in weights.keys():
		if attack == last_attack or not is_ready(attack):
			weights.erase(attack)
	return weights


func get_poise_threshold() -> float:
	return boss.boss_data.poise_max * (1.0 + boss.boss_data.poise_growth_per_stagger * float(_staggers))


## Returns true when the hit changed the boss's state.
func handle_poise_damage(hit_data: HitData) -> bool:
	if boss == null or boss.health.is_dead or hit_data == null:
		return false
	if boss.state_machine.get_current_state_name() in HarvesterBoss.UNSTAGGERABLE_STATES or boss.guard.blocks_poise():
		return false
	_poise_hold = 2.5
	boss.poise_accumulated += hit_data.poise_damage
	if boss.poise_accumulated < get_poise_threshold():
		return false
	break_poise()
	return true


func break_poise() -> void:
	boss.poise_accumulated = 0.0
	_staggers += 1
	boss.poise_broken.emit()
	boss.guard.on_staggered(boss.boss_data.overheat_stagger_duration)
	boss.state_machine.transition_to(&"Stagger_Overheat", {}, true)
