class_name OasisWeather
extends Node3D
## The sky and the ground of the Oasis Engine's arena: the sandstorm, the rain and the mud, and the flowers
## that come up at the end. Holds no gameplay.

const STORM_SHADER := preload("res://assets/vfx/oasis/shaders/fx_sandstorm.gdshader")
const FLOOR_SHADER := preload("res://assets/vfx/oasis/shaders/fx_wet_sand.gdshader")
const FLOWER := preload("res://assets/environment/floor4/kit/F4P_DesertBloom.glb")
const FLOWERS := 170
const REACH := 21.0
const RAIN_SOUND := "res://assets/audio/bosses/oasis/oasis_p3_rain_loop.wav"
const RAIN_COLOR := Color(0.72, 0.88, 1.0, 0.55)

## The boss's water under the sand.
var glow: float = 0.0
var glow_at: Vector3 = Vector3.ZERO
var is_raining: bool = false

var _storm: MeshInstance3D = null
var _storm_material := ShaderMaterial.new()
var _storm_amount: float = 0.0
var _shown_glow: float = 0.0
var _storm_tween: Tween = null
var _floor: MeshInstance3D = null
var _floor_material := ShaderMaterial.new()
var _rain: CPUParticles3D = null
var _splashes: CPUParticles3D = null
var _glow_light: OmniLight3D = null
var _rain_sound: AudioStreamPlayer = null


func _ready() -> void:
	top_level = true
	_storm = MeshInstance3D.new()
	_storm.name = "Sandstorm"
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(110.0, 110.0)
	_storm.mesh = sheet
	_storm_material.shader = STORM_SHADER
	_storm_material.render_priority = 20
	_storm.material_override = _storm_material
	_storm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_storm.position.y = 4.0
	_storm.visible = false
	add_child(_storm)
	_glow_light = OmniLight3D.new()
	_glow_light.light_color = Color("#6FD8E0")
	_glow_light.omni_range = 5.0
	_glow_light.light_energy = 0.0
	_glow_light.visible = false
	add_child(_glow_light)
	_rain = _stream(CentipedeFx.make_particles(CentipedeFx.SPARK, RAIN_COLOR, 110, 1.0, 0.55, 0.34, 0.0), 9.5)
	_rain.direction = Vector3(0.12, -1.0, 0.0)
	_rain.spread = 2.0
	_rain.initial_velocity_min = 16.0
	_rain.initial_velocity_max = 19.0
	_splashes = _stream(CentipedeFx.make_particles(CentipedeFx.DROP, Color(0.80, 0.92, 1.0, 0.8), 46, 1.7, 0.28, 0.11, 9.0), 0.12)


func _process(delta: float) -> void:
	_storm.visible = _storm_amount > 0.01
	_shown_glow = lerpf(_shown_glow, glow, 1.0 - exp(-8.0 * delta))
	_glow_light.visible = _shown_glow > 0.03
	_glow_light.light_energy = _shown_glow * 1.6
	_glow_light.global_position = glow_at + Vector3.UP * 0.8
	if not _storm.visible:
		return
	_storm_material.set_shader_parameter(&"amount", _storm_amount)
	_storm_material.set_shader_parameter(&"glow", _shown_glow)
	_storm_material.set_shader_parameter(&"glow_at", glow_at)
	var eyes := get_tree().get_nodes_in_group(&"player").filter(func(p: Node) -> bool: return p is Node3D)
	for i in 2:
		if not eyes.is_empty():
			_storm_material.set_shader_parameter(StringName("eye%d" % i), (eyes[mini(i, eyes.size() - 1)] as Node3D).global_position)


func is_storming() -> bool:
	return _storm_amount > 0.5


func set_storm(amount: float, time: float) -> void:
	if _storm_tween != null:
		_storm_tween.kill()
	_storm_tween = create_tween()
	_storm_tween.tween_property(self, ^"_storm_amount", amount, time)


func start_rain() -> void:
	is_raining = true
	_rain.emitting = true
	_splashes.emitting = true
	_play_rain()
	_lay_floor()
	CentipedeFx.tween_param(create_tween(), _floor_material, &"reach", 0.0, REACH, 3.0)


## Grass over the mud and flowers out of it, spreading from the middle. The rain softens.
func bloom() -> void:
	_lay_floor()
	_floor_material.set_shader_parameter(&"reach", REACH)
	CentipedeFx.tween_param(create_tween(), _floor_material, &"grass", 0.0, REACH, 3.2)
	_grow_flowers()
	_rain.color.a *= 0.5
	var tw := create_tween()
	tw.tween_interval(3.0)
	tw.tween_callback(func() -> void:
		is_raining = false
		_rain.emitting = false
		_splashes.emitting = false)
	if _rain_sound != null:
		tw.tween_property(_rain_sound, ^"volume_db", -60.0, 2.0)
		tw.tween_callback(_rain_sound.stop)


## Silent until the file is there.
func _play_rain() -> void:
	if not ResourceLoader.exists(RAIN_SOUND):
		return
	var stream := load(RAIN_SOUND) as AudioStreamWAV
	stream.loop_begin = 0
	stream.loop_end = int(stream.get_length() * stream.mix_rate)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	_rain_sound = AudioStreamPlayer.new()
	_rain_sound.stream = stream
	_rain_sound.bus = &"SFX"
	_rain_sound.volume_db = -8.0
	add_child(_rain_sound)
	_rain_sound.play()


func _lay_floor() -> void:
	if _floor != null:
		return
	_floor = MeshInstance3D.new()
	_floor.name = "WetSand"
	var noon := get_tree().get_first_node_in_group(NoonCycle.GROUP) as NoonCycle
	if noon != null:
		_floor.mesh = noon.sand_mesh()
	else:
		var plane := PlaneMesh.new()
		plane.size = Vector2(28.0, 28.0)
		_floor.mesh = plane
	_floor_material.shader = FLOOR_SHADER
	_floor_material.render_priority = -3
	_floor_material.set_shader_parameter(&"centre", global_position)
	_floor.material_override = _floor_material
	_floor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_floor)
	_floor.position.y = 0.025


func _grow_flowers() -> void:
	var scene := FLOWER.instantiate()
	var source := scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var field := MultiMesh.new()
	field.transform_format = MultiMesh.TRANSFORM_3D
	field.mesh = source.mesh
	field.instance_count = FLOWERS
	scene.free()
	var spots: Array[Vector3] = _flower_spots()
	var node := MultiMeshInstance3D.new()
	node.name = "Flowers"
	node.multimesh = field
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	var grow := func(front: float) -> void:
		for i in FLOWERS:
			var size := 0.001
			if i < spots.size():
				var t := clampf((front - Vector2(spots[i].x, spots[i].z).length()) / 2.5, 0.001, 1.0)
				size = (0.9 + 0.6 * fposmod(i * 0.37, 1.0)) * t * (1.0 + 0.35 * sin(t * PI))
			field.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 2.4).scaled(Vector3.ONE * size), spots[i] if i < spots.size() else Vector3.ZERO))
	grow.call(0.0)
	create_tween().tween_method(grow, 2.0, 18.0, 3.2)


## Spread over the sand, away from the wreck and from the middle of the way to the door.
func _flower_spots() -> Array[Vector3]:
	var spots: Array[Vector3] = []
	var noon := get_tree().get_first_node_in_group(NoonCycle.GROUP) as NoonCycle
	var random := RandomNumberGenerator.new()
	random.seed = 7
	for _try in FLOWERS * 6:
		var at := Vector3(random.randf_range(-13.4, 13.4), 0.0, random.randf_range(-13.4, 13.4))
		var on_sand := noon == null or noon.cells.is_empty()
		if not on_sand:
			for cell in noon.cells:
				on_sand = on_sand or (absf(at.x - cell.x) < 1.6 and absf(at.z - cell.y) < 1.6)
		if on_sand and at.length() > 3.4 and not (absf(at.x) < 1.1 and at.z < 0.0):
			spots.append(at)
		if spots.size() == FLOWERS:
			break
	return spots


func _stream(p: CPUParticles3D, height: float) -> CPUParticles3D:
	p.explosiveness = 0.0
	p.one_shot = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(13.5, 0.2, 13.5)
	p.position.y = height
	p.emitting = false
	add_child(p)
	return p
