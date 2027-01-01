extends SceneTree
## Run: godot --headless --path . --script tests/test_practice_robot.gd
## The robot in the Root Hollow: takes every weapon's blows, adds them up, never fights, never breaks, counts for nothing.

var _failed: int = 0
var _hub: Node = null


func _initialize() -> void:
	HubGarden.path = "user://test_practice_garden.cfg"
	StoryState.path = "user://test_practice_story.cfg"
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print("  [%s] %s" % ["PASS" if ok else "FAIL", what])
	_failed += 0 if ok else 1


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _player() -> PlayerBase:
	return CoopPlayerSpawner.find_player_by_index(_hub, 0)


func _run() -> void:
	for beat in StoryCatalog.all():
		StoryState.mark_told(beat.id)
	change_scene_to_file("res://scenes/rooms/base_level.tscn")
	await _wait(1.0)
	_hub = current_scene
	var practice := _hub.find_children("*", "PracticeRobot", true, false)[0] as PracticeRobot
	var robot := practice.robot
	_check(robot != null and get_nodes_in_group(&"enemies") == [robot], "One robot stands in the home")
	_check(practice._label.text == "PRACTICE ROBOT", "With its name")
	var home := practice.global_position
	for form: StringName in [&"tank_strong", &"stalker_mid", &"rose_fast"]:
		if _player().stats.form_id != form:
			PlayerForms.swap(_player(), form, true)
			await _wait(0.3)
		var player := _player()
		player.global_position = robot.global_position + Vector3(-1.7, 0.1, 0.0)
		player.movement.snap_face_direction(Vector3.RIGHT)
		await _wait(0.2)
		var health := player.health.current_health
		player.state_machine.transition_to(&"Combo_Attack", {"combo_index": 0}, true)
		await _wait(0.9)
		_check(practice.hits > 0 and practice.total > 0.0 and "DAMAGE" in practice._label.text, "%s hits it, and the sum is shown (%s)" % [form, practice._label.text.replace("\n", ", ")])
		player.state_machine.transition_to(&"Heavy_ReleaseSlam", {"charge_ratio": 1.0, "aim_direction": Vector3.RIGHT}, true)
		await _wait(1.0)
		player.global_position = home + Vector3(-3.0, 0.1, -3.5)
		await _wait(3.6)
		_check(practice.hits == 0 and robot.health.current_health == PracticeRobot.HEALTH, "Left alone, it starts again from nothing")
		_check(Vector2(robot.global_position.x - home.x, robot.global_position.z - home.z).length() < 0.3, "And is back in its place")
		_check(player.health.current_health == health, "It never hurt anybody")
	var opened := 0
	for form in WeaponRoots.ORDER:
		for root_id in WeaponRoots.ORDER[form]:
			opened += WeaponRoots.progress(root_id)
	_check(opened == 0, "Nothing done to it counts as a feat")
	robot.health.apply_damage(HitData.create(99999.0))
	await _wait(3.0)
	_check(is_instance_valid(practice.robot) and practice.robot != robot and not practice.robot.health.is_dead, "Broken from the console, another one comes")
	for file in [HubGarden.path, StoryState.path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("=== ALL PASSED ===" if _failed == 0 else "=== %d FAILED ===" % _failed)
	quit(_failed)
