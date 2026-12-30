class_name HarvesterP2FurnaceSlamCloseState
extends HarvesterState
## Slams the furnace shut in a burst of fire. Still chokable until the doors close.

const CLIP := &"P2_FurnaceSlam_Close"
const CLIP_STRIKE := 0.28
const RECOVERY := 0.77

var _struck: bool = false


func _begin(_context: Dictionary) -> void:
	_struck = false
	boss.play_windup(CLIP, CLIP_STRIKE, data.furnace_slam_windup)


func exit() -> void:
	boss.furnace_ring_hitbox.deactivate()


func on_hit_received(hit_data: HitData) -> bool:
	if _struck or not hit_data.is_heavy() or boss.guard.is_up():
		return false
	boss.show_callout("FURNACE CHOKED", HarvesterBoss.COLOR_COOLANT)
	boss.furnace_choked.emit()
	boss.ai.break_poise()
	return true


func _tick(_delta: float) -> void:
	if not _struck and elapsed >= boss.attack_windup:
		_struck = true
		boss.play_strike(CLIP)
		boss.furnace_ring_hitbox.activate(make_hit(data.furnace_slam_damage, data.furnace_slam_knockback))
	if boss.furnace_ring_hitbox.is_active() and elapsed >= boss.attack_windup + data.furnace_slam_active_time:
		boss.furnace_ring_hitbox.deactivate()
	if elapsed >= boss.attack_windup + RECOVERY:
		boss.finish_attack()
