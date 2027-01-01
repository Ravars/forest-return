class_name HubArea
extends HubPlace
## A place of the home that is buried in trash. Scrap clears it for good: the heaps come down one by one, the way opens, and
## its beds can be planted.
##   Heaps     what goes away
##   Block     the body that keeps players out until then
##   Revealed  what was underneath: beds, lanterns, whoever lives there
## Its ring lies at every open door that leads here.

signal cleared(area: HubArea)

const CRASH := preload("res://assets/audio/shared/shared_maul_impact_heavy.wav")
const TUMBLE := preload("res://assets/audio/shared/shared_robot_death.wav")
const COLOR_DUST := Color(0.42, 0.38, 0.32, 0.85)

@export var price: int = 40

@onready var _heaps: Node3D = $Heaps
@onready var _revealed: Node3D = $Revealed
@onready var _block: StaticBody3D = $Block

var _spots: Dictionary = {} # HubSpot -> the HubPlace it lies in
var _is_down: bool = false
var _heap_batches: Node3D = null
var _batched_meshes: Array[MeshInstance3D] = []


func _ready() -> void:
	if HubGarden.is_cleared(name):
		_is_down = true
		_heaps.queue_free()
		_block.queue_free()
	else:
		_show_ground(false)
		for bed in beds():
			bed.is_buried = true
			bed.refresh(false)
		_batch_heaps()


## What was underneath, and the paths a finished place has in its shell.
func _show_ground(shown: bool) -> void:
	_revealed.visible = shown
	var paths := get_node_or_null(^"Shell/Floor") as Node3D
	if paths != null:
		paths.visible = shown


func is_free() -> bool:
	return HubGarden.is_cleared(name)


func is_open() -> bool:
	return is_free()


## A ring at one of the doors that lead here.
func add_way(from: HubPlace, at: Vector3) -> void:
	var spot := HubSpot.new()
	spot.title = "CLEAR " + title
	spot.price = price
	add_child(spot)
	spot.global_position = at
	spot.paid.connect(func() -> void: buy(at))
	_spots[spot] = from


## A ring only shows where a player can stand.
func refresh() -> void:
	if is_free() and not _is_down:
		_bring_down(entrance()) # Cleared from the console.
	for spot: HubSpot in _spots:
		var on := not is_free() and _can_stand_at(spot)
		if spot.open != on:
			spot.open = on


func is_reachable() -> bool:
	return _spots.keys().any(_can_stand_at)


## Where to pay, or the middle when there is no way here yet.
func entrance() -> Vector3:
	for spot: HubSpot in _spots:
		if _can_stand_at(spot):
			return spot.global_position
	return center()


func _can_stand_at(spot: HubSpot) -> bool:
	var from := _spots[spot] as HubPlace
	return from.is_open() and from.way_there


func buy(from: Vector3 = entrance()) -> void:
	if HubGarden.clear_area(name, price):
		_bring_down(from)
		refresh()
		cleared.emit(self)


func _bring_down(from: Vector3) -> void:
	_is_down = true
	_unbatch_heaps()
	var heaps := _heaps.get_children()
	heaps.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_squared_to(from) < b.global_position.distance_squared_to(from))
	_show_ground(true) # HubLife opens the beds once the dust has settled.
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


## Batches idle trash heaps into one MultiMeshInstance3D per unique mesh until the area is cleared.
func _batch_heaps() -> void:
	if _heaps == null or _heap_batches != null:
		return
	var groups: Dictionary = {} # Mesh -> Array[MeshInstance3D]
	for node in _heaps.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null or not mi.visible:
			continue
		if not groups.has(mi.mesh):
			groups[mi.mesh] = []
		(groups[mi.mesh] as Array).append(mi)
	_heap_batches = Node3D.new()
	_heap_batches.name = "HeapBatches"
	add_child(_heap_batches)
	var inv_root := global_transform.affine_inverse()
	for mesh_res: Mesh in groups.keys():
		var list: Array = groups[mesh_res]
		if list.size() < 2:
			(list[0] as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh_res
		mm.instance_count = list.size()
		for i in list.size():
			var mi := list[i] as MeshInstance3D
			mm.set_instance_transform(i, inv_root * mi.global_transform)
			mi.visible = false
			_batched_meshes.append(mi)
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.lod_bias = 0.35
		_heap_batches.add_child(mmi)


## Restores individual heap meshes right before playing the collapse animation.
func _unbatch_heaps() -> void:
	if _heap_batches != null:
		_heap_batches.queue_free()
		_heap_batches = null
	for mi in _batched_meshes:
		if is_instance_valid(mi):
			mi.visible = true
	_batched_meshes.clear()
