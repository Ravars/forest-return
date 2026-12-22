extends SceneTree
## Headless verification test suite for N1 — The Sprinkler-Spire.

const SPIRE_SCENE := preload("res://scenes/enemies/sprinkler_spire/sprinkler_spire.tscn")
const PLAYER_SCENE := preload("res://scenes/player/tank/player_tank.tscn")

var _failed: bool = false
var _droplets_fired: int = 0
var _overheat_seen: bool = false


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
	player.position = Vector3(6.0, 0.0, 0.0)
	arena.add_child(player)

	var spire: SprinklerSpireEnemy = SPIRE_SCENE.instantiate()
	spire.position = Vector3.ZERO
	arena.add_child(spire)
	await process_frame
	await _step_physics(4)

	# 1. Verify all 6 exported animation clips exist.
	for clip in [&"Idle", &"Spin_Windup", &"Spin_FireLoop", &"Overheat_Vent", &"Hit_React", &"Death"]:
		_assert(spire.anim_controller.has_clip(clip), "Has SprinklerSpire animation clip: %s" % String(clip))

	spire.droplet_fired.connect(func(_p: ToxicDropletProjectile) -> void: _droplets_fired += 1)
	spire.overheat_started.connect(func() -> void: _overheat_seen = true)
	spire.clear_all_cooldowns()

	# 2. Verify Idle -> Spin_Windup -> Spin_FireLoop -> Overheat_Vent cycle.
	await _step_physics(4)
	_assert(spire.state_machine.get_current_state_name() == &"Spin_Windup", "Enters Spin_Windup when player in range")

	# Wait through windup (0.7s ~ 45 frames)
	await _step_physics(48)
	_assert(spire.state_machine.get_current_state_name() == &"Spin_FireLoop", "Transitions to Spin_FireLoop after windup")

	# Let it fire several volleys and finish 3.2s fire loop (~200 frames)
	await _step_physics(205)
	_assert(_droplets_fired >= 18, "Fires 3-stream spiraling droplets (%d fired)" % _droplets_fired)
	_assert(_overheat_seen and spire.is_overheated, "Enters Overheat_Vent punish window after spin loop")

	# 3. Verify bonus damage during Overheat_Vent.
	var hp_before := spire.health.current_health
	var hit := HitData.create(10.0, HitData.HitStrength.LIGHT, 0.0, Vector3.LEFT, player)
	spire.hurtbox.receive_hit(hit)
	var dmg_taken := hp_before - spire.health.current_health
	_assert(dmg_taken > 12.0, "Overheated Sprinkler-Spire takes bonus punish damage (%.1f vs 10.0 base)" % dmg_taken)

	# 4. Verify lethal damage enters Death state.
	var lethal := HitData.create(999.0, HitData.HitStrength.HEAVY, 0.0, Vector3.LEFT, player)
	spire.hurtbox.receive_hit(lethal)
	await _step_physics(2)
	_assert(spire.health.is_dead, "Sprinkler-Spire dies on lethal hit")
	_assert(spire.state_machine.get_current_state_name() == &"Death", "Enters Death state")

	arena.queue_free()
	await process_frame

	if _failed:
		print("SPRINKLER SPIRE TEST FAILED")
		quit(1)
	else:
		print("ALL SPRINKLER SPIRE TESTS PASSED")
		quit(0)
