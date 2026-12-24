class_name ScrapMagpieBombWindupState
extends EnemyState
## Rears up with the scrap while the landing disc follows the player; the disc locks before the throw.

var _elapsed: float = 0.0
var _landing: Vector3 = Vector3.ZERO
var _locked: bool = false


func enter(_context: Dictionary = {}) -> void:
	var magpie := enemy as ScrapMagpieEnemy
	_elapsed = 0.0
	_locked = false
	_landing = magpie.sensor.target.global_position if magpie.sensor.has_valid_target() else magpie.global_position
	magpie.ai.note_bomb_started()
	magpie.movement.stop_horizontal()
	magpie.anim_controller.play_scaled_to_duration(&"Bomb_Windup", magpie.magpie_data.bomb_windup, 0.08, true)
	_show()


func exit() -> void:
	var magpie := enemy as ScrapMagpieEnemy
	# Still there while the scrap flies; gone at once if the throw was broken off.
	magpie.vfx.clear_disc(magpie.magpie_data.bomb_flight if _elapsed >= magpie.magpie_data.bomb_windup else 0.0)


func physics_update(delta: float) -> void:
	var magpie := enemy as ScrapMagpieEnemy
	_elapsed += delta
	if not _locked:
		if magpie.sensor.has_valid_target():
			_landing = magpie.sensor.target.global_position
		if _elapsed >= magpie.magpie_data.bomb_lock_time:
			_locked = true
			magpie.emit_vfx_event(&"bomb_locked", {})
	_show()
	magpie.movement.face_position(_landing, delta)
	if _elapsed >= magpie.magpie_data.bomb_windup:
		state_machine.transition_to(&"Bomb_Toss", {"landing": _landing})


func _show() -> void:
	var magpie := enemy as ScrapMagpieEnemy
	magpie.vfx.show_disc(Vector3(_landing.x, magpie.global_position.y, _landing.z), _locked)
