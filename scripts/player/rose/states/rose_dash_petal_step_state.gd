class_name RoseDashPetalStepState
extends TankDashRootStepState
## Petal-Step: a short, sharp glide that passes straight through enemies.
## With the graft Third Petal it plants a bud on each of them.

const BRUSH_DISTANCE := 1.3

var _brushed: Array[EnemyBase] = []


func enter(context: Dictionary = {}) -> void:
	super(context)
	_brushed.clear()
	(player as PlayerRose).set_ghosting(true)


func physics_update(delta: float) -> void:
	if player.has_graft(PlayerRose.THIRD_PETAL):
		for enemy in PlayerPowers.of(player).enemies_near(player.global_position, BRUSH_DISTANCE):
			if not enemy in _brushed:
				_brushed.append(enemy)
				(player as PlayerRose).plant_buds(enemy.hurtbox, 1)
				player.note_graft(PlayerRose.THIRD_PETAL)
	super(delta)


func exit() -> void:
	super()
	(player as PlayerRose).set_ghosting(false)
