extends SceneTree
## Every effect shader must be in the set that is drawn behind the loading screen, or phones freeze at its first use.


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var failures := 0
	var warmup := load(ShaderWarmup.SET_PATH) as ShaderWarmupSet
	var shaders := {}
	for material: Material in warmup.mesh_materials + warmup.instanced_materials:
		if material == null:
			failures += 1
			print("  [FAIL] The set holds an empty material")
		elif material is ShaderMaterial:
			shaders[(material as ShaderMaterial).shader.resource_path] = true
	for path in _shaders_in("res://assets/vfx"):
		if not shaders.has(path):
			failures += 1
			print("  [FAIL] %s is not in the set. Run tools/record_shader_warmup.gd" % path)
	if warmup.instanced_materials.is_empty() or warmup.mesh_materials.size() <= shaders.size():
		failures += 1
		print("  [FAIL] The set has no particle materials or no built-in materials")
	print("SHADER WARMUP: %s" % ("ALL PASSED" if failures == 0 else "%d FAILED" % failures))
	quit(0 if failures == 0 else 1)


func _shaders_in(folder: String) -> PackedStringArray:
	var found := PackedStringArray()
	for file in DirAccess.get_files_at(folder):
		if file.get_extension() == "gdshader":
			found.append(folder.path_join(file))
	for child in DirAccess.get_directories_at(folder):
		found.append_array(_shaders_in(folder.path_join(child)))
	return found
