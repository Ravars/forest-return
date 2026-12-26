extends SceneTree
## Headless verification test for 07 — The Sap-Siphon (Floor 2 Support / Buffer).

const SAP_SIPHON_SCENE := "res://scenes/enemies/sap_siphon/sap_siphon.tscn"
const COMPACTOR_SCENE := "res://scenes/enemies/compactor/compactor.tscn"

var _failures: int = 0


func _init() -> void:
	call_deferred(&"_run_tests")


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("  [PASS] ", message)
	else:
		_failures += 1
		push_error("  [FAIL] " + message)
		print("  [FAIL] ", message)


func _step_physics(frames: int) -> void:
	for _i in range(frames):
		await physics_frame


func _make_floor(parent: Node) -> StaticBody3D:
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(50.0, 1.0, 50.0)
	col.shape = box
	col.position = Vector3(0.0, -0.5, 0.0)
	floor_body.add_child(col)
	parent.add_child(floor_body)
	return floor_body


func _make_dummy_player(parent: Node, pos: Vector3) -> Node3D:
	var player := CharacterBody3D.new()
	player.name = "DummyPlayer"
	player.collision_layer = 2
	player.collision_mask = 1
	player.add_to_group(&"player")
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.45
	cap.height = 1.6
	col.shape = cap
	col.position = Vector3(0.0, 0.8, 0.0)
	player.add_child(col)

	var hc := HealthComponent.new()
	hc.name = "HealthComponent"
	player.add_child(hc)
	hc.initialize(100.0)

	parent.add_child(player)
	player.global_position = pos
	return player


func _run_tests() -> void:
	print("=== Running 07 — The Sap-Siphon Verification Suite ===")

	var arena := Node3D.new()
	arena.name = "TestArena"
	root.add_child(arena)
	_make_floor(arena)

	var packed := load(SAP_SIPHON_SCENE) as PackedScene
	_assert(packed != null, "Loaded sap_siphon.tscn")
	if packed == null:
		quit(1)
		return

	var siphon := packed.instantiate() as SapSiphonEnemy
	arena.add_child(siphon)
	siphon.global_position = Vector3(0.0, 0.0, 0.0)
	await _step_physics(4)

	# 1. Verify all 9 SapSiphon_* animation clips exist
	var expected_clips := [
		&"Idle_Hover", &"Move_Glide", &"Move_Flee",
		&"Tether_Windup", &"Tether_ChannelLoop", &"Tether_BreakStagger",
		&"GlassCrack_Stagger", &"Hit_React", &"Death_HealingMist"
	]
	var missing: Array[StringName] = []
	for clip in expected_clips:
		if not siphon.anim_controller.has_clip(clip):
			missing.append(clip)
	_assert(missing.is_empty(), "All 9 SapSiphon_* animation clips bound (missing=%s)" % [str(missing)])
	_assert(siphon.state_machine.get_current_state_name() == &"Idle_Hover", "Starts in Idle_Hover with no player")
	_assert(siphon.floor_spotlight.visible, "Downward Bio-Mint FloorSpotlight visible while hovering")

	# 2. Add a frontline ally + player at safe range -> Tether_Windup -> Tether_ChannelLoop
	var ally_packed := load(COMPACTOR_SCENE) as PackedScene
	var ally := ally_packed.instantiate() as EnemyBase
	arena.add_child(ally)
	ally.global_position = Vector3(0.0, 0.0, -4.5)
	await _step_physics(3)
	# Slightly injure ally so we can verify tether regeneration
	ally.health.current_health = ally.health.max_health - 10.0
	var ally_hp_before := ally.health.current_health

	var player := _make_dummy_player(arena, Vector3(0.0, 0.0, -13.0))
	var player_health := player.get_node("HealthComponent") as HealthComponent

	var saw_windup := false
	var saw_channel := false
	for _i in range(90):
		await _step_physics(1)
		var st := siphon.state_machine.get_current_state_name()
		if st == &"Tether_Windup":
			saw_windup = true
		elif st == &"Tether_ChannelLoop":
			saw_channel = true
			break

	_assert(saw_windup, "Entered Tether_Windup targeting frontline ally")
	_assert(saw_channel, "Entered Tether_ChannelLoop")
	_assert(siphon.tethered_ally == ally, "Tethered to frontline ally")
	_assert(is_equal_approx(ally.health.damage_multiplier, 0.55), "Ally granted 45%% damage reduction shield (mult=%.2f)" % ally.health.damage_multiplier)

	_assert(siphon.vfx._strand.visible and ally.has_node("SapSiphonShieldAura"), "Sap strand and leaf shield are drawn on the ally")

	# Step 30 physics frames (~0.5s) to verify passive ally healing
	await _step_physics(30)
	_assert(ally.health.current_health > ally_hp_before, "Tether regenerated injured ally HP (%.1f -> %.1f, state=%s, siphon=%s, player=%s, ally=%s)" % [ally_hp_before, ally.health.current_health, str(siphon.state_machine.get_current_state_name()), str(siphon.global_position), str(player.global_position), str(ally.global_position)])

	# 3. Heavy hit during Tether_ChannelLoop snaps tether into Tether_BreakStagger
	var heavy_hit := HitData.create(12.0, HitData.HitStrength.HEAVY, 6.0, Vector3.BACK, player, 30.0, true)
	siphon.hurtbox.receive_hit(heavy_hit)
	await _step_physics(2)
	_assert(siphon.state_machine.get_current_state_name() == &"Tether_BreakStagger", "Heavy hit during channel triggers Tether_BreakStagger (got=%s)" % str(siphon.state_machine.get_current_state_name()))
	_assert(siphon.tethered_ally == null, "Tether released on Tether_BreakStagger")
	_assert(is_equal_approx(ally.health.damage_multiplier, 1.0), "Ally damage_multiplier restored to 1.0 after tether break")

	await _step_physics(2)
	_assert(not siphon.vfx._strand.visible and siphon.vfx._aura == null, "Strand and shield let go when the tether breaks")

	# Wait for Tether_BreakStagger to finish
	await _step_physics(35)

	# 4. Player dives close -> triggers Move_Flee and increases distance
	player.global_position = siphon.global_position + Vector3(0.0, 0.0, -2.2)
	await _step_physics(4)
	_assert(siphon.state_machine.get_current_state_name() == &"Move_Flee", "Approaching player triggers Move_Flee")
	var dist_before_flee := siphon.global_position.distance_to(player.global_position)
	await _step_physics(25)
	var dist_after_flee := siphon.global_position.distance_to(player.global_position)
	_assert(dist_after_flee > dist_before_flee + 0.5, "Sap-Siphon flees away from player (%.2f -> %.2f)" % [dist_before_flee, dist_after_flee])

	# 5. Drop below 50% HP -> triggers GlassCrack_Stagger
	var crack_hit := HitData.create(20.0, HitData.HitStrength.MID, 4.0, Vector3.BACK, player, 10.0, false)
	siphon.hurtbox.receive_hit(crack_hit)
	await _step_physics(2)
	_assert(siphon.is_glass_cracked, "50% HP threshold sets is_glass_cracked = true")
	_assert(siphon.state_machine.get_current_state_name() == &"GlassCrack_Stagger", "50% HP threshold transitions to GlassCrack_Stagger")
	_assert(is_equal_approx(siphon.get_active_shield_multiplier(), 0.75), "Cracked bell-jar degrades shield potency to 0.75")

	# 6. Lethal hit -> Death (Death_HealingMist) spawns SapHealingMistZone that heals player!
	var spawned_zones: Array[SapHealingMistZone] = []
	siphon.healing_mist_spawned.connect(func(z: SapHealingMistZone) -> void:
		spawned_zones.append(z)
	)
	# Keep player outside mist radius first so we can verify the zone exists before stepping in
	player.global_position = siphon.global_position + Vector3(0.0, 0.0, -5.0)
	player_health.current_health = 60.0
	var lethal_hit := HitData.create(200.0, HitData.HitStrength.HEAVY, 5.0, Vector3.BACK, player, 50.0, true)
	siphon.hurtbox.receive_hit(lethal_hit)
	await _step_physics(3)

	_assert(siphon.health.is_dead, "Sap-Siphon died on lethal hit")
	_assert(siphon.state_machine.get_current_state_name() == &"Death", "Transitioned to Death state")
	_assert(not siphon.floor_spotlight.visible, "FloorSpotlight turned off on death")
	_assert(spawned_zones.size() == 1 and is_instance_valid(spawned_zones[0]), "Spawned SapHealingMistZone on death (count=%d, valid=%s, hp=%.1f)" % [spawned_zones.size(), str(spawned_zones.size() > 0 and is_instance_valid(spawned_zones[0])), player_health.current_health])

	# Move injured player into the healing mist
	player.global_position = Vector3(siphon.global_position.x, 0.0, siphon.global_position.z)
	await _step_physics(6)
	_assert(is_equal_approx(player_health.current_health, 80.0), "Healing Mist healed injured player (+20 HP -> %.1f)" % player_health.current_health)

	# 7. Either end may be removed in the middle of a tether
	# Park player out of aggro range and return ally to Idle so Compactor's own recovery multiplier (1.3x) doesn't interfere.
	player.global_position = Vector3(0.0, 0.0, -30.0)
	ally.state_machine.transition_to(&"Idle", {}, true)
	ally.health.current_health = ally.health.max_health
	var second := packed.instantiate() as SapSiphonEnemy
	arena.add_child(second)
	second.global_position = ally.global_position + Vector3(3.0, 0.0, 0.0)
	second.attach_ally_tether(ally)
	await _step_physics(10)
	second.queue_free()
	await _step_physics(40)
	_assert(not ally.has_node("SapSiphonShieldAura") and is_equal_approx(ally.health.damage_multiplier, 1.0), "Removing the siphon clears its shield from the ally (aura=%s, mult=%.2f)" % [str(ally.has_node("SapSiphonShieldAura")), ally.health.damage_multiplier])
	var third := packed.instantiate() as SapSiphonEnemy
	arena.add_child(third)
	third.global_position = Vector3(3.0, 0.0, 0.0)
	third.state_machine.transition_to(&"Tether_ChannelLoop", {"ally": ally}, true)
	await _step_physics(10)
	ally.free()
	await _step_physics(40)
	_assert(third.tethered_ally == null and not third.vfx._strand.visible, "The strand goes when its ally is removed")

	arena.queue_free()
	await _step_physics(2)

	if _failures > 0:
		print("=== SAP-SIPHON TESTS FAILED (%d failures) ===" % _failures)
		quit(1)
	else:
		print("=== ALL SAP-SIPHON TESTS PASSED ===")
		quit(0)
