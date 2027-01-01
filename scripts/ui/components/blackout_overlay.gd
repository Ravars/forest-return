class_name BlackoutOverlay
extends CanvasLayer
## The Blackout fault: dark everywhere but near the players. Lies over the room and under the HUD.

const SHADER := preload("res://resources/ui/blackout.gdshader")
## How far the players see, in metres.
const SIGHT := 7.0
const DARKNESS := 0.9
const FADE_SPEED := 1.4
const NOBODY := Vector2(-9999.0, -9999.0)

## Asked every frame: there is light in the rats' rooms.
var is_dark_here: Callable = func() -> bool: return true

var _strength: float = 0.0
var _rect := ColorRect.new()
var _material := ShaderMaterial.new()


func _ready() -> void:
	layer = 0
	_material.shader = SHADER
	_rect.material = _material
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.visible = false
	add_child(_rect)


func _process(delta: float) -> void:
	var goal := DARKNESS if RunRust.has(RunRust.BLACKOUT) and is_dark_here.call() else 0.0
	_strength = move_toward(_strength, goal, FADE_SPEED * delta)
	_rect.visible = _strength > 0.001
	var camera := get_viewport().get_camera_3d()
	if not _rect.visible or camera == null:
		return
	var spots: Array[Vector2] = []
	var radius := 0.0
	for player in CoopPlayerSpawner.get_all_players(self):
		var at := player.global_position + Vector3.UP * 0.8
		var spot := camera.unproject_position(at)
		spots.append(spot)
		radius = maxf(radius, spot.distance_to(camera.unproject_position(at + camera.global_basis.x * SIGHT)))
	_material.set_shader_parameter(&"screen", _rect.size)
	_material.set_shader_parameter(&"strength", _strength)
	_material.set_shader_parameter(&"radius", maxf(radius, 1.0))
	_material.set_shader_parameter(&"first", spots[0] if spots.size() > 0 else NOBODY)
	_material.set_shader_parameter(&"second", spots[1] if spots.size() > 1 else NOBODY)
