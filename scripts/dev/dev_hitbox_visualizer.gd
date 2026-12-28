extends Node
## Debug-only 3D visualizer for Hitbox3D and Hurtbox3D shapes.
## Lives under res://scripts/dev/ so Release and Web Demo exports strip it automatically.

const OVERLAY_META := &"dev_hitbox_overlay"

var enabled: bool = false

var _mat_player_hit: StandardMaterial3D = null
var _mat_enemy_hit: StandardMaterial3D = null
var _mat_hurt_vuln: StandardMaterial3D = null
var _mat_hurt_invuln: StandardMaterial3D = null

## area_instance_id -> {"area": Area3D, "is_hitbox": bool, "meshes": Dictionary[CollisionShape3D, MeshInstance3D]}
var _tracked: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_mat_player_hit = _make_mat(Color(1.0, 0.72, 0.12, 0.42), 12)
	_mat_enemy_hit = _make_mat(Color(1.0, 0.14, 0.22, 0.46), 12)
	_mat_hurt_vuln = _make_mat(Color(0.24, 0.92, 0.42, 0.28), 10)
	_mat_hurt_invuln = _make_mat(Color(0.20, 0.85, 1.0, 0.34), 11)
	set_process(false)


func _exit_tree() -> void:
	set_enabled(false)


func set_enabled(on: bool) -> void:
	if enabled == on:
		return
	enabled = on
	set_process(enabled)
	var tree := get_tree()
	if enabled:
		if tree != null:
			if not tree.node_added.is_connected(_on_node_added):
				tree.node_added.connect(_on_node_added)
			_scan_tree(tree.root)
	else:
		if tree != null and tree.node_added.is_connected(_on_node_added):
			tree.node_added.disconnect(_on_node_added)
		_clear_all()


func get_overlay_count() -> int:
	var count := 0
	for entry: Dictionary in _tracked.values():
		var meshes: Dictionary = entry["meshes"]
		for m in meshes.values():
			if is_instance_valid(m):
				count += 1
	return count


func _process(_delta: float) -> void:
	if not enabled:
		return
	var dead_ids: Array[int] = []
	for id: int in _tracked.keys():
		var entry: Dictionary = _tracked[id]
		var raw_area: Variant = entry["area"]
		if not is_instance_valid(raw_area):
			dead_ids.append(id)
			continue
		var area := raw_area as Area3D
		if area == null or not area.is_inside_tree():
			dead_ids.append(id)
			continue
		_sync_area_shapes(area, entry)
		var is_hitbox: bool = bool(entry["is_hitbox"])
		var area_visible := area.is_visible_in_tree()
		var mat: StandardMaterial3D = _pick_material(area, is_hitbox)
		var active := false
		if is_hitbox:
			active = area_visible and (area as Hitbox3D).is_active()
		else:
			active = area_visible and area.monitorable
		var meshes: Dictionary = entry["meshes"]
		for raw_cs: Variant in meshes.keys():
			if not is_instance_valid(raw_cs):
				continue
			var raw_mi: Variant = meshes[raw_cs]
			if not is_instance_valid(raw_mi):
				continue
			var cs := raw_cs as CollisionShape3D
			var mi := raw_mi as MeshInstance3D
			if cs == null or mi == null:
				continue
			var show := active and not cs.disabled and cs.shape != null
			mi.visible = show
			if show:
				mi.material_override = mat
				_update_mesh_for_shape(mi, cs.shape)
	for id in dead_ids:
		_cleanup_entry(id)


func _on_node_added(node: Node) -> void:
	if not enabled or node == null:
		return
	if node is Hitbox3D or node is Hurtbox3D:
		_track_area(node as Area3D)
	elif node is CollisionShape3D:
		var p := node.get_parent()
		if p is Hitbox3D or p is Hurtbox3D:
			_track_area(p as Area3D)


func _scan_tree(root_node: Node) -> void:
	if root_node == null:
		return
	if root_node is Hitbox3D or root_node is Hurtbox3D:
		_track_area(root_node as Area3D)
	for child in root_node.get_children():
		_scan_tree(child)


func _track_area(area: Area3D) -> void:
	var id := area.get_instance_id()
	if not _tracked.has(id):
		_tracked[id] = {
			"area": area,
			"is_hitbox": area is Hitbox3D,
			"meshes": {},
		}
	_sync_area_shapes(area, _tracked[id])


func _sync_area_shapes(area: Area3D, entry: Dictionary) -> void:
	var meshes: Dictionary = entry["meshes"]
	for child in area.get_children():
		if child is CollisionShape3D:
			var cs := child as CollisionShape3D
			if not meshes.has(cs) or not is_instance_valid(meshes[cs]):
				var mi := MeshInstance3D.new()
				mi.name = "DevBoxOverlay"
				mi.set_meta(OVERLAY_META, true)
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.visible = false
				if cs.shape != null:
					_update_mesh_for_shape(mi, cs.shape)
				cs.add_child(mi)
				meshes[cs] = mi


func _pick_material(area: Area3D, is_hitbox: bool) -> StandardMaterial3D:
	if is_hitbox:
		var hb := area as Hitbox3D
		var raw_owner: Variant = hb.owner_entity
		if is_instance_valid(raw_owner) and (raw_owner as Node).is_in_group(&"player"):
			return _mat_player_hit
		return _mat_enemy_hit
	var hurt := area as Hurtbox3D
	if hurt.invulnerable or hurt.ignores_hits:
		return _mat_hurt_invuln
	return _mat_hurt_vuln


func _update_mesh_for_shape(mi: MeshInstance3D, shape: Shape3D) -> void:
	if shape is BoxShape3D:
		var box_s := shape as BoxShape3D
		var bm := mi.mesh as BoxMesh
		if bm == null:
			bm = BoxMesh.new()
			mi.mesh = bm
		if bm.size != box_s.size:
			bm.size = box_s.size
	elif shape is SphereShape3D:
		var sph_s := shape as SphereShape3D
		var sm := mi.mesh as SphereMesh
		if sm == null:
			sm = SphereMesh.new()
			sm.radial_segments = 16
			sm.rings = 8
			mi.mesh = sm
		if not is_equal_approx(sm.radius, sph_s.radius):
			sm.radius = sph_s.radius
			sm.height = sph_s.radius * 2.0
	elif shape is CapsuleShape3D:
		var cap_s := shape as CapsuleShape3D
		var cm := mi.mesh as CapsuleMesh
		if cm == null:
			cm = CapsuleMesh.new()
			cm.radial_segments = 16
			cm.rings = 4
			mi.mesh = cm
		if not is_equal_approx(cm.radius, cap_s.radius) or not is_equal_approx(cm.height, cap_s.height):
			cm.radius = cap_s.radius
			cm.height = cap_s.height
	elif shape is CylinderShape3D:
		var cyl_s := shape as CylinderShape3D
		var cym := mi.mesh as CylinderMesh
		if cym == null:
			cym = CylinderMesh.new()
			cym.radial_segments = 16
			mi.mesh = cym
		if not is_equal_approx(cym.top_radius, cyl_s.radius) or not is_equal_approx(cym.height, cyl_s.height):
			cym.top_radius = cyl_s.radius
			cym.bottom_radius = cyl_s.radius
			cym.height = cyl_s.height
	elif mi.mesh == null:
		mi.mesh = shape.get_debug_mesh()


func _cleanup_entry(id: int) -> void:
	if not _tracked.has(id):
		return
	var entry: Dictionary = _tracked[id]
	var meshes: Dictionary = entry["meshes"]
	for m in meshes.values():
		if is_instance_valid(m):
			(m as Node).queue_free()
	_tracked.erase(id)


func _clear_all() -> void:
	for id: int in _tracked.keys().duplicate():
		_cleanup_entry(id)
	_tracked.clear()


func _make_mat(color: Color, priority: int) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = color
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.no_depth_test = true
	mat.render_priority = priority
	return mat
