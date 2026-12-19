class_name HarvesterAIController
extends Node
## Dedicated AI decision, cooldown, directional attack selection, and poise-break
## controller for B1 — The Harvester.

var boss: HarvesterBoss

var _cd_crane: float = 0.0
var _cd_crusher: float = 0.0
var _cd_missile: float = 0.0
var _cd_vacuum: float = 0.0


func setup(p_boss: HarvesterBoss) -> void:
	boss = p_boss
	_cd_crane = 0.5
	_cd_crusher = 0.5
	_cd_missile = 1.5
	_cd_vacuum = 0.0


func tick_cooldowns(delta: float) -> void:
	_cd_crane = maxf(_cd_crane - delta, 0.0)
	_cd_crusher = maxf(_cd_crusher - delta, 0.0)
	_cd_missile = maxf(_cd_missile - delta, 0.0)
	_cd_vacuum = maxf(_cd_vacuum - delta, 0.0)


func start_crane_cooldown() -> void:
	_cd_crane = boss.boss_data.crane_sweep_cooldown


func start_crusher_cooldown() -> void:
	_cd_crusher = boss.boss_data.crusher_slam_cooldown


func start_missile_cooldown() -> void:
	_cd_missile = boss.boss_data.missile_cooldown


func start_vacuum_cooldown() -> void:
	_cd_vacuum = boss.boss_data.vacuum_cooldown


func choose_next_attack() -> StringName:
	if boss == null or not boss.sensor.has_valid_target():
		return &""

	if boss.pending_phase2_transition and boss.current_phase < 2:
		return &"P2_Transition_OpenFurnace"

	var dist := boss.sensor.get_distance_to_target()
	var data := boss.boss_data

	# Phase 2 Vacuum Pull priority when off cooldown.
	if boss.current_phase >= 2 and _cd_vacuum <= 0.0:
		return &"P2_VacuumPull_Loop"

	# Left-flank anti-hug Crusher Slam.
	var local_target := boss.to_local(boss.sensor.target.global_position)
	if dist <= data.crusher_slam_range and local_target.x < -0.35 and _cd_crusher <= 0.0:
		return &"P1_CrusherSlam"

	# Front / right mid-range 140-degree Crane Sweep.
	if dist <= data.crane_sweep_range and _cd_crane <= 0.0:
		return &"P1_CraneSweep_Windup"

	# Close-range fallback to Crusher Slam if Crane Sweep is on cooldown.
	if dist <= data.crusher_slam_range and _cd_crusher <= 0.0:
		return &"P1_CrusherSlam"

	# Long-range kiting pressure: 4x Homing Scrap-Missiles.
	if dist >= data.missile_trigger_min_range and _cd_missile <= 0.0:
		return &"P1_MissileBarrage"

	return &""


func handle_poise_damage(hit_data: HitData) -> void:
	if boss == null or boss.health.is_dead or hit_data == null:
		return
	var current := boss.state_machine.current_state
	if current == null:
		return
	var st_name := current.name

	# Cannot accumulate poise during invulnerable intro, phase transition, or while already staggered.
	if st_name in [&"Intro_Awaken", &"P2_Transition_OpenFurnace", &"Stagger_Overheat", &"Death_PlantLiberation"]:
		return

	var poise_gain := hit_data.poise_damage
	if hit_data.is_heavy():
		poise_gain *= 1.35
	boss.poise_accumulated += poise_gain

	# States that can break directly into Stagger_Overheat per Boss Reference Table.
	if boss.poise_accumulated >= boss.boss_data.poise_max:
		if st_name in [&"Idle", &"Move_TreadRoll", &"P1_MissileBarrage", &"P2_FurnaceSlam_Close"]:
			boss.poise_accumulated = 0.0
			boss.poise_broken.emit()
			boss.state_machine.transition_to(&"Stagger_Overheat", {}, true)
