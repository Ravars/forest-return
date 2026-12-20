class_name PitcherMortarTripleLobBarrageState
extends EnemyState
## 1.25s Elite / Escalated Triple Artillery Volley:
## Locks 3 staggered acid target rings and fires 3 high-arcing DigestiveAcidBombs!

var _elapsed: float = 0.0
var _shots_fired: int = 0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return true


func enter(_context: Dictionary = {}) -> void:
	var mortar := enemy as PitcherMortarEnemy
	_elapsed = 0.0
	_shots_fired = 0
	mortar.movement.halt_immediately()
	mortar.volley_counter += 1
	if mortar.sensor.has_valid_target():
		mortar.movement.face_direction(mortar.sensor.get_direction_to_target(), 1.0, 100.0)
	mortar.compute_barrage_target_points()
	mortar.anim_controller.play_scaled_to_duration(
		&"TripleLob_Barrage",
		mortar.artillery_data.barrage_duration,
		0.05,
		true
	)
	mortar.emit_vfx_event(&"pitcher_mortar_triple_barrage", {
		"color": PitcherMortarEnemy.COLOR_ACID_GLOW,
	})


func exit() -> void:
	var mortar := enemy as PitcherMortarEnemy
	mortar.clear_target_rings()


func physics_update(delta: float) -> void:
	var mortar := enemy as PitcherMortarEnemy
	var data := mortar.artillery_data
	_elapsed += delta

	var total := maxi(data.barrage_shot_count, 1)
	var step := data.barrage_duration / float(total + 1)
	while _shots_fired < total and _elapsed >= step * float(_shots_fired + 1):
		mortar.launch_acid_bomb_at(_shots_fired)
		_shots_fired += 1

	if _elapsed >= data.barrage_duration:
		state_machine.transition_to(&"Mortar_RefillRecover")
