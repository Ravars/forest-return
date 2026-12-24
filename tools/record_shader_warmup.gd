extends SceneTree
## Records the materials for ShaderWarmup: makes every enemy and boss use every move, with both players fighting
## back, and keeps one material per different shader. Run it with a window after adding effects or enemies:
##   godot --path . --fixed-fps 60 --script res://tools/record_shader_warmup.gd
## To split the work, add "-- <part> <parts> <file.tres>" and then join with "-- merge <file.tres> <file.tres>...".

const ARENA := "res://scenes/test/enemy_test_arena.tscn"
const FRAMES_PER_MOVE := 50
const NOT_IN_SHADER := ["resource_local_to_scene", "render_priority", "particles_anim_h_frames", "particles_anim_v_frames", "stencil_reference"]

var _meshes := {}
var _instanced := {}
var _arena: EnemyTestArenaController
var _tick := 0
## Materials looked at lately. Emptied now and then, because effects change theirs while they play.
var _seen := {}


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 1 and args[0] == "merge":
		for path in args.slice(1):
			var part := ResourceLoader.load(path) as ShaderWarmupSet
			for material in part.mesh_materials:
				_keep(_meshes, material)
			for material in part.instanced_materials:
				_keep(_instanced, material)
		_save(ShaderWarmup.SET_PATH)
		return
	var part := int(args[0]) if args.size() > 1 else 0
	var parts := int(args[1]) if args.size() > 1 else 1
	await process_frame
	process_frame.connect(_look)
	for form: StringName in [&"tank_strong", &"rose_fast"]:
		PlayerForms.select(0, form)
		_arena = (load(ARENA) as PackedScene).instantiate()
		_arena.auto_spawn_first_enemy = false
		root.add_child(_arena)
		current_scene = _arena
		await _frames(20)
		_arena.set_player_invulnerable(true)
		for i in _arena.get_entry_count():
			if i % parts != part:
				continue
			_arena.select_enemy(i)
			await _frames(30)
			for move in _arena.get_available_skill_states():
				if _arena.get_living_enemy_count() == 0:
					_arena.spawn_selected_replace()
					await _frames(20)
				_arena.heal_all_enemies()
				_arena.trigger_skill_on_enemies(move)
				await _frames(FRAMES_PER_MOVE)
			var enemy := _arena.get_primary_enemy()
			if enemy != null:
				var hit := HitData.new()
				hit.damage = 99999.0
				enemy.health.apply_damage(hit)
				await _frames(90)
			print("  %s: %s (%d + %d shaders)" % [form, _arena.get_selected_entry().display_name, _meshes.size(), _instanced.size()])
		_arena.queue_free()
		await _frames(5)
	_save(args[2] if args.size() > 2 else ShaderWarmup.SET_PATH)


func _frames(count: int) -> void:
	for i in count:
		_fight()
		await physics_frame


func _fight() -> void:
	_tick += 1
	if not is_instance_valid(_arena) or not is_instance_valid(_arena.player) or _tick % 15 != 0:
		return
	var actions: Array[StringName] = [&"attack_light", &"attack_light", &"attack_light", &"attack_heavy", &"dash", &"attack_light", &"special"]
	var input: Variant = _arena.player.input_controller
	input.release_simulated_action(actions[(_tick / 15 - 1) % actions.size()])
	input.press_simulated_action(actions[(_tick / 15) % actions.size()])


func _look() -> void:
	if Engine.get_process_frames() % 3 != 0:
		return
	if Engine.get_process_frames() % 30 == 0:
		_seen.clear()
	for node in root.find_children("*", "GeometryInstance3D", true, false):
		var many := node is CPUParticles3D or node is GPUParticles3D or node is MultiMeshInstance3D
		var into := _instanced if many else _meshes
		_keep(into, node.material_override)
		_keep(into, node.material_overlay)
		var mesh: Mesh = null
		if node is MeshInstance3D or node is CPUParticles3D:
			mesh = node.mesh
		elif node is MultiMeshInstance3D and node.multimesh != null:
			mesh = node.multimesh.mesh
		elif node is GPUParticles3D:
			mesh = node.draw_pass_1
		if mesh == null:
			continue
		for i in mesh.get_surface_count():
			_keep(into, mesh.surface_get_material(i))
			if node is MeshInstance3D:
				_keep(into, node.get_surface_override_material(i))


func _keep(into: Dictionary, material: Material) -> void:
	if material == null:
		return
	var seen := [is_same(into, _meshes), material.get_instance_id()]
	if _seen.has(seen):
		return
	_seen[seen] = true
	_keep(into, material.next_pass)
	var shader := (material as ShaderMaterial).shader if material is ShaderMaterial else null
	if material is ShaderMaterial and shader == null:
		return
	var key: String = shader.resource_path if shader != null else _shader_key(material as BaseMaterial3D)
	if into.has(key):
		return
	if shader != null:
		var plain := ShaderMaterial.new()
		plain.shader = shader
		into[key] = plain
		return
	var copy := material.duplicate() as BaseMaterial3D
	copy.next_pass = null
	for slot in BaseMaterial3D.TEXTURE_MAX:
		copy.set_texture(slot, null)
	copy.resource_name = ""
	into[key] = copy


## Also those of effects that the arena has no use for, such as a boss room's.
func _add_all_shaders(folder: String) -> void:
	for file in ResourceLoader.list_directory(folder):
		if file.ends_with("/"):
			_add_all_shaders(folder.path_join(file))
		elif file.get_extension() == "gdshader":
			var material := ShaderMaterial.new()
			material.shader = load(folder.path_join(file))
			_keep(_meshes, material)


## Switches and modes decide the shader of a built-in material; colours, sizes and textures do not.
func _shader_key(material: BaseMaterial3D) -> String:
	var parts := PackedStringArray([material.get_class()])
	for property in material.get_property_list():
		if property["type"] in [TYPE_BOOL, TYPE_INT] and property["usage"] & PROPERTY_USAGE_STORAGE and not property["name"] in NOT_IN_SHADER:
			parts.append("%s=%d" % [property["name"], int(material.get(property["name"]))])
	return ",".join(parts)


func _save(path: String) -> void:
	_add_all_shaders("res://assets/vfx")
	var result := ShaderWarmupSet.new()
	for pair: Array in [[_meshes, result.mesh_materials], [_instanced, result.instanced_materials]]:
		var keys: Array = pair[0].keys()
		keys.sort()
		for key: String in keys:
			pair[1].append(pair[0][key])
	var error := ResourceSaver.save(result, path)
	print("SHADER WARMUP: %d mesh and %d instanced materials saved to %s (%s)" % [_meshes.size(), _instanced.size(), path, error_string(error)])
	quit(error)
