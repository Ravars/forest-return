extends SceneTree
## The Mother Tree's rings and the grove: what they cost, when they open, that each side really does what its card says
## with every form, that it is saved, and how rare trees bring new powers into the pool.

const ARENA := preload("res://scenes/test/power_test_arena.tscn")
const HUB := "res://scenes/rooms/base_level.tscn"
const RUN := preload("res://scenes/rooms/floor1_run.tscn")
const SAVE := "user://test_rings.cfg"
const STORY_SAVE := "user://test_rings_story.cfg"
const MIN_CHECKS := 60

var _failures: int = 0
var _checks: int = 0


func _init() -> void:
	_run_tests.call_deferred()


func _check(ok: bool, what: String) -> void:
	_checks += 1
	print("  [PASS] " if ok else "  [FAIL] ", what)
	if not ok:
		_failures += 1


func _wait(seconds: float, done: Callable = Callable()) -> bool:
	var passed := 0.0
	while passed < seconds:
		await physics_frame
		passed += root.get_physics_process_delta_time()
		if done.is_valid() and done.call():
			return true
	return false


func _clean() -> void:
	for file: String in [SAVE, STORY_SAVE]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)


func _run_tests() -> void:
	seed(5)
	HubGarden.path = SAVE
	StoryState.path = STORY_SAVE
	_clean()
	HubGarden.load_save()
	StoryState.load_save()
	_test_rules()
	_test_grove()
	for form in PlayerForms.ORDER:
		await _test_moves(form)
	await _test_hub()
	await _test_cards()
	await _test_run()
	_clean()
	_check(_checks >= MIN_CHECKS, "Every part of the test ran (%d checks)" % _checks)
	print("=== %s ===" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _test_rules() -> void:
	print("--- Rules")
	_check(TreeRings.health(0) == 0.0 and not TreeRings.is_worn(0, TreeRings.THICK_BARK), "A new game has no rings")
	HubGarden.seeds = 3
	_check(not TreeRings.choose(&"bark", 0, 0) and HubGarden.seeds == 3, "No ring on credit")
	HubGarden.seeds = 30
	_check(TreeRings.choose(&"bark", 0, 1) and HubGarden.seeds == 26, "The first ring costs 4 seeds")
	_check(TreeRings.is_worn(0, TreeRings.MORNING_DEW) and TreeRings.is_worn(1, TreeRings.MORNING_DEW), "Both players start on the side it was grown for")
	_check(TreeRings.choose(&"bark", 1, 0) and HubGarden.seeds == 26, "Turning it is free")
	_check(TreeRings.is_worn(0, TreeRings.MORNING_DEW) and TreeRings.is_worn(1, TreeRings.THICK_BARK), "Each player wears their own side")
	_check(not TreeRings.is_worn(1, TreeRings.MORNING_DEW), "Only one side at a time")
	_check(not TreeRings.choose(&"step", 0, 0) and HubGarden.seeds == 26, "The next ring waits until she has leaves")
	HubGarden.load_save()
	_check(HubGarden.seeds == 26 and TreeRings.is_worn(0, TreeRings.MORNING_DEW) and TreeRings.is_worn(1, TreeRings.THICK_BARK), "Rings are saved")
	var old := ConfigFile.new()
	old.set_value("garden", "seeds", 7)
	old.save(SAVE)
	HubGarden.load_save()
	_check(HubGarden.seeds == 7 and not TreeRings.is_grown(&"bark"), "A garden saved before the rings still loads")
	HubGarden.reset()


func _test_grove() -> void:
	print("--- Grove")
	var beds := {&"a": HubBed.Kind.WILLOW, &"b": HubBed.Kind.WILLOW, &"c": HubBed.Kind.MAPLE, &"d": HubBed.Kind.BLOSSOM}
	for bed: StringName in beds:
		HubGarden.note_kind(bed, beds[bed])
		HubGarden.plant(bed, 0)
	HubGarden.grow_all(2)
	StoryState.record(StoryState.RAT_GARDENER_RESCUED)
	_check(Grove.health() == 0.0, "Young trees give nothing yet")
	HubGarden.grow_all(1)
	_check(Grove.health() == 4.0 and is_equal_approx(Grove.healing(), 0.02) and is_equal_approx(Grove.level_2_chance(), 0.01), "Grown trees help, each after its kind")
	HubGarden.load_save()
	_check(Grove.health() == 4.0, "The kinds are saved, so a run knows them without the hub")
	StoryState.set_count(StoryState.RAT_GARDENER_RESCUED, 0)
	_check(Grove.health() == 0.0 and Grove.healing() == 0.0, "Without the Gardener nobody tends them")
	var new_powers := PowerCatalog.all().filter(func(p: PowerData) -> bool: return p.needs_tree != &"")
	_check(new_powers.size() == 6, "Six powers wait for a rare tree")
	# Everything they build on is owned, so only the tree can be missing.
	for id: StringName in [&"grasping_blows", &"tar_touch", &"sap_harvest"]:
		RunPowers.set_level(0, id, 1)
	_check(new_powers.all(func(p: PowerData) -> bool: return not RunPowers.can_offer(0, p, PlayerForms.ROSE)), "None is offered before")
	_check(not HubGarden.plant_rare(Grove.HONEY_FIG), "A tree needs its seed")
	_check(HubGarden.find_rare_seed(Grove.HONEY_FIG) and not HubGarden.find_rare_seed(Grove.HONEY_FIG), "A rare seed is found once")
	_check(not RunPowers.can_offer(0, PowerCatalog.find(&"overflow"), PlayerForms.ROSE), "The seed alone changes nothing")
	_check(HubGarden.plant_rare(Grove.HONEY_FIG) and RunPowers.can_offer(0, PowerCatalog.find(&"overflow"), PlayerForms.ROSE), "The planted tree opens its powers")
	_check(not RunPowers.can_offer(0, PowerCatalog.find(&"undertow"), PlayerForms.ROSE), "The powers of the other trees stay closed")
	HubGarden.load_save()
	_check(HubGarden.has_rare_tree(Grove.HONEY_FIG), "Rare trees are saved")
	HubGarden.set_fruit(0, Grove.HONEY_FIG)
	_check(Grove.carried(0) == &"", "A tree without fruit gives none")
	HubGarden.set_rare(Grove.HONEY_FIG, HubGarden.YOUNG_AGE)
	HubGarden.load_save()
	_check(Grove.carried(0) == Grove.HONEY_FIG, "The fruit a player carries is saved")
	RunPowers.clear_all()
	var from_tree := func(offer: Dictionary) -> bool: return (offer["power"] as PowerData).needs_tree == Grove.HONEY_FIG
	var always := true
	for form in PlayerForms.ORDER:
		for i in 40:
			var offers := RunPowers.roll_offers(0, form, &"thorn")
			if not offers.any(from_tree):
				print("    ", form, offers.map(func(o: Dictionary) -> StringName: return (o["power"] as PowerData).id))
			always = always and offers.size() == RunPowers.OFFER_COUNT and offers.any(from_tree) and offers.filter(func(o: Dictionary) -> bool: return offers.count(o) > 1).is_empty()
	_check(always, # A wrong draw says itself what it was.
		 "With its fruit the first choice always has one of its powers, and still three cards")
	RunPowers.set_level(0, PowerCatalog.all()[0].id, 1)
	_check(not Grove.is_fruit_fresh(0), "The fruit is used up once a power was taken")
	RunPowers.clear_all()
	HubGarden.set_fruit(0, &"")
	for tree in Grove.RARE:
		for id: StringName in Grove.INFO[tree]["powers"]:
			var power := PowerCatalog.find(id)
			if power == null or power.needs_tree != tree:
				_check(false, "%s belongs to %s" % [id, tree])
	HubGarden.reset()
	RunPowers.clear_all()


func _open(form: StringName) -> PlayerBase:
	PlayerForms.select(0, form)
	RunPowers.clear_all()
	var arena := ARENA.instantiate()
	root.add_child(arena)
	current_scene = arena
	await _wait(0.2)
	root.get_node(^"DevBoot").console.close_console()
	return CoopPlayerSpawner.find_player_by_index(arena, 0)


func _close() -> void:
	HubGarden.reset()
	RunPowers.clear_all()
	current_scene.queue_free()
	current_scene = null
	await _wait(0.1)


func _dummy(player: PlayerBase, distance: float) -> EnemyBase:
	var enemy := PowerTryout.DUMMY_SCENE.instantiate() as EnemyBase
	enemy.stats = enemy.stats.duplicate()
	enemy.stats.move_speed = 0.0
	enemy.stats.knockback_resistance = 1.0
	enemy.position = player.global_position + player.movement.get_forward() * distance
	player.get_parent().add_child(enemy)
	enemy.health.initialize(5000.0)
	enemy.start_state_delay(99.0)
	return enemy


func _put_on(ring: StringName, side: int) -> void:
	HubGarden.set_ring(ring, side)
	RunPowers.revision += 1
	await _wait(0.05)


func _test_moves(form: StringName) -> void:
	print("--- ", form)
	var player := await _open(form)
	var health := player.health.max_health
	player.health.current_health = health - 30.0
	await _put_on(&"bark", 0)
	_check(player.health.max_health == health + 15.0 and player.health.current_health == health - 15.0, "Thick Bark adds 15 health at once")
	await _put_on(&"bark", 1)
	_check(player.health.max_health == health, "Turning it takes them back")
	player.health.current_health = health - 30.0
	PlayerPowers.of(player).on_room_cleared()
	_check(player.health.current_health == health - 25.0, "Morning Dew heals 5 when a room is cleared")

	var dashes := player.get_dash_pips().y if form == PlayerForms.ROSE else 1
	await _put_on(&"step", 0)
	_check(player.get_dash_pips() == Vector2i(dashes + 1, dashes + 1), "Second Step shows one dash more")
	for i in dashes + 1:
		if not player.can_dash():
			_check(false, "Dash %d is ready" % (i + 1))
		player.start_dash_cooldown()
	_check(not player.can_dash() and player.get_dash_pips().x == 0, "Then the dashes are used up")
	await _wait(player.stats.dash_cooldown + 0.1)
	_check(player.get_dash_pips().x == 1, "They come back one at a time")
	await _wait(player.stats.dash_cooldown * (dashes + 0.2))
	_check(player.get_dash_pips().x == dashes + 1, "And all of them do")
	await _put_on(&"step", 1)
	_check(player.get_dash_pips().y == (dashes if form == PlayerForms.ROSE else 3), "The other side has the usual dashes")
	var enemy := _dummy(player, 2.0)
	await _wait(0.1)
	var hits := []
	enemy.hurtbox.hit_received.connect(func(hit: HitData) -> void: hits.append(hit))
	player.state_machine.transition_to(&"Dash_RootStep", {}, true)
	await _wait(0.6)
	_check(hits.size() == 1 and is_equal_approx(hits[0].damage, TreeRings.RAM_DAMAGE), "Ramming Step hits once per dash (%d)" % hits.size())
	enemy.queue_free()

	player.start_special_cooldown()
	var usual := player.get_special_cooldown_remaining()
	await _put_on(&"core", 0)
	player.start_special_cooldown()
	_check(is_equal_approx(player.get_special_cooldown_remaining(), usual * 0.8), "Quick Sap shortens the special's wait")
	await _put_on(&"core", 1)
	_check(is_equal_approx(player.damage_bonus(), 1.0), "Rich Sap leaves other attacks alone")
	player.global_position = Vector3(0.0, 0.1, 0.0)
	var struck := _dummy(player, 1.8)
	await _wait(0.1)
	var damage := {"plain": 0.0, "rich": 0.0}
	for which: String in damage:
		HubGarden.set_ring(&"core", 1 if which == "rich" else 0)
		player.take_joints() if player is PlayerStalker else null
		var mark := RoseBudMark.find(struck)
		if mark != null:
			mark.consume()
		player.global_position = Vector3(0.0, 0.1, 0.0)
		player.movement.snap_face_direction(struck.global_position - player.global_position)
		var before := struck.health.current_health
		player.state_machine.transition_to(&"Special_RootSlam", {}, true)
		await _wait(0.2, func() -> bool: return player.state_machine.get_current_state_name() == &"Special_RootSlam")
		await _wait(3.0, func() -> bool: return player.state_machine.get_current_state_name() != &"Special_RootSlam")
		damage[which] = before - struck.health.current_health
		await _wait(0.2)
	_check(damage["rich"] > damage["plain"] * 1.2, "Rich Sap makes the special stronger (%.0f, was %.0f)" % [damage["rich"], damage["plain"]])
	struck.queue_free()
	await _put_on(&"core", -1)

	await _put_on(&"scar", 0)
	player.health.current_health = player.health.max_health * 0.5
	_check(is_equal_approx(player.damage_bonus(), 1.0), "Bare Thorns waits at half health")
	player.health.current_health = player.health.max_health * 0.3
	_check(is_equal_approx(player.damage_bonus(), 1.3), "And adds 30% below a third")
	await _put_on(&"scar", 1)
	player.health.current_health = player.health.max_health
	var lost: Array[float] = []
	for i in 2:
		var before := player.health.current_health
		player._mercy_remaining = 0.0
		player.hurtbox.invulnerable = false
		player.hurtbox.receive_hit(HitData.create(20.0, HitData.HitStrength.MID, 0.0, Vector3.FORWARD, null))
		lost.append(before - player.health.current_health)
		await _wait(0.7)
	_check(lost[0] > 0.0 and is_equal_approx(lost[0] * 2.0, lost[1]), "Hard Shell halves only the first hit (%.0f, then %.0f)" % [lost[0], lost[1]])
	await _close()


func _test_hub() -> void:
	print("--- Hub")
	HubGarden.seeds = 10
	HubGarden.find_rare_seed(Grove.TAR_CYPRESS)
	PlayerForms.select(0, PlayerForms.TANK)
	var hub := (load(HUB) as PackedScene).instantiate()
	root.add_child(hub)
	current_scene = hub
	await _wait(0.3)
	var life := hub.get_node(^"HubLife") as HubLife
	var player := CoopPlayerSpawner.find_player_by_index(hub, 0)
	_check(life.ring_spot != null and life.ring_spot.is_inside_tree(), "The rings lie before the Mother Tree")
	player.global_position = life.ring_spot.global_position + Vector3(0.0, 0.2, 0.5)
	await _wait(0.4)
	_check(player.input_controller.interact_ready, "Standing there, interact opens them")
	player.input_controller.interact_pressed.emit()
	await process_frame
	var screen := life.ring_spot.screen
	_check(screen != null and screen.visible and paused, "The screen opens and the game waits")
	screen._guard = 0.0
	var health := player.health.max_health
	screen._sides[0].pressed.emit()
	await process_frame
	_check(TreeRings.is_worn(0, TreeRings.THICK_BARK) and HubGarden.seeds == 6, "Pressing a side grows the ring")
	screen._sides[2].pressed.emit()
	await process_frame
	_check(not TreeRings.is_grown(&"step") and HubGarden.seeds == 6, "A ring that is not open cannot be grown")
	screen._leave()
	await process_frame
	await process_frame
	_check(not screen.visible and not paused, "Leaving goes on with the game")
	await _wait(0.2)
	_check(player.health.max_health == health + 15.0, "The ring works straight away")
	# Nothing may stand in a rare bed, and each must be out of the way of everything else.
	for bed in life.rare_beds:
		for other: Node3D in [hub.find_child("SubterraneanExit", true, false), hub.find_child("roots_1", true, false), hub.find_child("roots_2", true, false), hub.find_child("FormPedestal_Sprout", true, false)]:
			if other.global_position.distance_to(bed.global_position) < 2.6:
				_check(false, "%s stands clear of %s" % [bed.name, other.name])
		var query := PhysicsShapeQueryParameters3D.new()
		var ball := SphereShape3D.new()
		ball.radius = 0.42
		query.shape = ball
		query.collision_mask = 1
		query.exclude = [bed.get_rid()]
		query.transform.origin = bed.global_position + Vector3.UP * 0.7
		if not (hub as Node3D).get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
			_check(false, "%s is on free ground" % bed.name)
	var cypress := life.rare_beds[2]
	_check(cypress._spot.open and not life.rare_beds[0]._spot.open, "Only the bed whose seed is home can be planted")
	player.global_position = cypress.global_position + Vector3.UP * 0.2
	await _wait(2.0)
	_check(HubGarden.rare_age(Grove.TAR_CYPRESS) == 0 and HubGarden.seeds == 6, "Standing in it plants the rare tree, for free")
	_check(not cypress._prompt.enabled, "A sapling has no fruit")
	HubGarden.grow_all(1)
	life.show_garden(true)
	player.global_position = cypress.global_position + Vector3(0.0, 0.2, 2.0)
	await _wait(0.4)
	_check(cypress._prompt.enabled and player.input_controller.interact_ready, "After one run its fruit can be picked")
	player.input_controller.interact_pressed.emit()
	_check(Grove.carried(0) == Grove.TAR_CYPRESS and Grove.carried(1) == &"", "Interact picks it, for this player only")
	_check("You carry" in cypress._line.text, "And the sign says so")
	player.input_controller.interact_pressed.emit()
	_check(Grove.carried(0) == &"", "Pressing again puts it back")
	HubGarden.grow_all(3)
	life.show_garden(true)
	await _wait(0.2)
	_check(cypress._stage == 2 and cypress.collision_layer == 1, "It grows like the others")
	current_scene = null
	hub.queue_free()
	await _wait(0.2)
	HubGarden.reset()


func _test_cards() -> void:
	print("--- Cards")
	var player := await _open(PlayerForms.TANK)
	var flow := (current_scene.get_node(^"GameUI") as GameUIController).rewards
	RunPowers.looks_used = [0, 0]
	HubGarden.set_ring(&"bud", 0)
	flow.open_reward({"id": &"thorn", "min_level": 1})
	await process_frame
	var screen := flow.screen
	_check(screen._look.visible, "Second Look adds its button")
	var first := _titles(screen)
	for i in 2:
		screen._guard = 0.0
		screen._look.pressed.emit()
		await process_frame
	var last := _titles(screen)
	_check(first.all(func(t: String) -> bool: return not t in last), "It brings cards that were not there before")
	_check(not screen._look.visible and RunPowers.looks_used[0] == 2, "Twice, then it is gone")
	screen._guard = 0.0
	screen._on_card_selected(screen._cards_container.get_child(0))
	await process_frame
	await process_frame
	await process_frame
	_check(RunPowers.get_owned(0).size() == 1 and not paused, "A card can still be taken")
	RunPowers.start_new_run()
	_check(RunPowers.looks_used[0] == 0, "A new run brings the looks back")
	HubGarden.set_ring(&"bud", 1)
	_check(TreeRings.lowest_level(0) == 2, "Early Bloom lifts the first power")
	RunPowers.set_level(0, &"thorn_step", 1)
	_check(TreeRings.lowest_level(0) == 1, "But not the second")
	_check(player != null, "The player is still there")
	await _close()


func _titles(screen: BoonLiberationScreen) -> Array:
	return screen._cards_container.get_children().filter(func(c: Node) -> bool: return (c as Control).visible).map(func(c: BoonChoiceCard) -> String: return c.boon_title)


func _test_run() -> void:
	print("--- Run")
	PlayerForms.select(0, PlayerForms.TANK)
	var run := RUN.instantiate() as RoomRunManager
	run.auto_change_scene_to_boss = false
	run.room_pool = run.room_pool.duplicate() as FloorRoomPool
	run.room_pool.hideout_door_chance = 0.0
	run.room_pool.chamber_door_chance = 0.0
	root.add_child(run)
	current_scene = run
	await _wait(0.3)
	HubGarden.set_ring(&"bark", 1)
	run.player.health.current_health = 40.0
	run.force_win_current_room()
	await _wait(0.3)
	_check(run.is_room_cleared() and run.player.health.current_health == 45.0, "Morning Dew works in a real run")
	var found: Array[StringName] = []
	run.rare_seed_found.connect(func(tree: StringName) -> void: found.append(tree))
	RunPowers.unclaimed.clear()
	run.load_chamber_room()
	await _wait(0.3)
	(run.chamber.get_node(^"Clue") as DungeonClue).look()
	_check(found == [Grove.HONEY_FIG] and HubGarden.rare_age(Grove.HONEY_FIG) == HubGarden.RARE_SEED, "The Annex holds the seed of the Honey Fig")
	run._ambush_family = &"thorn"
	run._end_ambush()
	_check(Grove.NEEDLE_PINE in found, "A won ambush gives the seed of the Needle Pine")
	run._ambush_family = &"thorn"
	run._end_ambush()
	_check(found.size() == 2, "Only the first one does")
	for code: String in ["FL-01", "FL-02"]:
		run.room_pool.floor_code = code
		RunPowers.unclaimed.clear()
		run.load_next_random_room()
		run.room_danger = RoomDanger.INFO.keys()[0]
		run.force_win_current_room()
		await _wait(0.2)
		_check((Grove.TAR_CYPRESS in found) == (code == "FL-02"), "A danger room on %s %s the Tar Cypress" % [code, "gives" if code == "FL-02" else "does not give"])
	current_scene = null
	run.queue_free()
	await _wait(0.2)
	RunPowers.unclaimed.clear()
