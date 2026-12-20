class_name BroodHopperStaggerFlipState
extends EnemyState

var _elapsed: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(context: Dictionary = {}) -> void:
	var hopper := enemy as BroodHopperEnemy
	_elapsed = 0.0
	hopper.tongue_hitbox.deactivate()
	var hd := context.get("hit_data") as HitData
	if hd != null:
		hopper.movement.apply_knockback(hd.knockback_direction, hd.knockback_force * hopper.stats.heavy_stagger_knockback_scale)
	hopper.anim_controller.play_scaled_to_duration(&"Stagger_Flip", hopper.stats.stagger_duration, 0.04, true)


func physics_update(delta: float) -> void:
	var hopper := enemy as BroodHopperEnemy
	_elapsed += delta
	if _elapsed >= hopper.stats.stagger_duration:
		state_machine.transition_to(&"Move_SmallHop" if hopper.ai.should_pursue() else &"Idle")
