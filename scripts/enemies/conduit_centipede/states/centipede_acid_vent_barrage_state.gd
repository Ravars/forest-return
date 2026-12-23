class_name CentipedeAcidVentBarrageState
extends CentipedeState
## Vents one acid cloud per intact nozzle plate, plus clouds aimed at the players in later phases.

const CLIP := &"AcidVent_Barrage"
const CLIP_STRIKE := 0.45

var _vented: bool = false


func _begin(_context: Dictionary) -> void:
	_vented = false
	boss.ai.begin_attack(name, data.acid_vent_cooldown)
	boss.plan_acid_vent()
	boss.play_windup(CLIP, CLIP_STRIKE, data.acid_vent_windup, 0.06)


func _tick(_delta: float) -> void:
	if not _vented and elapsed >= boss.attack_windup:
		_vented = true
		boss.play_strike(CLIP)
		boss.spawn_acid_vent_clouds()
	if elapsed >= data.acid_vent_duration:
		boss.finish_attack()
