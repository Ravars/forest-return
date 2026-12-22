extends SceneTree
## Headless integration test verifying dash/lunge/roll pass-through & pinball/ram launch
## against a live stationary PlayerTank (CharacterBody3D).

const PLAYER_SCENE := preload("res://scenes/player/tank/player_tank.tscn")
const ISOPOD_SCENE := preload("res://scenes/enemies/scrap_isopod/scrap_isopod.tscn")
const WEED_WACKER_SCENE := preload("res://scenes/enemies/weed_wacker/weed_wacker.tscn")
const PRUNER_SCENE := preload("res://scenes/enemies/pruner/pruner.tscn")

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
	var arena := Node3D.new()
	root.add_child(arena)

	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var floor_col := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(60, 1, 60)
	floor_col.shape = floor_box
	floor_body.position = Vector3(0, -0.5, 0)
	floor_body.add_child(floor_col)
	arena.add_child(floor_body)

	var player: PlayerTank = PLAYER_SCENE.instantiate()
	player.position = Vector3.ZERO
	arena.add_child(player)
	await process_frame
	await _step_physics(4)

	# 1. Test 04 Scrap-Isopod: rolls straight into stationary PlayerTank -> throws player away, passes past, restores collision.
	var isopod: ScrapIsopodEnemy = ISOPOD_SCENE.instantiate()
	isopod.position = Vector3(-5.0, 0.0, 0.0)
	arena.add_child(isopod)
	await process_frame
	await _step_physics(2)

	var player_start := player.global_position
	var player_hp_before := player.health.current_health
	isopod.active_roll_direction = Vector3.RIGHT
	isopod.state_machine.transition_to(&"Roll_AttackLoop", {}, true)
	await _step_physics(3)
	_assert(isopod.is_player_body_passthrough_active(), "04 Scrap-Isopod enables player body passthrough during Roll_AttackLoop")
	_assert((isopod.collision_mask & 2) == 0, "04 Scrap-Isopod clears Player bit (2) from collision_mask while rolling")

	await _step_physics(40)
	var player_thrown_dist := player.global_position.distance_to(player_start)
	_assert(player.health.current_health < player_hp_before, "04 Scrap-Isopod roll_hitbox still deals damage during passthrough")
	_assert(player_thrown_dist > 1.0 and player_thrown_dist < 3.6, "04 Scrap-Isopod throws PlayerTank a controlled distance (moved %.2fm)" % player_thrown_dist)
	_assert(isopod.global_position.x > 1.5, "04 Scrap-Isopod passes cleanly past PlayerTank instead of getting stuck (x=%.2f)" % isopod.global_position.x)

	isopod.state_machine.transition_to(&"Idle", {}, true)
	await _step_physics(2)
	_assert(not isopod.is_player_body_passthrough_active() and (isopod.collision_mask & 2) != 0, "04 Scrap-Isopod restores Player collision on exit")
	isopod.queue_free()
	await process_frame

	# 2. Test 02 Weed-Wacker: charges straight into stationary PlayerTank -> shoves player, passes cleanly, reaches Charge_Brake.
	player.global_position = Vector3.ZERO
	player.movement.halt_immediately()
	player.state_machine.transition_to(&"Idle_Combat", {}, true)
	player.health.current_health = player.health.max_health
	await _step_physics(4)
	var ww: WeedWackerEnemy = WEED_WACKER_SCENE.instantiate()
	ww.position = Vector3(-5.0, 0.0, 0.0)
	arena.add_child(ww)
	await process_frame
	await _step_physics(2)

	player_start = player.global_position
	player_hp_before = player.health.current_health
	ww.state_machine.transition_to(&"Charge_Run", {"charge_direction": Vector3.RIGHT}, true)
	await _step_physics(3)
	_assert(ww.is_player_body_passthrough_active(), "02 Weed-Wacker enables passthrough during Charge_Run")

	await _step_physics(65)
	var ww_shove_dist := player.global_position.distance_to(player_start)
	_assert(player.health.current_health < player_hp_before, "02 Weed-Wacker saw_hitbox damages PlayerTank during passthrough")
	_assert(ww_shove_dist > 0.8 and ww_shove_dist < 3.2, "02 Weed-Wacker shoves PlayerTank a controlled distance (moved %.2fm)" % ww_shove_dist)
	_assert(ww.global_position.x > 2.0, "02 Weed-Wacker passes cleanly through instead of getting stuck (x=%.2f)" % ww.global_position.x)
	_assert(ww.state_machine.get_current_state_name() != &"Charge_Run", "02 Weed-Wacker cleanly exits Charge_Run into Charge_Brake/Move_Walk")
	_assert(not ww.is_player_body_passthrough_active() and (ww.collision_mask & 2) != 0, "02 Weed-Wacker restores collision after charge")
	ww.queue_free()
	await process_frame

	# 3. Test 06 Pruner: DashSlash_DashLoop enables passthrough and restores on exit.
	var pruner: PrunerEnemy = PRUNER_SCENE.instantiate()
	pruner.position = Vector3(-6.0, 0.0, 0.0)
	arena.add_child(pruner)
	await process_frame
	pruner.state_machine.transition_to(&"DashSlash_DashLoop", {}, true)
	await _step_physics(2)
	_assert(pruner.is_player_body_passthrough_active(), "06 Pruner enables passthrough during DashSlash_DashLoop")
	pruner.state_machine.transition_to(&"Idle", {}, true)
	await _step_physics(2)
	_assert(not pruner.is_player_body_passthrough_active() and (pruner.collision_mask & 2) != 0, "06 Pruner restores collision on exit")
	pruner.queue_free()
	await process_frame

	arena.queue_free()
	await process_frame

	if _failed:
		print("DASH PASSTHROUGH & LAUNCH TEST FAILED")
		quit(1)
	else:
		print("ALL DASH PASSTHROUGH & LAUNCH TESTS PASSED")
		quit(0)
