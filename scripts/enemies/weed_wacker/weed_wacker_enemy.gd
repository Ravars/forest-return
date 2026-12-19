class_name WeedWackerEnemy
extends EnemyBase
## 02 — The Weed-Wacker (Melee Rusher).
## Thin scene coordinator wiring ChargeData, SawHitbox3D, floor charge rail decal,
## and WeedWackerAIController.

@export var charge_attack: WeedWackerChargeData
@export var free_on_death: bool = false

@onready var ai: WeedWackerAIController = $WeedWackerAIController
@onready var saw_hitbox: Hitbox3D = $SawHitbox3D
@onready var charge_rail_decal: MeshInstance3D = $ChargeRailDecal

var _flinch_remaining: float = 0.0
var _flinch_resume_clip: StringName = &""


func _on_enemy_ready() -> void:
	if charge_attack == null:
		charge_attack = WeedWackerChargeData.new()

	saw_hitbox.owner_entity = self
	saw_hitbox.deactivate()
	ai.setup(self)
	set_charge_rail_visible(false)


func _process(delta: float) -> void:
	super._process(delta)
	if _flinch_remaining > 0.0:
		_flinch_remaining = maxf(_flinch_remaining - delta, 0.0)
		if _flinch_remaining <= 0.0 and not health.is_dead and not _flinch_resume_clip.is_empty():
			# Restore base locomotion animation if still in a flinchable state.
			var current := state_machine.current_state
			if current != null and current.can_be_interrupted_by_light_hit():
				anim_controller.play(_flinch_resume_clip, 0.08)
			_flinch_resume_clip = &""


func set_charge_rail_visible(visible_state: bool) -> void:
	if charge_rail_decal != null:
		charge_rail_decal.visible = visible_state


## Plays a non-interrupting upper-torso flinch without breaking Idle/Move_Walk cadence.
func trigger_additive_flinch() -> void:
	if health.is_dead:
		return
	if _flinch_remaining <= 0.0:
		_flinch_resume_clip = anim_controller.get_current_logical_name()
	_flinch_remaining = stats.hit_react_duration
	anim_controller.play_scaled_to_duration(&"Hit_React", stats.hit_react_duration, 0.03, true)
	emit_vfx_event(&"additive_flinch", {})


func cancel_flinch() -> void:
	_flinch_remaining = 0.0
	_flinch_resume_clip = &""


func is_flinching() -> bool:
	return _flinch_remaining > 0.0


func _handle_non_lethal_hit(hit_data: HitData) -> void:
	if state_machine.current_state != null and state_machine.current_state.on_hit_received(hit_data):
		return
	ai.route_hit_reaction(hit_data)
