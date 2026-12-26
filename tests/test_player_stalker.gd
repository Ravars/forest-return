extends SceneTree
## Bamboo Stalker: form swap, combo, tip hits and joints, vault, grove, dash, death, bosses, hub and co-op.
## Run in real time (hit-stop uses the wall clock): godot --headless --path . -s tests/test_player_stalker.gd

const ENEMY := preload("res://scenes/enemies/compactor/compactor.tscn")
var _fails := 0
var _world: Node3D
var _hero: PlayerStalker


func _initialize() -> void:
	call_deferred(&"_run")


func _check(ok: bool, what: String) -> void:
	print(("[PASS] " if ok else "[FAIL] ") + what)
	if not ok:
		_fails += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


## `gap` is the room between the player at the middle and the near side of the enemy.
func _dummy(gap: float, dir: Vector3 = Vector3.FORWARD) -> EnemyBase:
	var e := ENEMY.instantiate() as EnemyBase
	e.position = Vector3(20, 0, 20)
	_world.add_child(e)
	e.global_position = dir * (gap + PlayerStalker._half_width(e.hurtbox)) + Vector3.UP * 0.05
	e.health.max_health = 1000.0
	e.health.current_health = 1000.0
	e.set_physics_process(false)
	return e


func _lost(e: EnemyBase) -> float:
	return 1000.0 - e.health.current_health


func _reset() -> void:
	for e in get_nodes_in_group(&"enemies"):
		e.queue_free()
	_hero.input_controller.set_simulated_move(Vector3.ZERO)
	_hero.state_machine.transition_to(&"Idle_Combat", {}, true)
	_hero.movement.halt_immediately()
	_hero.take_joints()
	_hero._since_joint = 1.0
	if is_instance_valid(_hero._grove):
		_hero._grove.free()
	_hero.global_position = Vector3(0, 0.05, 0)
	_hero.movement.snap_face_direction(Vector3.FORWARD)
	_hero.health.current_health = 80.0
	await _frames(45)


func _run() -> void:
	_world = Node3D.new()
	root.add_child(_world)
	var floor_body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(80, 1, 80)
	col.shape = box
	col.position.y = -0.5
	floor_body.add_child(col)
	_world.add_child(floor_body)
	await _test_form()
	await _test_combo()
	await _test_vault()
	await _test_grove()
	await _test_survival()
	_world.queue_free()
	await _frames(3)
	await _test_bosses()
	await _test_hub()
	print("STALKER TEST: %s" % ("ALL PASSED" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


func _test_form() -> void:
	var tank := PlayerForms.get_scene(PlayerForms.TANK).instantiate() as PlayerTank
	tank.name = "PlayerTank"
	_world.add_child(tank)
	await _frames(2)
	tank.health.current_health = tank.health.max_health * 0.5
	_hero = PlayerForms.swap(tank, PlayerForms.STALKER) as PlayerStalker
	await _frames(2)
	_check(_hero != null and _hero.name == &"PlayerTank" and not is_instance_valid(tank), "swap() replaces the body under the same name")
	_check(is_equal_approx(_hero.health.current_health, _hero.health.max_health * 0.5), "swap() keeps the health ratio")
	_hero.input_controller.use_simulated_input = true
	var ap := _hero.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var clips: Array = [&"Idle_Combat", &"Move_Run", &"Dash_RootStep", &"Dash_Recover", &"Heavy_ChargeStart", &"Heavy_ChargeLoop", &"Heavy_ChargeWalk", &"Hit_Light", &"Hit_Heavy", &"Death_Collapse", &"Rebirth_Rise"]
	for a: PlayerAttackData in _hero.combo_attacks + [_hero.dash_attack, _hero.heavy_attack, _hero.special_attack]:
		clips.append(a.animation_name)
	var missing := clips.filter(func(c: StringName) -> bool: return not ap.has_animation("Stalker_" + c))
	_check(missing.is_empty(), "Every clip exists %s" % [missing])
	_check(UITokens.portrait(FormSelectButton.PORTRAITS[PlayerForms.STALKER]) != null, "Has a portrait")


func _test_combo() -> void:
	# The tip is stronger than the shaft and lights a joint.
	await _reset()
	var e := _dummy(0.3)
	await _frames(3)
	_hero.state_machine.transition_to(&"Combo_Attack", {"combo_index": 0}, true)
	await _frames(26)
	_check(is_equal_approx(_lost(e), 13.0) and _hero.joints == 0, "Close thrust: plain damage, no joint (%.1f, %d)" % [_lost(e), _hero.joints])
	await _reset()
	e = _dummy(1.9)
	await _frames(3)
	_hero.state_machine.transition_to(&"Combo_Attack", {"combo_index": 0}, true)
	await _frames(26)
	_check(is_equal_approx(_lost(e), 13.0 * _hero.tip_multiplier) and _hero.joints == 1, "Tip thrust: more damage and a joint (%.1f, %d)" % [_lost(e), _hero.joints])

	# The lunge keeps its distance, the whirl reaches behind and hits twice.
	_check(_hero.gap_to(e.hurtbox) > _hero.tip_distance, "The lunge stops at spear length (%.2f)" % _hero.gap_to(e.hurtbox))
	await _reset()
	e = _dummy(1.0, Vector3.BACK)
	await _frames(3)
	_hero.state_machine.transition_to(&"Combo_Attack", {"combo_index": 2}, true)
	await _frames(36)
	_check(_lost(e) >= 10.0, "Whirl hits behind (%.1f)" % _lost(e))
	await _reset()
	e = _dummy(0.6)
	await _frames(3)
	_hero.state_machine.transition_to(&"Combo_Attack", {"combo_index": 2}, true)
	await _frames(36)
	_check(is_equal_approx(_lost(e), 20.0), "Whirl hits twice (%.1f)" % _lost(e))

	# The thrust is narrow and the sweep is wide.
	for step in 2:
		await _reset()
		e = _dummy(1.0, Vector3(1, 0, -0.45).normalized())
		_hero.stats.aim_assist_half_angle = 1.0
		await _frames(3)
		_hero.state_machine.transition_to(&"Combo_Attack", {"combo_index": step, "aim_direction": Vector3.FORWARD}, true)
		await _frames(28)
		_check((_lost(e) > 0.0) == (step == 1), "%s an enemy at the side (%.1f)" % ["Sweep hits" if step == 1 else "Thrust misses", _lost(e)])
	_hero.stats.aim_assist_half_angle = 48.0

	# The whole combo through real input, held at spear length, fills the joints.
	await _reset()
	e = _dummy(1.7)
	var steps := {}
	for i in 130:
		if i % 8 == 0:
			_hero.input_controller.press_simulated_action(&"attack_light")
		await physics_frame
		_hero.input_controller.release_simulated_action(&"attack_light")
		if _hero.state_machine.get_current_state_name() == &"Combo_Attack":
			steps[_hero.state_machine.current_state._attack.attack_name] = true
	_check(steps.size() == 4, "Input chains all four steps %s" % [steps.keys()])
	_check(_hero.joints == PlayerStalker.MAX_JOINTS, "Fighting at spear length fills the joints (%d)" % _hero.joints)
	_hero.state_machine.transition_to(&"Idle_Combat", {}, true)
	e.global_position = Vector3(20, 0.05, 20)
	await _frames(3)
	_hero._joint_left = 0.05
	await _frames(12)
	_check(_hero.joints == 0, "Joints go out after a while")


func _test_vault() -> void:
	# An uncharged vault lands in front of the enemy; a charged one passes over what is near and lands on what is far.
	await _reset()
	var near := _dummy(0.8)
	await _frames(3)
	_hero.state_machine.transition_to(&"Heavy_ReleaseSlam", {"charge_ratio": 0.0, "perfect": false, "aim_direction": Vector3.FORWARD}, true)
	await _frames(60)
	_check(is_equal_approx(_lost(near), 32.0), "Short vault stabs the enemy ahead (%.1f)" % _lost(near))

	await _reset()
	await _frames(3)
	_hero.state_machine.transition_to(&"Heavy_ReleaseSlam", {"charge_ratio": 1.0, "perfect": false, "aim_direction": Vector3.FORWARD}, true)
	await _frames(3)
	near = _dummy(1.8)
	await _frames(16)
	_check(_hero.hurtbox.invulnerable and _hero.collision_mask == PlayerBase.GHOST_MASK, "Untouchable in the air")
	await _frames(60)
	_check(absf(_hero.global_position.z + 6.4) < 0.7, "Full charge vaults about 6.4 m, over the enemy (z %.2f)" % _hero.global_position.z)
	_check(not _hero.hurtbox.invulnerable and _hero.collision_mask == PlayerBase.BODY_MASK, "Hurtbox and collision restored")

	# Joints are spent: more damage, and bamboo with all three.
	await _reset()
	near = _dummy(1.0)
	await _frames(3)
	_hero.joints = 3
	_hero._joint_left = 7.0
	_hero.state_machine.transition_to(&"Heavy_ReleaseSlam", {"charge_ratio": 0.0, "perfect": false, "aim_direction": Vector3.FORWARD}, true)
	await _frames(60)
	_check(is_equal_approx(_lost(near), 32.0 * 1.6 + 20.0) and _hero.joints == 0, "Three joints: 60%% more and bamboo (%.1f)" % _lost(near))

	# Interrupted in the air, nothing stays switched on.
	await _reset()
	_hero.state_machine.transition_to(&"Heavy_ReleaseSlam", {"charge_ratio": 1.0, "perfect": false, "aim_direction": Vector3.FORWARD}, true)
	await _frames(14)
	_hero.state_machine.transition_to(&"Idle_Combat", {}, true)
	await _frames(45)
	_check(not _hero.hurtbox.invulnerable and _hero.collision_mask == PlayerBase.BODY_MASK, "Leaving mid-air restores everything")

	# Real button: hold and release.
	await _reset()
	_hero.input_controller.press_simulated_action(&"attack_heavy")
	await _frames(70)
	_check(_hero.state_machine.get_current_state_name() == &"Heavy_Charge", "Holding charges (%s)" % _hero.state_machine.get_current_state_name())
	_hero.input_controller.release_simulated_action(&"attack_heavy")
	await _frames(70)
	_check(_hero.global_position.z < -4.0, "Releasing vaults (z %.2f)" % _hero.global_position.z)


func _test_grove() -> void:
	await _reset()
	var e := _dummy(0.6)
	await _frames(3)
	_hero.joints = 2
	_hero._joint_left = 7.0
	_hero.state_machine.transition_to(&"Special_RootSlam", {}, true)
	await _frames(62)
	_check(is_equal_approx(_lost(e), 26.0), "Grove Burst hits around (%.1f)" % _lost(e))
	_check(not _hero.can_use_special() and _hero.joints == 0, "Starts its cooldown and uses the joints")
	var grove := _hero._grove
	_check(is_instance_valid(grove) and is_equal_approx(snappedf(grove._life, 0.5), 4.5), "The grove stands longer with joints")
	e.global_position = Vector3(BambooGrove.RADIUS, 0.05, 0)
	var before := _lost(e)
	await _frames(45)
	_check(_lost(e) > before, "The grove whips who touches it (%.1f)" % (_lost(e) - before))
	_check(e.velocity.x >= 0.0, "It pushes outwards")
	e.global_position = Vector3(6, 0.05, 0)
	before = _lost(e)
	await _frames(45)
	_check(is_equal_approx(_lost(e), before), "Far enemies are left alone")
	await _frames(240)
	_check(not is_instance_valid(grove), "The grove withers")


func _test_survival() -> void:
	await _reset()
	_check(_hero.can_dash(), "Dash ready")
	_hero.input_controller.set_simulated_move(Vector3.FORWARD)
	_hero.state_machine.transition_to(&"Dash_RootStep", {}, true)
	await _frames(2)
	var before := _hero.health.current_health
	_hero.hurtbox.receive_hit(HitData.create(10.0, 1, 1.0, Vector3.BACK, _world))
	_check(is_equal_approx(_hero.health.current_health, before), "Dash is untouchable")
	await _reset()
	var dead := [false]
	_hero.player_died.connect(func() -> void: dead[0] = true)
	_hero.joints = 3
	_hero._joint_left = 7.0
	_hero.hurtbox.receive_hit(HitData.create(999.0, 2, 1.0, Vector3.BACK, _world))
	await _frames(110)
	_check(dead[0] and _hero.health.is_dead, "The Stalker can die")
	_hero.revive_at(Vector3(2, 0.05, 2), 0.5)
	await _frames(120)
	_check(not _hero.health.is_dead and _hero.joints == 0 and _hero.collision_mask == PlayerBase.BODY_MASK and _hero.state_machine.get_current_state_name() == &"Idle_Combat", "Revives ready to fight")


func _test_bosses() -> void:
	PlayerForms.select(0, PlayerForms.STALKER)
	for path: String in ["res://scenes/rooms/floor1_boss_fight.tscn", "res://scenes/rooms/floor2_boss_fight.tscn", "res://scenes/rooms/floor3_boss_fight.tscn"]:
		var arena := (load(path) as PackedScene).instantiate()
		root.add_child(arena)
		await _frames(8)
		var hero := get_nodes_in_group(&"player")[0] as PlayerStalker
		var boss: EnemyBase = arena.get(&"boss")
		_check(hero != null and boss != null, "%s runs with the Stalker" % path.get_file())
		if boss != null:
			boss.hurtbox.invulnerable = false
			_check(PlayerStalker._half_width(boss.hurtbox) < 6.0, "Spear distance works on %s (%.2f)" % [boss.name, PlayerStalker._half_width(boss.hurtbox)])
		arena.queue_free()
		await _frames(4)


func _test_hub() -> void:
	var csm := root.get_node("CoopSessionManager")
	csm.assign_slot(1, csm.DeviceType.JOYPAD, 0, "Sim")
	PlayerForms.select(0, PlayerForms.STALKER)
	PlayerForms.select(1, PlayerForms.ROSE)
	var room := (load("res://scenes/rooms/base_level.tscn") as PackedScene).instantiate()
	root.add_child(room)
	await _frames(10)
	var forms := {}
	for p: PlayerBase in get_nodes_in_group(&"player"):
		forms[p.player_index] = p.stats.form_id
	_check(forms.get(0) == PlayerForms.STALKER and forms.get(1) == PlayerForms.ROSE, "Co-op mixes forms %s" % [forms])
	_check(room.find_children("*Stalker*", "FormPedestal", true, false).size() == 1, "The Stalker has a pedestal")
	csm.reset_to_solo()
	PlayerForms.select(0, PlayerForms.TANK)
	PlayerForms.select(1, PlayerForms.TANK)
	room.queue_free()
	await _frames(3)
