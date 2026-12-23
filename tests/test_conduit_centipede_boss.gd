extends SceneTree
## Headless verification test for B2 — The Conduit-Centipede (Floor 2 Boss) + Floor 2 Boss Arena.

const FLOOR2_BOSS_SCENE := "res://scenes/rooms/floor2_boss_fight.tscn"
var _failures: int = 0

func _init() -> void:
	call_deferred(&"_run_tests")

func _assert(cond: bool, msg: String) -> void:
	if cond:
		print("  [PASS] ", msg)
	else:
		_failures += 1
		push_error("  [FAIL] " + msg)
		print("  [FAIL] ", msg)

func _step_physics(frames: int) -> void:
	for _i in range(frames):
		await physics_frame

func _run_tests() -> void:
	print("=== Running Floor 2 Boss Fight (B2 — The Conduit-Centipede) Verification Suite ===")

	var packed := load(FLOOR2_BOSS_SCENE) as PackedScene
	_assert(packed != null, "Loaded floor2_boss_fight.tscn")
	var arena := packed.instantiate() as ConduitCentipedeArenaController
	arena.auto_change_scene_on_lift = false
	root.add_child(arena)
	await _step_physics(6)

	var boss := arena.boss
	var player := arena.player as PlayerTank
	_assert(boss != null, "ConduitCentipedeBoss spawned in arena")
	_assert(player != null, "PlayerTank placed at EntryPoint")
	_assert(arena.lift_exit_door != null and not arena.lift_unlocked, "Floor 3 Conservatory Lift starts locked")

	# 1. Verify all 16 ConduitCentipede_* animation clips bound
	var expected := [
		&"Idle_CoilBreath", &"Move_SlitherWave", &"Mandible_SnapLunge",
		&"TailPincer_Sweep", &"AcidVent_Barrage", &"CoilShield_Guard",
		&"SegmentBreak_Recoil", &"PipeDive_Submerge", &"PipeErupt_Ambush",
		&"Hit_React", &"Stagger_Overheat", &"Death_Liberation",
		&"Acid_Spit", &"Slither_Rush", &"Wall_Crash", &"Vent_Winded"
	]
	var missing: Array[StringName] = []
	for c in expected:
		if not boss.anim_controller.has_clip(c):
			missing.append(c)
	_assert(missing.is_empty(), "All 16 ConduitCentipede_* animation clips bound (missing=%s)" % [str(missing)])

	# 2. Verify HUD Boss Bar binding
	var ui := arena.get_node_or_null(^"GameUI") as GameUIController
	_assert(ui != null and ui.hud._boss_container.visible, "Boss HP bar visible in Floor2BossFight")
	_assert(ui != null and ui.hud._room_label.text == "FL-02 · BOSS", "Room code displays FL-02 · BOSS")

	# 3. AcidVent_Barrage spawns 4 CorrosiveMistHazard clouds
	boss.state_machine.transition_to(&"AcidVent_Barrage", {}, true)
	await _step_physics(36)
	var mist_count := 0
	for child in arena.boss_room.get_children():
		if child is CorrosiveMistHazard:
			mist_count += 1
	_assert(mist_count >= 4, "AcidVent_Barrage spawned 4 CorrosiveMistHazard clouds (count=%d)" % mist_count)

	# 4. CoilShield_Guard reduces damage, Heavy strike shatters into SegmentBreak_Recoil!
	boss.state_machine.transition_to(&"CoilShield_Guard", {}, true)
	await _step_physics(3)
	_assert(is_equal_approx(boss.health.damage_multiplier, 0.45), "CoilShield_Guard reduces damage to 0.45x")
	boss.hurtbox.receive_hit(HitData.create(18.0, HitData.HitStrength.HEAVY, 5.0, Vector3.FORWARD, player, 25.0, true))
	await _step_physics(2)
	_assert(boss.state_machine.get_current_state_name() == &"SegmentBreak_Recoil", "Heavy strike breaks CoilShield_Guard into SegmentBreak_Recoil")
	_assert(boss.segments_broken >= 1, "Segment break incremented segments_broken (%d)" % boss.segments_broken)
	await _step_physics(38)

	# 5. Crossing 50% HP triggers Phase 2 -> PipeDive_Submerge -> PipeErupt_Ambush!
	var half_hp := boss.health.max_health * 0.55
	boss.hurtbox.receive_hit(HitData.create(half_hp, HitData.HitStrength.MID, 4.0, Vector3.FORWARD, player, 10.0, false))
	await _step_physics(2)
	_assert(boss.current_phase == 2, "Crossing 50% HP switches boss to Phase 2")
	_assert(boss.state_machine.get_current_state_name() == &"PipeDive_Submerge", "Phase 2 transition enters PipeDive_Submerge")
	_assert(boss.hurtbox.invulnerable, "Boss invulnerable while submerged in floor pipes")

	var saw_erupt := false
	# Dive, geyser hunt and the final marker all play out before the boss surfaces.
	for _i in range(300):
		await _step_physics(1)
		if boss.state_machine.get_current_state_name() == &"PipeErupt_Ambush":
			saw_erupt = true
			break
	_assert(saw_erupt, "Transitions PipeDive_Submerge -> PipeErupt_Ambush")
	await _step_physics(70)

	# 6. Poise break -> Stagger_Overheat
	boss.hurtbox.receive_hit(HitData.create(10.0, HitData.HitStrength.HEAVY, 5.0, Vector3.FORWARD, player, boss.boss_data.poise_break_threshold + 10.0, true))
	await _step_physics(2)
	_assert(boss.state_machine.get_current_state_name() == &"Stagger_Overheat", "Poise break triggers Stagger_Overheat")
	_assert(is_equal_approx(boss.health.damage_multiplier, 1.45), "Stagger_Overheat grants 1.45x punish vulnerability")

	# 7. Lethal hit -> Death_Liberation -> unlocks Floor 3 Conservatory Lift!
	boss.hurtbox.receive_hit(HitData.create(9999.0, HitData.HitStrength.HEAVY, 6.0, Vector3.FORWARD, player, 100.0, true))
	await _step_physics(4)
	_assert(boss.health.is_dead and boss.state_machine.get_current_state_name() == &"Death_Liberation", "Lethal hit enters Death_Liberation")

	await _step_physics(115)
	_assert(arena.lift_unlocked and arena.lift_exit_door.is_unlocked, "Floor 3 Conservatory Lift unlocked after Floor 2 Plant Liberation")
	_assert(ui.hud._context_pill.action_text.contains("CONSERVATORY LIFT"), "HUD prompts BOARD CONSERVATORY LIFT")

	arena.queue_free()
	await _step_physics(2)

	if _failures > 0:
		print("=== CONDUIT-CENTIPEDE BOSS TESTS FAILED (%d failures) ===" % _failures)
		quit(1)
	else:
		print("=== ALL CONDUIT-CENTIPEDE BOSS TESTS PASSED ===")
		quit(0)
