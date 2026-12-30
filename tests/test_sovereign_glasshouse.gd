extends SceneTree
## Headless checks for B3 — The Sovereign Glasshouse. Run one part: -- setup|light|shields|phases|tendrils|ending

const SCENE := "res://scenes/rooms/floor3_boss_fight.tscn"

var _failures: int = 0
var arena: SovereignGlasshouseArenaController
var boss: SovereignGlasshouseBoss
var player: PlayerBase


func _init() -> void:
	_run.call_deferred()


func _assert(cond: bool, msg: String) -> void:
	print("  [PASS] " if cond else "  [FAIL] ", msg)
	if not cond:
		_failures += 1


func _step(frames: int) -> void:
	for i in frames:
		await physics_frame


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var part: String = args[0] if not args.is_empty() else "all"
	for name: String in ["setup", "light", "shields", "phases", "tendrils", "ending"]:
		if part == "all" or part == name:
			print("--- ", name)
			await _open(name == "setup")
			await call("_part_" + name)
			arena.queue_free()
			await _step(4)
	print("=== SOVEREIGN GLASSHOUSE: %s ===" % ("%d FAILURES" % _failures if _failures > 0 else "ALL PASSED"))
	quit(1 if _failures > 0 else 0)


func _open(intro: bool) -> void:
	arena = (load(SCENE) as PackedScene).instantiate()
	arena.auto_change_scene_on_exit = false
	arena.play_intro = intro
	root.add_child(arena)
	await _step(6)
	boss = arena.boss
	player = arena.player as PlayerBase
	player.health.max_health = 9999.0
	player.health.current_health = 9999.0
	_hush()


## Keeps the AI from choosing attacks while a part drives the boss itself.
func _hush() -> void:
	boss._state_delay_remaining = 999.0


func _go(state: StringName) -> void:
	boss.ai.string_remaining = 9
	boss.state_machine.transition_to(state, {}, true)


func _state() -> StringName:
	return boss.state_machine.get_current_state_name()


func _put(x: float, z: float) -> void:
	player.global_position = Vector3(x, 0.05, z)
	player.velocity = Vector3.ZERO


func _lost(frames: int) -> float:
	var before := player.health.current_health
	await _step(frames)
	return before - player.health.current_health


func _hit(damage: float, heavy: bool = false) -> void:
	boss.hurtbox.receive_hit(HitData.create(damage, HitData.HitStrength.HEAVY if heavy else HitData.HitStrength.LIGHT, 2.0, Vector3.FORWARD, player, 0.0))


func _part_setup() -> void:
	_assert(_state() == &"Intro_Awaken" and boss.hurtbox.invulnerable, "Wakes up untouchable")
	for clip: StringName in [&"Idle", &"Turn_Step", &"Intro_Awaken", &"Beam_Charge_L", &"Beam_Charge_R", &"Beam_Sweep_L", &"Beam_Sweep_R", &"Rotor_Charge", &"Rotor_Spin_L", &"Rotor_Spin_R", &"Shield_Raise", &"Shield_Spin_L", &"Shield_Spin_R", &"Shield_Lower", &"Crush_Slam", &"Sap_Rain", &"Vine_Call", &"Vent_Loop", &"Stagger_Fall", &"Stagger_Loop", &"Stagger_Rise", &"Dome_Crack", &"Dome_Shatter", &"Death_Liberation"]:
		if not boss.anim_controller.has_clip(clip):
			_assert(false, "Clip %s exists" % clip)
	var ui := arena.get_node("GameUI") as GameUIController
	_assert(ui.hud._boss_container.visible and ui.hud._boss_note.text.contains("SHIELDS 3/3"), "Boss bar shows the shields")
	_assert(ui.hud._room_label.text == "FL-03 · BOSS", "Room code (got %s)" % ui.hud._room_label.text)
	_assert(boss.hatches.size() == 6 and not arena.exit_door.is_unlocked, "Six hatches, exit locked")
	_assert(not boss.vfx._meshes[&"Sov_Bloom"].visible and boss.vfx._meshes[&"Sov_Glass"].visible, "The dome is whole")
	await _step(200)
	_assert(_state() == &"Idle" and not boss.hurtbox.invulnerable, "Then it can be hit")
	_put(6.0, -1.0)
	await _step(150)
	_assert(boss.movement.get_forward().dot(Vector3.RIGHT) > 0.95, "Turns on the spot after the player")
	_assert(Vector2(boss.global_position.x, boss.global_position.z + 1.0).length() < 0.05, "Never leaves its socket")


func _part_light() -> void:
	_put(0.0, 6.0)
	_go(&"Beam_Sweep")
	_assert(await _lost(60) == 0.0, "The fan warns first")
	var hurt := await _lost(125)
	_assert(is_equal_approx(hurt, player.damage_taken_from(boss.boss_data.beam_damage)), "One pass burns once (%.1f)" % hurt)
	_put(0.0, -7.0)
	boss.sensor.set_target(null)
	_put(0.0, 6.0)
	_go(&"Beam_Sweep")
	await _step(30)
	_put(0.0, -7.0)
	_assert(await _lost(170) == 0.0, "Behind the throne the beam cannot reach")
	_put(0.0, 3.4)
	_go(&"Crush_Slam")
	_assert(await _lost(50) == 0.0, "The slam warns first")
	hurt = await _lost(20)
	_assert(hurt >= player.damage_taken_from(boss.boss_data.slam_damage), "The slam hits anyone close (%.1f)" % hurt)
	await _step(60)
	boss.current_phase = 2
	_hush()
	_put(0.0, 6.0)
	_go(&"Solar_Spokes")
	hurt = await _lost(100)
	_assert(is_equal_approx(hurt, player.damage_taken_from(boss.boss_data.spoke_damage)), "A spoke burns once (%.1f)" % hurt)
	_go(&"Solar_Spokes")
	await _step(20)
	var gap := Vector3(0.0, 0.0, 7.0).rotated(Vector3.UP, PI / 8.0)
	_put(gap.x, gap.z - 1.0)
	_assert(await _lost(70) == 0.0, "Between two spokes is safe")
	boss.current_phase = 3
	_put(0.0, 6.0)
	_go(&"Solar_Rotor")
	_assert(await _lost(70) == 0.0, "The rotor starts with the player between its arms")
	hurt = await _lost(330)
	_assert(hurt >= player.damage_taken_from(boss.boss_data.rotor_damage), "Standing still in it burns (%.1f)" % hurt)
	_put(0.0, 6.0)
	_go(&"Sap_Rain")
	await _step(30)
	hurt = await _lost(75)
	_assert(hurt >= player.damage_taken_from(boss.boss_data.sap_damage), "Sap falls on the player (%.1f)" % hurt)


func _part_shields() -> void:
	_go(&"Shield_Carousel")
	await _step(58)
	_assert(boss.shields_raised, "Shields are up")
	# Shade: stay behind shield 0 for two flashes, then step out.
	var hurt := 0.0
	for i in 230:
		var out := boss.get_shield_direction(0) * 5.0
		_put(out.x, out.z - 1.0)
		hurt += await _lost(1)
	_assert(hurt == 0.0, "The shade of a shield is safe (%.1f)" % hurt)
	var hp := boss.health.current_health
	_hit(20.0)
	_assert(boss.health.current_health == hp and boss._shield_health[0] < boss.boss_data.shield_health, "Blows from the shade land on the shield")
	hurt = 0.0
	for i in 120:
		var out := boss.get_shield_direction(0).rotated(Vector3.UP, PI / 3.0) * 5.0
		_put(out.x, out.z - 1.0)
		hurt += await _lost(1)
	_assert(hurt >= player.damage_taken_from(boss.boss_data.sunburst_damage), "Out in the light it burns (%.1f)" % hurt)
	_hit(20.0)
	_assert(boss.health.current_health < hp, "Blows through a gap reach the boss")
	var behind := boss.get_shield_direction(0) * 5.0
	_put(behind.x, behind.z - 1.0)
	_hit(100.0, true)
	_assert(not boss.is_shield_intact(0) and _state() == &"Stagger", "Breaking a shield topples the boss (%s)" % _state())
	_assert(is_equal_approx(boss.health.damage_multiplier, 1.08 * 1.5), "It takes more damage meanwhile (%.2f)" % boss.health.damage_multiplier)
	_assert((arena.get_node("GameUI") as GameUIController).hud._boss_note.text.contains("2/3"), "The boss bar counts it")
	await _step(150)
	_assert(_state() == &"Idle" and is_equal_approx(boss.health.damage_multiplier, 1.08), "It gets up again")
	boss.damage_shield(1, HitData.create(999.0))
	boss.damage_shield(2, HitData.create(999.0))
	boss.ai._cooldowns.clear()
	_assert(not boss.ai.get_attack_weights(6.0).has(&"Shield_Carousel"), "Without shields it cannot flash")
	boss.state_machine.transition_to(&"Idle")
	boss.ai.add_poise(9999.0)
	_assert(_state() != &"Stagger", "Right after a stagger its poise holds")
	await _step(int((boss.boss_data.shield_break_stagger + BossGuard.POISE_REST) * 60.0) + 10)
	_hush()
	boss.state_machine.transition_to(&"Idle")
	boss.ai.add_poise(9999.0)
	_assert(_state() == &"Stagger", "Later poise breaks it")
	# It answers whoever stays close: guard up, then the slam.
	_put(0.0, 3.0)
	await _step(int(boss.boss_data.stagger_duration * 60.0) + 6)
	boss._state_delay_remaining = 0.0
	_assert(boss.ai.choose_next_attack() == &"Crush_Slam" and boss.guard.is_up(), "After a stagger it makes room")
	var before := boss.health.current_health
	_hit(20.0)
	var glanced := before - boss.health.current_health
	_assert(glanced > 0.0 and glanced < 10.0, "Blows glance off its guard (%.1f)" % glanced)
	_hush()


func _part_phases() -> void:
	_assert(not boss.ai.get_attack_weights(6.0).has(&"Sap_Rain"), "Phase 1 has no sap")
	_hit(boss.health.max_health * 0.41)
	_assert(boss.current_phase == 2 and _state() == &"Dome_Crack" and boss.hurtbox.invulnerable, "60%: the dome cracks")
	await _step(95)
	_assert(boss.get_living_tendril_count() == 2, "Two tendrils come up")
	await _step(60)
	_assert(not boss.hurtbox.invulnerable, "Then it can be hit again")
	boss.ai._cooldowns.clear()
	var weights := boss.ai.get_attack_weights(6.0)
	_assert(weights.has(&"Sap_Rain") and weights.has(&"Solar_Spokes") and weights.has(&"Vine_Call") and not weights.has(&"Solar_Rotor"), "Phase 2 attacks")
	var warded := boss.health.current_health
	_hit(500.0)
	_assert(boss.is_warded() and boss.ward.is_up and boss.health.current_health == warded, "While its roots stand nothing hurts it")
	for tendril: SovereignTendril in boss.tendrils.duplicate():
		tendril.hurtbox.receive_hit(HitData.create(999.0, HitData.HitStrength.HEAVY, 2.0, Vector3.FORWARD, player))
	await _step(2)
	_assert(not boss.is_warded() and not boss.ward.is_up, "Both cut: the ward breaks")
	_assert(is_equal_approx(warded - boss.health.current_health, boss.boss_data.root_tear_damage * 2.0), "Each root torn out hurts it")
	_assert(not boss.ai.get_attack_weights(6.0).has(&"Vine_Call"), "No new roots for a while")
	_hit(boss.health.max_health * 0.35)
	_assert(boss.current_phase == 3 and _state() == &"Dome_Shatter", "25%: the dome shatters")
	await _step(75)
	_assert(not boss.vfx._meshes[&"Sov_Glass"].visible and boss.vfx._meshes[&"Sov_Vines"].visible, "Glass gone, vines out")
	await _step(100)
	boss.ai._cooldowns.clear()
	_assert(boss.ai.get_attack_weights(6.0).has(&"Solar_Rotor"), "Phase 3 adds the rotor")
	# The vines strike at anyone close, after showing their lane.
	_hush()
	_go(&"Idle")
	var lane := boss.vines.get_direction(0) * 4.0
	_put(lane.x, lane.z - 1.0)
	await _step(4)
	_assert(boss.vines.is_winding_up(), "A vine rears up when the player comes close")
	_assert(await _lost(int(boss.boss_data.vine_windup * 60.0) - 12) == 0.0, "It shows its lane first")
	var lashed := await _lost(20)
	_assert(is_equal_approx(lashed, player.damage_taken_from(boss.boss_data.vine_damage)), "Then it lashes (%.1f)" % lashed)
	_put(0.0, 8.4)
	_assert(await _lost(200) == 0.0 and not boss.vines.is_winding_up(), "Out of reach it leaves the player alone")


func _part_tendrils() -> void:
	boss.current_phase = 2
	_put(0.0, 8.4)
	_assert(boss.call_tendrils() == 2, "Two hatches open")
	var tendril := boss.tendrils[0]
	_assert(tendril.global_position.distance_to(Vector3(0.0, 0.0, 8.4)) < 0.1, "The nearest hatch first")
	_assert(await _lost(55) == 0.0, "Cracks warn first")
	var hurt := await _lost(20)
	_assert(is_equal_approx(hurt, player.damage_taken_from(boss.boss_data.tendril_erupt_damage)), "Standing on the hatch hurts (%.1f)" % hurt)
	_assert(tendril.global_position.y > -0.05, "It stays rooted")
	_put(0.0, 5.4)
	for i in 240:
		if tendril.state_machine.get_current_state_name() == &"Snap":
			break
		await physics_frame
	_assert(tendril.state_machine.get_current_state_name() == &"Snap", "It bites at a player in reach")
	hurt = await _lost(56)
	_assert(hurt >= player.damage_taken_from(boss.boss_data.tendril_snap_damage), "The bite lands along its lane (%.1f)" % hurt)
	await _step(20)
	_assert(tendril.health.damage_multiplier > 1.4, "Its teeth are stuck")
	var hp := boss.health.current_health
	tendril.hurtbox.receive_hit(HitData.create(999.0, HitData.HitStrength.HEAVY, 2.0, Vector3.FORWARD, player))
	_assert(is_equal_approx(hp - boss.health.current_health, boss.boss_data.root_tear_damage), "Tearing it out hurts the boss")
	await _step(110)
	_assert(not is_instance_valid(tendril) and boss.get_living_tendril_count() == 1, "It withers away")
	var other := boss.tendrils[0]
	var light := boss.trace_light([(other.global_position - boss.global_position).normalized()])
	for i in 2:
		boss.burn(light, 0.5, {}, 0.0, 1.0)
	_assert(other.health.is_dead, "The boss's own beam cuts tendrils")


func _part_ending() -> void:
	boss.current_phase = 2
	boss.call_tendrils()
	await _step(80)
	boss.dismiss_tendrils()
	await _step(2)
	var done: Array[int] = [0]
	arena.boss_fight_completed.connect(func(_b: SovereignGlasshouseBoss) -> void: done[0] += 1)
	_hit(99999.0)
	_assert(_state() == &"Death_Liberation" and boss.current_phase == 2, "A killing blow goes straight to the ending")
	await _step(110)
	_assert(boss.vfx._meshes[&"Sov_Bloom"].visible, "It blooms")
	_assert(get_nodes_in_group(&"enemies").filter(func(n: Node) -> bool: return n is SovereignTendril).is_empty(), "The tendrils withdraw")
	_assert(not arena.is_exit_open, "The exit waits for the seed")
	await _step(160)
	var ui := arena.get_node("GameUI") as GameUIController
	_assert(done[0] == 1 and arena.exit_door.is_unlocked and ui.hud._context_pill.action_text.contains("FALSE DESERT"), "The way to Floor 4 opens")
	var left: Array[int] = [0]
	arena.exit_entered.connect(func() -> void: left[0] += 1)
	_put(0.0, -9.4)
	await _step(40)
	arena.exit_door.interact(player)
	_assert(left[0] == 1, "Interacting at the seed's pedestal leaves the room")
