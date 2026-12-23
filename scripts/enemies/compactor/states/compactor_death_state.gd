class_name CompactorDeathState
extends EnemyState
## 0.65s Mechanical scrap destruction (terminal state).
## Pure scrap robot: bolts, dark oil-smoke (#1E1D1B), dry leaf flakes.

signal death_animation_completed

var _elapsed: float = 0.0
var _finished: bool = false


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(context: Dictionary = {}) -> void:
	var compactor := enemy as CompactorEnemy
	_elapsed = 0.0
	_finished = false

	compactor.disable_combat_collisions()
	compactor.set_telegraph_visible(false)
	compactor.movement.stop_horizontal()
	compactor.model_root.rotation = Vector3.ZERO

	var hit_data: HitData = context.get("hit_data", null)
	if hit_data != null:
		compactor.movement.apply_knockback(
			hit_data.knockback_direction,
			hit_data.knockback_force * 0.6,
			14.0
		)

	compactor.leave_remains(hit_data)
	compactor.anim_controller.play_scaled_to_duration(
		&"Death",
		compactor.stats.death_duration,
		0.04,
		true
	)
	compactor.emit_vfx_event(&"scrap_death_burst", {
		"smoke_color": Color.html("#1E1D1B"),
		"is_botanical_hybrid": false,
	})


func physics_update(delta: float) -> void:
	if _finished:
		return
	var compactor := enemy as CompactorEnemy
	_elapsed += delta
	if _elapsed >= compactor.stats.death_duration:
		_finished = true
		compactor.movement.halt_immediately()
		death_animation_completed.emit()
		if compactor.free_on_death:
			compactor.queue_free()
