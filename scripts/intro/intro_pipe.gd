class_name IntroPipe
extends Node3D
## The waste pipe between the upper floors and the Mother Tree. The Sprout stays put; the pipe rushes past.
## Rust above, roots and living light further down.

## Wide enough to fill a film frame; a piece is 4 m tall unscaled.
const PIECE_SCALE := 1.7
const PIECE_HEIGHT := 4.0 * PIECE_SCALE
const PIECES := 6
const RUST := preload("res://assets/environment/floor1/kit/F1I_PipeRust.glb")
const ROOTS := preload("res://assets/environment/floor1/kit/F1I_PipeRoots.glb")
const COLD := Color(1.0, 0.68, 0.36)
const ALIVE := Color(0.42, 1.0, 0.72)

## Metres per second.
@export var speed: float = 22.0

@onready var camera: Camera3D = $Camera
@onready var seat: Node3D = $Seat
@onready var _lamp: OmniLight3D = $Lamp

var running: bool = false
## From this moment every new piece that comes up is overgrown.
var overgrown: bool = false
var _pieces: Array[Node3D] = []
var _life: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	visible = false
	for i in PIECES:
		_pieces.append(_make_piece(RUST, (i - PIECES / 2) * PIECE_HEIGHT))


func start(body: Node3D) -> void:
	visible = true
	running = true
	body.reparent(seat, false)
	body.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * CleanupRobot.MODEL_SCALE), Vector3.ZERO)
	camera.make_current()


func _process(delta: float) -> void:
	if not running:
		return
	_time += delta
	_life = move_toward(_life, 1.0 if overgrown else 0.0, delta * 0.7)
	seat.position = Vector3(sin(_time * 2.3) * 0.28, sin(_time * 3.1) * 0.22, 0.0)
	seat.rotation = Vector3(sin(_time * 1.7) * 0.25, _time * 0.9, sin(_time * 2.1) * 0.3)
	camera.h_offset = sin(_time * 31.0) * 0.012
	camera.v_offset = sin(_time * 37.0) * 0.016
	_lamp.light_color = COLD.lerp(ALIVE, _life)
	_lamp.light_energy = lerpf(4.0 + sin(_time * TAU * speed / PIECE_HEIGHT) * 2.0, 6.0, _life)
	for i in _pieces.size():
		var piece := _pieces[i]
		piece.position.y += speed * delta
		if piece.position.y > PIECE_HEIGHT * (PIECES / 2):
			var low := piece.position.y - PIECE_HEIGHT * PIECES
			piece.queue_free()
			_pieces[i] = _make_piece(ROOTS if overgrown else RUST, low)


func _make_piece(scene: PackedScene, height: float) -> Node3D:
	var piece := scene.instantiate() as Node3D
	piece.position.y = height
	piece.scale = Vector3.ONE * PIECE_SCALE
	add_child(piece)
	return piece
