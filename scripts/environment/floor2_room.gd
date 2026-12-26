class_name Floor2Room
extends FloorRoomBase
## Life of a Floor 2 room (visuals only): pumps, flywheel, agitators, the travelling grow rig,
## a seedling line, and pipes that hiss when a wave drops. Doors work via FloorRoomBase.

const COLOR_STEAM := Color(0.80, 0.95, 0.92, 0.55)
const POT_SPAN := 3.4
const PUMP_STROKE := 0.38
## Glass, light and scenery below the floor stay out of the shadow pass.
const SHADOWLESS: Array[String] = ["Glass", "Fluid", "Glow", "Lamps", "Abyss", "Floor", "SapChannel", "Water"]

@export var conveyor_speed: float = 0.7

var _pistons: Array[Node3D] = []
var _piston_rest: Array[float] = []
var _agitators: Array[Node3D] = []
var _pots: Array[Node3D] = []
var _flywheel: Node3D = null
var _rig: Node3D = null
var _rush: float = 0.0
var _beat: float = 0.0


func _ready() -> void:
	gate_puff_color = COLOR_STEAM
	super()
	var animated := get_node_or_null(^"Animated")
	if animated != null:
		for child in animated.get_children():
			var id := String(child.name)
			if id.begins_with("Piston"):
				_pistons.append(child)
				_piston_rest.append((child as Node3D).position.y)
			elif id.begins_with("Agitator"):
				_agitators.append(child)
			elif id.begins_with("Pot"):
				_pots.append(child)
			elif id.begins_with("Flywheel"):
				_flywheel = child
			elif id.begins_with("Rig"):
				_rig = child
	_disable_shadowless_meshes(SHADOWLESS)


func _process(delta: float) -> void:
	super(delta)
	_rush = move_toward(_rush, 0.0, delta * 0.7)
	_beat += delta * (2.0 + _rush * 5.0)
	for i in _pistons.size():
		_pistons[i].position.y = _piston_rest[i] + sin(_beat + i * PI) * PUMP_STROKE
	for tub in _agitators:
		tub.rotate_y(delta * (0.5 + _rush))
	if _flywheel != null:
		_flywheel.rotate_z(-delta * (1.1 + _rush * 5.0))
	for pot in _pots:
		pot.position.x = wrapf(pot.position.x + conveyor_speed * delta, -POT_SPAN, POT_SPAN)
	if _rig != null:
		_rig.position.x = sin(_time * 0.22) * (room_size.x * 0.5 - 3.0)


## A wave is dropping: the machines race and steam bursts from the pipes over the north wall.
func on_wave_started() -> void:
	_rush = 1.0
	for gate: Dictionary in _gates.values():
		var at := (gate["node"] as Node3D).global_position + Vector3(0.0, 4.3, 0.9)
		for side: float in [-1.6, 1.6]:
			SharedFx.burst(self, at + Vector3(side, 0.0, 0.0), SharedFx.PUFF, COLOR_STEAM, 7, 3.2, 0.8, 0.8, -0.6, Vector3(side * 0.3, -0.5, 1.0), 22.0)
