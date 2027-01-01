class_name StalkerCaneChargeState
extends TankHeavyChargeState
## With a cane waiting out there, the heavy attack does not charge: the Stalker goes and gets it.


func enter(context: Dictionary = {}) -> void:
	if (player as PlayerStalker).can_leap():
		state_machine.transition_to(&"Heavy_ReleaseSlam", {"leap": true}, true)
		return
	super(context)
