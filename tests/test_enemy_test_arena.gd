extends SceneTree
## Headless integration test verifying EnemyTestArena across all 16 enemies & bosses.

const ARENA_SCENE := preload("res://scenes/test/enemy_test_arena.tscn")
const MENU_SCENE := preload("res://scenes/temp_playtest/playtest_main_menu.tscn")

var _failed: bool = false


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		push_error("ASSERT FAILED: %s" % msg)
		print("FAIL: %s" % msg)
		_failed = true
	else:
		print("PASS: %s" % msg)


func _step_physics(frames: int) -> void:
	for _i in range(frames):
		await physics_frame


func _initialize() -> void:
	call_deferred(&"_run_tests")


func _run_tests() -> void:
	var arena := ARENA_SCENE.instantiate() as EnemyTestArenaController
	root.add_child(arena)
	await process_frame
	await _step_physics(4)

	_assert(arena != null, "Loaded EnemyTestArena scene")
	_assert(arena.player != null, "PlayerTank spawned in arena")
	_assert(arena.player.global_position.distance_to(Vector3(0, 0.25, 0)) < 0.5, "PlayerTank starts at center")
	_assert(arena.get_entry_count() >= 29, "Catalog contains at least 29 implemented enemies & bosses (count=%d)" % arena.get_entry_count())
	_assert(arena.arena_ui != null, "EnemyTestArenaUI present")
	_assert(arena.arena_ui.enemy_option.item_count == arena.get_entry_count(), "Dropdown populated with every entry")

	# 1. Cycle through every single enemy and boss in the catalog.
	for i in range(arena.get_entry_count()):
		arena.select_enemy(i, true)
		await process_frame
		await _step_physics(2)
		var entry := arena.get_selected_entry()
		var primary := arena.get_primary_enemy()
		var skills := arena.get_available_skill_states()
		_assert(primary != null, "Spawned [%d] %s cleanly" % [i, entry.display_name])
		_assert(skills.size() >= 2, "Populated %d skill states for %s" % [skills.size(), entry.display_name])
		if entry.is_boss:
			_assert(arena.game_ui.hud._boss_container.visible, "Boss HP bar visible for %s" % entry.display_name)
		else:
			_assert(not arena.game_ui.hud._boss_container.visible, "Boss HP bar hidden for regular enemy %s" % entry.display_name)

	# 2. Test +1 More Same enemy spawning at distinct positions (using N1 Sprinkler-Spire index 5).
	arena.select_enemy(5, true)
	await process_frame
	_assert(arena.get_living_enemy_count() == 1, "Replace spawns 1 enemy")
	var e2 := arena.spawn_more_same()
	var e3 := arena.spawn_more_same()
	await process_frame
	_assert(arena.get_living_enemy_count() == 3, "+1 Same spawns additional enemies (count=3)")
	_assert(e2.global_position.distance_to(e3.global_position) > 2.0, "Multiple spawned enemies placed at distinct ring positions")

	# 3. Test triggering skill on demand (Spin_Windup on Sprinkler-Spire).
	var triggered := arena.trigger_skill_on_enemies(&"Spin_Windup")
	await _step_physics(2)
	_assert(triggered == 3, "Triggered Spin_Windup on all 3 Sprinkler-Spires")
	_assert(arena.get_primary_enemy().state_machine.get_current_state_name() == &"Spin_Windup", "Primary enemy transitioned immediately to Spin_Windup")

	# 4. Test Heal Enemies and Heal Player (including reviving dead player).
	var e_hit := HitData.create(30.0, HitData.HitStrength.LIGHT, 0.0, Vector3.LEFT, arena.player)
	arena.get_primary_enemy().hurtbox.receive_hit(e_hit)
	_assert(arena.get_primary_enemy().health.current_health < arena.get_primary_enemy().health.max_health, "Enemy took damage before Heal Enemies")
	arena.heal_all_enemies()
	_assert(is_equal_approx(arena.get_primary_enemy().health.current_health, arena.get_primary_enemy().health.max_health), "Heal Enemies restored full HP")

	var p_lethal := HitData.create(9999.0, HitData.HitStrength.HEAVY, 0.0, Vector3.LEFT, arena.get_primary_enemy())
	arena.player.health.apply_damage(p_lethal)
	await process_frame
	_assert(arena.player.health.is_dead and arena.game_ui.death_screen.visible, "Player died and death screen opened")
	arena.heal_player()
	await process_frame
	_assert(not arena.player.health.is_dead and is_equal_approx(arena.player.health.current_health, arena.player.health.max_health), "Heal Player revived player to full HP")
	_assert(not arena.game_ui.death_screen.visible, "Heal Player closed death screen")

	# 5. Test God Mode toggle.
	arena.set_player_invulnerable(true)
	arena.player.input_controller.press_simulated_action(&"dash")
	for _i in range(60):
		await physics_frame
	_assert(not arena.player.hurtbox.invulnerable, "The dash is over")
	arena.player.hurtbox.receive_hit(HitData.create(9999.0, HitData.HitStrength.HEAVY))
	_assert(is_equal_approx(arena.player.health.current_health, arena.player.health.max_health), "God Mode still holds after a dash")
	arena.set_player_invulnerable(false)

	# 6. Test Reset Everything.
	arena.player.global_position = Vector3(8.0, 0.25, 6.0)
	arena.reset_everything()
	await process_frame
	_assert(arena.player.global_position.distance_to(Vector3(0.0, 0.25, 0.0)) < 0.2, "Reset Everything returned player to center")
	_assert(arena.get_living_enemy_count() == 1, "Reset Everything cleared extra enemies and spawned 1 fresh enemy")

	# 7. Test configured Game Encounters (Floor 1 + Floor 2 pools).
	_assert(arena.get_encounter_count() >= 22, "Loaded at least 22 configured encounters from the pools of all three floors (count=%d)" % arena.get_encounter_count())
	_assert(arena.arena_ui.encounter_option.item_count == arena.get_encounter_count(), "Encounter dropdown populated with every encounter")

	arena.select_encounter(0, false)
	var started := arena.spawn_selected_encounter()
	_assert(started, "spawn_selected_encounter() started encounter 0")
	_assert(arena.wave_director.current_wave_index == 1, "Encounter started at Wave 1")
	_assert(arena.is_encounter_active(), "Arena reports encounter active")

	# Wait for Wave 1 staggered ceiling drops to land.
	var landed_w1 := false
	for _f in range(180):
		await physics_frame
		if arena.get_living_enemy_count() >= 1 and arena.wave_director.spawner.get_active_drop_count() == 0:
			landed_w1 = true
			break
	_assert(landed_w1, "Wave 1 ceiling-drop enemies landed in EnemyContainer (alive=%d)" % arena.get_living_enemy_count())

	# Clear Wave 1 and verify Wave 2 starts automatically.
	var cleared_count := arena.clear_current_wave()
	_assert(cleared_count >= 1, "clear_current_wave() defeated Wave 1 enemies (count=%d)" % cleared_count)
	var reached_w2 := false
	for _f in range(180):
		await physics_frame
		if arena.wave_director.current_wave_index == 2:
			reached_w2 = true
			break
	_assert(reached_w2, "Clearing Wave 1 automatically advanced to Wave 2")

	# Switching back to single-enemy mode cleanly cancels the encounter.
	arena.select_enemy(0, true)
	await process_frame
	_assert(not arena.is_encounter_active(), "Selecting single enemy cancelled active encounter")
	_assert(arena.wave_director.state == RoomWaveDirector.DirectorState.IDLE, "Wave director reset to IDLE")
	_assert(arena.get_living_enemy_count() == 1, "Single enemy mode spawned exactly 1 enemy")

	# 8. Challenge Wave Queue: build 2 waves, fight Wave 1, press Next Wave for Wave 2, clear all.
	var cleared_waves: Array[int] = []
	var completed_totals: Array[int] = []
	arena.queued_wave_cleared.connect(func(w_idx: int, _tot: int) -> void: cleared_waves.append(w_idx))
	arena.wave_queue_completed.connect(func(tot: int) -> void: completed_totals.append(tot))

	arena.clear_wave_queue()
	arena.select_enemy(0, false)
	arena.add_selected_to_draft_wave()
	arena.add_selected_to_draft_wave()
	_assert(arena.commit_draft_wave() == 1, "Committed Wave 1 (2 enemies) to wave queue")
	arena.select_enemy(1, false)
	arena.add_selected_to_draft_wave()
	_assert(arena.commit_draft_wave() == 2, "Committed Wave 2 (1 enemy) to wave queue")

	_assert(arena.next_queued_wave(), "next_queued_wave() started Wave 1")
	await process_frame
	_assert(arena.queue_cursor == 0 and arena.get_living_enemy_count() == 2, "Wave 1 spawned 2 queued enemies")

	# Defeat all Wave 1 enemies.
	for e in arena.spawned_enemies.duplicate():
		if is_instance_valid(e) and e.hurtbox != null:
			e.hurtbox.invulnerable = false
			e.hurtbox.deflects_light_frontal = false
			e.hurtbox.receive_hit(HitData.create(99999.0, HitData.HitStrength.HEAVY, 4.0, Vector3.FORWARD, arena.player))
	await process_frame
	_assert(arena.queue_wave_cleared, "Wave 1 marked cleared when all queued enemies die")
	_assert(cleared_waves == [1], "Emitted queued_wave_cleared for Wave 1")
	_assert(arena.has_next_queued_wave(), "Queue reports Wave 2 ready")

	# Press Next Wave to start Wave 2.
	_assert(arena.next_queued_wave(), "next_queued_wave() advanced to Wave 2")
	await process_frame
	_assert(arena.queue_cursor == 1 and arena.get_living_enemy_count() == 1, "Wave 2 spawned 1 queued enemy")

	for e in arena.spawned_enemies.duplicate():
		if is_instance_valid(e) and e.hurtbox != null:
			e.hurtbox.invulnerable = false
			e.hurtbox.deflects_light_frontal = false
			e.hurtbox.receive_hit(HitData.create(99999.0, HitData.HitStrength.HEAVY, 4.0, Vector3.FORWARD, arena.player))
	await process_frame
	_assert(completed_totals == [2], "Emitted wave_queue_completed after final queued wave cleared")
	_assert(not arena.has_next_queued_wave(), "No more queued waves remaining")
	_assert(arena.restart_wave_queue(), "restart_wave_queue() restarts cleanly from Wave 1")
	await process_frame
	_assert(arena.queue_cursor == 0 and arena.get_living_enemy_count() == 2, "Restarted queue spawned Wave 1 again")

	# Also verify queuing a configured RoomEncounterConfig via roll_count().
	arena.clear_wave_queue()
	arena.select_encounter(0, false)
	var enc_waves := arena.queue_selected_encounter()
	_assert(enc_waves >= 1, "queue_selected_encounter() queued %d wave(s) without error" % enc_waves)

	arena.queue_free()
	await process_frame

	# 8. Verify Main Menu button exists.
	var menu := MENU_SCENE.instantiate() as PlaytestMainMenu
	root.add_child(menu)
	await process_frame
	var btn_arena := menu.get_node_or_null("%BtnTestArena") as Button
	_assert(btn_arena != null, "PlaytestMainMenu has BtnTestArena button")
	menu.queue_free()
	await process_frame

	if _failed:
		print("ENEMY TEST ARENA SUITE FAILED")
		quit(1)
	else:
		print("ALL ENEMY TEST ARENA TESTS PASSED")
		quit(0)
