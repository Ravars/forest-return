class_name BroodHopperHitReactState
extends EnemyState

var _elapsed: float = 0.0


func enter(context: Dictionary = {}) -> void:
	var hopper := enemy as BroodHopperEnemy
	_elapsed = 0.0
	var hd := context.get("hit_data") as HitData
	if hd != null:
		hopper.movement.apply_knockback(hd.knockback_direction, hd.knockback_force * hopper.stats.light_hit_knockback_scale)
	hopper.anim_controller.play_scaled_to_duration(&"Hit_React", hopper.stats.hit_react_duration, 0.03, true)


func physics_update(delta: float) -> void:
	var hopper := enemy as BroodHopperEnemy
	_elapsed += delta
	if _elapsed >= hopper.stats.hit_react_duration:
		state_machine.transition_to(&"Move_SmallHop" if hopper.ai.should_pursue() else &"Idle")
