class_name BambooPole
extends Node3D
## The cane a Stalker's vault leaves standing (graft Planted Pole). Beside it the next vault needs no charging.

const LIFE := 6.0
const REACH := 3.2
const PULSE := 0.9

var _left: float = LIFE
var _pulse: float = 0.3


static func plant(room: Node, at: Vector3) -> BambooPole:
	var pole := BambooPole.new()
	room.add_child(pole)
	pole.global_position = at
	StalkerFx.stalk(pole, at, Vector3.ZERO, 1.7, 0.0, LIFE)
	for i in 3:
		var out := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 3.0 + 0.4)
		StalkerFx.stalk(pole, at + out * 0.32, out, 0.7, 0.05, LIFE)
	return pole


func is_near(player: PlayerBase) -> bool:
	return global_position.distance_to(player.global_position) <= REACH


func _physics_process(delta: float) -> void:
	_left -= delta
	_pulse -= delta
	if _left <= 0.0:
		queue_free()
	elif _pulse <= 0.0:
		# Shows from how far it can be used.
		_pulse = PULSE
		SharedFx.shockwave(self, global_position + Vector3.UP * 0.05, REACH, Color(StalkerFx.SAP, 0.55), 0.8, 0.05)
