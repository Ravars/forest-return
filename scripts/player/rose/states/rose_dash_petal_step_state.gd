class_name RoseDashPetalStepState
extends TankDashRootStepState
## Petal-Step: a short, sharp glide that passes straight through enemies.


func enter(context: Dictionary = {}) -> void:
	super(context)
	(player as PlayerRose).set_ghosting(true)


func exit() -> void:
	super()
	(player as PlayerRose).set_ghosting(false)
