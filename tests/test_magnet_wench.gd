extends SceneTree
## Headless verification test suite for N3 — The Magnet-Wench.

const WINCH_SCENE := preload("res://scenes/enemies/magnet_wench/magnet_wench.tscn")
const PLAYER_SCENE := preload("res://scenes/player/tank/player_tank.tscn")

var _failed: bool = false
var _player_hooked: bool = false
var _hook_jammed: bool = false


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
	var floor_col := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(40, 1, 40)
	floor_col.shape = floor_box
	floor_body.position = Vector3(0, -0.5, 0)
	floor_body.add_child(floor_col)
	arena.add_child(floor_body)

	var player: PlayerTank = PLAYER_SCENE.instantiate()
	player.position = Vector3(8.5, 0.0, 0.0)
	arena.add_child(player)

	var winch: MagnetWenchEnemy = WINCH_SCENE.instantiate()
	winch.position = Vector3.ZERO
	arena.add_child(winch)
	await process_frame
	await _step_physics(4)

	# 1. Verify all 8 exported animation clips exist.
	for clip in [&"Idle", &"Hook_Windup", &"Hook_LaunchAndPull", &"Hook_MissStuck", &"Hit_React", &"Death", &"Hook_Reel", &"Hook_Return"]:
		_assert(winch.anim_controller.has_clip(clip), "Has MagnetWench animation clip: %s" % String(clip))

	winch.player_hooked.connect(func(_b: Node3D) -> void: _player_hooked = true)
	winch.hook_jammed.connect(func() -> void: _hook_jammed = true)
	winch.clear_all_cooldowns()

	var rest := winch.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	# The tripod is set straight once per drawn frame, and a busy computer runs several physics steps in between.
	# A timer ends after everything has been processed.
	await create_timer(0.001).timeout
	var planted := (rest.global_transform * rest.get_bone_global_pose(rest.find_bone("Base"))).basis.get_rotation_quaternion()

	# 2. Verify Idle -> Hook_Windup -> Hook_LaunchAndPull latches and reels player inward.
	var initial_dist := player.global_position.distance_to(winch.global_position)
	await _step_physics(4)
	_assert(winch.state_machine.get_current_state_name() == &"Hook_Windup", "Enters Hook_Windup when player in range")

	_assert(arena.find_child("MagnetWenchTelegraphLine", true, false) != null, "Lane warning lies on the floor during the windup")

	# Wait through 0.65s windup + hook travel + pull
	var magnet := winch.find_child("Wench_Magnet", true, false) as MeshInstance3D
	for _i in 60:
		await physics_frame
		if winch.active_hook != null:
			break
	_assert(winch.active_hook != null and not magnet.visible, "The magnet leaves the boom with the hook")
	await _step_physics(60)
	_assert(magnet.visible, "The magnet is back on the boom after the pull")
	_assert(arena.find_child("MagnetWenchTelegraphLine", true, false) == null, "Lane warning is gone after the shot")
	await create_timer(0.001).timeout
	var skeleton := winch.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var foot := (skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("Base"))).basis.get_rotation_quaternion()
	_assert(foot.angle_to(planted) < 0.05 and absf(winch.global_rotation.y) > 0.5, "The tripod stays put while the winch turns")
	var after_pull_dist := player.global_position.distance_to(winch.global_position)
	_assert(_player_hooked, "MagneticChainHook latches onto stationary PlayerTank")
	_assert(after_pull_dist < initial_dist - 2.0, "Reels PlayerTank inward (%.2fm -> %.2fm)" % [initial_dist, after_pull_dist])

	# 3. Verify dodging laterally causes hook miss -> Hook_MissStuck punish state with bonus damage.
	winch.clear_all_cooldowns()
	player.global_position = Vector3(9.0, 0.0, 0.0)
	winch.state_machine.transition_to(&"Hook_Windup")
	# Wait until aim locks (past 55% of 0.65s windup), then dodge sideways!
	await _step_physics(28)
	player.global_position = Vector3(9.0, 0.0, 6.5)
	await _step_physics(75)
	_assert(_hook_jammed and winch.is_jammed, "Dodged hook enters Hook_MissStuck punish window")

	var hp_before := winch.health.current_health
	var hit := HitData.create(10.0, HitData.HitStrength.LIGHT, 0.0, Vector3.LEFT, player)
	winch.hurtbox.receive_hit(hit)
	var dmg_taken := hp_before - winch.health.current_health
	_assert(dmg_taken > 12.0, "Jammed Magnet-Wench takes bonus punish damage (%.1f vs 10.0 base)" % dmg_taken)

	# 4. Verify lethal damage enters Death state.
	var lethal := HitData.create(999.0, HitData.HitStrength.HEAVY, 0.0, Vector3.LEFT, player)
	winch.hurtbox.receive_hit(lethal)
	await _step_physics(2)
	_assert(winch.health.is_dead, "Magnet-Wench dies on lethal hit")
	_assert(winch.state_machine.get_current_state_name() == &"Death", "Enters Death state")

	# 5. Removing the winch with its hook in the air leaves nothing behind and raises no errors.
	var second: MagnetWenchEnemy = WINCH_SCENE.instantiate()
	arena.add_child(second)
	second.global_position = Vector3(0.0, 0.0, -10.0)
	await _step_physics(2)
	second.state_machine.transition_to(&"Hook_LaunchAndPull")
	await _step_physics(4)
	second.queue_free()
	await _step_physics(20)
	_assert(arena.find_children("MagneticChainHook*", "", true, false).is_empty(), "A removed winch takes its hook along")

	arena.queue_free()
	await process_frame

	if _failed:
		print("MAGNET WENCH TEST FAILED")
		quit(1)
	else:
		print("ALL MAGNET WENCH TESTS PASSED")
		quit(0)
