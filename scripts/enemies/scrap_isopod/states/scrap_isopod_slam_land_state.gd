class_name ScrapIsopodSlamLandState
extends EnemyState
## Impact and recovery of the Shell Slam: the shell sits wedged and rattling, armour off.

var _elapsed: float = 0.0
var _opened: bool = false


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var isopod := enemy as ScrapIsopodEnemy
	_elapsed = 0.0
	_opened = false
	isopod.set_armored_curl(false)
	isopod.movement.halt_immediately()
	isopod.anim_controller.play_scaled_to_duration(&"Roll_WallBounce", 0.25, 0.0, true)
	isopod.resolve_slam()


func exit() -> void:
	var isopod := enemy as ScrapIsopodEnemy
	isopod.start_attack_cooldown(isopod.roll_attack.slam_cooldown)


func physics_update(delta: float) -> void:
	var isopod := enemy as ScrapIsopodEnemy
	_elapsed += delta
	if not _opened and _elapsed >= 0.25:
		_opened = true
		isopod.anim_controller.play(&"Uncurl_DizzyLoop", 0.12, 1.3, true)
	if _elapsed >= isopod.roll_attack.slam_recovery_duration:
		state_machine.transition_to(&"Move_Skitter" if isopod.ai.should_pursue() else &"Idle")
