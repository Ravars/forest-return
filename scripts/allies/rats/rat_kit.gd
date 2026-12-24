@tool
class_name RatKit
extends RefCounted
## Reads RatKit.glb and dresses rats from it. Pieces are found by name (Slot_Piece, Prop_Name), so anything
## added to the Blender file with the same skeleton shows up here without code changes.

const SCENE_PATH := "res://assets/allies/rats/RatKit.glb"
const CLIP_PREFIX := "Rat_"
const LOOPS: Array[StringName] = [&"Idle", &"Idle_Carry", &"Idle_Staff", &"Idle_Elder", &"Idle_Sentry", &"Walk", &"Walk_Carry", &"Walk_Armed", &"Run", &"Run_Carry", &"Run_Armed",
	&"Talk", &"Cheer", &"Work_Hammer", &"Work_Craft", &"Work_Sweep", &"Work_Water", &"Sit", &"Guard", &"Block"]
const MAX_CACHED := 48
## Keeps the light base texture at the level of the other characters under room lights.
const BRIGHTNESS := Color(0.7, 0.7, 0.7)
## Bind-pose point the head grows from.
const NECK := Vector3(0.0, 1.06, -0.02)

static var _pieces: Dictionary[StringName, Mesh] = {}
static var _hides: Dictionary[StringName, PackedStringArray] = {}
static var _props: Dictionary[StringName, Mesh] = {}
static var _clips: Array[StringName] = []
static var _rig: PackedScene = null
static var _skin: Skin = null
static var _materials: Dictionary[StringName, Material] = {}
static var _meshes: Dictionary[String, ArrayMesh] = {}


static func get_pieces_in(slot: StringName) -> Array[StringName]:
	_load()
	var prefix := String(slot).capitalize() + "_"
	var found: Array[StringName] = []
	for piece in _pieces:
		if String(piece).begins_with(prefix):
			found.append(piece)
	return found


static func get_prop_names() -> Array[StringName]:
	_load()
	return _props.keys()


static func get_clip_names() -> Array[StringName]:
	_load()
	return _clips


static func has_piece(piece: StringName) -> bool:
	_load()
	return _pieces.has(piece)


static func get_skin() -> Skin:
	_load()
	return _skin


## Skeleton and animation player only.
static func make_rig() -> Node3D:
	_load()
	return _rig.instantiate() as Node3D


## Body and clothes merged into one mesh: one surface for all colours, one for the outline.
static func build_mesh(outfit: RatOutfit) -> ArrayMesh:
	_load()
	var key := outfit.get_mesh_key()
	if _meshes.has(key):
		return _meshes[key]
	var worn: Array[Mesh] = []
	var hidden: Dictionary[String, bool] = {}
	for piece in outfit.get_pieces():
		if not _pieces.has(piece):
			push_warning("RatKit has no piece called %s" % piece)
			continue
		worn.append(_pieces[piece])
		for part in _hides[piece]:
			hidden["Body_" + part] = true
	for piece in _pieces:
		if String(piece).begins_with("Body_") and not hidden.has(String(piece)):
			worn.append(_pieces[piece])
	return _remember(key, _merge(worn, outfit, true))


## A held or placed item, tinted like the outfit when it has cloth on it.
static func build_prop(prop_name: StringName, outfit: RatOutfit = null) -> ArrayMesh:
	_load()
	if not _props.has(prop_name):
		push_warning("RatKit has no prop called %s" % prop_name)
		return null
	var look := outfit if outfit != null else RatOutfit.new()
	var key := "%s|%s" % [prop_name, look.cloth_b.to_html()]
	if _meshes.has(key):
		return _meshes[key]
	var one: Array[Mesh] = [_props[prop_name]]
	return _remember(key, _merge(one, look, false))


static func _remember(key: String, mesh: ArrayMesh) -> ArrayMesh:
	if _meshes.size() >= MAX_CACHED:
		_meshes.clear()
	_meshes[key] = mesh
	return mesh


static func _load() -> void:
	if _rig != null:
		return
	var root := (load(SCENE_PATH) as PackedScene).instantiate()
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var instance := node as MeshInstance3D
		var piece := StringName(instance.name)
		if String(piece).begins_with("Prop_"):
			_props[piece] = instance.mesh
		else:
			_pieces[piece] = instance.mesh
			_skin = instance.skin
			var extras: Dictionary = instance.get_meta(&"extras", {})
			_hides[piece] = String(extras.get("hides", "")).split(",", false)
		instance.get_parent().remove_child(instance)
		instance.free()
	var player := root.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	for clip in player.get_animation_list():
		var short := StringName(clip.trim_prefix(CLIP_PREFIX))
		_clips.append(short)
		player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR if LOOPS.has(short) else Animation.LOOP_NONE
	root.scene_file_path = ""
	for node in root.find_children("*", "", true, false):
		node.owner = root
	var rig := PackedScene.new()
	rig.pack(root)
	root.free()
	_rig = rig


static func _merge(meshes: Array[Mesh], outfit: RatOutfit, skinned: bool) -> ArrayMesh:
	var groups: Dictionary[StringName, Dictionary] = {}
	for mesh in meshes:
		for i in mesh.get_surface_count():
			var source := mesh.surface_get_material(i)
			var label := source.resource_name if source != null else ""
			var kind := _kind_of(label)
			_keep_material(kind, source)
			var data := mesh.surface_get_arrays(i)
			var count := (data[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			if not groups.has(kind):
				groups[kind] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray(), "b": PackedInt32Array(), "w": PackedFloat32Array(), "i": PackedInt32Array()}
			var group := groups[kind]
			var base: int = (group["v"] as PackedVector3Array).size()
			group["v"].append_array(data[Mesh.ARRAY_VERTEX])
			group["n"].append_array(data[Mesh.ARRAY_NORMAL])
			var uvs := PackedVector2Array()
			if data[Mesh.ARRAY_TEX_UV] != null:
				uvs = data[Mesh.ARRAY_TEX_UV]
			uvs.resize(count)
			group["uv"].append_array(uvs)
			var colors := PackedColorArray()
			colors.resize(count)
			colors.fill(_tint_of(label, outfit))
			group["c"].append_array(colors)
			if skinned:
				group["b"].append_array(data[Mesh.ARRAY_BONES])
				group["w"].append_array(data[Mesh.ARRAY_WEIGHTS])
			var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
			for k in indices.size():
				indices[k] += base
			group["i"].append_array(indices)
	var result := ArrayMesh.new()
	for kind in groups:
		var group := groups[kind]
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _shape(group["v"], group["b"], group["w"], outfit) if skinned else group["v"]
		arrays[Mesh.ARRAY_NORMAL] = group["n"]
		arrays[Mesh.ARRAY_TEX_UV] = group["uv"]
		arrays[Mesh.ARRAY_COLOR] = group["c"]
		arrays[Mesh.ARRAY_INDEX] = group["i"]
		if skinned:
			arrays[Mesh.ARRAY_BONES] = group["b"]
			arrays[Mesh.ARRAY_WEIGHTS] = group["w"]
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		result.surface_set_material(result.get_surface_count() - 1, _materials[kind])
	return result


## Widens the trunk and grows the head in the bind pose. Clothes carry the same weights, so they follow.
static func _shape(points: PackedVector3Array, bones: PackedInt32Array, weights: PackedFloat32Array, outfit: RatOutfit) -> PackedVector3Array:
	if is_zero_approx(outfit.stout) and is_equal_approx(outfit.head_size, 1.0):
		return points
	var trunk := PackedFloat32Array()
	var head := PackedFloat32Array()
	for i in _skin.get_bind_count():
		var bone := String(_skin.get_bind_name(i))
		trunk.append(1.0 if bone in ["Hips", "Spine", "Chest"] else (0.6 if bone.begins_with("LegA") else 0.0))
		head.append(1.0 if bone == "Head" or bone == "Jaw" or bone.begins_with("Ear") or bone.begins_with("Eye") else 0.0)
	for i in points.size():
		var in_trunk := 0.0
		var in_head := 0.0
		for k in 4:
			var weight := weights[i * 4 + k]
			in_trunk += trunk[bones[i * 4 + k]] * weight
			in_head += head[bones[i * 4 + k]] * weight
		var p := points[i]
		if in_trunk > 0.0:
			var belly := exp(-pow((p.y - 0.60) / 0.21, 2.0)) * in_trunk * outfit.stout
			p.x *= 1.0 + 0.34 * belly
			p.z *= 1.0 + (0.62 if p.z > 0.0 else 0.22) * belly
		if in_head > 0.0:
			p = p.lerp(NECK + (p - NECK) * outfit.head_size, in_head)
		points[i] = p
	return points


static func _kind_of(label: String) -> StringName:
	if label.contains("Ink"):
		return &"ink"
	if label.contains("Glow"):
		return &"glow"
	if label.contains("Leaf"):
		return &"leaf"
	return &"atlas" if label.begins_with("Rat_") else StringName(label)


static func _tint_of(label: String, outfit: RatOutfit) -> Color:
	if label.contains("Fur"):
		return outfit.fur
	if label.contains("ClothA"):
		return outfit.cloth_a
	return outfit.cloth_b if label.contains("ClothB") else Color.WHITE


static func _keep_material(kind: StringName, source: Material) -> void:
	if _materials.has(kind):
		return
	if kind == &"atlas" or kind == &"leaf":
		var cloth := source.duplicate() as StandardMaterial3D
		cloth.vertex_color_use_as_albedo = true
		cloth.vertex_color_is_srgb = true
		cloth.albedo_color = BRIGHTNESS
		cloth.roughness = 0.8
		_materials[kind] = cloth
	else:
		_materials[kind] = source
