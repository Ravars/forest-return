class_name CrateDropperReloadState
extends EnemyState
## Empty: hangs low, winching up new scrap, and takes bonus damage. Longer when the drop missed.

var _remaining: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	var dropper := enemy as CrateDropperEnemy
	var data := dropper.drop_data
	_remaining = data.reload_after_hit if dropper.last_drop_hit else data.reload_after_miss
	dropper.movement.stop_horizontal()
	dropper.set_flight_height(data.reload_height)
	dropper.health.damage_multiplier = data.reload_damage_multiplier
	dropper.anim_controller.play(&"Idle", 0.12, 1.4)


func exit() -> void:
	var dropper := enemy as CrateDropperEnemy
	dropper.health.damage_multiplier = 1.0
	if not dropper.health.is_dead:
		dropper.set_flight_height(dropper.drop_data.hover_height)


func physics_update(delta: float) -> void:
	_remaining -= delta
	if _remaining > 0.0:
		return
	var dropper := enemy as CrateDropperEnemy
	dropper.take_load()
	dropper.emit_vfx_event(&"load_taken", {})
	dropper.start_attack_cooldown(dropper.drop_data.drop_cooldown)
	state_machine.transition_to(&"Hover_Move" if dropper.ai.should_pursue() else &"Idle")
