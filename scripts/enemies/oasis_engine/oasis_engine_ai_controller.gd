class_name OasisEngineAIController
extends Node
## Attack choice, pacing and poise for B4. In the storm it fights in strings and then overheats.
## Attacks are picked by weight from range and phase, never the same twice in a row.

var boss: OasisEngineBoss
var last_attack: StringName = &""
## Attacks left before it overheats (phase 2).
var string_remaining: int = 0

var _cooldowns: Dictionary[StringName, float] = {}
var _poise_hold: float = 0.0
var _staggers: int = 0


func setup(p_boss: OasisEngineBoss) -> void:
	boss = p_boss
	reset_string()
	# Open with the readable basics.
	_cooldowns[&"Drill_Slam"] = 6.0


func tick(delta: float) -> void:
	for key: StringName in _cooldowns:
		_cooldowns[key] = maxf(_cooldowns[key] - delta, 0.0)
	_poise_hold = maxf(_poise_hold - delta, 0.0)
	if _poise_hold <= 0.0:
		boss.poise_accumulated = maxf(boss.poise_accumulated - boss.boss_data.poise_decay_per_second * delta, 0.0)


func reset_string() -> void:
	string_remaining = boss.boss_data.storm_attacks


## A new phase shows its new attack first.
func start_phase() -> void:
	last_attack = &""
	reset_string()
	if boss.current_phase == 2:
		_cooldowns[&"Leaf_Sweep"] = 5.0
		_cooldowns[&"Piston_Slam"] = 4.0
	for attack: StringName in [&"Drill_Slam", &"Leaf_Slam", &"Spout"]:
		_cooldowns[attack] = 5.0


## Every attack state calls this on entry.
func begin_attack(attack: StringName, cooldown: float) -> void:
	last_attack = attack
	string_remaining -= 1
	_cooldowns[attack] = cooldown


func is_ready(attack: StringName) -> bool:
	return _cooldowns.get(attack, 0.0) <= 0.0


func choose_next_attack() -> StringName:
	if not boss.sensor.has_valid_target() or boss._state_delay_remaining > 0.0:
		return &""
	# Noon is an attack of its own; nobody has to dodge a leaf in the only strip of shade.
	if boss.noon != null and boss.noon.phase != NoonCycle.Phase.CALM:
		return &""
	if boss.current_phase == 2 and string_remaining <= 0:
		return &"Overheat"
	var distance := boss.sensor.get_distance_to_target()
	if boss.guard.wants_room(distance):
		boss.guard.raise_for(OasisEngineData.for_phase(boss.boss_data.piston_windup, boss.current_phase))
		return &"Piston_Slam"
	var weights := get_attack_weights(distance)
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


func get_attack_weights(distance: float) -> Dictionary[StringName, float]:
	var weights: Dictionary[StringName, float] = {&"Drill_Slam": 3.2}
	if distance <= boss.boss_data.leaf_reach + 0.6:
		weights[&"Leaf_Sweep"] = 3.4
		weights[&"Leaf_Slam"] = 2.6
	else:
		# Out of reach is not out of danger.
		weights[&"Drill_Slam"] = 6.0
	if boss.current_phase >= 2:
		weights[&"Steam_Jets"] = 4.5 if boss.current_phase == 2 else 2.4
		if distance <= 9.0:
			weights[&"Piston_Slam"] = 3.6 if boss.current_phase == 2 else 2.0
	if boss.current_phase >= 3:
		weights[&"Spout"] = 2.8
	for attack: StringName in weights.keys():
		if attack == last_attack or not is_ready(attack):
			weights.erase(attack)
	return weights


func get_poise_threshold() -> float:
	return boss.boss_data.poise_break_threshold * (1.0 + boss.boss_data.poise_growth_per_stagger * float(_staggers))


func add_poise(amount: float) -> void:
	if boss.health.is_dead or boss.state_machine.get_current_state_name() in OasisEngineBoss.UNSTAGGERABLE_STATES or boss.guard.blocks_poise():
		return
	_poise_hold = 2.5
	boss.poise_accumulated += amount
	if boss.poise_accumulated < get_poise_threshold():
		return
	boss.poise_accumulated = 0.0
	_staggers += 1
	boss.break_poise()
