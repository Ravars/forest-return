class_name SovereignGlasshouseAIController
extends Node
## Attack choice, pacing and poise for B3. It fights in strings: a few attacks, then it vents (`Vent_Winded`).
## Attacks are picked by weight from range and phase, never the same twice in a row.

var boss: SovereignGlasshouseBoss
var last_attack: StringName = &""
var string_remaining: int = 0

var _cooldowns: Dictionary[StringName, float] = {}
var _poise_hold: float = 0.0
var _staggers: int = 0


func setup(p_boss: SovereignGlasshouseBoss) -> void:
	boss = p_boss
	reset_string()
	# Open with the readable basics.
	_cooldowns[&"Shield_Carousel"] = 9.0


func tick(delta: float) -> void:
	for key: StringName in _cooldowns:
		_cooldowns[key] = maxf(_cooldowns[key] - delta, 0.0)
	_poise_hold = maxf(_poise_hold - delta, 0.0)
	if _poise_hold <= 0.0:
		boss.poise_accumulated = maxf(boss.poise_accumulated - boss.boss_data.poise_decay_per_second * delta, 0.0)


func reset_string() -> void:
	string_remaining = SovereignGlasshouseData.for_phase(boss.boss_data.attacks_per_string, boss.current_phase)


## A new phase shows its new attack first.
func start_phase() -> void:
	reset_string()
	last_attack = &""
	for attack: StringName in [&"Beam_Sweep", &"Shield_Carousel", &"Crush_Slam"]:
		_cooldowns[attack] = 5.0
	if boss.current_phase == 3:
		for attack: StringName in [&"Vine_Call", &"Sap_Rain", &"Solar_Spokes"]:
			_cooldowns[attack] = 5.0


## Every attack state calls this on entry.
func begin_attack(attack: StringName, cooldown: float) -> void:
	last_attack = attack
	string_remaining -= 1
	_cooldowns[attack] = cooldown


func hold_attack(attack: StringName, seconds: float) -> void:
	_cooldowns[attack] = maxf(_cooldowns.get(attack, 0.0), seconds)


func is_ready(attack: StringName) -> bool:
	return _cooldowns.get(attack, 0.0) <= 0.0


func get_state_after_attack() -> StringName:
	if string_remaining <= 0:
		return &"Vent_Winded"
	boss.start_state_delay(SovereignGlasshouseData.for_phase(boss.boss_data.attack_gap, boss.current_phase))
	return &"Idle"


func choose_next_attack() -> StringName:
	if not boss.sensor.has_valid_target() or boss._state_delay_remaining > 0.0:
		return &""
	var distance := boss.sensor.get_distance_to_target()
	if boss.guard.wants_room(distance):
		boss.guard.raise_for(SovereignGlasshouseData.for_phase(boss.boss_data.slam_windup, boss.current_phase))
		return &"Crush_Slam"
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
	var d := boss.boss_data
	var phase := boss.current_phase
	var weights: Dictionary[StringName, float] = {&"Beam_Sweep": 3.0}
	if distance <= d.slam_trigger_range:
		weights[&"Crush_Slam"] = 4.0
	if boss.get_intact_shield_count() > 0:
		weights[&"Shield_Carousel"] = 2.6
	if phase >= 2:
		weights[&"Sap_Rain"] = 2.4
		weights[&"Solar_Spokes"] = 2.4
		if not boss.hatches.is_empty() and boss.get_living_tendril_count() < SovereignGlasshouseData.for_phase(d.max_tendrils, phase):
			weights[&"Vine_Call"] = 3.6
	if phase >= 3:
		weights[&"Solar_Rotor"] = 4.0
	for attack: StringName in weights.keys():
		if attack == last_attack or not is_ready(attack):
			weights.erase(attack)
	return weights


func get_poise_threshold() -> float:
	return boss.boss_data.poise_break_threshold * (1.0 + boss.boss_data.poise_growth_per_stagger * float(_staggers))


func add_poise(amount: float) -> void:
	if boss.health.is_dead or boss.state_machine.get_current_state_name() in SovereignGlasshouseBoss.UNSTAGGERABLE_STATES:
		return
	if boss.guard.blocks_poise():
		return
	_poise_hold = 2.5
	boss.poise_accumulated += amount
	if boss.poise_accumulated < get_poise_threshold():
		return
	boss.poise_accumulated = 0.0
	_staggers += 1
	boss.break_poise()
