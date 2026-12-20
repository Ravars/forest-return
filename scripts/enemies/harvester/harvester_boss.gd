class_name HarvesterBoss
extends EnemyBase
## Floor 1 Boss: B1 — The Harvester (Furnace-Mech Guardian).
## 2-phase boss with 12 animation-driven states, poise-break Stagger_Overheat,
## Phase 2 Open Furnace + Vacuum Pull + Heated Floor, and Plant Liberation ending.

@warning_ignore("unused_signal")
signal phase2_started
@warning_ignore("unused_signal")
signal poise_broken
signal missile_launched(missile: HomingScrapMissile)
@warning_ignore("unused_signal")
signal plant_liberated(boss: HarvesterBoss)

@export var boss_data: HarvesterBossData
@export var skip_intro: bool = false

@onready var ai: HarvesterAIController = $HarvesterAIController
@onready var crane_sweep_hitbox: Hitbox3D = $CraneSweepHitbox3D
@onready var crusher_slam_hitbox: Hitbox3D = $CrusherSlamHitbox3D
@onready var furnace_ring_hitbox: Hitbox3D = $FurnaceRingHitbox3D
@onready var crane_arc_decal: MeshInstance3D = $CraneArcDecal
@onready var furnace_ring_decal: MeshInstance3D = $FurnaceRingDecal
@onready var missile_muzzle: Marker3D = $MissileMuzzle

var current_phase: int = 1
var pending_phase2_transition: bool = false
var poise_accumulated: float = 0.0
var vacuum_vfx: HarvesterVacuumVFX = null


func _on_enemy_ready() -> void:
	# Boss uses the top-center HudScreen GlassGauge instead of an overhead bar.
	show_overhead_health_bar = false
	if boss_data == null:
		boss_data = HarvesterBossData.new()

	health.threshold_ratios = [boss_data.phase2_hp_ratio]
	health.initialize(stats.max_health)
	if not health.threshold_crossed.is_connected(_on_health_threshold_crossed):
		health.threshold_crossed.connect(_on_health_threshold_crossed)

	crane_sweep_hitbox.owner_entity = self
	crusher_slam_hitbox.owner_entity = self
	furnace_ring_hitbox.owner_entity = self
	deactivate_all_attack_hitboxes()
	set_crane_decal_visible(false)
	set_furnace_ring_decal_visible(false)

	vacuum_vfx = HarvesterVacuumVFX.new()
	vacuum_vfx.name = "HarvesterVacuumVFX"
	add_child(vacuum_vfx)

	ai.setup(self)

	if skip_intro and state_machine.has_state(&"Idle"):
		call_deferred(&"_skip_intro_to_idle")


func _skip_intro_to_idle() -> void:
	if not health.is_dead and state_machine.get_current_state_name() == &"Intro_Awaken":
		state_machine.transition_to(&"Idle")


func _process(delta: float) -> void:
	super._process(delta)
	ai.tick_cooldowns(delta)


func deactivate_all_attack_hitboxes() -> void:
	if crane_sweep_hitbox != null:
		crane_sweep_hitbox.deactivate()
	if crusher_slam_hitbox != null:
		crusher_slam_hitbox.deactivate()
	if furnace_ring_hitbox != null:
		furnace_ring_hitbox.deactivate()


func set_crane_decal_visible(visible_state: bool) -> void:
	if crane_arc_decal != null:
		crane_arc_decal.visible = visible_state


func set_furnace_ring_decal_visible(visible_state: bool) -> void:
	if furnace_ring_decal != null:
		furnace_ring_decal.visible = visible_state


func push_target_away(force: float, radius: float) -> void:
	if not sensor.has_valid_target():
		return
	var target := sensor.target
	var diff := target.global_position - global_position
	diff.y = 0.0
	if diff.length() > radius:
		return
	var push_dir := diff.normalized() if diff.length_squared() > 0.0001 else movement.get_forward()
	if target is PlayerTank:
		(target as PlayerTank).movement.apply_impulse(push_dir * force, 0.0, 14.0)


func apply_vacuum_pull_to_target(delta: float) -> void:
	if not sensor.has_valid_target():
		return
	var target := sensor.target
	var to_boss := global_position - target.global_position
	to_boss.y = 0.0
	if to_boss.length_squared() < 0.04:
		return
	var pull_dir := to_boss.normalized()
	var pull_step := pull_dir * boss_data.vacuum_pull_strength * delta
	if target is CharacterBody3D:
		# Respect PlayerTank Super Armor during Heavy/Special slams.
		if target is PlayerTank:
			var tank := target as PlayerTank
			var st := tank.state_machine.current_state
			if st != null and st.has_super_armor():
				return
		target.global_position += pull_step
	else:
		target.global_position += pull_step


func spawn_homing_missile(salvo_index: int) -> HomingScrapMissile:
	if boss_data == null or boss_data.missile_scene == null or get_parent() == null:
		return null
	var missile := boss_data.missile_scene.instantiate() as HomingScrapMissile
	if missile == null:
		return null
	get_parent().add_child(missile)

	var origin := missile_muzzle.global_position if missile_muzzle != null else (global_position + Vector3(0.0, 2.1, 0.0))
	var spread_angle := (float(salvo_index) - 1.5) * 0.24
	var base_dir := sensor.get_direction_to_target()
	if base_dir.length_squared() < 0.0001:
		base_dir = movement.get_forward()
	var launch_dir := base_dir.rotated(Vector3.UP, spread_angle).normalized()
	var hit_data := HitData.create(boss_data.missile_damage, HitData.HitStrength.MID, 7.0, launch_dir, self)

	missile.launch(
		origin,
		launch_dir,
		sensor.target,
		boss_data.missile_speed,
		boss_data.missile_turn_rate,
		boss_data.missile_lifetime,
		hit_data,
		self
	)
	missile_launched.emit(missile)
	return missile


func _on_health_threshold_crossed(_ratio: float) -> void:
	if current_phase < 2 and not health.is_dead:
		pending_phase2_transition = true
		var st_name := state_machine.get_current_state_name()
		if st_name in [&"Idle", &"Move_TreadRoll", &"P1_CraneSweep_Windup"]:
			state_machine.transition_to(&"P2_Transition_OpenFurnace")


func _handle_non_lethal_hit(hit_data: HitData) -> void:
	# Boss uses shader-only hit flash (no light flinch); builds poise gauge toward Stagger_Overheat.
	ai.handle_poise_damage(hit_data)


func _on_health_died(killing_hit: HitData) -> void:
	disable_combat_collisions()
	deactivate_all_attack_hitboxes()
	set_crane_decal_visible(false)
	set_furnace_ring_decal_visible(false)
	if vacuum_vfx != null:
		vacuum_vfx.set_vacuum_active(false)
	if state_machine.has_state(&"Death_PlantLiberation"):
		state_machine.transition_to(&"Death_PlantLiberation", {"hit_data": killing_hit}, true)
	died.emit(self)
