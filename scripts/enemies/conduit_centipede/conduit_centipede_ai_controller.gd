class_name ConduitCentipedeAIController
extends Node
## Dedicated AI & poise controller for B2 — The Conduit-Centipede (Floor 2 Boss).

var boss: ConduitCentipedeBoss
var _mandible_cd: float = 0.0
var _tail_cd: float = 0.0
var _acid_cd: float = 0.0
var _coil_cd: float = 0.0
var _pipe_cd: float = 0.0


func setup(p_boss: ConduitCentipedeBoss) -> void:
	boss = p_boss


func tick_cooldowns(delta: float) -> void:
	_mandible_cd = maxf(_mandible_cd - delta, 0.0)
	_tail_cd = maxf(_tail_cd - delta, 0.0)
	_acid_cd = maxf(_acid_cd - delta, 0.0)
	_coil_cd = maxf(_coil_cd - delta, 0.0)
	_pipe_cd = maxf(_pipe_cd - delta, 0.0)


func start_mandible_cd() -> void:
	_mandible_cd = boss.boss_data.mandible_cooldown
	boss.start_state_delay()


func start_tail_cd() -> void:
	_tail_cd = boss.boss_data.tail_cooldown
	boss.start_state_delay()


func start_acid_cd() -> void:
	_acid_cd = boss.boss_data.acid_vent_cooldown
	boss.start_state_delay()


func start_coil_cd() -> void:
	_coil_cd = boss.boss_data.coil_shield_cooldown
	boss.start_state_delay()


func start_pipe_cd() -> void:
	_pipe_cd = boss.boss_data.pipe_ambush_cooldown
	boss.start_state_delay()


func choose_next_attack() -> StringName:
	if boss == null or not boss.sensor.has_valid_target() or boss._state_delay_remaining > 0.0:
		return &""
	var dist := boss.sensor.get_distance_to_target()
	var d := boss.boss_data

	if boss.current_phase >= 2 and _pipe_cd <= 0.0:
		return &"PipeDive_Submerge"
	if _acid_cd <= 0.0 and dist <= 9.5:
		return &"AcidVent_Barrage"
	if _tail_cd <= 0.0 and dist <= d.tail_trigger_range:
		return &"TailPincer_Sweep"
	if _mandible_cd <= 0.0 and dist <= d.mandible_trigger_range:
		return &"Mandible_SnapLunge"
	if _coil_cd <= 0.0 and dist <= 7.5:
		return &"CoilShield_Guard"
	return &""


func handle_hit_and_poise(hit_data: HitData) -> void:
	if boss == null or boss.health.is_dead:
		return
	var st_name := boss.state_machine.get_current_state_name()
	if st_name == &"PipeDive_Submerge" or st_name == &"Stagger_Overheat" or st_name == &"Death_Liberation":
		return

	# Heavy hit breaks CoilShield_Guard directly into SegmentBreak_Recoil!
	if st_name == &"CoilShield_Guard" and hit_data.is_heavy():
		boss.segments_broken += 1
		boss.health.damage_multiplier = boss.get_base_damage_multiplier()
		boss.segment_broken.emit(boss.segments_broken)
		boss.state_machine.transition_to(&"SegmentBreak_Recoil", {}, true)
		return

	boss.poise_accumulated += hit_data.poise_damage
	if boss.poise_accumulated >= boss.boss_data.poise_break_threshold:
		boss.poise_accumulated = 0.0
		boss.poise_broken.emit()
		boss.state_machine.transition_to(&"Stagger_Overheat", {}, true)
