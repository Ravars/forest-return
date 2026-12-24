class_name JunkHermitDeathState
extends EnemyState
## Flips on its back. A shell it was still in flies off like any other.

var _elapsed: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(context: Dictionary = {}) -> void:
	var hermit := enemy as JunkHermitEnemy
	_elapsed = 0.0
	hermit.ai.wanted = null
	var hit: HitData = context.get("hit_data", null)
	hermit.lose_shell(hermit.get_hit_direction(hit), hit.source if hit != null and is_instance_valid(hit.source) else null)
	hermit.movement.halt_immediately()
	hermit.anim_controller.play_scaled_to_duration(&"Death", hermit.stats.death_duration, 0.04, true)
	hermit.emit_vfx_event(&"hermit_death", {})


func physics_update(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= enemy.stats.death_duration and (enemy as JunkHermitEnemy).free_on_death:
		enemy.queue_free()
