class_name ConduitCentipedeAIController
extends Node
## Attack selection, pacing & poise for B2 — The Conduit-Centipede.
## The boss fights in strings: a few attacks in a row, then a venting window (`Vent_Winded`).
## Attacks are picked by weight from range and phase, and never twice in a row.

const MELEE_MARGIN := 0.6

var boss: ConduitCentipedeBoss
var last_attack: StringName = &""
var string_remaining: int = 0

var _cooldowns: Dictionary[StringName, float] = {}
var _poise_hold: float = 0.0
var _staggers: int = 0


func setup(p_boss: ConduitCentipedeBoss) -> void:
	boss = p_boss
	reset_string()
	# Openers are the readable basics; the bigger patterns join a few seconds in.
	_cooldowns[&"Slither_Rush"] = 7.0
	_cooldowns[&"CoilShield_Guard"] = 5.0
	_cooldowns[&"AcidVent_Barrage"] = 4.0


func tick_cooldowns(delta: float) -> void:
	for key: StringName in _cooldowns:
		_cooldowns[key] = maxf(_cooldowns[key] - delta, 0.0)
	_poise_hold = maxf(_poise_hold - delta, 0.0)
	if _poise_hold <= 0.0 and boss.poise_accumulated > 0.0:
		boss.poise_accumulated = maxf(boss.poise_accumulated - boss.boss_data.poise_decay_per_second * delta, 0.0)


func reset_string() -> void:
	string_remaining = ConduitCentipedeData.for_phase(boss.boss_data.attacks_per_string, boss.current_phase)


## Every attack state calls this on entry.
func begin_attack(attack: StringName, cooldown: float) -> void:
	last_attack = attack
	string_remaining -= 1
	_cooldowns[attack] = cooldown


func lock_attack(attack: StringName, duration: float) -> void:
	_cooldowns[attack] = maxf(_cooldowns.get(attack, 0.0), duration)


func is_ready(attack: StringName) -> bool:
	return _cooldowns.get(attack, 0.0) <= 0.0


## State to enter once an attack is over: keep the string going or stop and vent.
func get_state_after_attack() -> StringName:
	if string_remaining <= 0:
		return &"Vent_Winded"
	boss.start_state_delay(ConduitCentipedeData.for_phase(boss.boss_data.attack_gap, boss.current_phase))
	return &"Idle_CoilBreath"


func choose_next_attack() -> StringName:
	if boss == null or not boss.sensor.has_valid_target() or boss._state_delay_remaining > 0.0:
		return &""
	var distance := boss.sensor.get_distance_to_target()
	if boss.guard.wants_room(distance):
		# The same coil as always, but under a gold shell no heavy hit breaks it.
		boss.guard.raise_for(boss.boss_data.coil_shield_duration)
		return &"CoilShield_Guard"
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
	var weights: Dictionary[StringName, float] = {}
	if distance <= d.mandible_trigger_range:
		weights[&"Mandible_SnapLunge"] = 4.0 if distance > d.tail_trigger_range else 2.2
	if distance <= d.tail_trigger_range - MELEE_MARGIN:
		weights[&"TailPincer_Sweep"] = 3.6
	if distance >= 4.0:
		weights[&"Acid_Spit"] = 3.0
	if distance <= 9.5 and boss.get_intact_nozzle_count() + int(ConduitCentipedeData.for_phase(d.acid_vent_aimed_clouds, phase)) > 0:
		weights[&"AcidVent_Barrage"] = 2.0
	if distance <= 6.5:
		weights[&"CoilShield_Guard"] = 1.8
	weights[&"Slither_Rush"] = 2.0 if phase < 2 else 2.8
	if phase >= 2:
		weights[&"PipeDive_Submerge"] = 3.4
	for attack: StringName in weights.keys():
		if attack == last_attack or not is_ready(attack):
			weights.erase(attack)
	return weights


func get_poise_threshold() -> float:
	return boss.boss_data.poise_break_threshold * (1.0 + boss.boss_data.poise_growth_per_stagger * float(_staggers))


## Returns true when the hit changed the boss's state.
func handle_hit_and_poise(hit_data: HitData) -> bool:
	if boss == null or boss.health.is_dead:
		return false
	var state := boss.state_machine.get_current_state_name()
	if state in ConduitCentipedeBoss.UNSTAGGERABLE_STATES:
		return false

	# A heavy hit is the answer to the shield: it shatters and leaves the boss reeling.
	if state == &"CoilShield_Guard":
		if not hit_data.is_heavy() or boss.guard.is_up():
			return false
		boss.break_nearest_plate(hit_data)
		boss.show_callout("SHIELD BROKEN", ConduitCentipedeBoss.COLOR_SAP_MINT)
		boss.state_machine.transition_to(&"SegmentBreak_Recoil", {"duration": boss.boss_data.coil_break_recoil_duration}, true)
		return true

	if boss.guard.blocks_poise():
		return false
	_poise_hold = 2.5
	boss.poise_accumulated += hit_data.poise_damage
	if boss.poise_accumulated < get_poise_threshold():
		return false
	boss.poise_accumulated = 0.0
	_staggers += 1
	boss.poise_broken.emit()
	boss.guard.on_staggered(boss.boss_data.stagger_overheat_duration)
	boss.state_machine.transition_to(&"Stagger_Overheat", {}, true)
	return true
