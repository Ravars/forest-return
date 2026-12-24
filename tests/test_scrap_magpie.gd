extends SceneTree
## N13 The Scrap-Magpie: stealing, feeding, bombs, the burst when hit loaded, the stuck beak. 
## Run with --fixed-fps 60. Add `-- a` or `-- b` for one half.

const MAGPIE := "res://scenes/enemies/scrap_magpie/scrap_magpie.tscn"
const COMPACTOR := "res://scenes/enemies/compactor/compactor.tscn"
const PIT := "res://scenes/environment/floor1/crusher_pit.tscn"
const CLIPS: Array[StringName] = [&"Idle", &"Fly_Move", &"Swoop_Grab", &"Carry_Move", &"Feed_Drop", &"Bomb_Windup", &"Bomb_Toss", &"Scratch", &"Beak_Stuck", &"Beak_Free", &"Hit_React", &"Death"]

var _failures := 0
var _stage: Node3D
var _tank: PlayerTank


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, text: String) -> void:
	print("  [PASS] " if ok else "  [FAIL] ", text)
	if not ok:
		_failures += 1


func _frames(count: int) -> void:
	for _i in count:
		await physics_frame


func _open(player_at: Vector3 = Vector3.ZERO) -> void:
	_stage = Node3D.new()
	root.add_child(_stage)
	_box(Vector3(60, 1, 60), Vector3(0, -0.5, 0))
	_tank = load("res://scenes/player/tank/player_tank.tscn").instantiate()
	_tank.position = player_at
	_stage.add_child(_tank)
	await _frames(4)


func _close() -> void:
	_stage.queue_free()
	await _frames(3)


func _box(size: Vector3, at: Vector3, cover: bool = false) -> StaticBody3D:
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	col.shape = box
	body.add_child(col)
	body.position = at
	if cover:
		body.add_to_group(&"cover")
	_stage.add_child(body)
	return body


func _add(path: String, at: Vector3) -> Node3D:
	var node := (load(path) as PackedScene).instantiate() as Node3D
	node.position = at
	_stage.add_child(node)
	return node


func _bird(at: Vector3) -> ScrapMagpieEnemy:
	var bird := _add(MAGPIE, at) as ScrapMagpieEnemy
	await _frames(2)
	bird.sensor.set_target(_tank, true)
	return bird


func _pack(at: Vector3) -> CompactorEnemy:
	var compactor := _add(COMPACTOR, at) as CompactorEnemy
	compactor.process_mode = Node.PROCESS_MODE_DISABLED
	return compactor


func _state(bird: ScrapMagpieEnemy) -> StringName:
	return bird.state_machine.get_current_state_name()


func _until(bird: ScrapMagpieEnemy, state: StringName, limit: int = 400) -> bool:
	for _i in limit:
		if _state(bird) == state:
			return true
		await physics_frame
	return false


func _hit(damage: float, heavy: bool = false) -> HitData:
	return HitData.create(damage, HitData.HitStrength.HEAVY if heavy else HitData.HitStrength.LIGHT, 4.0, Vector3.BACK, _tank)


func _piles() -> Array:
	return get_nodes_in_group(CompactorScrapPile.GROUP).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())


func _run() -> void:
	var part := OS.get_cmdline_user_args()
	if part.is_empty() or "a" in part:
		await _test_steal_and_feed()
		await _test_bomb()
		await _test_burst()
	if part.is_empty() or "b" in part:
		await _test_scratch()
		await _test_cover()
		await _test_pack_rules()
		await _test_rose()
	print("SCRAP-MAGPIE: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _test_steal_and_feed() -> void:
	print("-- steals scrap, feeds a Compactor")
	await _open(Vector3(0, 0, 12))
	var bird := await _bird(Vector3(-5, 0, 0))
	_check(CLIPS.all(func(c: StringName) -> bool: return bird.anim_controller.has_clip(c)), "Has all %d clips" % CLIPS.size())
	var hungry := _pack(Vector3(5, 0, 0))
	CompactorScrapPile.drop(_stage, Vector3.ZERO)
	_check(await _until(bird, &"Swoop_Grab"), "Flies to the scrap")
	_check(_piles().size() == 1 and (_piles()[0] as CompactorScrapPile).eater == bird, "Claims it, so nobody else eats it")
	_check(await _until(bird, &"Carry_Move", 80) and bird.is_loaded and _piles().is_empty(), "Picks it up")
	_check(await _until(bird, &"Feed_Drop"), "Takes it to the Compactor")
	await _frames(50)
	_check(hungry.is_crammed and not bird.is_loaded, "The Compactor is crammed, the beak is empty")
	_check(hungry.health.max_health > hungry.stats.max_health, "It got tougher (%d HP)" % int(hungry.health.max_health))
	CompactorScrapPile.drop(_stage, bird.global_position + Vector3(2, 0, 0))
	_pack(Vector3(5, 0, 3))
	_check(await _until(bird, &"Bomb_Windup", 700), "The next load is for the player, hungry Compactors or not")
	await _close()


func _test_bomb() -> void:
	print("-- scrap bomb: hits, misses")
	await _open()
	var bird := await _bird(Vector3(0, 0, -4))
	bird.take_scrap()
	var before := _tank.health.current_health
	_check(await _until(bird, &"Bomb_Windup"), "Winds up a throw")
	_check(is_instance_valid(bird.vfx._disc), "Draws where it will land")
	_check(await _until(bird, &"Bomb_Toss", 90), "Throws")
	await _frames(30)
	_check(is_equal_approx(before - _tank.health.current_health, 14.0), "Standing still costs 14 (%.1f)" % (before - _tank.health.current_health))
	_check(_state(bird) == &"Fly_Move" and _piles().is_empty(), "After a hit it flies on and leaves no scrap")
	bird.take_scrap()
	await _until(bird, &"Bomb_Windup")
	await _frames(40)
	before = _tank.health.current_health
	var spot := _tank.global_position
	_tank.global_position += Vector3(2.5, 0, 0)
	_check(await _until(bird, &"Beak_Stuck", 120), "A miss pins its beak to the floor")
	_check(is_equal_approx(_tank.health.current_health, before), "Leaving the locked disc dodges it")
	_check(_piles().size() == 1 and (_piles()[0] as Node3D).global_position.distance_to(spot) < 0.3, "The missed scrap stays there as a pile")
	_check(is_equal_approx(bird.health.damage_multiplier, 1.35), "Stuck: takes bonus damage")
	bird.hurtbox.receive_hit(_hit(5.0))
	bird.hurtbox.receive_hit(_hit(5.0, true))
	_check(_state(bird) == &"Beak_Stuck", "Hits do not free it early")
	_check(await _until(bird, &"Fly_Move", 400) and is_equal_approx(bird.health.damage_multiplier, 1.0), "Bonus gone once it pulls free")
	await _close()


func _test_burst() -> void:
	print("-- hit while loaded")
	await _open(Vector3(0, 0, 1.2))
	for state: StringName in [&"Carry_Move", &"Bomb_Windup", &"Feed_Drop"]:
		var bird := await _bird(Vector3(0, 0, -1))
		var near := _pack(Vector3(1.5, 0, -1.5))
		var far := _pack(Vector3(8, 0, -1.5))
		await _frames(1)
		var before := _tank.health.current_health
		bird.take_scrap()
		bird.state_machine.transition_to(state, {"customer": near}, true)
		bird.hurtbox.receive_hit(_hit(6.0))
		_check(not bird.is_loaded and _state(bird) == &"Hit_React", "%s: one light hit knocks the scrap out" % state)
		_check(is_equal_approx(near.health.max_health - near.health.current_health, 26.0) or near.health.is_dead, "It bursts on a friend near by")
		_check(is_equal_approx(far.health.current_health, far.health.max_health), "Not on one far away")
		await _frames(30)
		_check(is_equal_approx(_tank.health.current_health, before) and not near.is_crammed, "The player is spared, nobody is fed")
		_check(not is_instance_valid(bird.vfx._disc), "No danger disc is left behind")
		for node in [bird, near, far]:
			node.queue_free()
		await _frames(2)
	var last := await _bird(Vector3(0, 0, -1))
	var friend := _pack(Vector3(1.5, 0, -1.5))
	await _frames(1)
	last.take_scrap()
	last.hurtbox.receive_hit(_hit(999.0))
	_check(_state(last) == &"Death" and friend.health.current_health < friend.health.max_health, "Killed while loaded, the scrap still bursts")
	await _close()


func _test_scratch() -> void:
	print("-- no scrap about")
	await _open()
	var bird := await _bird(Vector3(0, 0, -6))
	_check(await _until(bird, &"Scratch", 300), "Lands and digs")
	await _frames(20)
	_check(bird.model_root.position.y < 0.15, "It is down on the floor")
	bird.hurtbox.receive_hit(_hit(5.0))
	_check(_state(bird) == &"Hit_React" and not bird.is_loaded, "A hit chases it off empty-handed")
	_check(await _until(bird, &"Scratch", 400), "Tries again later")
	_check(await _until(bird, &"Carry_Move", 160) and bird.is_loaded, "Left alone it finds scrap")
	bird.queue_free()
	_add(PIT, Vector3(12, 0, 0))
	var other := await _bird(Vector3(12, 0, 0))
	_check(not other.ai.has_floor_to_scratch(), "Does not dig in the crusher pit")
	await _close()


func _test_cover() -> void:
	print("-- cover catches the magnet")
	await _open(Vector3(0, 0, 9))
	var bird := await _bird(Vector3(0, 0, -5))
	_box(Vector3(3, 2, 1), Vector3(0, 1, 0), true)
	bird.take_scrap()
	_check(await _until(bird, &"Beak_Stuck", 300), "Loaded, it flies straight into the dumpster")
	_check(bird.is_loaded, "It keeps the scrap, so hitting it now still pays")
	_check(await _until(bird, &"Bomb_Windup", 700), "Afterwards it steers around")
	bird.empty_beak()
	bird.state_machine.transition_to(&"Fly_Move", {}, true)
	bird.global_position = Vector3(0, 0, -5)
	CompactorScrapPile.drop(_stage, Vector3(0, 0, 4))
	var stuck := false
	for _i in 300:
		stuck = stuck or _state(bird) == &"Beak_Stuck"
		if bird.is_loaded:
			break
		await physics_frame
	_check(bird.is_loaded and not stuck, "With a clear beak it goes around")
	await _close()


func _test_pack_rules() -> void:
	print("-- several birds, full packs")
	await _open(Vector3(0, 0, 3))
	var a := await _bird(Vector3(-3, 0, -2))
	var b := await _bird(Vector3(3, 0, -2))
	a.take_scrap()
	b.take_scrap()
	var together := false
	for _i in 200:
		together = together or (_state(a) == &"Bomb_Windup" and _state(b) == &"Bomb_Windup")
		await physics_frame
	_check(not together, "Two birds never wind up together")
	a.queue_free()
	b.queue_free()
	for i in 3:
		var fat := _pack(Vector3(-4 + i * 2, 0, -8))
		await _frames(1)
		if i < 2:
			fat.cram()
	var c := await _bird(Vector3(0, 0, -5))
	_check(c.ai.find_customer() == null, "Two crammed Compactors are enough")
	await _close()


func _test_rose() -> void:
	print("-- the Briar Rose")
	_stage = Node3D.new()
	root.add_child(_stage)
	_box(Vector3(60, 1, 60), Vector3(0, -0.5, 0))
	_tank = load("res://scenes/player/rose/player_rose.tscn").instantiate()
	_stage.add_child(_tank)
	await _frames(6)
	var bird := await _bird(Vector3(0, 0, -1.3))
	bird.take_scrap()
	bird.set_physics_process(false)
	_tank.movement.snap_face_direction(Vector3.FORWARD)
	_tank.state_machine.transition_to(&"Combo_Attack", {"combo_index": 0}, true)
	await _frames(40)
	_check(not bird.is_loaded, "Her first quick stab reaches it and knocks the scrap out")
	await _close()
