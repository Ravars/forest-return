class_name Floor1Room
extends FloorRoomBase
## Life of a Floor 1 room (visuals only): gates that slam and open, chute flaps that rattle when a
## wave drops, turning fans, a running conveyor, a swinging claw, floating dust.

@export var conveyor_speed: float = 0.7

var _fans: Array[Node3D] = []
var _bales: Array[Node3D] = []
var _flaps: Array[Node3D] = []
var _claw: Node3D = null


func _ready() -> void:
	super()
	var animated := get_node_or_null(^"Animated")
	if animated != null:
		for child in animated.get_children():
			var id := String(child.name)
			if id.begins_with("Fan"):
				_fans.append(child)
			elif id.begins_with("Bale"):
				_bales.append(child)
			elif id.begins_with("Flap"):
				_flaps.append(child)
			elif id.begins_with("Claw"):
				_claw = child.find_child("Claw", true, false)


func _process(delta: float) -> void:
	super(delta)
	for fan in _fans:
		fan.rotate_y(delta * 2.6)
	for bale in _bales:
		bale.position.x = wrapf(bale.position.x + conveyor_speed * delta, -3.4, 3.4)
	if _claw != null:
		_claw.rotation = Vector3(sin(_time * 0.9) * 0.06, _time * 0.12, sin(_time * 1.3) * 0.05)


## Hook called by RoomRunManager whenever a wave begins in this room.
func on_wave_started() -> void:
	rattle_chutes()


## Chute covers clatter as scrap (and enemies) tumble down.
func rattle_chutes() -> void:
	for flap in _flaps:
		var tw := flap.create_tween()
		for angle: float in [0.9, 0.15, 0.55, 0.05, 0.25, 0.0]:
			tw.tween_property(flap, ^"rotation:x", -angle, 0.09).set_trans(Tween.TRANS_SINE)
		SharedFx.burst(self, flap.global_position + Vector3(0.0, -1.2, 0.7), SharedFx.SHARD, Color("#8A6A50"), 8, 4.0, 0.7, 0.24, 14.0)
		SharedFx.burst(self, flap.global_position + Vector3(0.0, -1.4, 0.8), SharedFx.PUFF, Color(0.5, 0.44, 0.36, 0.7), 5, 1.4, 0.9, 0.8, -0.4)
