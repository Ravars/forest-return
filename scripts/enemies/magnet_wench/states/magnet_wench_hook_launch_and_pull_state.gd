extends EnemyState
## Launches the magnetic chain hook. If it latches onto the player, reels them smoothly
## toward the winch. If it misses or hits a wall, transitions into Hook_MissStuck (1.3s punish).

var winch: MagnetWenchEnemy
var _hook: MagneticChainHook = null
var _pulled_target: Node3D = null
var _pull_timer: float = 0.0
var _missed: bool = false


func enter(_data: Dictionary = {}) -> void:
	winch = enemy as MagnetWenchEnemy
	winch.movement.halt_immediately()
	_pulled_target = null
	_pull_timer = 0.0
	_missed = false
	winch.anim_controller.play(&"Hook_LaunchAndPull", 0.06)

	_hook = winch.spawn_chain_hook()
	if _hook == null:
		state_machine.transition_to(&"Idle")
		return
	_hook.hook_latched.connect(_on_hook_latched)
	_hook.hook_missed.connect(_on_hook_missed)


func exit() -> void:
	if winch != null and not _missed:
		winch.clear_active_hook()
	_hook = null
	_pulled_target = null


func _on_hook_latched(target_body: Node3D) -> void:
	_pulled_target = target_body
	_pull_timer = winch.hook_data.pull_max_duration
	winch.anim_controller.play(&"Hook_Reel", 0.03)
	winch.player_hooked.emit(target_body)


func _on_hook_missed(_end_pos: Vector3) -> void:
	_missed = true
	state_machine.transition_to(&"Hook_MissStuck")


func physics_update(delta: float) -> void:
	if _pulled_target == null:
		return

	if not is_instance_valid(_pulled_target):
		_finish_pull()
		return

	var to_winch := winch.global_position - _pulled_target.global_position
	to_winch.y = 0.0
	var dist := to_winch.length()

	if dist <= winch.hook_data.pull_stop_distance or _pull_timer <= 0.0:
		_finish_pull()
		return

	var pull_dir := to_winch.normalized()
	if _pulled_target is CharacterBody3D:
		var body := _pulled_target as CharacterBody3D
		body.velocity.x = pull_dir.x * winch.hook_data.pull_speed
		body.velocity.z = pull_dir.z * winch.hook_data.pull_speed
		body.move_and_slide()
	else:
		_pulled_target.global_position += pull_dir * winch.hook_data.pull_speed * delta

	if is_instance_valid(_hook):
		_hook.update_anchored_to(_pulled_target.global_position + Vector3(0.0, 1.0, 0.0))

	_pull_timer -= delta


func _finish_pull() -> void:
	winch.clear_active_hook()
	winch.start_attack_cooldown(winch.hook_data.attack_cooldown)
	state_machine.transition_to(&"Idle")
