class_name PitcherMortarFireState
extends EnemyState
## 0.40s Active Mortar Shot: Launches high-arcing DigestiveAcidBomb toward locked target ring.

var _elapsed: float = 0.0
var _fired: bool = false


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var mortar := enemy as PitcherMortarEnemy
	_elapsed = 0.0
	_fired = false
	mortar.movement.halt_immediately()
	mortar.volley_counter += 1
	mortar.anim_controller.play_scaled_to_duration(
		&"Mortar_Fire",
		mortar.artillery_data.fire_duration,
		0.04,
		true
	)


func exit() -> void:
	var mortar := enemy as PitcherMortarEnemy
	mortar.clear_target_rings()


func physics_update(delta: float) -> void:
	var mortar := enemy as PitcherMortarEnemy
	var data := mortar.artillery_data
	_elapsed += delta

	if not _fired and _elapsed >= PitcherMortarEnemy.FIRE_DELAY:
		_fired = true
		mortar.launch_acid_bomb_at(0)
		mortar.emit_vfx_event(&"pitcher_mortar_fire", {
			"color": PitcherMortarEnemy.COLOR_ACID_GLOW,
		})

	if _elapsed >= data.fire_duration:
		state_machine.transition_to(&"Mortar_RefillRecover")
