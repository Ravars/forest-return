class_name HarvesterP1CrusherSlamState
extends HarvesterState
## Overhead fist on the crusher side. From Phase 2 on the impact sends out a shock ring.

const CLIP := &"P1_CrusherSlam"
const CLIP_STRIKE := 0.62
const RECOVERY := 0.63

var _struck: bool = false


func _begin(_context: Dictionary) -> void:
	_struck = false
	boss.ai.begin_attack(&"P1_CrusherSlam", data.crusher_slam_cooldown)
	boss.play_windup(CLIP, CLIP_STRIKE, phase_value(data.crusher_slam_windup))


func exit() -> void:
	boss.crusher_slam_hitbox.deactivate()


func _tick(delta: float) -> void:
	if elapsed < boss.attack_windup * 0.6:
		# Turn so that the fist, not the chest, lines up with the player.
		var offset := atan2(HarvesterBoss.CRUSHER_IMPACT.x, -HarvesterBoss.CRUSHER_IMPACT.z)
		boss.movement.face_direction(aim_direction().rotated(Vector3.UP, offset), delta, 1.3)
	if not _struck and elapsed >= boss.attack_windup:
		_struck = true
		boss.play_strike(CLIP)
		boss.crusher_slam_hitbox.activate(make_hit(data.crusher_slam_damage, data.crusher_slam_knockback))
		if boss.current_phase >= 2:
			boss.release_shock_ring(boss.to_global(HarvesterBoss.CRUSHER_IMPACT))
	if boss.crusher_slam_hitbox.is_active() and elapsed >= boss.attack_windup + data.crusher_slam_active_time:
		boss.crusher_slam_hitbox.deactivate()
	if elapsed >= boss.attack_windup + RECOVERY:
		boss.finish_attack()
