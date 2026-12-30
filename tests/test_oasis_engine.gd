extends SceneTree
## Headless checks for B4 — The Oasis Engine. Run one part: -- setup|leaves|drill|storm|rain|ending|fight

const SCENE := "res://scenes/rooms/floor4_boss_fight.tscn"
const PARTS: Array[String] = ["setup", "leaves", "drill", "storm", "rain", "ending", "fight"]

var _failures: int = 0
var arena: OasisEngineArenaController
var boss: OasisEngineBoss
var player: PlayerBase


func _init() -> void:
	_run.call_deferred()


func _check(cond: bool, msg: String) -> void:
	print("  [PASS] " if cond else "  [FAIL] ", msg)
	if not cond:
		_failures += 1


func _step(frames: int) -> void:
	for i in frames:
		await physics_frame


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var part: String = args[0] if not args.is_empty() else "all"
	for name: String in PARTS:
		if part == "all" or part == name:
			print("--- ", name)
			await _open(name == "setup")
			await call("_part_" + name)
			arena.queue_free()
			await _step(4)
	print("=== OASIS ENGINE: %s ===" % ("%d FAILURES" % _failures if _failures > 0 else "ALL PASSED"))
	quit(1 if _failures > 0 else 0)


func _open(intro: bool) -> void:
	arena = (load(SCENE) as PackedScene).instantiate()
	arena.auto_change_scene_on_exit = false
	arena.play_intro = intro
	root.add_child(arena)
	await _step(6)
	boss = arena.boss
	player = arena.player as PlayerBase
	player.health.max_health = 99999.0
	player.health.current_health = 99999.0
	boss.noon.held = true
	_hush()


## Keeps the AI from choosing attacks while a part drives the boss itself.
func _hush() -> void:
	boss._state_delay_remaining = 999.0


func _go(state: StringName) -> void:
	boss.state_machine.transition_to(state, {}, true)


func _state() -> StringName:
	return boss.state_machine.get_current_state_name()


func _put(at: Vector3) -> void:
	player.global_position = Vector3(at.x, 0.1, at.z)
	player.velocity = Vector3.ZERO
	await _step(2)


## Holds the player at `at` and returns the life lost over `frames`.
func _lost(frames: int, at: Vector3 = Vector3.INF) -> float:
	var before := player.health.current_health
	for i in frames:
		if at != Vector3.INF:
			player.global_position = Vector3(at.x, player.global_position.y, at.z)
		await physics_frame
	return before - player.health.current_health


func _hit(damage: float) -> float:
	var before := boss.health.current_health
	boss.hurtbox.receive_hit(HitData.create(damage, HitData.HitStrength.MID, 0.0, Vector3.ZERO, player, 0.0))
	return before - boss.health.current_health


func _until(done: Callable, frames: int) -> bool:
	for i in frames:
		if done.call():
			return true
		await physics_frame
	return done.call()


func _part_setup() -> void:
	_check(_state() == &"Intro_Awaken" and boss.hurtbox.invulnerable, "It wakes up untouchable")
	_check(boss.noon != null, "It knows the room's Noon")
	_check(boss.health.max_health == 2600.0, "2600 health")
	var hud := (arena.get_node("GameUI") as GameUIController).hud
	_check((hud._boss_container as Control).visible and hud._boss_name_label.text == "The Oasis Engine", "The boss bar shows it")
	_check(get_nodes_in_group(ShadeCover.GROUP).size() == 4, "Four towers give shade")
	for cover: ShadeCover in get_nodes_in_group(ShadeCover.GROUP):
		_check(not cover.breakable and cover.global_position.length() - cover.radius > boss.boss_data.leaf_reach, "A tower stands out of the leaves' reach")
	for turn in boss.noon.shade_directions:
		var inside := 0
		for cover: ShadeCover in get_nodes_in_group(ShadeCover.GROUP):
			var spot := cover.global_position + turn.normalized() * 3.0
			var on_sand := false
			for cell in boss.noon.cells:
				on_sand = on_sand or (absf(spot.x - cell.x) <= 2.0 and absf(spot.z - cell.y) <= 2.0)
			inside += int(on_sand and cover.shades(spot, turn.normalized()))
		_check(inside >= 2, "Two or more shades to stand in, sun towards %s" % turn)
	for clip: String in ["Idle", "Intro_Awaken", "Sweep_Windup_L", "Sweep_Windup_R", "Sweep_L", "Sweep_R", "Slam_Windup_L", "Slam_Windup_R", "Slam_L", "Slam_R", "Leaf_Stuck_L", "Leaf_Stuck_R", "Drill_Down", "Drill_Loop", "Drill_Stuck", "Drill_Up", "Spout", "Dive", "Emerge", "Vent_Loop", "Stagger_Fall", "Stagger_Loop", "Stagger_Rise", "Storm_Call", "Tank_Crack", "Death_Liberation"]:
		if not boss.anim_controller.has_clip(clip):
			_check(false, "Clip %s" % clip)
	_check(not arena.exit_door.is_unlocked, "The way out is shut")
	await _step(200)
	_check(_state() == &"Idle" and not boss.hurtbox.invulnerable, "Then the fight is on")


func _part_leaves() -> void:
	var data := boss.boss_data
	boss.rotation.y = PI
	await _put(Vector3(0, 0, 6))
	_go(&"Leaf_Sweep")
	_check(await _lost(int(data.sweep_windup[0] * 60.0) - 6, Vector3(0, 0, 6)) == 0.0, "The sweep gives its warning time")
	_check(is_equal_approx(await _lost(70, Vector3(0, 0, 6)), player.damage_taken_from(data.sweep_damage)), "The sweep hits once")
	_go(&"Leaf_Sweep")
	await _step(2)
	_check(await _lost(130, Vector3(0, 0, data.leaf_reach + 0.9)) == 0.0, "Out of reach is safe")
	_go(&"Idle")
	await _put(Vector3(0, 0, 6))
	_go(&"Leaf_Sweep")
	await _step(2)
	_check(await _lost(130, Vector3(0, 0, -5)) == 0.0, "Behind it is safe")
	# What is seen is what hits: the leaf's tip has to be where the hit is worked out.
	await _put(Vector3(0, 0, 11))
	_go(&"Idle")
	await _step(30)
	_go(&"Leaf_Sweep")
	var skeleton := boss.model_root.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var sweep := boss.state_machine.current_state as OasisLeafSweepState
	await _step(int(data.sweep_windup[0] * 60.0) + 1)
	var worst := 0.0
	for i in 38:
		await physics_frame
		await process_frame
		var tip := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("Leaf%s4" % ("L" if sweep._side > 0.0 else "R"))).origin - boss.global_position
		tip.y = 0.0
		var drawn := sweep._forward.signed_angle_to(tip.normalized(), Vector3.UP)
		var struck := sweep._angle(clampf(sweep._step_time / data.sweep_time[0], 0.0, 1.0))
		if i > 4 and i < 34:
			worst = maxf(worst, absf(rad_to_deg(angle_difference(drawn, struck))))
	_check(worst < 10.0, "The model's leaf and the hit agree (worst %.1f degrees)" % worst)
	_go(&"Idle")
	await _put(Vector3(0, 0, 6))
	_go(&"Leaf_Slam")
	await _step(4)
	_check(boss.vfx._warnings.any(func(w: Variant) -> bool: return is_instance_valid(w)), "The slam shows its lane")
	_check(is_equal_approx(await _lost(100, Vector3(0, 0, 6)), player.damage_taken_from(data.slam_damage)), "The slam hits its lane")
	_go(&"Leaf_Slam")
	await _step(2)
	_check(await _lost(100, Vector3(3.2, 0, 6)) == 0.0, "Beside the lane is safe")
	_go(&"Idle")
	boss.ai.add_poise(9999.0)
	_check(_state() == &"Stagger" and is_equal_approx(boss.health.damage_multiplier, 1.5), "Enough poise damage topples it")
	_go(&"Idle")
	boss.ai.add_poise(9999.0)
	_check(_state() == &"Idle", "But not twice in a row")
	await _put(Vector3(0, 0, 4))
	boss.noon.held = true
	boss._state_delay_remaining = 0.0
	_check(boss.ai.choose_next_attack() == &"Piston_Slam" and boss.guard.is_up(), "It guards and makes room instead")
	_hush()


func _part_drill() -> void:
	var data := boss.boss_data
	await _put(Vector3(0, 0, 10))
	_go(&"Drill_Slam")
	_check(is_equal_approx(await _lost(int((0.7 + data.drill_track_time[0] + data.drill_lock_time) * 60.0) + 8, Vector3(0, 0, 10)), player.damage_taken_from(data.drill_damage)), "The drill finds whoever stands still")
	_check(is_equal_approx(boss.health.damage_multiplier, data.opening_damage_multiplier), "Then it is stuck and takes more damage")
	_check(boss.vfx._drill.visible, "The drill stands in the sand")
	await _step(int(data.drill_stuck_time * 60.0) + 2)
	_check(is_equal_approx(boss.health.damage_multiplier, 1.0) and not boss.vfx._drill.visible, "Two seconds later it pulls free")
	await _until(func() -> bool: return _state() == &"Idle", 90)
	await _put(Vector3(0, 0, 10))
	_go(&"Drill_Slam")
	await _step(int((0.7 + data.drill_track_time[0]) * 60.0) + 4)
	_check(await _lost(70, Vector3(5.0, 0, 10)) == 0.0, "Leaving once the mark holds still is enough")
	# Noon belongs to the player.
	boss.noon.held = false
	boss.noon.call_noon()
	boss._state_delay_remaining = 0.0
	_go(&"Idle")
	_check(boss.ai.choose_next_attack() == &"", "It starts nothing while Noon burns")
	_check(boss.vfx._meshes[&"Oasis_Body"].cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "Its shadow does not pass for shade")


func _part_storm() -> void:
	var data := boss.boss_data
	boss.noon.held = false
	boss.noon.call_noon()
	await _put(Vector3(6, 0, 3))
	boss.health.apply_damage(HitData.create(boss.health.max_health * 0.36, HitData.HitStrength.MID, 0.0, Vector3.ZERO, player))
	_check(boss.current_phase == 2 and _state() == &"Storm_Call", "65% brings the storm")
	await _step(3)
	_check(boss.noon.held and boss.noon.phase == NoonCycle.Phase.CALM, "The storm hides the sun, a Noon under way ends")
	_check(await _until(func() -> bool: return _state() == &"Idle", 300), "Then it fights on, above the ground")
	_hush()
	_check(boss.vfx.weather.is_storming() and boss.model_root.visible and boss.collision_layer == 4, "In the storm, but in plain sight")
	var weights := boss.ai.get_attack_weights(6.0)
	_check(weights.has(&"Steam_Jets"), "Its new attack comes first")

	_go(&"Steam_Jets")
	var jets := boss.state_machine.current_state as OasisSteamJetsState
	_check(await _lost(int(data.jet_warning * 60.0) - 4) == 0.0, "The jets give their warning time")
	await _step(10)
	_check(jets.is_firing() and boss.vfx._jets.size() == data.jet_count[1], "Three jets stand out from it")
	var out := jets.get_directions()[0] * 7.0
	_check(is_equal_approx(await _lost(4, out), player.damage_taken_from(data.jet_damage)), "Standing in one scalds once")
	var between := 0.0
	for i in 120:
		var gap := jets.get_directions()[0].rotated(Vector3.UP, PI / 3.0) * 7.0
		between += await _lost(1, gap)
	_check(between == 0.0, "Walking along between two of them is safe")
	await _until(func() -> bool: return _state() == &"Idle", 240)
	_check(boss.vfx._jets.is_empty(), "Then the valves close")

	_hush()
	_go(&"Piston_Slam")
	_check(await _lost(int(data.piston_windup[1] * 60.0) - 4, Vector3(0, 0, 4)) == 0.0, "The piston gives its warning time")
	_check(await _lost(12, Vector3(0, 0, 4)) >= player.damage_taken_from(data.piston_damage), "It throws back whoever is close")
	await _until(func() -> bool: return _state() == &"Idle", 200)

	boss.ai.string_remaining = 0
	boss._state_delay_remaining = 0.0
	_check(boss.ai.choose_next_attack() == &"Overheat", "After a few attacks its pressure is spent")
	_go(&"Overheat")
	await _step(60)
	_check(not boss.vfx.weather.is_storming(), "The storm clears")
	_check(is_equal_approx(_hit(10.0), 10.0 * data.opening_damage_multiplier), "In the open it takes more")
	await _step(int(data.storm_clear_time * 60.0) - 70)
	_check(_state() == &"Overheat", "For six seconds")
	_hush()
	await _step(20)
	_check(_state() == &"Idle" and is_equal_approx(boss.health.damage_multiplier, 1.0), "Then it goes on")
	boss.health.apply_damage(HitData.create(boss.health.max_health * 0.40, HitData.HitStrength.MID, 0.0, Vector3.ZERO, player))
	_check(boss.current_phase == 3 and _state() == &"Rain_Break", "30% ends the storm")


func _part_rain() -> void:
	var data := boss.boss_data
	await _put(Vector3(0, 0, 11))
	boss.health.apply_damage(HitData.create(boss.health.max_health * 0.72, HitData.HitStrength.MID, 0.0, Vector3.ZERO, player))
	_check(boss.current_phase == 3 and _state() == &"Rain_Break", "One huge blow skips the storm")
	await _until(func() -> bool: return _state() == &"Idle", 300)
	_hush()
	_check(boss.is_raining and boss.vfx.weather.is_raining and boss.noon.held, "It rains, and Noon is over for good")
	_check(is_equal_approx(player.movement.get_effective_slow_multiplier(), 0.75), "The mud slows by a quarter")
	_check(not boss.vfx._meshes[&"Oasis_Water"].visible and boss.vfx._meshes[&"Oasis_TankBroken"].visible, "The tanks are broken")
	_go(&"Leaf_Sweep")
	_check(await _until(func() -> bool: return _state() == &"Leaf_Stuck", 400), "The double sweep ends with a leaf in the mud")
	await _step(2)
	_check(not boss._shapes[&"Leaf"].disabled and not boss._shapes[&"Body"].disabled, "The leaf can be hit too")
	var skeleton := boss.model_root.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var side := "L" if String(boss.anim_controller.get_current_logical_name()).ends_with("L") else "R"
	await _step(12)
	var tip := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("Leaf%s4" % side)).origin
	var local := boss._shapes[&"Leaf"].global_transform.affine_inverse() * tip
	_check(absf(local.x) < 1.3 and absf(local.z) < 3.4, "And its hit area lies on the leaf (%.1f, %.1f)" % [local.x, local.z])
	await _step(int(data.leaf_stuck_time * 60.0))
	_check(_state() == &"Idle" and boss._shapes[&"Leaf"].disabled, "It pulls free after 2.2 s")
	_hush()
	_go(&"Spout")
	_check(await _lost(180, Vector3(0, 0, 11)) >= player.damage_taken_from(data.drop_damage), "Drops fall on whoever stays")
	_hush()
	await _put(Vector3(0, 0, 10))
	_go(&"Drill_Slam")
	_check(await _lost(260, Vector3(0, 0, 10)) >= player.damage_taken_from(data.drill_damage) * 2.0, "The drill strikes twice")


func _part_ending() -> void:
	var done := [0, 0]
	arena.boss_fight_completed.connect(func(_b: OasisEngineBoss) -> void: done[0] += 1)
	arena.exit_entered.connect(func() -> void: done[1] += 1)
	boss.health.apply_damage(HitData.create(boss.health.max_health * 0.72, HitData.HitStrength.MID, 0.0, Vector3.ZERO, player))
	await _until(func() -> bool: return boss.is_raining, 300)
	boss.hurtbox.invulnerable = false
	_hit(99999.0)
	_check(boss.health.is_dead and _state() == &"Death_Liberation", "It can be beaten")
	await _step(2)
	_check(is_equal_approx(player.movement.get_effective_slow_multiplier(), 1.0), "The mud lets go")
	await _step(270)
	_check(done[0] == 1 and arena.is_exit_open, "The plant is free and the way home opens")
	_check(boss.vfx._meshes[&"Oasis_Bloom"].visible and boss.vfx.weather.has_node(^"Flowers"), "The desert blooms")
	_check(await _until(func() -> bool: return arena.exit_door.is_unlocked and (arena.boss_room as FloorRoomBase).is_gate_open(&"ExitDoor_Return"), 300), "The gate is up")
	await _put(arena.exit_door.global_position)
	await _step(40)
	arena.exit_door.interact(player)
	_check(done[1] == 1, "Interacting with it goes home")


## The boss fights by itself against a player who keeps moving: nothing may get stuck in any phase.
func _part_fight() -> void:
	boss.noon.held = false
	boss._state_delay_remaining = 0.0
	var seen: Dictionary = {}
	var longest: Dictionary = {}
	var state := &""
	var since := 0
	for i in 60 * 110:
		var angle := i * 0.012
		player.global_position = Vector3(sin(angle) * 7.0, player.global_position.y, cos(angle) * 7.0)
		await physics_frame
		if _state() != state:
			state = _state()
			since = i
		seen[state] = true
		longest[state] = maxi(longest.get(state, 0), i - since)
		if i % 20 == 0 and not boss.hurtbox.invulnerable:
			_hit(12.0)
		if boss.health.is_dead:
			break
	print("  states: ", seen.keys(), " phase ", boss.current_phase, " health ", boss.health.current_health)
	for needed: StringName in [&"Leaf_Sweep", &"Leaf_Slam", &"Drill_Slam", &"Steam_Jets", &"Piston_Slam", &"Overheat"]:
		_check(seen.has(needed), "Used %s" % needed)
	for key: StringName in longest:
		_check(longest[key] < 60 * 12, "%s never hangs (%.1f s at most)" % [key, longest[key] / 60.0])
