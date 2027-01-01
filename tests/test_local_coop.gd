extends SceneTree
## Headless integration test suite for Local Couch Co-op architecture:
## 1. CoopSessionManager device assignments (Solo, KB+Joy0, Joy0+Joy1, Swap, duplicate block)
## 2. Runtime InputMap isolation (p1_* vs p2_* distinct device IDs)
## 3. Disconnect / Reconnect simulation -> CoopDisconnectOverlay auto-pause & resume
## 4. CoopLobbyScreen & PlaytestMainMenu BtnCoopSetup
## 5. IsometricFollowCamera midpoint tracking + dynamic zoom-out when players separate
## 6. CoopPlayerSpawner + 2P GameUI death rule (Game Over only when ALL players die)
## 7. EnemyTargetSensor switches from dead P1 to living P2

const LOBBY_SCENE := preload("res://scenes/ui/screens/coop_lobby_screen.tscn")
const MENU_SCENE := preload("res://scenes/temp_playtest/playtest_main_menu.tscn")
const ARENA_SCENE := preload("res://scenes/test/enemy_test_arena.tscn")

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
	var csm := root.get_node_or_null("CoopSessionManager")
	_assert(csm != null, "CoopSessionManager autoload is present")
	if csm == null:
		quit(1)
		return

	await process_frame

	# 1. Slot assignments & duplicate device conflict prevention
	csm.reset_to_solo()
	_assert(not csm.is_coop_enabled(), "Starts in 1P Solo mode")
	_assert(csm.is_slot_using_keyboard(0), "P1 defaults to Keyboard + Mouse")

	# Duplicate KB assignment to P2 must be blocked
	var dup_kb: bool = csm.assign_slot(1, csm.DeviceType.KEYBOARD_MOUSE)
	_assert(not dup_kb, "Blocked assigning Keyboard+Mouse to both P1 and P2")

	# Keyboard + Joystick co-op
	var kb_joy: bool = csm.assign_slot(1, csm.DeviceType.JOYPAD, 0, "Sim Joypad 0")
	_assert(kb_joy and csm.is_coop_enabled(), "Enabled 2P Co-op: P1 Keyboard + P2 Joypad 0")
	_assert(InputMap.has_action(&"p1_attack_light") and InputMap.has_action(&"p2_attack_light"), "Built runtime p1_* and p2_* InputMap actions")

	# Verify P2 joypad events target device 0 only
	var p2_events := InputMap.action_get_events(&"p2_attack_light")
	_assert(p2_events.size() >= 1 and p2_events[0].device == 0, "p2_attack_light bound strictly to device 0")

	# 2 Joysticks co-op (P1 = Joy0, P2 = Joy1)
	csm.clear_slot(1)
	_assert(csm.assign_slot(0, csm.DeviceType.JOYPAD, 0, "Sim Joypad 0"), "Assigned P1 to Joypad 0")
	_assert(not csm.assign_slot(1, csm.DeviceType.JOYPAD, 0, "Sim Joypad 0"), "Blocked duplicate Joypad 0 on P2")
	_assert(csm.assign_slot(1, csm.DeviceType.JOYPAD, 1, "Sim Joypad 1"), "Assigned P2 to Joypad 1 (2-Joystick mode)")
	var p1_ev := InputMap.action_get_events(&"p1_dash")
	var p2_ev := InputMap.action_get_events(&"p2_dash")
	_assert(p1_ev.size() >= 1 and p1_ev[0].device == 0 and p2_ev.size() >= 1 and p2_ev[0].device == 1, "2-Joystick InputMap cleanly isolated (P1=dev 0, P2=dev 1)")

	# Swap P1 <-> P2
	csm.swap_players()
	_assert(csm.get_slot_joypad_id(0) == 1 and csm.get_slot_joypad_id(1) == 0, "swap_players() swapped Joypad 0 and Joypad 1 cleanly")

	# 2. Disconnect / Reconnect overlay & auto-pause
	_assert(csm.disconnect_overlay != null, "CoopDisconnectOverlay auto-instantiated on CoopSessionManager")
	csm.simulate_disconnect(1)
	await process_frame
	_assert(csm.disconnect_overlay.is_overlay_open(), "simulate_disconnect(1) opened CoopDisconnectOverlay")
	_assert(paused, "Disconnect paused the SceneTree")
	csm.simulate_reconnect(1)
	await process_frame
	_assert(not csm.disconnect_overlay.is_overlay_open(), "simulate_reconnect(1) closed CoopDisconnectOverlay")
	_assert(not paused, "Reconnect resumed the SceneTree")

	# 3. Lobby UI & Main Menu button
	var lobby := LOBBY_SCENE.instantiate() as CoopLobbyScreen
	root.add_child(lobby)
	await process_frame
	_assert(lobby != null, "Loaded CoopLobbyScreen cleanly")
	lobby.queue_free()
	await process_frame

	var menu := MENU_SCENE.instantiate() as PlaytestMainMenu
	root.add_child(menu)
	await process_frame
	var btn_coop := menu.get_node_or_null("%BtnCoopSetup") as Button
	_assert(btn_coop != null, "PlaytestMainMenu has BtnCoopSetup button")
	menu.queue_free()
	await process_frame

	# 4. 2P Spawning, Dynamic Co-op Camera Zoom, Death Rule, & Enemy Sensor Retargeting
	PlayerForms.story_locks = false
	csm.reset_to_solo()
	csm.assign_slot(1, csm.DeviceType.JOYPAD, 0, "Sim Joypad 0")
	var arena := ARENA_SCENE.instantiate() as EnemyTestArenaController
	root.add_child(arena)
	await process_frame
	await _step_physics(5)

	var players := CoopPlayerSpawner.get_all_players(arena)
	_assert(players.size() == 2, "CoopPlayerSpawner spawned 2 players in EnemyTestArena (count=%d)" % players.size())
	var p1 := players[0]
	var p2 := players[1]
	_assert(p1.player_index == 0 and p2.player_index == 1, "Players have distinct player_index 0 and 1")
	_assert(arena.game_ui.hud._p2_panel != null and arena.game_ui.hud._p2_panel.visible, "HUD shows P2 Vitals Panel in 2P Co-op")

	# Dynamic Camera Zoom: move players far apart (-11, 0, 0) and (11, 0, 0)
	var cam := arena.get_node("IsometricCamera") as IsometricFollowCamera
	p1.global_position = Vector3(-11.0, 0.25, 0.0)
	p2.global_position = Vector3(11.0, 0.25, 0.0)
	await _step_physics(45)
	var zoom_far := cam.get_current_zoom_multiplier()
	var focus_far := cam.get_focus_point()
	_assert(absf(focus_far.x) < 1.0, "Co-op camera tracks midpoint between P1 and P2 (focus.x=%.2f)" % focus_far.x)
	_assert(zoom_far > 1.45, "Co-op camera zooms out when players separate (zoom_mult=%.2f)" % zoom_far)

	# Bring players close together and verify zoom returns near 1.0
	p1.global_position = Vector3(-1.0, 0.25, 0.0)
	p2.global_position = Vector3(1.0, 0.25, 0.0)
	await _step_physics(60)
	var zoom_near := cam.get_current_zoom_multiplier()
	_assert(zoom_near < 1.15, "Co-op camera zooms back in when players reunite (zoom_mult=%.2f)" % zoom_near)

	# Kill P1 only -> Game Over must NOT open, and enemy sensor must target living P2!
	var lethal := HitData.create(9999.0, HitData.HitStrength.HEAVY, 0.0, Vector3.LEFT, arena.get_primary_enemy())
	p1.health.apply_damage(lethal)
	await process_frame
	await _step_physics(5)
	_assert(p1.health.is_dead and not p2.health.is_dead, "P1 downed while P2 remains alive")
	_assert(not arena.game_ui.death_screen.visible, "Game Over screen stays hidden while P2 is still alive")
	var enemy := arena.get_primary_enemy()
	if enemy != null and enemy.sensor != null:
		enemy.sensor.update_sensor()
		_assert(enemy.sensor.target == p2, "EnemyTargetSensor switched from dead P1 to living P2")

	# Kill P2 as well -> Game Over MUST open now!
	p2.health.apply_damage(lethal)
	await process_frame
	_assert(arena.game_ui.death_screen.visible, "Game Over screen opens once BOTH players are dead")

	# Reset arena before testing Co-op Story Flow
	arena.queue_free()
	await _step_physics(4)

	# 5. Co-op Story Flow with 2 Sprouts (Lobby -> IntroRun -> Hub -> RescueRun)
	var test_story := "user://test_local_coop_story.cfg"
	StoryState.path = test_story
	StoryState.reset()
	IntroState.replaying = false
	IntroState.arriving = IntroState.Arrival.NONE
	PlayerForms.select(0, &"")
	PlayerForms.select(1, &"")

	var story_lobby := LOBBY_SCENE.instantiate() as CoopLobbyScreen
	root.add_child(story_lobby)
	await process_frame
	_assert(PlayerForms.story_locks and PlayerForms.has_locks(), "CoopLobbyScreen enables story locks in co-op")
	_assert(story_lobby._btn_launch_base.text == "Play Story", "CoopLobbyScreen primary button reads 'Play Story' before intro is seen")
	_assert(PlayerForms.get_selected(0) == PlayerForms.SPROUT and PlayerForms.get_selected(1) == PlayerForms.SPROUT, "Both co-op slots default to Sprout before rescue")
	story_lobby.queue_free()
	await _step_physics(2)

	# IntroRun spawns 2 Sprouts and only triggers FALLEN once both fall
	var intro := (load(IntroState.SCENE) as PackedScene).instantiate() as IntroRun
	root.add_child(intro)
	current_scene = intro
	await _step_physics(6)
	var intro_players := CoopPlayerSpawner.get_all_players(intro)
	_assert(intro_players.size() == 2 and intro_players[0] is PlayerSprout and intro_players[1] is PlayerSprout, "IntroRun spawns 2 copies of PlayerSprout in co-op (count=%d)" % intro_players.size())
	_assert((intro_players[0] as PlayerSprout).falls_quietly and (intro_players[1] as PlayerSprout).falls_quietly, "Both IntroRun Sprouts have falls_quietly enabled")
	intro._set_phase(IntroRun.Phase.AMBUSH)
	intro_players[0].health.apply_damage(HitData.create(9999.0, HitData.HitStrength.HEAVY, 0.0, Vector3.LEFT, null))
	await _step_physics(4)
	_assert(intro.phase == IntroRun.Phase.AMBUSH, "IntroRun keeps fighting when only P1 Sprout falls")
	intro_players[1].health.apply_damage(HitData.create(9999.0, HitData.HitStrength.HEAVY, 0.0, Vector3.LEFT, null))
	await _step_physics(4)
	_assert(intro.phase == IntroRun.Phase.FALLEN, "IntroRun advances to FALLEN once BOTH Sprouts fall")
	intro.queue_free()
	current_scene = null
	await _step_physics(4)

	# Hub before rescue spawns 2 Sprouts and points tunnel to RescueRun
	IntroState.finish()
	IntroState.arriving = IntroState.Arrival.NONE
	var hub := (load(IntroState.HUB) as PackedScene).instantiate()
	root.add_child(hub)
	current_scene = hub
	await _step_physics(8)
	var hub_players := CoopPlayerSpawner.get_all_players(hub)
	_assert(hub_players.size() == 2 and hub_players[0] is PlayerSprout and hub_players[1] is PlayerSprout, "Hub spawns 2 Sprouts in co-op before rescue (count=%d)" % hub_players.size())
	var exit := hub.find_child("SubterraneanExit", true, false) as BaseLevelExit
	_assert(exit != null and exit.next_scene_path == IntroState.RESCUE, "Hub tunnel leads to RescueRun in co-op before rescue")
	hub.queue_free()
	current_scene = null
	await _step_physics(4)

	# RescueRun spawns 2 Sprouts and only fails once both fall
	var rescue := (load(IntroState.RESCUE) as PackedScene).instantiate() as RescueRun
	root.add_child(rescue)
	current_scene = rescue
	await _step_physics(8)
	var rescue_players := CoopPlayerSpawner.get_all_players(rescue)
	_assert(rescue_players.size() == 2 and rescue_players[0] is PlayerSprout and rescue_players[1] is PlayerSprout, "RescueRun spawns 2 Sprouts in co-op (count=%d)" % rescue_players.size())
	_assert((rescue_players[0] as PlayerSprout).falls_quietly and (rescue_players[1] as PlayerSprout).falls_quietly, "Both RescueRun Sprouts have falls_quietly enabled")
	rescue_players[0].health.apply_damage(HitData.create(9999.0, HitData.HitStrength.HEAVY, 0.0, Vector3.LEFT, null))
	await _step_physics(4)
	_assert(rescue.phase == RescueRun.Phase.ROOMS, "RescueRun stays active when only P1 Sprout falls")
	rescue.queue_free()
	current_scene = null
	await _step_physics(4)

	# Cleanup
	if FileAccess.file_exists(test_story):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_story))
	StoryState.path = StoryState.DEFAULT_PATH
	IntroState.arriving = IntroState.Arrival.NONE
	PlayerForms.story_locks = false
	PlayerForms.select(0, &"")
	PlayerForms.select(1, &"")
	csm.reset_to_solo()

	if _failed:
		print("LOCAL CO-OP SUITE FAILED")
		quit(1)
	else:
		print("ALL LOCAL CO-OP TESTS PASSED")
		quit(0)
