class_name WallCutout
extends Node
## Keeps players visible behind walls, pillars and machines. Every tall solid piece of a room swaps its
## standard material for a copy that thins out along the line from the camera to a player.

const LIT := preload("res://assets/environment/shared/cutout_lit.gdshader")
const LIT_TWO_SIDED := preload("res://assets/environment/shared/cutout_lit_two_sided.gdshader")
const UNLIT := preload("res://assets/environment/shared/cutout_unlit.gdshader")
const UNLIT_TWO_SIDED := preload("res://assets/environment/shared/cutout_unlit_two_sided.gdshader")
const NOWHERE := Vector3(0.0, -500.0, 0.0)
## Pieces that end below this never hide anybody.
const TALL := 1.4
const CHANNELS: Array[Vector4] = [Vector4(1, 0, 0, 0), Vector4(0, 1, 0, 0), Vector4(0, 0, 1, 0), Vector4(0, 0, 0, 1), Vector4(0.333, 0.333, 0.333, 0)]

var materials: Array[ShaderMaterial] = []
var _swapped: Dictionary = {} # original material -> its see-through copy


## `room` keeps the node, so both go together.
static func attach(room: Node3D) -> WallCutout:
	if room == null or room.has_node(^"WallCutout"):
		return null
	var cutout := WallCutout.new()
	cutout.name = "WallCutout"
	cutout._collect(room)
	room.add_child(cutout)
	return cutout


func _collect(room: Node3D) -> void:
	for node in room.find_children("*", "MeshInstance3D", true, false):
		var piece := node as MeshInstance3D
		if piece.mesh == null or piece.material_override != null or _top_of(piece, room) < TALL:
			continue
		for surface in piece.mesh.get_surface_count():
			var solid := piece.get_active_material(surface) as BaseMaterial3D
			if solid == null or solid.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or solid.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED:
				continue
			piece.set_surface_override_material(surface, _see_through(solid))


func _top_of(piece: MeshInstance3D, room: Node3D) -> float:
	var to_room := piece.transform
	var up := piece.get_parent()
	while up != null and up != room:
		if up is Node3D:
			to_room = (up as Node3D).transform * to_room
		up = up.get_parent()
	return (to_room * piece.get_aabb()).end.y


func _see_through(solid: BaseMaterial3D) -> ShaderMaterial:
	if _swapped.has(solid):
		return _swapped[solid]
	var made := ShaderMaterial.new()
	made.resource_name = solid.resource_name
	var unlit := solid.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED
	var two_sided := solid.cull_mode == BaseMaterial3D.CULL_DISABLED
	# The ink outlines are shells turned inside out: they must keep their culling.
	if unlit:
		made.shader = UNLIT_TWO_SIDED if two_sided else UNLIT
	else:
		made.shader = LIT_TWO_SIDED if two_sided else LIT
	made.render_priority = solid.render_priority
	made.set_shader_parameter(&"albedo", solid.albedo_color)
	made.set_shader_parameter(&"vertex_tint", 1.0 if solid.vertex_color_use_as_albedo else 0.0)
	if solid.albedo_texture != null:
		made.set_shader_parameter(&"albedo_tex", solid.albedo_texture)
	if not unlit:
		_copy_surface(solid, made)
	_swapped[solid] = made
	materials.append(made)
	return made


func _copy_surface(solid: BaseMaterial3D, made: ShaderMaterial) -> void:
	if solid.normal_enabled and solid.normal_texture != null:
		made.set_shader_parameter(&"normal_tex", solid.normal_texture)
		made.set_shader_parameter(&"normal_scale", solid.normal_scale)
	made.set_shader_parameter(&"roughness", solid.roughness)
	if solid.roughness_texture != null:
		made.set_shader_parameter(&"roughness_tex", solid.roughness_texture)
	made.set_shader_parameter(&"roughness_channel", CHANNELS[solid.roughness_texture_channel])
	made.set_shader_parameter(&"metallic", solid.metallic)
	if solid.metallic_texture != null:
		made.set_shader_parameter(&"metallic_tex", solid.metallic_texture)
	made.set_shader_parameter(&"metallic_channel", CHANNELS[solid.metallic_texture_channel])
	made.set_shader_parameter(&"specular", solid.metallic_specular)
	if solid.emission_enabled:
		made.set_shader_parameter(&"emission", solid.emission)
		made.set_shader_parameter(&"emission_energy", solid.emission_energy_multiplier)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var spots: Array[Vector3] = []
	for node in get_tree().get_nodes_in_group(&"player"):
		var player := node as PlayerBase
		if player != null and not player.health.is_dead:
			spots.append(player.global_position)
	while spots.size() < 2:
		spots.append(NOWHERE)
	var view := camera.global_position
	for material in materials:
		material.set_shader_parameter(&"player_spot", spots[0])
		material.set_shader_parameter(&"player_spot_b", spots[1])
		material.set_shader_parameter(&"view_spot", view)
