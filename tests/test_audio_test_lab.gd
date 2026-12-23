extends SceneTree
## Headless integration test verifying AudioTestLab auto-discovery, filtering,
## playback/looping, Ambience/Music mix beds, bus mixer reset, and Main Menu button.

const LAB_SCENE := preload("res://scenes/test/audio_test_lab.tscn")
const MENU_SCENE := preload("res://scenes/temp_playtest/playtest_main_menu.tscn")

var _failed: bool = false


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		push_error("ASSERT FAILED: %s" % msg)
		print("FAIL: %s" % msg)
		_failed = true
	else:
		print("PASS: %s" % msg)


func _initialize() -> void:
	call_deferred(&"_run_tests")


func _run_tests() -> void:
	var lab := LAB_SCENE.instantiate() as AudioTestLab
	root.add_child(lab)
	await process_frame

	_assert(lab != null, "Loaded AudioTestLab scene")
	_assert(lab.get_total_clip_count() >= 195, "Auto-discovered all audio clips (count=%d)" % lab.get_total_clip_count())
	_assert(lab.get_filtered_clip_count() == lab.get_total_clip_count(), "Initial unfiltered count matches total")

	# 1. Category, subgroup, and search filtering
	lab.set_filter("player", "player/tank", "")
	await process_frame
	_assert(lab.get_filtered_clip_count() == 20, "Filter player/tank returns 20 clips (got=%d)" % lab.get_filtered_clip_count())

	lab.set_filter("player", "player/tank", "combo")
	await process_frame
	_assert(lab.get_filtered_clip_count() >= 3, "Search 'combo' inside player/tank narrows results (got=%d)" % lab.get_filtered_clip_count())

	# 2. Play one-shot SFX
	var ok_sfx := lab.play_clip_by_index(0, 0)
	_assert(ok_sfx, "Played tank combo clip cleanly")
	_assert(lab._sfx_player.playing, "Audition player is playing")
	_assert(lab._sfx_player.bus == &"SFX" or lab._sfx_player.bus == &"Master", "One-shot routed to SFX bus (got=%s)" % String(lab._sfx_player.bus))

	# 3. Play looped clip & verify loop_end > 0 safeguard
	lab.set_filter("ambience", "All", "")
	await process_frame
	_assert(lab.get_filtered_clip_count() >= 4, "Found ambience clips (got=%d)" % lab.get_filtered_clip_count())
	var ok_loop := lab.play_clip_by_index(0, 1)
	_assert(ok_loop, "Played looped ambience clip")
	var wav := lab._sfx_player.stream as AudioStreamWAV
	_assert(wav != null and wav.loop_mode == AudioStreamWAV.LOOP_FORWARD and wav.loop_end > 0, "Looped AudioStreamWAV has valid loop_end > 0")

	# 4. Play Ambience & Music mix beds simultaneously, then stop_all()
	_assert(lab._ambience_paths.size() >= 1 and lab._music_paths.size() >= 1, "Populated ambience and music bed lists")
	_assert(lab.play_ambience_bed(lab._ambience_paths[0]), "Started Ambience mix bed")
	_assert(lab.play_music_bed(lab._music_paths[0]), "Started Music mix bed")
	_assert(lab._ambience_player.playing and lab._music_player.playing, "Both Ambience and Music beds active")
	lab.stop_all()
	_assert(not lab._sfx_player.playing and not lab._ambience_player.playing and not lab._music_player.playing, "stop_all() silenced all 3 players")

	# 5. Bus mixer mute & reset
	var orig_vol := AudioServer.get_bus_volume_db(0)
	AudioServer.set_bus_volume_db(0, -18.0)
	AudioServer.set_bus_mute(0, true)
	lab.reset_buses()
	_assert(is_equal_approx(AudioServer.get_bus_volume_db(0), orig_vol) and not AudioServer.is_bus_mute(0), "reset_buses() restored Master volume and unmuted")

	lab.queue_free()
	await process_frame

	# 6. Verify PlaytestMainMenu has BtnAudioLab
	var menu := MENU_SCENE.instantiate() as PlaytestMainMenu
	root.add_child(menu)
	await process_frame
	var btn_lab := menu.get_node_or_null("Margin/VBox/ContentRow/ActionsPanel/Margin/VBox/BtnAudioLab") as Button
	_assert(btn_lab != null, "PlaytestMainMenu has BtnAudioLab button")
	menu.queue_free()
	await process_frame

	if _failed:
		print("AUDIO TEST LAB SUITE FAILED")
		quit(1)
	else:
		print("ALL AUDIO TEST LAB TESTS PASSED")
		quit(0)
