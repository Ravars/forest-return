class_name HubPlace
extends Node3D
## One room of the Mother Tree's home. Its scene lies around its own middle; base_level.tscn puts it where it belongs.
## The node name is its id. Below `Doors` is one marker for every neighbour, named after it and standing just inside
## the doorway: signs hang there, and the ring that clears a buried neighbour lies there.

## How close a player must be to read where a door leads.
const SIGN_NEAR := 5.0
const SIGN_FAR := 8.5

@export var title: String = ""
## What the sign in the Heart says, when that should be more than the title: where the run starts must be easy to find.
@export var sign_title: String = ""
## The floor between its walls, in metres.
@export var floor_size: Vector2 = Vector2(14.0, 14.0)
## A story fact that must be known before its doors open. Empty: always open.
@export var needs_fact: StringName = &""

## True when a player can walk here from the Mother Tree. HubLife finds out.
var way_there: bool = false
var extent: Rect2:
	get:
		return Rect2(Vector2(global_position.x, global_position.z) - floor_size * 0.5, floor_size)

var _signs: Dictionary = {} # Label3D -> the place it names


func is_open() -> bool:
	return needs_fact == &"" or StoryState.count(needs_fact) > 0


func center() -> Vector3:
	return Vector3(global_position.x, 0.0, global_position.z)


func contains(at: Vector3) -> bool:
	return extent.has_point(Vector2(at.x, at.z))


func doors() -> Array[Marker3D]:
	var list: Array[Marker3D] = []
	var holder := get_node_or_null(^"Doors")
	if holder != null:
		for child in holder.get_children():
			list.append(child as Marker3D)
	return list


func beds() -> Array[HubBed]:
	var list: Array[HubBed] = []
	for child in find_children("*", "StaticBody3D", true, false):
		if child is HubBed:
			list.append(child)
	return list


func hang_sign(door: Marker3D, to: HubPlace) -> void:
	var is_main_way := to.sign_title != "" and name == &"heart"
	var label := WorldSign3D.make_label(to.sign_title if is_main_way else to.title, Color("#CFE8D8"))
	if is_main_way:
		label.set_meta(&"further", 8.0) # Readable from where players wake up.
	label.position = door.position + Vector3.UP * 2.3
	label.font_size = 44
	label.visible = false
	add_child(label)
	_signs[label] = to


func _process(_delta: float) -> void:
	if _signs.is_empty() or not visible:
		return
	var players := CoopPlayerSpawner.get_all_players(self)
	for label: Label3D in _signs:
		var further: float = label.get_meta(&"further", 0.0)
		var nearest := SIGN_FAR + further
		if (_signs[label] as HubPlace).is_open():
			for player in players:
				nearest = minf(nearest, player.global_position.distance_to(label.global_position))
		var shown := 1.0 - smoothstep(SIGN_NEAR + further, SIGN_FAR + further, nearest)
		label.visible = shown > 0.02
		label.modulate.a = shown
		label.outline_modulate.a = shown
