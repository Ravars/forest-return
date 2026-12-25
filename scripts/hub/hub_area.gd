class_name HubArea
extends Node3D
## A part of the hall buried in trash. Scrap clears it for good: the heaps come down one by one, the way opens, and
## its beds can be planted.
##   Heaps     what goes away
##   Block     the body that keeps players out until then
##   Revealed  what was underneath: beds, lanterns

signal cleared(area: HubArea)

const CRASH := preload("res://assets/audio/shared/shared_maul_impact_heavy.wav")
const TUMBLE := preload("res://assets/audio/shared/shared_robot_death.wav")
const COLOR_DUST := Color(0.42, 0.38, 0.32, 0.85)

@export var title: String = ""
@export var price: int = 40
## An area that must be free first, because this one lies behind it.
@export var behind: StringName = &""
@export var extent: Rect2 = Rect2()

@onready var _heaps: Node3D = $Heaps
@onready var _revealed: Node3D = $Revealed
@onready var _block: StaticBody3D = $Block

var _spot: HubSpot = null


func _ready() -> void:
	_spot = HubSpot.new()
	_spot.title = "CLEAR " + title
	_spot.price = price
	add_child(_spot)
	_spot.global_position = ($Entrance as Marker3D).global_position
	_spot.paid.connect(buy)
	if HubGarden.is_cleared(name):
		_heaps.queue_free()
		_block.queue_free()
	else:
		_revealed.visible = false
		for bed in beds():
			bed.refresh(false)
	refresh()


func is_free() -> bool:
	return HubGarden.is_cleared(name)


func center() -> Vector3:
	return Vector3(extent.get_center().x, 0.0, extent.get_center().y)


## The ring only shows once there is a way to this area.
func refresh() -> void:
	_spot.open = not is_free() and is_reachable()


func is_reachable() -> bool:
	return behind == &"" or HubGarden.is_cleared(behind)


func beds() -> Array[HubBed]:
	var list: Array[HubBed] = []
	for child in _revealed.get_children():
		if child is HubBed:
			list.append(child)
	return list


func buy() -> void:
	if HubGarden.clear_area(name, price):
		_bring_down()
		cleared.emit(self)


func _bring_down() -> void:
	var from := _spot.global_position
	var heaps := _heaps.get_children()
	heaps.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_squared_to(from) < b.global_position.distance_squared_to(from))
	_revealed.visible = true # HubLife opens the beds once the dust has settled.
	var delay := 0.15
	for heap: Node3D in heaps:
		_collapse(heap, delay)
		delay += 0.17
	var done := create_tween()
	done.tween_interval(delay + 0.5)
	done.tween_callback(func() -> void:
		_heaps.queue_free()
		_block.queue_free())


func _collapse(heap: Node3D, delay: float) -> void:
	var size := heap.scale
	var spot := heap.position
	var fall := create_tween()
	fall.tween_interval(delay)
	fall.tween_callback(func() -> void:
		var at := heap.global_position
		CentipedeFx.burst(self, at + Vector3.UP * 1.2, CentipedeFx.SHARD, Color("#8A7A62"), 12, 6.5, 0.8, 0.34, 13.0)
		CentipedeFx.dust_ring(self, at + Vector3.UP * 0.2, 1.8, COLOR_DUST, 9, 3.2, 1.0)
		_sound(CRASH if randi() % 2 == 0 else TUMBLE, at)
		var camera := get_viewport().get_camera_3d() as IsometricFollowCamera
		if camera != null:
			camera.add_trauma(0.22))
	for i in 3:
		fall.tween_property(heap, ^"position", spot + Vector3(randf_range(-0.12, 0.12), 0.0, randf_range(-0.12, 0.12)), 0.04)
	fall.tween_property(heap, ^"scale", Vector3(size.x * 1.12, size.y * 0.05, size.z * 1.12), 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.parallel().tween_property(heap, ^"position:y", spot.y - 0.35, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_callback(heap.hide)


func _sound(stream: AudioStream, at: Vector3) -> void:
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.volume_db = -7.0
	player.pitch_scale = randf_range(0.7, 0.95)
	player.bus = &"Impacts"
	add_child(player)
	player.global_position = at
	player.finished.connect(player.queue_free)
	player.play()
