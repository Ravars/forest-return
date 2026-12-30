extends SceneTree
## Headless integration test verifying live GameUI bindings in Floor1Run and Floor1BossFight.

var _failures: Array[String] = []


func _init() -> void:
	call_deferred(&"_run_tests")


func _run_tests() -> void:
	print("=== Running Game UI Integration Suite ===")

	# --- 1. Floor 1 Run HUD & Death Screen ---
	var run_root := (load("res://scenes/rooms/floor1_run.tscn") as PackedScene).instantiate() as RoomRunManager
	_assert(run_root != null, "Loaded floor1_run.tscn with GameUI")
	root.add_child(run_root)
	await _step_physics(4)

	var ui := run_root.get_node_or_null(^"GameUI") as GameUIController
	_assert(ui != null, "GameUIController present in Floor1Run")
	_assert(not ui.hud.show_backdrop_preview, "Preview backdrop hidden in gameplay")
	_assert(not ui.hud._boss_container.visible, "Boss bar hidden in regular rooms")
	_assert_eq(ui.hud._room_label.text, "FL-01 · RM 01", "Room code displays FL-01 · RM 01")
	_assert(not ui.hud._context_pill.visible, "Context prompt hidden during combat")
	_assert(not ui.death_screen.visible, "Death screen hidden while alive")

	# Player HP live binding
	var tank := run_root.player as PlayerBase
	_assert(is_equal_approx(ui.hud._hp_gauge.current_value, tank.health.max_health), "Player HP gauge initialized to max_health")
	tank.hurtbox.receive_hit(HitData.create(35.0, HitData.HitStrength.MID, 4.0, Vector3.BACK, run_root))
	await _step_physics(1)
	_assert(is_equal_approx(ui.hud._hp_gauge.current_value, tank.health.max_health - tank.damage_taken_from(35.0)), "Player HP gauge updates live on damage")

	# Trigger Wave 1 -> verify wave indicator in room code
	run_root.wave_director.trigger_encounter_now()
	await _step_physics(2)
	_assert(ui.hud._room_label.text.contains("W1/"), "Room code shows active wave indicator (%s)" % ui.hud._room_label.text)

	# Room clear -> context prompt shows -> enter door -> RM 02 & prompt hides
	run_root.force_win_current_room()
	await _step_physics(3)
	_assert(ui.hud._context_pill.visible, "Context prompt shows on room clear")
	_assert(ui.hud._context_pill.action_text.begins_with("CHOOSE EXIT DOOR"), "Context prompt says CHOOSE EXIT DOOR")

	tank.global_position = run_root.active_doors[0].global_position
	await _step_physics(3)
	run_root.active_doors[0].interact(tank)
	await _step_physics(6)
	_assert_eq(ui.hud._room_label.text, "FL-01 · RM 02", "Room code updates to FL-01 · RM 02 on transition")
	_assert(not ui.hud._context_pill.visible, "Context prompt hides in new combat room")

	# Player death -> ReabsorbedSummaryScreen appears with nemesis name
	var killer := (load("res://scenes/enemies/compactor/compactor.tscn") as PackedScene).instantiate() as CompactorEnemy
	run_root.current_room_instance.add_child(killer)
	await _step_physics(1)
	var expected_killer_name := killer.stats.display_name
	tank.hurtbox.receive_hit(HitData.create(9999.0, HitData.HitStrength.HEAVY, 6.0, Vector3.BACK, killer))
	await _step_physics(2)
	_assert(ui.death_screen.visible, "ReabsorbedSummaryScreen shows when player dies")
	_assert_eq(ui.death_screen._nemesis_name.text, expected_killer_name, "Death screen shows real nemesis enemy name")

	run_root.queue_free()
	await _step_physics(2)

	# --- 2. Floor 1 Boss Fight HUD ---
	var boss_root := (load("res://scenes/rooms/floor1_boss_fight.tscn") as PackedScene).instantiate() as HarvesterBossArenaController
	_assert(boss_root != null, "Loaded floor1_boss_fight.tscn with GameUI")
	root.add_child(boss_root)
	await _step_physics(4)

	var boss_ui := boss_root.get_node_or_null(^"GameUI") as GameUIController
	_assert(boss_ui != null, "GameUIController present in Floor1BossFight")
	_assert(boss_ui.hud._boss_container.visible, "Boss HP bar visible in Floor1BossFight")
	_assert_eq(boss_ui.hud._room_label.text, "FL-01 · BOSS", "Room code displays FL-01 · BOSS")
	_assert(is_equal_approx(boss_ui.hud._boss_gauge.max_value, boss_root.boss.health.max_health), "Boss HP gauge max matches Harvester max_health")

	# Skip intro invulnerability and verify live boss HP bar update
	boss_root.boss.state_machine.transition_to(&"Idle", {}, true)
	boss_root.boss.hurtbox.receive_hit(HitData.create(60.0, HitData.HitStrength.HEAVY, 5.0, Vector3.FORWARD, boss_root.player))
	await _step_physics(1)
	_assert(is_equal_approx(boss_ui.hud._boss_gauge.current_value, boss_root.boss.health.max_health - 60.0), "Boss HP gauge updates live on Harvester damage")

	boss_root.queue_free()

	if _failures.is_empty():
		print("=== ALL GAME UI TESTS PASSED ===")
		quit(0)
	else:
		print("=== GAME UI TESTS FAILED (%d) ===" % _failures.size())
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
