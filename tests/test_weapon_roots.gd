extends SceneTree
## Weapon roots: how they are earned, kept and picked, and that each one really plays its own way.
## Parts: rules | tank | stalker | rose | feats | home. Without one, all of them run.

const ARENA := preload("res://scenes/test/power_test_arena.tscn")
const RUN := preload("res://scenes/rooms/floor1_run.tscn")
const HUB := preload("res://scenes/rooms/base_level.tscn")
const PARTS := {"rules": 22, "tank": 21, "stalker": 37, "rose": 10, "feats": 8, "home": 9}

var _failures: int = 0
var _checks: int = 0


func _init() -> void:
	_run_tests.call_deferred()


func _check(ok: bool, what: String) -> void:
	_checks += 1
	print("  [PASS] " if ok else "  [FAIL] ", what)
	if not ok:
		_failures += 1


func _wait(seconds: float, done: Callable = Callable()) -> bool:
	var passed := 0.0
	while passed < seconds:
		await physics_frame
		passed += root.get_physics_process_delta_time()
		if done.is_valid() and done.call():
			return true
	return false


func _run_tests() -> void:
	seed(5)
	var wanted := OS.get_cmdline_user_args()
	for part: String in PARTS:
		if not wanted.is_empty() and not part in wanted:
			continue
		print("--- ", part)
		_checks = 0
		HubGarden.reset()
		await call(&"_test_" + part)
		_check(_checks >= PARTS[part], "Every part of it ran (%d checks)" % _checks)
	print("=== %s ===" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _earn(id: StringName) -> void:
	HubGarden.set_feat(id, int(WeaponRoots.INFO[id]["goal"]))


func _open(form: StringName, id: StringName) -> PlayerBase:
	if id != &"":
		_earn(id)
	WeaponRoots.choose(0, form, id)
	PlayerForms.select(0, form)
	RunPowers.clear_all()
	var arena := ARENA.instantiate()
	root.add_child(arena)
	current_scene = arena
	await _wait(0.2)
	root.get_node(^"DevBoot").console.close_console()
	for enemy in get_nodes_in_group(&"enemies"):
		enemy.queue_free()
	await _wait(0.1)
	return CoopPlayerSpawner.find_player_by_index(arena, 0)


func _close() -> void:
	RunPowers.clear_all()
	current_scene.queue_free()
	current_scene = null
	PlayerForms.select(0, PlayerForms.TANK)
	await _wait(0.1)


## `at` is seen from the player: x to the right, y ahead.
func _dummy(player: PlayerBase, at: Vector2) -> EnemyBase:
	var enemy := PowerTryout.DUMMY_SCENE.instantiate() as EnemyBase
	enemy.stats = enemy.stats.duplicate()
	enemy.stats.move_speed = 0.0
	enemy.stats.knockback_resistance = 1.0
	enemy.position = player.global_position + player.movement.get_forward() * at.y + player.global_basis.x * at.x
	player.get_parent().add_child(enemy)
	enemy.health.initialize(5000.0)
	enemy.start_state_delay(99.0)
	return enemy


func _clear_dummies() -> void:
	for enemy in get_nodes_in_group(&"enemies"):
		enemy.queue_free()
	await _wait(0.1)


func _count_hits(enemy: EnemyBase) -> Array:
	var hits := []
	enemy.hurtbox.hit_received.connect(func(hit: HitData) -> void: hits.append(hit))
	return hits


func _swing(player: PlayerBase, step: int) -> void:
	player.state_machine.transition_to(&"Combo_Attack", {"combo_index": step, "attack_data": player.get_combo_attack(step)}, true)


func _release(player: PlayerBase, charge: float) -> void:
	player.state_machine.transition_to(&"Heavy_ReleaseSlam", {"charge_ratio": charge, "aim_direction": player.movement.get_forward()}, true)


func _flat(a: Node3D, b: Node3D) -> float:
	return Vector2(a.global_position.x - b.global_position.x, a.global_position.z - b.global_position.z).length()


# --- Rules ----------------------------------------------------------------

func _test_rules() -> void:
	for id: StringName in WeaponRoots.INFO:
		_check(not WeaponRoots.is_open(id) and not WeaponRoots.choose(0, WeaponRoots.INFO[id]["form"], id), "%s has to be earned" % id)
	_check(not WeaponRoots.note_feat(WeaponRoots.SWINGING_STUMP, 2) and not WeaponRoots.note_feat(WeaponRoots.SWINGING_STUMP, 2), "Two robots twice are not four at once")
	_check(WeaponRoots.progress(WeaponRoots.SWINGING_STUMP) == 2 and WeaponRoots.note_feat(WeaponRoots.SWINGING_STUMP, 5), "Five at once are enough")
	for i in int(WeaponRoots.INFO[WeaponRoots.GATE]["goal"]) - 1:
		WeaponRoots.note_feat(WeaponRoots.GATE, 1)
	_check(not WeaponRoots.is_open(WeaponRoots.GATE) and WeaponRoots.note_feat(WeaponRoots.GATE, 1), "The others add up")
	_check(WeaponRoots.choose(0, PlayerForms.TANK, WeaponRoots.GATE) and WeaponRoots.worn(0, PlayerForms.TANK) == WeaponRoots.GATE and WeaponRoots.worn(1, PlayerForms.TANK) == &"", "Each player picks for themselves")
	_check(not WeaponRoots.choose(0, PlayerForms.ROSE, WeaponRoots.GATE), "A root belongs to its own form")
	_check(WeaponRoots.choose(0, PlayerForms.TANK, &"") and WeaponRoots.worn(0, PlayerForms.TANK) == &"", "The first weapon is always there")
	WeaponRoots.choose(1, PlayerForms.TANK, WeaponRoots.SWINGING_STUMP)

	HubGarden.path = "user://test_weapon_roots.cfg"
	HubGarden.save()
	HubGarden.load_save()
	_check(WeaponRoots.worn(1, PlayerForms.TANK) == WeaponRoots.SWINGING_STUMP and WeaponRoots.is_open(WeaponRoots.GATE), "Feats and picks are saved")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(HubGarden.path))
	HubGarden.path = HubGarden.DEFAULT_PATH

	for id: StringName in WeaponRoots.INFO:
		var moves := WeaponRoots.moves(id)
		_earn(id)
		WeaponRoots.choose(0, WeaponRoots.INFO[id]["form"], id)
		var body := PlayerForms.get_scene(WeaponRoots.INFO[id]["form"]).instantiate() as PlayerBase
		root.add_child(body)
		await process_frame
		var all: Array = moves.combo + [moves.dash, moves.heavy]
		var fine := moves.combo.size() >= 3
		for attack: PlayerAttackData in all:
			fine = fine and body.anim_controller.has_clip(attack.animation_name) and attack.hitbox_size != Vector3.ZERO
			fine = fine and attack.hitbox_start_time < attack.hitbox_end_time and attack.hitbox_end_time <= attack.total_duration
			fine = fine and attack.combo_chain_window_start <= attack.total_duration and attack.dash_cancel_window_start <= attack.total_duration
			fine = fine and attack.hitbox_start_time + attack.multi_hit_interval * (attack.hit_count - 1) < attack.hitbox_end_time
		_check(fine, "%s: every swing has its clip, its reach and a sound timing" % id)
		body.queue_free()
		await process_frame
	for form: StringName in WeaponRoots.ORDER:
		_check(WeaponRoots.ORDER[form].all(func(id: StringName) -> bool: return WeaponRoots.INFO[id]["form"] == form), "%s has two roots of its own" % form)


# --- Tank -----------------------------------------------------------------

func _test_tank() -> void:
	var tank := await _open(PlayerForms.TANK, WeaponRoots.SWINGING_STUMP) as PlayerTank
	_check(tank.visuals.find_child("Maul_Body", true, false) == null and tank.root_weapon.vine != null, "The stump takes the maul's place")
	var crowd: Array[Array] = []
	for at: Vector2 in [Vector2(-2.3, 2.2), Vector2(0.0, 3.3), Vector2(2.3, 2.2)]:
		crowd.append(_count_hits(_dummy(tank, at)))
	_swing(tank, 0)
	await _wait(0.5)
	_check(crowd.all(func(hits: Array) -> bool: return hits.size() == 1), "One swing reaches all three, far apart")
	await _clear_dummies()
	await _wait(0.6)
	var behind := _count_hits(_dummy(tank, Vector2(0.0, -2.4)))
	tank.input_controller.press_simulated_action(&"attack_heavy")
	tank.state_machine.transition_to(&"Heavy_Charge", {}, true)
	await _wait(1.2)
	_check(behind.size() in [3, 4], "Held for 1.2 s, the stump comes round and hits behind again and again (%d)" % behind.size())
	_check(tank.state_machine.get_current_state_name() == &"Heavy_Charge", "It goes on while the button is held")
	await _clear_dummies()
	var far := _count_hits(_dummy(tank, Vector2(0.0, 4.9)))
	_check(await _wait(PlayerTank.WHIRL_LIMIT, func() -> bool: return tank.state_machine.get_current_state_name() == &"Heavy_ReleaseSlam"), "But not for ever")
	tank.input_controller.release_simulated_action(&"attack_heavy")
	await _wait(0.6)
	_check(far.size() == 1, "It comes down almost five metres ahead (%d)" % far.size())
	_check(((tank.radial_slam_hitbox.get_child(0) as CollisionShape3D).shape as CylinderShape3D).radius < 3.5, "The root slam keeps its own size")
	RunPowers.set_level(0, &"flung_maul", 1)
	_release(tank, 1.0)
	_check(await _wait(0.5, func() -> bool: return not tank.root_weapon.vine.visible), "With Flung Maul the stump flies off")
	_check(await _wait(2.0, func() -> bool: return tank.root_weapon.vine.visible), "And comes back")
	await _close()

	tank = await _open(PlayerForms.TANK, WeaponRoots.GATE) as PlayerTank
	var enemy := _dummy(tank, Vector2(0.0, 2.0))
	tank.input_controller.press_simulated_action(&"attack_heavy")
	tank.state_machine.transition_to(&"Heavy_Charge", {}, true)
	await _wait(0.5)
	var full := tank.health.current_health
	var forward := tank.movement.get_forward()
	var hit := HitData.create(20.0, HitData.HitStrength.HEAVY, 8.0, -forward, enemy)
	var light := HitData.create(20.0, HitData.HitStrength.LIGHT, 2.0, -forward, enemy)
	tank.hurtbox.receive_hit(light)
	tank.hurtbox.receive_hit(light)
	var lost := full - tank.health.current_health
	_check(lost > 2.0 and lost < 20.0 and tank.blocked_hits() == 2 and tank.is_guarding(), "The Gate stops most of a blow, not all of it (%.0f of 40)" % lost)
	_check(tank.gate.planks == GateGuard.PLANKS - 2, "And each blow costs a plank")
	_check(is_equal_approx(tank.heavy_bonus(), 1.0 + 2.0 * PlayerTank.GATE_BONUS), "Each one goes into the slam")
	var hits := _count_hits(enemy)
	tank.input_controller.release_simulated_action(&"attack_heavy")
	await _wait(0.6)
	_check(hits.size() >= 1 and hits[0].damage > tank.heavy_attack.damage * 1.7, "The slam hits that much harder (%.0f)" % (hits[0].damage if hits.size() > 0 else 0.0))
	await _wait(0.6)
	tank.input_controller.press_simulated_action(&"attack_heavy")
	tank.state_machine.transition_to(&"Heavy_Charge", {}, true)
	await _wait(0.1)
	hits.clear()
	full = tank.health.current_health
	var planks := tank.gate.planks
	tank.hurtbox.receive_hit(hit)
	_check(tank.blocked_hits() == 2 and hits.size() == 1, "A last-moment block counts twice and throws the attacker back")
	_check(tank.health.current_health == full and tank.gate.planks == planks, "And costs nothing")
	await _wait(0.5)
	tank.hurtbox.receive_hit(HitData.create(20.0, HitData.HitStrength.LIGHT, 2.0, tank.movement.get_forward(), enemy))
	_check(tank.health.current_health < full and tank.gate.planks == planks, "From behind it does not help")
	tank.hurtbox.receive_hit(hit)
	_check(tank.gate.planks == planks, "Right after a strong hit the Gate is spared like the Tank")
	await _wait(PlayerBase.STRONG_HIT_MERCY + 0.3)
	tank.hurtbox.receive_hit(hit)
	tank.hurtbox.receive_hit(hit)
	_check(tank.gate.is_broken and not tank.is_guarding() and tank.state_machine.get_current_state_name() == &"Hit_Heavy", "Heavy blows break the Gate and make the Tank reel")
	tank.state_machine.transition_to(&"Heavy_Charge", {}, true)
	await _wait(PlayerBase.STRONG_HIT_MERCY + 0.3)
	full = tank.health.current_health
	tank.hurtbox.receive_hit(light)
	_check(not tank.is_guarding() and tank.health.current_health < full - 10.0, "A broken Gate blocks nothing")
	tank.input_controller.release_simulated_action(&"attack_heavy")
	_check(await _wait(GateGuard.BROKEN_TIME + 0.5, func() -> bool: return not tank.gate.is_broken) and tank.gate.planks == GateGuard.PLANKS, "It grows back whole")
	await _close()
	tank = await _open(PlayerForms.TANK, &"") as PlayerTank
	_check(tank.combo_attacks[0].attack_name == &"combo1_cleave" and tank.root_weapon == null and tank.visuals.find_child("Maul_Body", true, false) != null, "Without a root the maul is as it was")
	await _close()


# --- Stalker --------------------------------------------------------------

func _test_stalker() -> void:
	var stalker := await _open(PlayerForms.STALKER, WeaponRoots.SPLIT_CANE) as PlayerStalker
	_check(stalker.root_weapon.pieces.size() == 2, "One cane in each hand")
	var enemy := _dummy(stalker, Vector2(0.0, 1.2))
	var hits := _count_hits(enemy)
	var slow := stalker.get_combo_attack(0).total_duration
	var names := {}
	stalker.combat_vfx_event.connect(func(event: StringName, payload: Dictionary) -> void:
		if event == &"combo_swing_active":
			names[payload["attack_name"]] = int(names.get(payload["attack_name"], 0)) + 1)
	stalker.input_controller.press_simulated_action(&"attack_light")
	_swing(stalker, 0)
	await _wait(0.9, func() -> bool:
		if stalker.state_machine.current_state.get(&"_elapsed") > 0.15:
			stalker.input_controller.press_simulated_action(&"attack_light")
		return stalker.joints == PlayerStalker.MAX_JOINTS)
	_check(stalker.joints == PlayerStalker.MAX_JOINTS, "Close hits light the joints (%d)" % stalker.joints)
	await _wait(2.4, func() -> bool:
		if stalker.state_machine.current_state.get(&"_elapsed") > 0.1:
			stalker.input_controller.press_simulated_action(&"attack_light")
		return false)
	stalker.input_controller.release_simulated_action(&"attack_light")
	_check(names.size() == 6 and names.values().max() >= 2, "The chain of six goes round and round (%s)" % [names.values()])
	_check(hits.size() >= 10, "And hits all the while (%d)" % hits.size())
	_check(stalker.get_combo_attack(0).total_duration < slow * 0.7, "Lit joints make it faster (%.2f to %.2f s)" % [slow, stalker.get_combo_attack(0).total_duration])
	await _clear_dummies()
	await _wait(0.5)

	# The throw, the leap and the way back.
	stalker.take_joints()
	var start := stalker.global_position
	var forward := stalker.movement.get_forward()
	enemy = _dummy(stalker, Vector2(0.0, 6.0))
	hits = _count_hits(enemy)
	_release(stalker, 1.0)
	await _wait(0.5)
	_check(hits.size() == 1 and stalker.cane.host == enemy and not stalker.root_weapon.pieces[1].visible, "A thrown cane sticks in the robot and is out of the hand")
	_check(stalker.global_position.distance_to(start) < 0.3, "The Stalker stays where they were: no vault")
	var alone := stalker.get_combo_attack(0)
	_check(alone.damage < stalker.combo_attacks[0].damage and stalker.get_combo_attack(1).animation_name == &"Back", "One cane fights on, weaker")
	var between := _count_hits(_dummy(stalker, Vector2(0.0, 2.5)))
	stalker.state_machine.transition_to(&"Heavy_Charge", {}, true)
	_check(stalker.state_machine.get_current_state_name() == &"Heavy_ReleaseSlam", "Pressed again, it does not charge")
	await _wait(0.9)
	_check(_flat(stalker, enemy) < 2.0 and (stalker.global_position - start).dot(forward) > 3.0, "It leaps to the cane, past who is in between (%.1f m from it)" % _flat(stalker, enemy))
	_check(hits.size() == 2 and between.size() == 0 and hits[1].attack == stalker.heavy_attack, "And tears it out in one blow (%d)" % hits.size())
	_check(not stalker.is_cane_out() and stalker.root_weapon.pieces[1].visible and not stalker.hurtbox.invulnerable, "Both canes in hand, and no longer untouchable")
	await _clear_dummies()
	_release(stalker, 0.0)
	await _wait(0.5)
	_check(stalker.can_leap() and stalker.cane.is_stuck() and stalker.cane.host == null, "Without a robot it sticks in the ground")
	_check(await _wait(ThrownCane.STAYS + 1.5, func() -> bool: return not stalker.is_cane_out()) and stalker.root_weapon.pieces[1].visible, "And comes back by itself")
	enemy = _dummy(stalker, Vector2(0.0, 3.0))
	_release(stalker, 0.5)
	await _wait(0.4)
	enemy.hurtbox.receive_hit(HitData.create(99999.0, HitData.HitStrength.HEAVY))
	_check(await _wait(1.5, func() -> bool: return not stalker.is_cane_out()), "When its robot falls it comes back at once")
	await _clear_dummies()
	_release(stalker, 0.5)
	await _wait(0.4)
	stalker.cane.queue_free() # as with its room
	await _wait(0.1)
	_check(not stalker.is_cane_out() and stalker.root_weapon.pieces[1].visible, "Nor is it lost with a room")
	_release(stalker, 0.5)
	await _wait(0.4)
	stalker.hurtbox.receive_hit(HitData.create(99999.0, HitData.HitStrength.HEAVY))
	await _wait(0.2)
	_check(stalker.health.is_dead and not stalker.is_cane_out(), "Or left behind by the dead")
	await _close()

	stalker = await _open(PlayerForms.STALKER, WeaponRoots.CROOK) as PlayerStalker
	enemy = _dummy(stalker, Vector2(0.0, 3.4))
	_swing(stalker, 0)
	await _wait(0.66)
	_check(_flat(stalker, enemy) < 2.6, "The crook hooks a robot in (%.1f m away)" % _flat(stalker, enemy))
	_check(stalker.joints == 1, "Each one pulled lights a joint")
	await _clear_dummies()
	stalker.take_joints()
	var crowd: Array[EnemyBase] = []
	for at: Vector2 in [Vector2(-3.0, 3.6), Vector2(3.0, 3.6), Vector2(0.0, 5.0)]:
		crowd.append(_dummy(stalker, at))
	stalker.on_finisher(stalker.movement.get_forward())
	await _wait(0.6)
	_check(crowd.all(func(each: EnemyBase) -> bool: return _flat(stalker, each) < 3.4), "The last swing gathers everyone ahead")
	_check(stalker.joints == 3, "Three pulled at once are three joints")
	await _clear_dummies()

	# Hook, swing and hurl.
	stalker.take_joints()
	enemy = _light_dummy(stalker, Vector2(0.0, 6.5))
	hits = _count_hits(enemy)
	_release(stalker, 1.0)
	_check(await _wait(0.8, func() -> bool: return enemy.has_meta(HeldRobot.HELD_META)) and enemy.process_mode == Node.PROCESS_MODE_DISABLED, "A light robot is hooked and hangs on the vine")
	await _wait(0.45)
	_check(_flat(stalker, enemy) < 2.6 and enemy.global_position.y > stalker.global_position.y + 0.8, "It is swung round overhead")
	var struck := _dummy(stalker, Vector2(0.0, 6.0))
	var struck_hits := _count_hits(struck)
	_check(await _wait(1.5, func() -> bool: return not enemy.has_meta(HeldRobot.HELD_META)), "Then it is let go")
	_check(_flat(stalker, enemy) > 4.0 and absf(enemy.global_position.y - stalker.global_position.y) < 0.3, "Far off, and on the floor (%.1f m)" % _flat(stalker, enemy))
	_check(struck_hits.size() == 1 and hits.any(func(each: HitData) -> bool: return each.attack == stalker.heavy_attack and each.damage >= 30.0), "It hurts itself and who it hits (%d)" % struck_hits.size())
	_check(enemy.process_mode != Node.PROCESS_MODE_DISABLED and stalker.root_weapon.pieces[0].visible, "And is a robot like before")
	await _clear_dummies()
	await _wait(0.5)

	# A wall close ahead.
	var wall := StaticBody3D.new()
	var block := CollisionShape3D.new()
	block.shape = BoxShape3D.new()
	(block.shape as BoxShape3D).size = Vector3(12.0, 4.0, 12.0)
	wall.add_child(block)
	stalker.get_parent().add_child(wall)
	forward = stalker.movement.get_forward()
	wall.global_position = stalker.global_position + forward * 9.0 + Vector3.UP
	enemy = _light_dummy(stalker, Vector2(0.0, 2.2))
	_release(stalker, 0.3)
	await _wait(0.4)
	await _wait(1.5, func() -> bool: return not enemy.has_meta(HeldRobot.HELD_META))
	_check(absf((enemy.global_position - wall.global_position).dot(forward)) > 6.2, "A wall stops a hurled robot on this side (%.1f m)" % absf((enemy.global_position - wall.global_position).dot(forward)))
	await _clear_dummies()
	wall.collision_layer = EnemyBase.HOLE_LAYER
	wall.global_position = stalker.global_position + forward * 10.0 + Vector3.DOWN * 1.9
	await _wait(0.1)
	var spot := stalker.landing_spot(forward, 8.0)
	var far := (spot - stalker.global_position).dot(forward)
	_check(far > 2.5 and far < 3.6, "Nobody is set down over a hole (%.1f m)" % far)
	wall.queue_free()
	await _wait(0.4)

	# Interrupted, and killed while it hangs there.
	enemy = _light_dummy(stalker, Vector2(0.0, 4.0))
	_release(stalker, 0.6)
	await _wait(0.8, func() -> bool: return enemy.has_meta(HeldRobot.HELD_META))
	await _wait(0.3)
	stalker.state_machine.transition_to(&"Hit_Heavy", {}, true)
	await _wait(0.1)
	_check(not enemy.has_meta(HeldRobot.HELD_META) and enemy.process_mode != Node.PROCESS_MODE_DISABLED and enemy.global_position.y < stalker.global_position.y + 0.4 and stalker.root_weapon.pieces[0].visible, "Hit in the middle of it, the Stalker drops the robot on the floor")
	await _clear_dummies()
	await _wait(0.9)
	enemy = _light_dummy(stalker, Vector2(0.0, 4.0))
	_release(stalker, 0.6)
	await _wait(0.8, func() -> bool: return enemy.has_meta(HeldRobot.HELD_META))
	enemy.health.apply_damage(HitData.create(99999.0, HitData.HitStrength.HEAVY))
	await _wait(0.3)
	_check(stalker.state_machine.get_current_state_name() != &"Heavy_ReleaseSlam" and stalker.root_weapon.pieces[0].visible, "One that dies on the hook ends the move")
	await _clear_dummies()

	# Too heavy.
	start = stalker.global_position
	enemy = _dummy(stalker, Vector2(0.0, 6.0))
	var stood := enemy.global_position
	hits = _count_hits(enemy)
	_release(stalker, 1.0)
	await _wait(1.3)
	_check(enemy.global_position.distance_to(stood) < 0.6 and _flat(stalker, enemy) < 2.6, "A robot too heavy to lift pulls the Stalker over (%.1f m from it)" % _flat(stalker, enemy))
	_check(hits.size() == 1 and hits[0].attack == stalker.heavy_attack and not stalker.hurtbox.invulnerable, "Who strikes it once (%d)" % hits.size())
	await _clear_dummies()

	# The ghost of a swing must not call up another one.
	RunPowers.set_level(0, &"second_thrust", 1)
	_dummy(stalker, Vector2(0.0, 3.0))
	hits = _count_hits(_dummy(stalker, Vector2(0.0, 5.2)))
	_swing(stalker, 0)
	await _wait(1.0)
	_check(hits.size() == 1, "Second Thrust goes through to the next robot, once (%d)" % hits.size())
	await _clear_dummies()
	for id: StringName in [WeaponRoots.CROOK, WeaponRoots.SPLIT_CANE]:
		if id == WeaponRoots.SPLIT_CANE:
			await _close()
			stalker = await _open(PlayerForms.STALKER, id) as PlayerStalker
		RunPowers.set_level(0, &"planted_pole", 1)
		_dummy(stalker, Vector2(0.0, 4.0))
		_release(stalker, 0.6)
		await _wait(0.45)
		if stalker.can_leap():
			_release(stalker, 0.0)
		await _wait(0.6)
		_check(stalker.charge_head_start() > 0.0, "%s: the blow plants a pole" % id)
		_release(stalker, 1.0)
		_check(stalker.charge_head_start() == 0.0, "%s: and the next heavy uses it up" % id)
		await _wait(0.5)
		await _clear_dummies()
	await _close()


## One the crook can lift.
func _light_dummy(player: PlayerBase, at: Vector2) -> EnemyBase:
	var enemy := _dummy(player, at)
	enemy.stats.move_speed = 3.0
	enemy.stats.knockback_resistance = 0.2
	return enemy


# --- Rose -----------------------------------------------------------------

func _test_rose() -> void:
	var rose := await _open(PlayerForms.ROSE, WeaponRoots.BRAMBLE_WHIP) as PlayerRose
	var whip_clips: Array = rose.combo_attacks.map(func(each: PlayerAttackData) -> StringName: return each.animation_name)
	whip_clips.append_array([rose.dash_attack.animation_name, rose.heavy_attack.animation_name, &"Idle_Combat", &"Move_Run", &"Heavy_ChargeStart", &"Heavy_ChargeLoop", &"Heavy_ChargeWalk"])
	_check(whip_clips.all(func(each: StringName) -> bool: return String(rose.anim_controller.resolve_clip_name(each)).begins_with("Rose_Whip_")), "The whip moves the body with clips of its own")
	_check(rose.combo_attacks.all(func(each: PlayerAttackData) -> bool: return is_equal_approx(snappedf(rose.anim_controller.get_clip_length(each.animation_name), 0.02), snappedf(each.total_duration, 0.02))), "As long as its swings take")
	var crowd: Array[EnemyBase] = []
	for at: Vector2 in [Vector2(-1.8, 3.0), Vector2(0.0, 3.4), Vector2(1.8, 3.0)]:
		crowd.append(_dummy(rose, at))
	_swing(rose, 1)
	await _wait(0.5)
	_check(crowd.all(func(each: EnemyBase) -> bool: return RoseBudMark.find(each) != null), "One lash plants a bud on all three")
	crowd.append(_dummy(rose, Vector2(0.0, -4.5)))
	rose.plant_buds(crowd[3].hurtbox, 3)
	var before := rose.global_position
	_release(rose, 1.0)
	await _wait(0.9)
	_check(crowd.all(func(each: EnemyBase) -> bool: return RoseBudMark.find(each) == null and each.health.current_health < 4990.0), "The crack makes every bud bloom, behind the Rose too")
	_check(rose.global_position.distance_to(before) < 0.5, "Without a step")
	await _clear_dummies()
	RunPowers.set_level(0, &"second_lance", 1)
	var hits := _count_hits(_dummy(rose, Vector2(0.0, 4.0)))
	_release(rose, 1.0)
	await _wait(0.9)
	_check(hits.size() >= 2, "Second Lance still flies (%d)" % hits.size())
	await _close()

	rose = await _open(PlayerForms.ROSE, WeaponRoots.HORNET_THORN) as PlayerRose
	var enemy := _dummy(rose, Vector2(0.0, 1.8))
	var forward := rose.movement.get_forward()
	_swing(rose, 0)
	await _wait(0.32)
	_check((rose.global_position - enemy.global_position).dot(forward) > 0.3, "The stab carries the Rose through the robot")
	_check(RoseBudMark.find(enemy) != null and RoseBudMark.find(enemy).count == PlayerRose.HORNET_BUDS, "And plants two buds")
	_swing(rose, 1)
	await _wait(0.32)
	_check((rose.global_position - enemy.global_position).dot(forward) < 0.3 and RoseBudMark.find(enemy).count == 4, "The next one turns around by itself")
	await _clear_dummies()
	crowd.clear()
	for at: Vector2 in [Vector2(0.0, 2.5), Vector2(4.0, 4.0), Vector2(5.0, -1.0), Vector2(0.0, -2.0)]:
		crowd.append(_dummy(rose, at))
		rose.plant_buds(crowd.back().hurtbox, 2)
	_release(rose, 1.0)
	await _wait(1.6)
	_check(crowd.all(func(each: EnemyBase) -> bool: return RoseBudMark.find(each) == null), "A full lance jumps through all four budded robots")
	_check(not rose.hurtbox.invulnerable and rose.state_machine.get_current_state_name() != &"Heavy_ReleaseSlam", "And comes to an end")
	_check(rose.collision_mask == PlayerBase.BODY_MASK, "The Rose is solid again")
	await _close()


# --- Feats ----------------------------------------------------------------

func _open_run(form: StringName) -> PlayerBase:
	PlayerForms.select(0, form)
	RunPowers.start_new_run()
	var run := RUN.instantiate() as RoomRunManager
	run.auto_change_scene_to_boss = false
	root.add_child(run)
	current_scene = run
	await _wait(0.3)
	var player := CoopPlayerSpawner.find_player_by_index(run, 0)
	player.hurtbox.ignores_hits = true
	for enemy in get_nodes_in_group(&"enemies"):
		(enemy as Node).process_mode = Node.PROCESS_MODE_DISABLED
		(enemy as Node3D).position.y -= 40.0
	return player


func _test_feats() -> void:
	var player := await _open_run(PlayerForms.TANK)
	for x: float in [-1.2, -0.4, 0.4, 1.2]:
		_dummy(player, Vector2(x, 1.7))
	await _wait(0.1)
	_swing(player, 0)
	await _wait(0.4)
	_check(WeaponRoots.is_open(WeaponRoots.SWINGING_STUMP), "Four robots in one swing open the Swinging Stump (%d)" % WeaponRoots.progress(WeaponRoots.SWINGING_STUMP))
	var ui := current_scene.get_node(^"GameUI") as GameUIController
	_check(ui.hud.banner.find_children("*", "Label", true, false).any(func(each: Label) -> bool: return each.text.contains("Weapon Root")), "And the screen says so")
	player.input_controller.press_simulated_action(&"attack_heavy")
	player.state_machine.transition_to(&"Heavy_Charge", {}, true)
	await _wait(0.3)
	player.health.damaged.emit(5.0, HitData.create(5.0))
	player.input_controller.release_simulated_action(&"attack_heavy")
	await _wait(0.7)
	_check(WeaponRoots.progress(WeaponRoots.GATE) == 1, "A blow landed after being hit counts once for the Gate (%d)" % WeaponRoots.progress(WeaponRoots.GATE))
	await _close()

	player = await _open_run(PlayerForms.STALKER)
	var near := _dummy(player, Vector2(0.0, 1.0))
	near.health.initialize(1.0)
	var far := _dummy(player, Vector2(0.0, 2.9))
	await _wait(0.1)
	_swing(player, 0)
	await _wait(0.4)
	_check(WeaponRoots.progress(WeaponRoots.SPLIT_CANE) == 1, "A robot felled up close counts for the Split Cane")
	far.queue_free()
	for x: float in [-0.7, 0.0, 0.7]:
		_dummy(player, Vector2(x, 3.0))
	await _wait(0.1)
	_release(player, 0.3)
	await _wait(1.0)
	_check(WeaponRoots.is_open(WeaponRoots.CROOK), "Three under one vault open the Crook (%d)" % WeaponRoots.progress(WeaponRoots.CROOK))
	await _close()

	player = await _open_run(PlayerForms.ROSE)
	for x: float in [-2.0, -1.0, 1.0, 2.0]:
		(player as PlayerRose).plant_buds(_dummy(player, Vector2(x, 2.5)).hurtbox, 1)
	await _wait(0.5)
	_check(WeaponRoots.is_open(WeaponRoots.BRAMBLE_WHIP), "Buds on four robots open the Whip")
	player.perfect_dodge_performed.emit()
	_check(WeaponRoots.progress(WeaponRoots.HORNET_THORN) == 1, "A perfect dodge counts for the Hornet Thorn")
	await _close()
	HubGarden.reset()
	player = await _open(PlayerForms.ROSE, &"")
	player.perfect_dodge_performed.emit()
	_check(WeaponRoots.progress(WeaponRoots.HORNET_THORN) == 0, "Outside a run nothing counts")
	await _close()


# --- At home --------------------------------------------------------------

func _test_home() -> void:
	PlayerForms.select(0, PlayerForms.STALKER)
	_earn(WeaponRoots.CROOK)
	var hub := HUB.instantiate()
	root.add_child(hub)
	current_scene = hub
	await _wait(0.5)
	var spot := hub.find_children("*", "HubRootSpot", true, false)[0] as HubRootSpot
	var player := CoopPlayerSpawner.find_player_by_index(hub, 0)
	_check(spot.visible and player.root == &"", "The cradle stands at home")
	spot.open(player)
	await create_timer(0.5).timeout
	_check(paused and spot.screen.visible, "It opens its screen")
	var cards: Array = spot.screen._buttons
	_check(cards.size() == 3, "With three weapons of the Stalker")
	cards[1].pressed.emit()
	await process_frame
	_check(WeaponRoots.worn(0, PlayerForms.STALKER) == &"", "One that is not earned stays closed")
	cards[2].pressed.emit()
	await process_frame
	_check(WeaponRoots.worn(0, PlayerForms.STALKER) == WeaponRoots.CROOK, "An earned one is picked")
	spot.screen._leave()
	await _wait(0.3)
	var fresh := CoopPlayerSpawner.find_player_by_index(hub, 0)
	_check(not paused and not spot.is_open, "Leaving goes on with the game")
	_check(fresh.root == WeaponRoots.CROOK and fresh.root_weapon != null, "The body is grown anew with the crook")
	_check(fresh.combo_attacks[0].attack_name == WeaponRoots.moves(WeaponRoots.CROOK).combo[0].attack_name, "And fights with it")
	PlayerForms.swap(fresh, PlayerForms.SPROUT)
	await _wait(0.5)
	_check(not spot.visible, "The Sprout has no weapon to grow")
	await _close()
