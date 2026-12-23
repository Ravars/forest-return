class_name CompactorStaggerKnockbackState
extends EnemyState
## 0.45s Heavy displacement slide triggered by Strong form / heavy hits.
## While it slides it bowls over other enemies, and crashing into a wall hurts and stuns it.
## Cancels Attack_Telegraph and is interruptible by Death only.

var _elapsed: float = 0.0
var _duration: float = 0.45
var _slide_direction: Vector3 = Vector3.ZERO
var _bowled: Array = []
var _source: Node = null
var _wall_hit: bool = false


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(context: Dictionary = {}) -> void:
	var compactor := enemy as CompactorEnemy
	_elapsed = 0.0
	_duration = compactor.stats.stagger_duration
	_slide_direction = Vector3.ZERO
	_bowled = []
	_source = null
	_wall_hit = false
	compactor.movement.stop_horizontal()

	var hit_data: HitData = context.get("hit_data", null)
	if hit_data != null:
		_slide_direction = Vector3(hit_data.knockback_direction.x, 0.0, hit_data.knockback_direction.z).normalized()
		_source = hit_data.source
		compactor.movement.apply_knockback(
			hit_data.knockback_direction,
			hit_data.knockback_force * compactor.stats.heavy_stagger_knockback_scale,
			11.0
		)

	compactor.anim_controller.play_scaled_to_duration(
		&"Stagger_Knockback",
		compactor.stats.stagger_duration,
		0.04,
		true
	)
	compactor.emit_vfx_event(&"stagger_scrape_sparks", {})


func physics_update(delta: float) -> void:
	var compactor := enemy as CompactorEnemy
	_elapsed += delta
	if compactor.movement.is_being_knocked_back():
		if Vector2(compactor.velocity.x, compactor.velocity.z).length() > compactor.pack_data.bowl_min_speed:
			compactor.sweep_bowling(_slide_direction, _bowled, _source if is_instance_valid(_source) else null)
		var normal := compactor.movement.get_wall_collision_normal(_slide_direction, 0.4)
		if not _wall_hit and normal.length_squared() > 0.5:
			_crash(compactor, normal)
			if compactor.health.is_dead:
				return
	if _elapsed >= _duration:
		if compactor.ai.should_pursue():
			state_machine.transition_to(&"Move_Roll")
		else:
			state_machine.transition_to(&"Idle")


func _crash(compactor: CompactorEnemy, normal: Vector3) -> void:
	_wall_hit = true
	_duration = _elapsed + compactor.pack_data.wall_stun
	compactor.movement.apply_impulse(normal * 2.0, 0.0, 9.0)
	compactor.wall_slammed.emit()
	compactor.emit_vfx_event(&"wall_slam", {"normal": normal})
	var hit := HitData.create(compactor.pack_data.wall_damage, HitData.HitStrength.MID, 3.0, normal, _source if is_instance_valid(_source) else null)
	hit.hit_position = compactor.global_position + Vector3(0.0, 0.5, 0.0)
	compactor.hit_flash.trigger_flash()
	compactor.health.apply_damage(hit)
