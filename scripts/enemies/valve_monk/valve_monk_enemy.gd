class_name ValveMonkEnemy
extends EnemyBase
## N17 — The Valve-Monk (Floor 2 — Pressure Keeper).
## Cranks its own wheel of a head to blow a drawn order of floor vents, leaving a safe path behind them.
## Hit it while it cranks and the order runs backwards, against its friends.

signal sequence_opened(vents: ValveMonkVents)
signal wheel_turned_back(by: Node)

@export var monk_data: ValveMonkData
@export var free_on_death: bool = false

@onready var ai: ValveMonkAIController = $ValveMonkAIController

var vfx: ValveMonkVfx = null
var vents: ValveMonkVents = null
var _strain: float = 0.0


func _on_enemy_ready() -> void:
	if monk_data == null:
		monk_data = ValveMonkData.new()
	ai.setup(self)
	vfx = ValveMonkVfx.new()
	vfx.name = "ValveMonkVfx"
	add_child(vfx)
	vfx.setup(self)


func open_sequence() -> ValveMonkVents:
	_strain = 0.0
	var plan := ai.plan_sequence()
	vents = ValveMonkVents.open(self, plan["points"], plan["times"])
	for vent in ai.find_room_vents():
		vent.trigger(vents.get_remaining() + monk_data.ring_step)
	sequence_opened.emit(vents)
	return vents


func has_open_sequence() -> bool:
	return is_instance_valid(vents) and not vents._over


## Hits during the sequence strain the wheel; enough of them, or a heavy one, throw it into reverse.
func strain_wheel(hit_data: HitData) -> bool:
	var by := hit_data.source as PlayerBase if is_instance_valid(hit_data.source) else null
	if by == null or not has_open_sequence() or vents.is_turned:
		return false
	_strain += hit_data.damage
	if not hit_data.is_heavy() and _strain < monk_data.turn_damage:
		return false
	vents.turn(by)
	for vent in ai.find_room_vents():
		vent.turn_over(by)
	emit_vfx_event(&"turned_back", {})
	wheel_turned_back.emit(by)
	return true


func _handle_non_lethal_hit(hit_data: HitData) -> void:
	ai.route_hit_reaction(hit_data)
