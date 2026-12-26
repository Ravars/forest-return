class_name OasisLeafStuckState
extends OasisState
## Phase 3: the leaf sank into the mud after the double sweep. The leaf itself can be hit too.


var _side: float = 1.0


func _begin(context: Dictionary) -> void:
	_side = context.get("side", 1.0)
	boss.set_damage_override(data.opening_damage_multiplier)
	boss.use_hurt_shape(&"Leaf")
	boss.anim_controller.play(side_clip("Leaf_Stuck", _side), 0.12)
	boss.show_callout("STUCK", OasisEngineBoss.COLOR_GOLD)
	boss.vfx.splash_leaf(context.get("direction", boss.movement.get_forward()))
	boss.play_sound("p3_leaf_stuck")


func exit() -> void:
	boss.set_damage_override(1.0)
	if not boss.health.is_dead:
		boss.use_hurt_shape(&"Body")


func _tick(_delta: float) -> void:
	boss.follow_leaf(_side)
	if elapsed >= data.leaf_stuck_time:
		boss.finish_attack()
