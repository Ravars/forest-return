class_name ScrapIsopodEnemy
extends EnemyBase
## 04 — The Scrap-Isopod (Armored Roller / Ricochet).
## Thin scene coordinator wiring RollData, RollHitbox3D, frontal deflection armor,
## pinball ricochet session state, and ScrapIsopodAIController.

@warning_ignore("unused_signal")
signal shell_cracked
@warning_ignore("unused_signal")
signal wall_bounced(bounce_count: int, new_direction: Vector3)
signal hit_deflected_clang(hit_data: HitData)

@export var roll_attack: ScrapIsopodRollData
@export var free_on_death: bool = false

@onready var ai: ScrapIsopodAIController = $ScrapIsopodAIController
@onready var roll_hitbox: Hitbox3D = $RollHitbox3D

var is_curled_armored: bool = false
var active_roll_direction: Vector3 = Vector3.FORWARD
var current_bounce_count: int = 0
var roll_elapsed: float = 0.0


func _on_enemy_ready() -> void:
	if roll_attack == null:
		roll_attack = ScrapIsopodRollData.new()

	roll_hitbox.owner_entity = self
	roll_hitbox.deactivate()
	set_armored_curl(false)

	if not hurtbox.hit_deflected.is_connected(_on_hurtbox_hit_deflected):
		hurtbox.hit_deflected.connect(_on_hurtbox_hit_deflected)

	ai.setup(self)


func set_armored_curl(enabled: bool) -> void:
	is_curled_armored = enabled
	hurtbox.deflects_light_frontal = enabled


func reset_roll_session(initial_direction: Vector3) -> void:
	active_roll_direction = initial_direction.normalized() if initial_direction.length_squared() > 0.0001 else movement.get_forward()
	current_bounce_count = 0
	roll_elapsed = 0.0


func _handle_non_lethal_hit(hit_data: HitData) -> void:
	if state_machine.current_state != null and state_machine.current_state.on_hit_received(hit_data):
		return
	ai.route_hit_reaction(hit_data)


func _on_hurtbox_hit_deflected(hit_data: HitData) -> void:
	hit_deflected_clang.emit(hit_data)
	emit_vfx_event(&"roll_deflect_clang", {"color": Color.html("#E6F0FF")})
	ai.handle_deflected_hit(hit_data)
