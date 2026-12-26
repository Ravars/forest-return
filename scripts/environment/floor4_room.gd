class_name Floor4Room
extends FloorRoomBase
## Life of a Floor 4 room (visuals only): wind machines, blown sand, sand pouring over the doors when a
## wave drops. The scenery casts no shadow, because during Noon every dark patch must be safe (see NoonCycle).

const COLOR_SAND := Color(0.86, 0.70, 0.46, 0.7)
const COLOR_GRAIN := Color("#D9B27A")

var _blades: Array[Node3D] = []
var _rush: float = 0.0


func _ready() -> void:
	gate_puff_color = COLOR_SAND
	super()
	var animated := get_node_or_null(^"Animated")
	if animated != null:
		for child in animated.get_children():
			if String(child.name).begins_with("Blades"):
				_blades.append(child.find_child("Blades", true, false) as Node3D)
	_cast_shadows(get_node_or_null(^"Shell"), false)
	_cast_shadows(get_node_or_null(^"Doors"), false)
	_cast_shadows(animated, false)
	var noon := get_node_or_null(^"NoonCycle") as NoonCycle
	if noon != null:
		noon.warned.connect(func(_toward: Vector3) -> void: _clutter_shadows(false))
		noon.cooled.connect(_clutter_shadows.bind(true))
	_add_blown_sand()


func _process(delta: float) -> void:
	super(delta)
	_rush = move_toward(_rush, 0.0, delta * 0.5)
	for blade in _blades:
		blade.rotate_object_local(Vector3.BACK, delta * (2.2 + _rush * 9.0))


## A wave is dropping: the fans race and sand pours down over the doors.
func on_wave_started() -> void:
	_rush = 1.0
	for gate: Dictionary in _gates.values():
		var at := (gate["node"] as Node3D).global_position + Vector3(0.0, 4.6, 0.9)
		SharedFx.burst(self, at, SharedFx.SHARD, COLOR_GRAIN, 16, 2.4, 1.0, 0.10, 12.0, Vector3(0.0, -0.4, 1.0), 60.0)
		SharedFx.burst(self, at, SharedFx.PUFF, COLOR_SAND, 7, 1.6, 1.0, 0.9, 1.2)


func _clutter_shadows(on: bool) -> void:
	var props := get_node_or_null(^"Props")
	if props == null:
		return
	for prop in props.get_children():
		if not prop is ShadeCover:
			_cast_shadows(prop, on)


func _add_blown_sand() -> void:
	var sand := SharedFx.make_particles(SharedFx.GLOW, Color(1.0, 0.88, 0.62, 0.55), 30, 0.5, 1.6, 0.07, 0.0)
	sand.explosiveness = 0.0
	sand.one_shot = false
	sand.preprocess = 1.6
	sand.direction = Vector3(1.0, 0.0, 0.25)
	sand.spread = 8.0
	sand.initial_velocity_min = 2.0
	sand.initial_velocity_max = 3.4
	sand.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	sand.emission_box_extents = Vector3(room_size.x * 0.4, 0.1, room_size.y * 0.4)
	sand.position = Vector3(-1.5, 0.35, 0.0)
	add_child(sand)
	sand.emitting = true
