extends SceneTree
## N15 The Junk-Hermit: hiding, slam, shell durability, flying shells, changing shells. Run with --fixed-fps 60.

const HERMIT := "res://scenes/enemies/junk_hermit/junk_hermit.tscn"
const COMPACTOR := "res://scenes/enemies/compactor/compactor.tscn"
const PROP := "res://scenes/environment/floor1/%s.tscn"

var _failures := 0
var _stage: Node3D
var _tank: PlayerTank


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, text: String) -> void:
	print("  [PASS] " if ok else "  [FAIL] ", text)
	if not ok:
		_failures += 1


func _frames(count: int) -> void:
	for _i in count:
		await physics_frame


func _open() -> void:
	_stage = Node3D.new()
	root.add_child(_stage)
	_box(Vector3(60, 1, 60), Vector3(0, -0.5, 0))
	_tank = load("res://scenes/player/tank/player_tank.tscn").instantiate()
	_stage.add_child(_tank)
	await _frames(4)


func _close() -> void:
	_stage.queue_free()
	await _frames(3)


func _box(size: Vector3, at: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	col.shape = box
	body.add_child(col)
	body.position = at
	_stage.add_child(body)
	return body


func _add(path: String, at: Vector3) -> Node3D:
	var node := (load(path) as PackedScene).instantiate() as Node3D
	node.position = at
	_stage.add_child(node)
	return node


func _hermit(at: Vector3, shell: JunkHermitEnemy.Shell) -> JunkHermitEnemy:
	var node := (load(HERMIT) as PackedScene).instantiate() as JunkHermitEnemy
	node.starting_shell = shell
	node.position = at
	_stage.add_child(node)
	return node


func _until(hermit: JunkHermitEnemy, state: StringName, limit: int = 400) -> bool:
	for _i in limit:
		if hermit.state_machine.get_current_state_name() == state:
			return true
		await physics_frame
	return false


func _hit(damage: float, heavy: bool = false, direction: Vector3 = Vector3.FORWARD) -> HitData:
	return HitData.create(damage, HitData.HitStrength.HEAVY if heavy else HitData.HitStrength.LIGHT, 4.0, direction, _tank)


func _run() -> void:
	await _test_hide_and_slam()
	await _test_shell_takes_hits()
	await _test_flying_shells()
	await _test_new_shells()
	print("JUNK-HERMIT: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _test_hide_and_slam() -> void:
	print("-- hiding, creeping, slam, opening")
	await _open()
	var hermit := _hermit(Vector3(0, 0, -6), JunkHermitEnemy.Shell.CRATE)
	await _frames(2)
	for clip: StringName in [&"Hidden", &"Peek", &"Walk", &"Slam_Windup", &"Slam", &"Slam_Recover", &"Shell_Off", &"Naked_Run", &"Dig", &"Wear_Struggle", &"Wear_Done", &"Hit_React", &"Death"]:
		_check(hermit.anim_controller.has_clip(clip), "Has clip %s" % clip)
	_check(hermit.state_machine.get_current_state_name() == &"Hidden", "Starts hidden")
	_check(await _until(hermit, &"Walk"), "Creeps closer")
	_check(await _until(hermit, &"Hidden"), "and drops flat again")
	_check(await _until(hermit, &"Slam_Windup", 1200), "Slams once it is close")
	var before := _tank.health.current_health
	var spot := hermit.global_position
	_tank.global_position = spot + Vector3(0, 0, 3.2)
	_check(await _until(hermit, &"Slam_Recover", 120), "Then sits open")
	_check(is_equal_approx(_tank.health.current_health, before), "Leaving the ring dodges it")
	_check(hermit.global_position.distance_to(spot) < 0.1, "It does not lunge")
	_check(hermit.is_open and is_equal_approx(hermit.health.damage_multiplier, 1.3), "Open: takes bonus damage")
	hermit.hurtbox.receive_hit(_hit(10.0))
	_check(is_equal_approx(hermit.health.current_health, 33.0), "A hit reaches the crab (%.1f)" % hermit.health.current_health)
	_check(hermit.shell == JunkHermitEnemy.Shell.CRATE, "A light hit leaves the shell on")
	_check(await _until(hermit, &"Hidden", 120) and not hermit.is_open and is_equal_approx(hermit.health.damage_multiplier, 1.0), "Closes again")
	_tank.global_position = hermit.global_position + Vector3(0, 0, 1.4)
	before = _tank.health.current_health
	hermit.state_machine.transition_to(&"Slam_Windup", {}, true)
	await _until(hermit, &"Slam_Recover", 120)
	_check(is_equal_approx(before - _tank.health.current_health, _tank.damage_taken_from(16.0)), "Staying in the ring costs one strong hit (%.1f)" % (before - _tank.health.current_health))
	await _close()


func _test_shell_takes_hits() -> void:
	print("-- closed shell")
	await _open()
	_tank.global_position = Vector3(0, 0, 20)
	var hermit := _hermit(Vector3.ZERO, JunkHermitEnemy.Shell.CRATE)
	await _frames(3)
	hermit.hurtbox.receive_hit(_hit(12.0))
	_check(is_equal_approx(hermit.health.current_health, 46.0), "The shell takes the hit, not the crab")
	_check(is_equal_approx(hermit.shell_health, 18.0), "The shell wears down (%.0f left)" % hermit.shell_health)
	hermit.hurtbox.receive_hit(_hit(20.0))
	_check(hermit.shell == JunkHermitEnemy.Shell.NONE and hermit.state_machine.get_current_state_name() == &"Shell_Off", "Enough light hits knock it off")
	hermit.hurtbox.receive_hit(_hit(5.0))
	_check(is_equal_approx(hermit.health.current_health, 41.0), "The bare crab can be hurt")
	hermit.wear(JunkHermitEnemy.Shell.LID)
	hermit.state_machine.transition_to(&"Hidden", {}, true)
	hermit.hurtbox.receive_hit(_hit(1.0, true))
	_check(hermit.shell == JunkHermitEnemy.Shell.NONE, "One heavy hit knocks any shell off")
	await _close()


func _test_flying_shells() -> void:
	print("-- the shell flies the way it was hit")
	for kind: JunkHermitEnemy.Shell in [JunkHermitEnemy.Shell.CRATE, JunkHermitEnemy.Shell.BARREL, JunkHermitEnemy.Shell.LID]:
		await _open()
		_tank.global_position = Vector3(0, 0, 1.5)
		var hermit := _hermit(Vector3.ZERO, kind)
		var near := _add(COMPACTOR, Vector3(0, 0, -3.5)) as EnemyBase
		var behind := _add(COMPACTOR, Vector3(0, 0, -5.8)) as EnemyBase
		var aside := _add(COMPACTOR, Vector3(6, 0, 0)) as EnemyBase
		for foe: EnemyBase in [near, behind, aside]:
			foe.set_physics_process(false)
			foe.health.max_health = 200.0
			foe.health.current_health = 200.0
		await _frames(3)
		var tank_hp := _tank.health.current_health
		hermit.hurtbox.receive_hit(_hit(5.0, true))
		await _frames(45)
		var lost := [200.0 - near.health.current_health, 200.0 - behind.health.current_health, 200.0 - aside.health.current_health]
		var label: String = ["", "crate", "barrel", "lid"][kind]
		_check(lost[0] > 0.0 and lost[2] == 0.0, "A flying %s hurts who is in its way (%s)" % [label, lost])
		if kind == JunkHermitEnemy.Shell.LID:
			_check(lost[1] > 0.0, "The lid goes on to the next one")
		elif kind == JunkHermitEnemy.Shell.CRATE:
			_check(lost[1] == 0.0, "The crate stops at the first")
		_check(is_equal_approx(_tank.health.current_health, tank_hp), "The player is spared")
		await _close()
	await _open()
	_box(Vector3(6, 3, 1), Vector3(0, 1.5, -3.0))
	var guarded := _add(COMPACTOR, Vector3(0, 0, -4.6)) as EnemyBase
	guarded.set_physics_process(false)
	var hermit := _hermit(Vector3.ZERO, JunkHermitEnemy.Shell.LID)
	await _frames(3)
	hermit.hurtbox.receive_hit(_hit(5.0, true))
	await _frames(45)
	_check(is_equal_approx(guarded.health.current_health, 35.0), "A wall stops it")
	hermit.wear(JunkHermitEnemy.Shell.CRATE)
	hermit.is_open = true
	var flying: Array = []
	hermit.shell_lost.connect(func(s: JunkHermitShell) -> void: flying.append(s))
	hermit.hurtbox.receive_hit(_hit(999.0))
	_check(hermit.state_machine.get_current_state_name() == &"Death" and flying.size() == 1, "Killed in its shell, the shell still flies")
	await _close()


func _test_new_shells() -> void:
	print("-- finding the next shell")
	await _open()
	_tank.global_position = Vector3(0, 0, 12)
	var barrel := _add(PROP % "oil_barrel", Vector3(-5, 0, 0)) as BreakableProp
	var hermit := _hermit(Vector3.ZERO, JunkHermitEnemy.Shell.LID)
	var other := _hermit(Vector3(3, 0, 0), JunkHermitEnemy.Shell.LID)
	await _frames(3)
	hermit.sensor.set_target(_tank, true)
	hermit.hurtbox.receive_hit(_hit(5.0, true, Vector3.RIGHT.rotated(Vector3.UP, 1.2)))
	_check(await _until(hermit, &"Naked_Run", 60), "Runs without a shell")
	await _frames(2)
	_check(hermit.ai.wanted == barrel, "It wants the barrel")
	_check(other.ai.find_prop() == null, "Two hermits never want the same prop")
	_check(await _until(hermit, &"Wear_Struggle", 300), "Reaches it")
	await _frames(2)
	_check(hermit.shell == JunkHermitEnemy.Shell.BARREL and not is_instance_valid(barrel), "The barrel left the room and is now its shell")
	_check(hermit.is_open and is_equal_approx(hermit.health.damage_multiplier, 1.4), "Half-way in: takes bonus damage")
	_check(await _until(hermit, &"Hidden", 180) and not hermit.is_open, "Then it is closed again")
	hermit.hurtbox.receive_hit(_hit(5.0, true, Vector3.RIGHT))
	_check(await _until(hermit, &"Dig", 240), "With nothing to wear it digs")
	_check(await _until(hermit, &"Wear_Struggle", 120) and hermit.shell == JunkHermitEnemy.Shell.LID, "and comes up with a dumpster lid")
	var crate := _add(PROP % "scrap_crate", hermit.global_position + Vector3(4, 0, 0)) as BreakableProp
	hermit.hurtbox.receive_hit(_hit(5.0, true, Vector3.LEFT))
	await _until(hermit, &"Naked_Run", 60)
	await _frames(2)
	crate.shatter(_tank)
	_check(await _until(hermit, &"Dig", 240), "Smashing the prop first denies it")
	await _close()
