class_name GlasswingStaggerFlutterState
extends EnemyState

var _elapsed: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(context: Dictionary = {}) -> void:
	var sk := enemy as GlasswingSkimmerEnemy
	_elapsed = 0.0
	sk.set_laser_sight_visible(false)
	sk.dive_hitbox.deactivate()
	var hd := context.get("hit_data") as HitData
	if hd != null:
		sk.movement.apply_knockback(hd.knockback_direction, hd.knockback_force * sk.stats.heavy_stagger_knockback_scale)
	sk.anim_controller.play_scaled_to_duration(&"Stagger_Flutter", sk.stats.stagger_duration, 0.04, true)


func physics_update(delta: float) -> void:
	var sk := enemy as GlasswingSkimmerEnemy
	_elapsed += delta
	if _elapsed >= sk.stats.stagger_duration:
		state_machine.transition_to(&"Move_StrafeGlide" if sk.ai.should_pursue() else &"Idle_Hover")
