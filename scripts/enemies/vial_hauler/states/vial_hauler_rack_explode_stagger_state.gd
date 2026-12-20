class_name VialHaulerRackExplodeStaggerState
extends EnemyState
## 0.70s Critical Back-Hit Stagger:
## Shatters remaining back-rack flasks in a lime mist chain reaction damaging nearby enemies,
## then transitions into Panic_Run.

var _elapsed: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(context: Dictionary = {}) -> void:
	var hauler := enemy as VialHaulerEnemy
	_elapsed = 0.0
	var hit_data := context.get("hit_data") as HitData
	var attacker := hit_data.source if hit_data != null else null
	if hit_data != null:
		hauler.movement.apply_knockback(hit_data.knockback_direction, hit_data.knockback_force * hauler.stats.heavy_stagger_knockback_scale)
	else:
		hauler.movement.halt_immediately()

	hauler.trigger_rack_explosion(attacker)
	if hauler.health.is_dead:
		return

	hauler.anim_controller.play_scaled_to_duration(
		&"RackExplode_Stagger",
		hauler.salvo_data.rack_explode_stagger_duration,
		0.04,
		true
	)
	hauler.emit_vfx_event(&"vial_hauler_rack_explode", {
		"color": VialHaulerEnemy.COLOR_CHEMICAL_LIME,
	})


func physics_update(delta: float) -> void:
	var hauler := enemy as VialHaulerEnemy
	if hauler.health.is_dead:
		return
	_elapsed += delta
	if _elapsed >= hauler.salvo_data.rack_explode_stagger_duration:
		state_machine.transition_to(&"Panic_Run")
