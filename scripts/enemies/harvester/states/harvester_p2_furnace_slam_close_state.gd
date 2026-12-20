class_name HarvesterP2FurnaceSlamCloseState
extends EnemyState
## 0.65s Thermal Burst Finisher after Vacuum Pull.
## Slams chest grate shut venting a close-range radial fire ring.
## Interruptible by Poise Break (Stagger_Overheat) or Death.

var _elapsed: float = 0.0
var _hitbox_triggered: bool = false


func enter(_context: Dictionary = {}) -> void:
	var boss := enemy as HarvesterBoss
	_elapsed = 0.0
	_hitbox_triggered = false
	boss.movement.halt_immediately()
	boss.set_furnace_ring_decal_visible(true)
	boss.anim_controller.play_scaled_to_duration(
		&"P2_FurnaceSlam_Close",
		boss.boss_data.furnace_slam_duration,
		0.04,
		true
	)


func exit() -> void:
	var boss := enemy as HarvesterBoss
	boss.furnace_ring_hitbox.deactivate()
	boss.set_furnace_ring_decal_visible(false)


func physics_update(delta: float) -> void:
	var boss := enemy as HarvesterBoss
	var data := boss.boss_data
	_elapsed += delta

	if not _hitbox_triggered and _elapsed >= data.furnace_slam_hitbox_start and _elapsed < data.furnace_slam_hitbox_end:
		_hitbox_triggered = true
		var hit_data := HitData.create(data.furnace_slam_damage, HitData.HitStrength.HEAVY, data.furnace_slam_knockback, Vector3.ZERO, boss)
		boss.furnace_ring_hitbox.activate(hit_data)
		if boss.vacuum_vfx != null:
			boss.vacuum_vfx.play_furnace_slam_burst()
		boss.emit_vfx_event(&"furnace_slam_fire_ring", {"color": Color.html("#FF4D00")})

	if boss.furnace_ring_hitbox.is_active() and _elapsed >= data.furnace_slam_hitbox_end:
		boss.furnace_ring_hitbox.deactivate()

	if _elapsed >= data.furnace_slam_duration:
		state_machine.transition_to(&"Idle")
