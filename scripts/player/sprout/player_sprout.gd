class_name PlayerSprout
extends PlayerTank
## The Sprout: who the player is before the Mother Tree has grown them a stronger body.
## Three weak punches and a tumble. No heavy attack, no special, and no shockwave behind the last punch.

## Instead of `player_died`: the intro shows what happens to the body, not the summary screen.
signal fell

@export var falls_quietly: bool = false


func activate_shockwave(_attack: PlayerAttackData, _direction: Vector3, _damage_scale: float) -> void:
	pass


func _announce_death() -> void:
	if falls_quietly:
		fell.emit()
	else:
		super()


## Even a light blow shows on somebody this small, but only when they are standing still.
func _on_hurtbox_hit_received(hit_data: HitData) -> void:
	super(hit_data)
	if not health.is_dead and state_machine.get_current_state_name() == &"Idle_Combat":
		state_machine.transition_to(&"Idle_Combat", {"recover_clip": &"Hit_Light"}, true)
