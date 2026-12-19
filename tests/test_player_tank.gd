extends SceneTree
## Headless integration test suite for Player Character: The Tank ("Strong Form").
## Verifies all 16 animations, 3-hit combo, Root-Step i-frames + Dash-Attack,
## Timber-Breaker armor-break vs live Scrap-Isopod & Mulch-Spitter, Seismic Root-Slam 360 AoE,
## Super Armor, and Death_Collapse.

var _failures: Array[String] = []


func _init() -> void:
	call_deferred(&"_run_tests")


func _run_tests() -> void:
	print("=== Running Player Tank Verification Suite ===")

	var arena := Node3D.new()
	root.add_child(arena)

	# Static floor
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var floor_shape := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(50, 1, 50)
	floor_shape.shape = floor_box
	floor_body.position = Vector3(0, -0.5, 0)
	floor_body.add_child(floor_shape)
	arena.add_child(floor_body)

	var tank_scene: PackedScene = load("res://scenes/player/tank/player_tank.tscn")
	_assert(tank_scene != null, "Loaded player_tank.tscn")
	var tank := tank_scene.instantiate() as PlayerTank
	_assert(tank != null, "Instantiated PlayerTank")
	arena.add_child(tank)

	await _step_physics(2)

	# 1. Verify all 16 authored Tank_* animation clips exist
	var expected_clips: Array[StringName] = [
		&"Idle_Combat",
		&"Idle_Hub",
		&"Move_Run",
		&"Dash_RootStep",
		&"DashAttack_Uppercut",
		&"Combo1_Cleave",
		&"Combo2_Reverse",
		&"Combo3_Earthshatter",
		&"Heavy_ChargeStart",
		&"Heavy_ChargeLoop",
		&"Heavy_ReleaseSlam",
		&"Special_RootSlam",
		&"Hit_Light",
		&"Hit_Heavy",
		&"Death_Collapse",
		&"Rebirth_Rise",
	]
	for clip in expected_clips:
		_assert(tank.anim_controller.has_clip(clip), "Has Tank animation clip: " + String(clip))

	# 2. Starts in Idle_Combat and transitions to Move_Run on input
	_assert_eq(tank.state_machine.get_current_state_name(), &"Idle_Combat", "Starts in Idle_Combat")
	tank.input_controller.set_simulated_move(Vector3.FORWARD)
	await _step_physics(3)
	_assert_eq(tank.state_machine.get_current_state_name(), &"Move_Run", "Transitions Idle_Combat -> Move_Run")

	# Verify AcidMossPuddle slow integration
	var slow_tag := RefCounted.new()
	tank.apply_slow(0.5, slow_tag)
	_assert(is_equal_approx(tank.movement.get_effective_slow_multiplier(), 0.5), "apply_slow reduces movement speed multiplier")
	tank.remove_slow(slow_tag)
	_assert(is_equal_approx(tank.movement.get_effective_slow_multiplier(), 1.0), "remove_slow restores full movement speed")
	tank.input_controller.set_simulated_move(Vector3.ZERO)
	await _step_physics(2)

	# 3. Root-Step Dash i-frames + DashAttack_Uppercut
	tank.input_controller.press_simulated_action(&"dash")
	tank.input_controller.release_simulated_action(&"dash")
	await _step_physics(2)
	_assert_eq(tank.state_machine.get_current_state_name(), &"Dash_RootStep", "Dash input enters Dash_RootStep")
	_assert(tank.hurtbox.invulnerable, "Dash_RootStep grants i-frames")
	var hp_before_iframe := tank.health.current_health
	tank.hurtbox.receive_hit(HitData.create(25.0, HitData.HitStrength.HEAVY, 10.0, Vector3.BACK, arena))
	_assert(is_equal_approx(tank.health.current_health, hp_before_iframe), "Incoming hit deals 0 damage during Root-Step i-frames")

	# Queue Dash-Attack during dash -> DashAttack_Uppercut
	tank.input_controller.press_simulated_action(&"attack_light")
	tank.input_controller.release_simulated_action(&"attack_light")
	await _step_physics(16)
	_assert_eq(tank.state_machine.get_current_state_name(), &"Combo_Attack", "Dash -> LMB chains into DashAttack_Uppercut (Combo_Attack)")
	_assert_eq(tank.anim_controller.get_current_logical_name(), &"DashAttack_Uppercut", "Plays DashAttack_Uppercut animation")
	await _step_physics(35)
	_assert_eq(tank.state_machine.get_current_state_name(), &"Idle_Combat", "Returns to Idle_Combat after DashAttack_Uppercut")

	# 4. Full 3-Hit Combo Chain: Combo1_Cleave -> Combo2_Reverse -> Combo3_Earthshatter
	tank.input_controller.press_simulated_action(&"attack_light")
	tank.input_controller.release_simulated_action(&"attack_light")
	await _step_physics(2)
	_assert_eq(tank.anim_controller.get_current_logical_name(), &"Combo1_Cleave", "LMB 1 starts Combo1_Cleave")

	await _step_physics(16)
	tank.input_controller.press_simulated_action(&"attack_light")
	tank.input_controller.release_simulated_action(&"attack_light")
	await _step_physics(8)
	_assert_eq(tank.anim_controller.get_current_logical_name(), &"Combo2_Reverse", "Buffered LMB 2 chains into Combo2_Reverse")

	await _step_physics(15)
	tank.input_controller.press_simulated_action(&"attack_light")
	tank.input_controller.release_simulated_action(&"attack_light")
	await _step_physics(8)
	_assert_eq(tank.anim_controller.get_current_logical_name(), &"Combo3_Earthshatter", "Buffered LMB 3 chains into Combo3_Earthshatter")
	await _step_physics(55)
	_assert_eq(tank.state_machine.get_current_state_name(), &"Idle_Combat", "Returns to Idle_Combat after Combo3_Earthshatter")

	# 5. Live Matchup Test: Charged Heavy Timber-Breaker cracks Scrap-Isopod shell & shatters Mulch-Spitter dome!
	tank.global_position = Vector3.ZERO
	tank.movement.halt_immediately()
	tank.movement.snap_face_direction(Vector3.FORWARD)

	var isopod := (load("res://scenes/enemies/scrap_isopod/scrap_isopod.tscn") as PackedScene).instantiate() as ScrapIsopodEnemy
	isopod.position = Vector3(-0.5, 0, -1.5)
	arena.add_child(isopod)

	var spitter := (load("res://scenes/enemies/mulch_spitter/mulch_spitter.tscn") as PackedScene).instantiate() as MulchSpitterEnemy
	spitter.position = Vector3(0.5, 0, -1.6)
	arena.add_child(spitter)

	await _step_physics(2)
	# Put Scrap-Isopod into armored Roll_AttackLoop
	isopod.reset_roll_session(Vector3.BACK)
	isopod.state_machine.transition_to(&"Roll_AttackLoop", {}, true)
	isopod.movement.halt_immediately()

	# Hold RMB to charge Timber-Breaker
	tank.input_controller.press_simulated_action(&"attack_heavy")
	await _step_physics(25) # Enters Heavy_ChargeStart -> Heavy_ChargeLoop
	_assert_eq(tank.state_machine.get_current_state_name(), &"Heavy_Charge", "Holding RMB enters Heavy_Charge")
	tank.input_controller.release_simulated_action(&"attack_heavy")
	await _step_physics(2)
	_assert_eq(tank.state_machine.get_current_state_name(), &"Heavy_ReleaseSlam", "Releasing RMB enters Heavy_ReleaseSlam (Timber-Breaker)")

	# Super-armor test during Timber-Breaker active frames
	tank.hurtbox.receive_hit(HitData.create(10.0, HitData.HitStrength.HEAVY, 10.0, Vector3.BACK, arena))
	_assert_eq(tank.state_machine.get_current_state_name(), &"Heavy_ReleaseSlam", "Timber-Breaker has Super Armor against non-lethal heavy hit")

	# Position Scrap-Isopod rolling in from Z=-3.8 so it intercepts Timber-Breaker mid-roll!
	isopod.global_position = Vector3(-0.5, 0, -3.8)
	spitter.global_position = Vector3(0.5, 0, -1.6)
	await _step_physics(22)
	_assert_eq(isopod.state_machine.get_current_state_name(), &"Uncurl_DizzyLoop", "Timber-Breaker cracks live Scrap-Isopod shell mid-roll -> Uncurl_DizzyLoop")
	_assert(spitter.is_dome_broken, "Timber-Breaker shatters live Mulch-Spitter glass dome")
	_assert_eq(spitter.state_machine.get_current_state_name(), &"DomeBreak_Stagger", "Mulch-Spitter enters DomeBreak_Stagger on Timber-Breaker hit")

	isopod.queue_free()
	spitter.queue_free()
	await _step_physics(30)

	# 6. Special: Seismic Root-Slam (360-degree AoE) hits Compactors in front and behind!
	tank.global_position = Vector3.ZERO
	tank.movement.halt_immediately()
	var comp_front := (load("res://scenes/enemies/compactor/compactor.tscn") as PackedScene).instantiate() as CompactorEnemy
	comp_front.position = Vector3(0, 0, -2.2)
	var comp_back := (load("res://scenes/enemies/compactor/compactor.tscn") as PackedScene).instantiate() as CompactorEnemy
	comp_back.position = Vector3(0, 0, 2.2)
	arena.add_child(comp_front)
	arena.add_child(comp_back)
	await _step_physics(2)

	var front_hp_before := comp_front.health.current_health
	var back_hp_before := comp_back.health.current_health
	tank.input_controller.press_simulated_action(&"special")
	tank.input_controller.release_simulated_action(&"special")
	await _step_physics(2)
	_assert_eq(tank.state_machine.get_current_state_name(), &"Special_RootSlam", "Special input enters Special_RootSlam")
	await _step_physics(34)
	_assert(comp_front.health.current_health < front_hp_before, "Seismic Root-Slam hits Compactor in front")
	_assert(comp_back.health.current_health < back_hp_before, "Seismic Root-Slam 360 AoE hits Compactor behind")
	comp_front.queue_free()
	comp_back.queue_free()
	await _step_physics(32)

	# 7. Dash distance & ground friction regression test (no ice sliding!)
	tank.global_position = Vector3.ZERO
	tank.movement.halt_immediately()
	tank.movement.snap_face_direction(Vector3.FORWARD)
	await _step_physics(55) # Let dash cooldown finish
	var dash_start_pos := tank.global_position
	tank.input_controller.press_simulated_action(&"dash")
	tank.input_controller.release_simulated_action(&"dash")
	await _step_physics(35) # Dash duration (0.28s) + settle
	var dash_dist := dash_start_pos.distance_to(tank.global_position)
	_assert(dash_dist > 1.0 and dash_dist < 3.2, "Root-Step dash stops with ground friction (dist=%.2fm)" % dash_dist)
	_assert(Vector2(tank.velocity.x, tank.velocity.z).length() < 0.2, "Root-Step dash has no lingering ice slide velocity")

	# 8. Hit_Heavy in neutral & Death_Collapse on lethal hit (stays grounded on floor!)
	tank.hurtbox.receive_hit(HitData.create(15.0, HitData.HitStrength.HEAVY, 8.0, Vector3.BACK, arena))
	_assert_eq(tank.state_machine.get_current_state_name(), &"Hit_Heavy", "Heavy hit in neutral enters Hit_Heavy")
	tank.hurtbox.receive_hit(HitData.create(999.0, HitData.HitStrength.HEAVY, 8.0, Vector3.BACK, arena))
	await _step_physics(40)
	_assert_eq(tank.state_machine.get_current_state_name(), &"Death_Collapse", "Lethal hit enters Death_Collapse")
	_assert(tank.health.is_dead, "Player HealthComponent marked dead")
	_assert(tank.hurtbox.invulnerable, "Player Hurtbox3D disabled on Death")
	_assert(tank.global_position.y >= -0.05, "Dead player stays grounded on floor instead of falling through (y=%.3f)" % tank.global_position.y)

	arena.queue_free()

	if _failures.is_empty():
		print("=== ALL PLAYER TANK TESTS PASSED ===")
		quit(0)
	else:
		print("=== PLAYER TANK TESTS FAILED (%d) ===" % _failures.size())
		for f in _failures:
			print("  FAIL: ", f)
		quit(1)


func _step_physics(frames: int) -> void:
	for _i in range(frames):
		await physics_frame


func _assert(cond: bool, label: String) -> void:
	if cond:
		print("  [PASS] ", label)
	else:
		print("  [FAIL] ", label)
		_failures.append(label)


func _assert_eq(actual: Variant, expected: Variant, label: String) -> void:
	if actual == expected:
		print("  [PASS] ", label)
	else:
		var msg := "%s (expected=%s, actual=%s)" % [label, str(expected), str(actual)]
		print("  [FAIL] ", msg)
		_failures.append(msg)
