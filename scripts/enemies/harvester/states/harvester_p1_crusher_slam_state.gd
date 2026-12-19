class_name HarvesterP1CrusherSlamState
extends EnemyState
## 0.95s Left-Flank Anti-Hug Crusher Slam (~0.50s windup -> radial slam impact -> recovery).

var _elapsed: float = 0.0
var _hitbox_triggered: bool = false


func enter(_context: Dictionary = {}) -> void:
	var boss := enemy as HarvesterBoss
	_elapsed = 0.0
	_hitbox_triggered = false
	boss.movement.halt_immediately()
	boss.ai.start_crusher_cooldown()
	boss.anim_controller.play_scaled_to_duration(
		&"P1_CrusherSlam",
		boss.boss_data.crusher_slam_duration,
		0.05,
		true
	)
	boss.emit_vfx_event(&"crusher_slam_windup", {})


func exit() -> void:
	var boss := enemy as HarvesterBoss
	boss.crusher_slam_hitbox.deactivate()


func physics_update(delta: float) -> void:
	var boss := enemy as HarvesterBoss
	var data := boss.boss_data
	_elapsed += delta

	if not _hitbox_triggered and _elapsed >= data.crusher_slam_hitbox_start and _elapsed < data.crusher_slam_hitbox_end:
		_hitbox_triggered = true
		var hit_data := HitData.create(data.crusher_slam_damage, HitData.HitStrength.HEAVY, data.crusher_slam_knockback, Vector3.ZERO, boss)
		boss.crusher_slam_hitbox.activate(hit_data)
		boss.emit_vfx_event(&"crusher_slam_impact", {"screen_shake": true})

	if boss.crusher_slam_hitbox.is_active() and _elapsed >= data.crusher_slam_hitbox_end:
		boss.crusher_slam_hitbox.deactivate()

	if _elapsed >= data.crusher_slam_duration:
		if boss.pending_phase2_transition and boss.current_phase < 2:
			state_machine.transition_to(&"P2_Transition_OpenFurnace")
		else:
			state_machine.transition_to(&"Idle")
