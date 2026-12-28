extends SceneTree
## Automated test for AudioMonitor Autoload and F4 AudioAuditPanel.

const SPRINKLER_SCENE := preload("res://scenes/enemies/sprinkler_spire/sprinkler_spire.tscn")

var _passed: int = 0
var _failed: int = 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] ", msg)
	else:
		_failed += 1
		print("  [FAIL] ", msg)


## Loudest sample in the first second or so of what `stream` really outputs.
func _peak(stream: AudioStream) -> float:
	var playback := stream.instantiate_playback()
	playback.start(0.0)
	var loudest := 0.0
	for i in 40:
		for sample: Vector2 in playback.mix_audio(1.0, 1024):
			loudest = maxf(loudest, absf(sample.x))
	return loudest


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	var mon: Node = root.get_node_or_null("AudioMonitor")
	_assert(mon != null, "AudioMonitor autoload is active")
	if mon == null:
		quit(1)
		return

	mon.reset_counts()
	_assert(mon.get_catalog_count() >= 310, "Discovers full WAV catalog (%d >= 310)" % mon.get_catalog_count())
	var boot: Node = root.get_node_or_null("DevBoot")
	_assert(boot != null and boot.console != null, "DevBoot provides DevConsole Audio page")
	var console: Node = boot.console
	_assert(not console.is_open, "DevConsole starts closed")

	# 1. Track AudioStreamPlayer + re-trigger on same player
	var p := AudioStreamPlayer.new()
	root.add_child(p)
	p.stream = load("res://assets/audio/enemies_f1/sprinkler_spire/sprinkler_hit.wav")
	p.play()
	mon.poll_now()
	_assert(mon.get_count("enemies_f1/sprinkler_spire/sprinkler_hit.wav") == 1, "Counts first play on AudioStreamPlayer")
	p.play()
	mon.poll_now()
	_assert(mon.get_count("enemies_f1/sprinkler_spire/sprinkler_hit.wav") == 2, "Counts immediate re-trigger on same AudioStreamPlayer")
	p.queue_free()

	# 2. Preview player must NOT increment play counts
	console.run_line("audio play enemies_f1/sprinkler_spire/sprinkler_death.wav")
	mon.poll_now()
	_assert(mon.get_count("enemies_f1/sprinkler_spire/sprinkler_death.wav") == 0, "Console audio preview does not pollute gameplay counts")
	console.run_line("audio stop")

	# 3. Reset counts
	mon.reset_counts()
	_assert(mon.get_total_plays() == 0 and mon.get_played_unique_count() == 0, "reset_counts clears all counters")

	# 4. Live Sprinkler-Spire plays all 6 of its cues and AudioMonitor catches every one
	var spire := SPRINKLER_SCENE.instantiate() as SprinklerSpireEnemy
	root.add_child(spire)
	await process_frame
	mon.poll_now()

	spire.state_machine.transition_to(&"Spin_Windup")
	mon.poll_now()
	spire.state_machine.transition_to(&"Spin_FireLoop")
	mon.poll_now()
	# Hit during Spin_FireLoop -> arm_reverse
	spire.hurtbox.receive_hit(HitData.create(5.0, HitData.HitStrength.LIGHT, 0.0, Vector3.FORWARD, null))
	mon.poll_now()
	spire.state_machine.transition_to(&"Overheat_Vent")
	mon.poll_now()
	# Hit during Overheat_Vent -> sprinkler_hit
	spire.hurtbox.receive_hit(HitData.create(5.0, HitData.HitStrength.LIGHT, 0.0, Vector3.FORWARD, null))
	mon.poll_now()
	# Lethal hit -> Death
	spire.hurtbox.receive_hit(HitData.create(500.0, HitData.HitStrength.HEAVY, 0.0, Vector3.FORWARD, null))
	mon.poll_now()

	var expected_spire := [
		"enemies_f1/sprinkler_spire/sprinkler_spin_windup.wav",
		"enemies_f1/sprinkler_spire/sprinkler_spin_fire_loop.wav",
		"enemies_f1/sprinkler_spire/sprinkler_arm_reverse.wav",
		"enemies_f1/sprinkler_spire/sprinkler_overheat_vent.wav",
		"enemies_f1/sprinkler_spire/sprinkler_hit.wav",
		"enemies_f1/sprinkler_spire/sprinkler_death.wav",
	]
	for rel in expected_spire:
		_assert(mon.get_count(rel) >= 1, "Sprinkler-Spire played %s (x%d)" % [rel.get_file(), mon.get_count(rel)])

	var unplayed_spire: Array = mon.get_unplayed_in_group("enemies_f1/sprinkler_spire")
	_assert(unplayed_spire.is_empty(), "0 unplayed cues remaining in enemies_f1/sprinkler_spire")

	# 5. Console Audio page toggle and report export
	console.open_page(&"audio")
	_assert(console.is_open and console.current_page == &"audio", "DevConsole opens Audio page")
	var report: String = mon.export_report_text("enemies_f1/sprinkler_spire")
	_assert(report.contains("Coverage: 6 / 6 (100.0%)"), "export_report_text reports 6/6 (100.0%) for Sprinkler-Spire")
	console.close_console()
	_assert(not console.is_open, "DevConsole closes cleanly")

	spire.queue_free()
	await process_frame

	# 6. Enemies without a Hit_React state still sound when hit, but not on the killing hit
	for cue: Array in [
		["enemies/weed_wacker/weed_wacker", "enemies_f1/weed_wacker/weedwacker_hit.wav"],
		["enemies/magnet_wench/magnet_wench", "enemies_f1/magnet_wench/magnetwench_hit.wav"],
		["enemies/pollen_gyro/pollen_gyro", "enemies_f3/pollen_gyro/pollengyro_hit.wav"],
	]:
		var enemy := (load("res://scenes/%s.tscn" % cue[0]) as PackedScene).instantiate() as EnemyBase
		root.add_child(enemy)
		await process_frame
		enemy.hurtbox.receive_hit(HitData.create(1.0, HitData.HitStrength.LIGHT, 0.0, Vector3.FORWARD, null))
		mon.poll_now()
		_assert(mon.get_count(cue[1]) == 1, "%s plays on a hit" % String(cue[1]).get_file())
		enemy.hurtbox.receive_hit(HitData.create(9999.0, HitData.HitStrength.HEAVY, 0.0, Vector3.FORWARD, null))
		mon.poll_now()
		_assert(enemy.health.is_dead and mon.get_count(cue[1]) == 1, "%s stays quiet on the killing hit" % String(cue[1]).get_file())
		enemy.queue_free()
		await process_frame

	# 7. Every form's charge loop can be heard (a loop with loop_end 0 is silent)
	for form: String in ["tank", "rose", "stalker"]:
		var player := (load("res://scenes/player/%s/player_%s.tscn" % [form, form]) as PackedScene).instantiate() as PlayerBase
		root.add_child(player)
		await process_frame
		var juice := player.find_children("*", "CombatJuiceController", true, false)[0] as CombatJuiceController
		_assert(_peak(juice._charge_loop_player.stream) > 0.1, "%s charge loop is audible" % form)
		player.queue_free()
		await process_frame

	# 8. The hub tree's ambient loops are counted
	var hub := (load("res://scenes/rooms/base_level.tscn") as PackedScene).instantiate()
	root.add_child(hub)
	await process_frame
	mon.poll_now()
	for clip: String in ["hub_tree_hum_loop", "hub_biospring_loop", "hub_lantern_flicker", "hub_shaman_chimes"]:
		_assert(mon.get_count("hub/%s.wav" % clip) >= 1, "%s is counted in the hub" % clip)
	hub.queue_free()
	await process_frame

	print("AUDIO MONITOR TEST: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
