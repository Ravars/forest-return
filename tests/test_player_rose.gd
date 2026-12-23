extends SceneTree
## Briar Rose: form swap, combo with multi-hits, rosebuds and blooms, lance, tempest, dash charges, co-op.
## Run in real time (hit-stop uses the wall clock): godot --headless --path . -s tests/test_player_rose.gd

const ENEMY := preload("res://scenes/enemies/compactor/compactor.tscn")
var _fails := 0
var _world: Node3D
var _rose: PlayerRose


func _initialize() -> void:
	call_deferred(&"_run")


func _check(ok: bool, what: String) -> void:
	print(("[PASS] " if ok else "[FAIL] ") + what)
	if not ok:
		_fails += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _dummy(at: Vector3) -> EnemyBase:
	var e := ENEMY.instantiate() as EnemyBase
	_world.add_child(e)
	e.global_position = at
	e.health.max_health = 1000.0
	e.health.current_health = 1000.0
	e.set_physics_process(false)
	return e


func _buds(e: EnemyBase) -> int:
	var mark := RoseBudMark.find(e)
	return mark.count if mark != null else 0


func _reset() -> void:
	for e in get_nodes_in_group(&"enemies"):
		e.queue_free()
	_rose.input_controller.set_simulated_move(Vector3.ZERO)
	_rose.state_machine.transition_to(&"Idle_Combat", {}, true)
	_rose.movement.halt_immediately()
	_rose.global_position = Vector3(0, 0.05, 0)
	_rose.movement.snap_face_direction(Vector3.FORWARD)
	_rose.health.current_health = 50.0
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

	# Form swap: default stays Tank, a selected form replaces the placeholder in place.
	var tank := PlayerForms.get_scene(PlayerForms.TANK).instantiate() as PlayerTank
	tank.name = "PlayerTank"
	_world.add_child(tank)
	await _frames(2)
	_check(is_instance_valid(tank) and tank.stats.form_id == PlayerForms.TANK, "Tank stays the default form")
	tank.health.current_health = tank.health.max_health * 0.5
	_rose = PlayerForms.swap(tank, PlayerForms.ROSE) as PlayerRose
	await _frames(2)
	_check(_rose != null and _rose.name == &"PlayerTank" and not is_instance_valid(tank), "swap() replaces the body under the same name")
	_check(is_equal_approx(_rose.health.current_health, _rose.health.max_health * 0.5), "swap() keeps the health ratio")
	_check(get_nodes_in_group(&"player").size() == 1, "Only one body remains in the player group")
	_rose.input_controller.use_simulated_input = true

	# Every clip the states ask for exists.
	var ap := _rose.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var attacks: Array = _rose.combo_attacks.duplicate()
	attacks.append_array([_rose.dash_attack, _rose.heavy_attack, _rose.special_attack])
	for a: PlayerAttackData in attacks:
		_check(ap.has_animation("Rose_" + a.animation_name), "Clip Rose_%s exists" % a.animation_name)

	# Combo step 3 hits three times and plants three buds.
	await _reset()
	var e := _dummy(Vector3(0, 0.05, -1.8))
	await _frames(3)
	_rose.state_machine.transition_to(&"Combo_Attack", {"combo_index": 2}, true)
	await _frames(30)
	_check(is_equal_approx(e.health.current_health, 982.0), "Flurry deals 3 x 6 (hp %.1f)" % e.health.current_health)
	_check(_buds(e) == 3, "Flurry plants 3 buds (%d)" % _buds(e))

	# Whole combo through real input, buds are capped at five.
	await _reset()
	e = _dummy(Vector3(0, 0.05, -1.8))
	var steps := {}
	for i in 110:
		if i % 8 == 0:
			_rose.input_controller.press_simulated_action(&"attack_light")
		await physics_frame
		_rose.input_controller.release_simulated_action(&"attack_light")
		if _rose.state_machine.get_current_state_name() == &"Combo_Attack":
			steps[_rose.state_machine.current_state._attack.attack_name] = true
	_check(steps.size() == 4, "Input chains all four steps %s" % [steps.keys()])
	_check(_buds(e) == RoseBudMark.MAX_BUDS, "Buds cap at five")

	# Lance: passes through, blooms, heals, spreads a bud, gives the collision mask back.
	await _reset()
	e = _dummy(Vector3(0, 0.05, -1.8))
	var near := _dummy(Vector3(1.9, 0.05, -1.8))
	await _frames(3)
	RoseBudMark.plant(e, e.hurtbox, 5)
	_rose.state_machine.transition_to(&"Heavy_ReleaseSlam", {"charge_ratio": 1.0, "perfect": false, "aim_direction": Vector3.FORWARD}, true)
	await _frames(4)
	_check(_rose.hurtbox.invulnerable, "Charged lance is untouchable in flight")
	await _frames(70)
	_check(_rose.global_position.z < -2.6, "Lance flies through the enemy (z %.2f)" % _rose.global_position.z)
	_check(e.health.current_health < 1000.0 - 30.0 - 39.0 and _buds(e) == 0, "Full bloom detonates (hp %.1f)" % e.health.current_health)
	_check(near.health.current_health < 1000.0 and _buds(near) >= 1, "Full bloom splashes and seeds a neighbour")
	_check(_rose.health.current_health > 50.0, "Full bloom heals")
	_check(_rose.collision_mask == PlayerRose.BODY_MASK and not _rose.hurtbox.invulnerable, "Collision and hurtbox restored")

	# Tempest: ticks plant buds, the last burst uses them all; the Rose can move meanwhile.
	await _reset()
	e = _dummy(Vector3(1.2, 0.05, 0))
	await _frames(3)
	_rose.state_machine.transition_to(&"Special_RootSlam", {}, true)
	_rose.input_controller.set_simulated_move(Vector3(0, 0, 1))
	await _frames(48)
	_check(_buds(e) == 4, "Tempest plants a bud per turn (%d)" % _buds(e))
	_check(_rose.global_position.z > 0.8, "Tempest can be steered")
	_check(not _rose.can_use_special(), "Tempest starts its cooldown")
	await _frames(14)
	_check(_buds(e) == 0, "Final burst blooms the buds")

	# Dash charges, dash through bodies, perfect dodge refund.
	await _reset()
	await _frames(120)
	_check(_rose.get_dash_pips() == Vector2i(2, 2), "Two dash charges")
	_dummy(Vector3(0, 0.05, -1.4))
	await _frames(2)
	_rose.input_controller.set_simulated_move(Vector3.FORWARD)
	_rose.state_machine.transition_to(&"Dash_RootStep", {}, true)
	await _frames(2)
	_check(_rose.get_dash_pips().x == 1 and _rose.can_dash(), "One charge left after a dash")
	_rose.hurtbox.receive_hit(HitData.create(10.0, 1, 1.0, Vector3.BACK, _world))
	_check(_rose.get_dash_pips().x == 2, "Perfect dodge returns a charge")
	await _frames(30)
	_check(_rose.global_position.z < -1.6, "Dash slips through an enemy (z %.2f)" % _rose.global_position.z)

	# Buds wither; death mid-lance must not restore body collision by accident.
	await _reset()
	e = _dummy(Vector3(6, 0.05, 6))
	await _frames(2)
	RoseBudMark.plant(e, e.hurtbox, 2)
	await _frames(int(RoseBudMark.LIFETIME * 60.0) + 10)
	_check(_buds(e) == 0, "Buds wither when left alone")
	var dead := [false]
	_rose.player_died.connect(func() -> void: dead[0] = true)
	_rose.hurtbox.receive_hit(HitData.create(999.0, 2, 1.0, Vector3.BACK, _world))
	await _frames(100)
	_check(dead[0] and _rose.health.is_dead, "Rose can die")
	_rose.revive_at(Vector3(2, 0.05, 2), 0.5)
	await _frames(110)
	_check(not _rose.health.is_dead and _rose.collision_mask == PlayerRose.BODY_MASK and _rose.state_machine.get_current_state_name() == &"Idle_Combat", "Rose revives ready to fight")
	_world.queue_free()
	await _frames(3)

	# Bosses take buds and blooms too.
	for path: String in ["res://scenes/rooms/floor1_boss_fight.tscn", "res://scenes/rooms/floor2_boss_fight.tscn"]:
		if not ResourceLoader.exists(path):
			_check(false, "Boss room missing: " + path)
			continue
		PlayerForms.select(0, PlayerForms.ROSE)
		var arena := (load(path) as PackedScene).instantiate()
		root.add_child(arena)
		await _frames(8)
		var hero := get_nodes_in_group(&"player")[0] as PlayerRose
		var boss: EnemyBase = arena.get(&"boss")
		_check(hero != null and arena.get(&"player") == hero, "%s runs with the Rose" % path.get_file())
		boss.hurtbox.invulnerable = false
		var before := boss.health.current_health
		RoseBudMark.plant(boss, boss.hurtbox, 5)
		hero.bloom(boss)
		_check(boss.health.current_health < before, "Bloom hurts %s (%.1f)" % [boss.name, before - boss.health.current_health])
		arena.queue_free()
		await _frames(4)

	# Co-op: the second slot spawns whatever form it picked.
	var csm := root.get_node("CoopSessionManager")
	csm.assign_slot(1, csm.DeviceType.JOYPAD, 0, "Sim")
	PlayerForms.select(0, PlayerForms.TANK)
	PlayerForms.select(1, PlayerForms.ROSE)
	var room := (load("res://scenes/rooms/base_level.tscn") as PackedScene).instantiate()
	root.add_child(room)
	await _frames(10)
	var forms := {}
	for p: PlayerTank in get_nodes_in_group(&"player"):
		forms[p.player_index] = p.stats.form_id
	_check(forms.get(0) == PlayerForms.TANK and forms.get(1) == PlayerForms.ROSE, "Co-op mixes forms %s" % [forms])
	csm.reset_to_solo()
	PlayerForms.select(1, PlayerForms.TANK)
	room.queue_free()
	await _frames(3)
	print("ROSE TEST: %s" % ("ALL PASSED" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)
