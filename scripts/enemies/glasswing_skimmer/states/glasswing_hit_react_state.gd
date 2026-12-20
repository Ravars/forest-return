class_name GlasswingHitReactState
extends EnemyState

var _elapsed: float = 0.0


func enter(context: Dictionary = {}) -> void:
	var sk := enemy as GlasswingSkimmerEnemy
	_elapsed = 0.0
	sk.set_laser_sight_visible(false)
	var hd := context.get("hit_data") as HitData
	if hd != null:
		sk.movement.apply_knockback(hd.knockback_direction, hd.knockback_force * sk.stats.light_hit_knockback_scale)
	sk.anim_controller.play_scaled_to_duration(&"Hit_React", sk.stats.hit_react_duration, 0.03, true)


func physics_update(delta: float) -> void:
	var sk := enemy as GlasswingSkimmerEnemy
	_elapsed += delta
	if _elapsed >= sk.stats.hit_react_duration:
		state_machine.transition_to(&"Move_StrafeGlide" if sk.ai.should_pursue() else &"Idle_Hover")
