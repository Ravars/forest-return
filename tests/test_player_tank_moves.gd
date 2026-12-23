extends SceneTree
## Headless tests for the Tank's advanced moves: perfect release, slam shockwave reach,
## charge walking, perfect dodge + counter, Root-Slam bind and projectile reflect,
## uppercut launch, aim assist and swing cancels.

const TANK := preload("res://scenes/player/tank/player_tank.tscn")
const COMPACTOR := preload("res://scenes/enemies/compactor/compactor.tscn")

var _failures: Array[String] = []
var _arena: Node3D = null
var _tank: PlayerTank = null


func _init() -> void:
	call_deferred(&"_run_tests")


func _run_tests() -> void:
	print("=== Running Player Tank Advanced Moves Suite ===")
	_arena = Node3D.new()
	root.add_child(_arena)
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(60, 1, 60)
	shape.shape = box
	floor_body.position = Vector3(0, -0.5, 0)
	floor_body.add_child(shape)
	_arena.add_child(floor_body)
	_tank = TANK.instantiate()
	_arena.add_child(_tank)
	_tank.input_controller.use_simulated_input = true
	await _step(5)

	await _test_clips()
	await _test_charge_walk_and_release()
	await _test_shockwave_reach()
	await _test_perfect_dodge()
	await _test_special()
	await _test_uppercut_launch()
	await _test_aim_assist_and_cancels()

	print("=== ALL TANK MOVES TESTS PASSED ===" if _failures.is_empty() else "=== TANK MOVES TESTS FAILED (%d) ===" % _failures.size())
	quit(0 if _failures.is_empty() else 1)


func _test_clips() -> void:
	for clip in [&"Dash_Recover", &"Combo_Recovery", &"Special_Windup", &"Special_Recover", &"Interact_FreePlant", &"Interact_TradeMask", &"Heavy_ChargeWalk"]:
		_assert(not _tank.anim_controller.resolve_clip_name(clip).is_empty(), "Clip %s exists" % clip)


func _test_charge_walk_and_release() -> void:
	await _reset()
	var enemy := _spawn(Vector3(0, 0, -1.9))
	var early := await _charged_hit(enemy, 90)
	await _reset()
	enemy = _spawn(Vector3(0, 0, -1.9))
	var perfect := await _charged_hit(enemy, 70)
	_assert(early > 0.0 and perfect > early * 1.2, "Releasing on the flash beats holding too long (perfect=%.1f, late=%.1f)" % [perfect, early])

	await _reset()
	_tank.input_controller.press_simulated_action(&"attack_heavy")
	_tank.input_controller.set_simulated_move(Vector3.RIGHT)
	await _step(45)
	var moved := _tank.global_position.x
	_assert(_tank.state_machine.get_current_state_name() == &"Heavy_Charge" and moved > 0.4 and moved < 2.0, "Tank trudges while charging (%.2fm)" % moved)
	_assert(_tank.anim_controller.get_current_logical_name() == &"Heavy_ChargeWalk", "Charge walk clip plays")
	_tank.input_controller.release_simulated_action(&"attack_heavy")


func _test_shockwave_reach() -> void:
	await _reset()
	var enemy := _spawn(Vector3(0, 0, -6.2))
	_assert(await _charged_hit(enemy, 6) <= 0.0, "Uncharged Timber-Breaker does not reach a distant enemy")
	await _reset()
	enemy = _spawn(Vector3(0, 0, -6.2))
	_assert(await _charged_hit(enemy, 70) > 0.0, "Charged Timber-Breaker shockwave reaches a distant enemy")
	await _reset()
	enemy = _spawn(Vector3(0, 0, -1.7))
	var hits := [0]
	enemy.hurtbox.hit_received.connect(func(_h: HitData) -> void: hits[0] += 1)
	await _charged_hit(enemy, 70)
	_assert(hits[0] == 1, "Point-blank slam hits once, not again with the shockwave (hits=%d)" % hits[0])


func _test_perfect_dodge() -> void:
	await _reset()
	_tap(&"dash")
	await _step(2)
	_tank.hurtbox.receive_hit(HitData.create(20.0, HitData.HitStrength.HEAVY, 8.0, Vector3.BACK, _arena))
	_assert(_tank.has_counter_ready(), "Dashing through an attack readies a counter")
	_assert(is_equal_approx(_tank.health.current_health, _tank.health.max_health), "Perfect dodge takes no damage")
	await _step(30)
	_assert(_tank.can_dash(), "Perfect dodge refunds the dash")
	_assert(is_equal_approx(_tank.consume_counter(), _tank.stats.counter_damage_multiplier) and not _tank.has_counter_ready(), "Counter bonus is spent once")


func _test_special() -> void:
	await _reset()
	var enemy := _spawn(Vector3(0, 0, -2.2))
	enemy.health.max_health = 900.0
	enemy.health.current_health = 900.0
	var shooter := _spawn(Vector3(9, 0, 0))
	shooter.set_physics_process(false) # Stand still, so only the reflect itself is under test.
	_tap(&"special")
	await _step(12)
	var hit := HitData.create(9.0, HitData.HitStrength.LIGHT, 2.0, Vector3.LEFT, shooter)
	var splinter := WoodSplinterProjectile.spawn_splinter(_arena, Vector3(3.6, 1.0, 0), Vector3.LEFT, 4.0, 3.0, hit, shooter)
	var droplet := ToxicDropletProjectile.spawn_droplet(_arena, Vector3(3.4, 1.0, 0.8), Vector3.LEFT, 4.0, 9.0, 3.0, shooter)
	var shooter_hp := shooter.health.current_health
	await _step(13)
	_assert(is_instance_valid(splinter) and splinter._direction.x > 0.9, "Root-Slam turns a splinter back at its shooter")
	_assert(is_instance_valid(droplet) and droplet.velocity.x > 0.0, "Root-Slam turns a toxic droplet back")
	_assert(enemy.get_node_or_null(RootBindEffect.NODE_NAME) != null, "Root-Slam binds the enemy it hits")
	var held_at := enemy.global_position
	await _step(30)
	_assert(enemy.global_position.distance_to(held_at) < 0.7, "Bound enemy stays put (%.2fm)" % enemy.global_position.distance_to(held_at))
	await _step(70)
	_assert(shooter.health.current_health < shooter_hp, "Reflected projectiles damage the shooter")
	_assert(is_equal_approx(_tank.health.current_health, _tank.health.max_health), "Reflected projectiles never hurt the Tank")
	_assert(enemy.get_node_or_null(RootBindEffect.NODE_NAME) == null, "Bind wears off")


func _test_uppercut_launch() -> void:
	await _reset()
	var enemy := _spawn(Vector3(0, 0, -4.4))
	enemy.stats = enemy.stats.duplicate()
	enemy.stats.max_health = 60.0
	await _step(3)
	_tap(&"dash")
	await _step(4)
	_tap(&"attack_light")
	var peak := 0.0
	for i in range(50):
		await _step(1)
		if is_instance_valid(enemy):
			peak = maxf(peak, enemy.global_position.y)
	_assert(peak > 0.3, "Dash uppercut pops a light enemy off the ground (%.2fm)" % peak)


func _test_aim_assist_and_cancels() -> void:
	await _reset()
	_spawn(Vector3(1.4, 0, -2.0))
	var aimed := _tank.get_assisted_aim(Vector3.FORWARD)
	_assert(aimed.x > 0.4, "Aim assist bends a swing onto a nearby enemy")
	_assert(_tank.get_assisted_aim(Vector3.BACK).is_equal_approx(Vector3.BACK), "Aim assist ignores enemies behind the swing")

	await _reset()
	_tap(&"attack_light")
	await _step(18)
	_tank.input_controller.press_simulated_action(&"attack_heavy")
	await _step(5)
	_assert(_tank.state_machine.get_current_state_name() == &"Heavy_Charge", "Light swing cancels into a charge")
	_tank.input_controller.release_simulated_action(&"attack_heavy")
	await _reset()
	_tap(&"attack_light")
	_tank.input_controller.set_simulated_move(Vector3.RIGHT)
	await _step(30)
	_assert(_tank.state_machine.get_current_state_name() == &"Move_Run", "Walking cancels the tail of a swing")


func _charged_hit(enemy: EnemyBase, charge_frames: int) -> float:
	enemy.health.max_health = 900.0
	enemy.health.current_health = 900.0
	var spot := enemy.global_position
	_tank.input_controller.press_simulated_action(&"attack_heavy")
	for i in range(charge_frames):
		enemy.global_position = spot
		await _step(1)
	_tank.input_controller.release_simulated_action(&"attack_heavy")
	for i in range(30):
		if enemy.health.current_health >= 900.0:
			enemy.global_position = spot
		await _step(1)
	return 900.0 - enemy.health.current_health


func _spawn(at: Vector3) -> EnemyBase:
	var enemy := COMPACTOR.instantiate() as EnemyBase
	enemy.position = at
	_arena.add_child(enemy)
	enemy.start_state_delay(60.0)
	return enemy


func _reset() -> void:
	for node in get_nodes_in_group(&"enemies"):
		node.free()
	_tank.input_controller.set_simulated_move(Vector3.ZERO)
	_tank.input_controller.release_simulated_action(&"attack_heavy")
	await _step(70)
	_tank._dash_cooldown_remaining = 0.0
	_tank._special_cooldown_remaining = 0.0
	_tank._counter_remaining = 0.0
	_tank.movement.halt_immediately()
	_tank.global_position = Vector3.ZERO
	_tank.movement.snap_face_direction(Vector3.FORWARD)
	_tank.health.current_health = _tank.health.max_health
	await _step(2)


func _tap(action: StringName) -> void:
	_tank.input_controller.press_simulated_action(action)
	_tank.input_controller.release_simulated_action(action)


func _step(frames: int) -> void:
	for _i in range(frames):
		await physics_frame


func _assert(condition: bool, label: String) -> void:
	if condition:
		print("  [PASS] ", label)
	else:
		_failures.append(label)
		printerr("  [FAIL] ", label)
