extends SceneTree
## Flasks, bombs, orbs and hooks that land after the one who threw them was removed: they still hit, without a source.

var _failures := 0
var _host: Node3D = null
var _hits: Array[HitData] = []


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print("  [%s] %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _run() -> void:
	_host = Node3D.new()
	root.add_child(_host)
	current_scene = _host
	var target := CharacterBody3D.new()
	target.add_to_group(&"player")
	var hurtbox := Hurtbox3D.new()
	hurtbox.name = "Hurtbox3D"
	hurtbox.collision_layer = 0xFFFF
	hurtbox.owner_entity = target
	var shape := CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	hurtbox.add_child(shape)
	target.add_child(hurtbox)
	_host.add_child(target)
	hurtbox.hit_received.connect(func(hit: HitData) -> void: _hits.append(hit))

	var from := Vector3(0.0, 0.0, 4.0)
	await _lands("Vial-Hauler flask", func(by: Node3D) -> void: ChemicalFlaskProjectile.launch_flask(_host, from, Vector3.ZERO, 0.3, 2.0, 10.0, 6.0, 1.9, 2.0, by))
	_check(_count(&"CorrosiveMistHazard") == 1, "It leaves its mist")
	await _lands("Pitcher-Mortar bomb", func(by: Node3D) -> void: DigestiveAcidBomb.launch_bomb(_host, from, Vector3.ZERO, 0.3, 2.0, 10.0, 6.0, 1.9, 2.0, 1.35, by))
	_check(_count(&"DigestiveAcidPool") == 1, "It leaves its pool")
	await _lands("Pollen orb", func(by: Node3D) -> void: PollenSeedOrbProjectile.spawn_orb(_host, from, Vector3.FORWARD, 12.0, 5.0, 2.0, by))
	await _lands("Toxic droplet", func(by: Node3D) -> void: ToxicDropletProjectile.spawn_droplet(_host, from, Vector3.FORWARD, 12.0, 5.0, 2.0, by))
	await _lands("Chain hook", func(by: Node3D) -> void: MagneticChainHook.launch_hook(_host, from, Vector3.FORWARD, 12.0, 9.0, 5.0, by))
	await _lands("Hitbox (splinters, needles)", func(by: Node3D) -> void:
		var hitbox := Hitbox3D.new()
		hitbox.collision_layer = 0
		hitbox.collision_mask = 0xFFFF
		hitbox.owner_entity = by
		_host.add_child(hitbox)
		_late_hit(hitbox, hurtbox))
	var gone := Node3D.new()
	gone.free()
	_check(HitData.new().duplicate_for_delivery(Vector3.BACK, gone, Vector3.ZERO).source == null, "A copied hit has no source either")
	print("ORPHANS: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _lands(what: String, throw: Callable) -> void:
	for child in _host.get_children():
		if not child is CharacterBody3D:
			child.queue_free()
	await physics_frame
	await physics_frame
	_hits.clear()
	var thrower := Node3D.new()
	_host.add_child(thrower)
	throw.call(thrower)
	await physics_frame
	thrower.free()
	for i in 45:
		await physics_frame
	_check(not _hits.is_empty() and _hits[0].source == null, "%s hits without its thrower" % what)


func _late_hit(hitbox: Hitbox3D, hurtbox: Hurtbox3D) -> void:
	for i in 10:
		await physics_frame
	hitbox._current_hit_data = HitData.create(5.0)
	hitbox._try_hit_area(hurtbox)


func _count(type: StringName) -> int:
	return _host.get_children().filter(func(node: Node) -> bool: return node.get_script() != null and (node.get_script() as Script).get_global_name() == type).size()
