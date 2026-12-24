class_name JunkHermitSlamWindupState
extends EnemyState
## Heaves the shell up over a drawn ring. The ring stays where it is.

var _elapsed: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var hermit := enemy as JunkHermitEnemy
	_elapsed = 0.0
	hermit.ai.note_slam_started()
	hermit.movement.halt_immediately()
	hermit.anim_controller.play_scaled_to_duration(&"Slam_Windup", hermit.hermit_data.windup_duration, 0.06, true)
	hermit.vfx.show_disc()


func physics_update(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= (enemy as JunkHermitEnemy).hermit_data.windup_duration:
		state_machine.transition_to(&"Slam")
