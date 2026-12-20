class_name BarkGolemSlamImpactState
extends EnemyState
## 0.45s Active Two-Handed Overhead Slam:
## Activates SlamHitbox3D and unleashes a fan of 7 WoodSplinterProjectiles!

var _elapsed: float = 0.0
var _hitbox_active: bool = false
var _splinters_spawned: bool = false


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var golem := enemy as BarkGolemEnemy
	_elapsed = 0.0
	_hitbox_active = false
	_splinters_spawned = false
	golem.set_frontal_block_active(false)
	golem.movement.halt_immediately()

	golem.anim_controller.play_scaled_to_duration(
		&"Slam_Impact",
		golem.combat_data.slam_impact_duration,
		0.03,
		true
	)


func exit() -> void:
	var golem := enemy as BarkGolemEnemy
	golem.slam_hitbox.deactivate()


func physics_update(delta: float) -> void:
	var golem := enemy as BarkGolemEnemy
	var data := golem.combat_data
	_elapsed += delta

	if not _hitbox_active and _elapsed >= data.slam_hitbox_start and _elapsed < data.slam_hitbox_end:
		_hitbox_active = true
		var slam_dir := golem.get_locked_slam_direction()
		golem.slam_hitbox.activate(data.build_hit_data(slam_dir, golem))
		if not _splinters_spawned:
			_splinters_spawned = true
			golem.fire_wood_splinter_fan()
			golem.emit_vfx_event(&"bark_golem_slam_impact", {
				"direction": slam_dir,
				"splinter_count": data.splinter_count,
			})
	elif _hitbox_active and _elapsed >= data.slam_hitbox_end:
		_hitbox_active = false
		golem.slam_hitbox.deactivate()

	if _elapsed >= data.slam_impact_duration:
		golem.slam_hitbox.deactivate()
		state_machine.transition_to(&"Slam_Recovery")
