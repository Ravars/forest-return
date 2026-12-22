extends SceneTree
## Headless verification test suite for N2 — The Pollen-Gyro.

const GYRO_SCENE := preload("res://scenes/enemies/pollen_gyro/pollen_gyro.tscn")
const PLAYER_SCENE := preload("res://scenes/player/tank/player_tank.tscn")

var _failed: bool = false
var _orbs_fired: int = 0
var _symmetry_broken: bool = false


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

	var gyro: PollenGyroEnemy = GYRO_SCENE.instantiate()
	gyro.position = Vector3.ZERO
	arena.add_child(gyro)
	await process_frame
	await _step_physics(4)

	# 1. Verify all 6 exported animation clips exist.
	for clip in [&"Idle_Hover", &"Orbit_Contract", &"Orbit_BurstRing", &"PodBreak_Recoil", &"Hit_React", &"Death"]:
		_assert(gyro.anim_controller.has_clip(clip), "Has PollenGyro animation clip: %s" % String(clip))

	_assert(gyro.get_active_pod_count() == 4, "Starts with 4 orbiting glass seed-pods")

	gyro.orb_fired.connect(func(_p: PollenSeedOrbProjectile) -> void: _orbs_fired += 1)
	gyro.symmetry_broken.connect(func() -> void: _symmetry_broken = true)
	gyro.clear_all_cooldowns()

	# 2. Verify Idle_Hover -> Orbit_Contract -> Orbit_BurstRing fires radial orbs from all 4 pods.
	await _step_physics(4)
	_assert(gyro.state_machine.get_current_state_name() == &"Orbit_Contract", "Enters Orbit_Contract telegraph")
	await _step_physics(42)
	_assert(gyro.state_machine.get_current_state_name() == &"Orbit_BurstRing", "Transitions to Orbit_BurstRing after 0.6s contract")
	await _step_physics(48)
	_assert(_orbs_fired == 8, "Fires 2 waves of 4 radial seed-orbs (%d fired)" % _orbs_fired)

	# 3. Verify shattering 2 orbiting glass pods breaks ring symmetry -> PodBreak_Recoil & fewer orbs per wave.
	var heavy_hit := HitData.create(20.0, HitData.HitStrength.HEAVY, 0.0, Vector3.LEFT, player)
	gyro.orbit_pods[0].hurtbox.receive_hit(heavy_hit)
	gyro.orbit_pods[1].hurtbox.receive_hit(heavy_hit)
	await _step_physics(3)
	_assert(gyro.get_active_pod_count() == 2, "Shattering 2 pods leaves 2 surviving pods")
	_assert(_symmetry_broken, "symmetry_broken signal emitted when 2 pods shatter")
	_assert(gyro.state_machine.get_current_state_name() == &"PodBreak_Recoil", "Enters PodBreak_Recoil stagger on 2 broken pods")

	_orbs_fired = 0
	var reduced_wave := gyro.fire_radial_ring_wave()
	_assert(reduced_wave.size() == 2, "Broken symmetry fires only from 2 surviving pods (permanent safe quadrant)")

	# 4. Verify lethal damage enters Death state and disables remaining pods.
	var lethal := HitData.create(999.0, HitData.HitStrength.HEAVY, 0.0, Vector3.LEFT, player)
	gyro.hurtbox.receive_hit(lethal)
	await _step_physics(2)
	_assert(gyro.health.is_dead, "Pollen-Gyro dies on lethal hit")
	_assert(gyro.state_machine.get_current_state_name() == &"Death", "Enters Death state")

	arena.queue_free()
	await process_frame

	if _failed:
		print("POLLEN GYRO TEST FAILED")
		quit(1)
	else:
		print("ALL POLLEN GYRO TESTS PASSED")
		quit(0)
