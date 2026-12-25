class_name PrunerEnemy
extends EnemyBase
## 06 — The Pruner (Floor 2 — Assassin / Dasher).
## Thin scene coordinator wiring PrunerDashSlashData, QuickSnip attack data,
## XSlashHitbox3D, QuickSnipHitbox3D, diagonal DashLaneDecal, PrunerVfx, and PrunerAIController.

const COLOR_DANGER_CRIMSON := Color(1.0, 0.164706, 0.372549, 1.0)
const COLOR_SPARK_AMBER := Color(1.0, 0.619608, 0.172549, 1.0)

@export var dash_slash_data: PrunerDashSlashData
@export var quick_snip_data: EnemyAttackData
@export var free_on_death: bool = false

@onready var ai: PrunerAIController = $PrunerAIController
@onready var xslash_hitbox: Hitbox3D = $XSlashHitbox3D
@onready var quick_snip_hitbox: Hitbox3D = $QuickSnipHitbox3D
@onready var dash_lane_decal: MeshInstance3D = $DashLaneDecal
@onready var vfx: PrunerVfx = $PrunerVfx

var _backstep_cooldown_remaining: float = 0.0
var _quick_snip_cooldown_remaining: float = 0.0
var _locked_dash_direction: Vector3 = Vector3.FORWARD


func _on_enemy_ready() -> void:
	if dash_slash_data == null:
		dash_slash_data = PrunerDashSlashData.new()
	if quick_snip_data == null:
		quick_snip_data = EnemyAttackData.new()

	xslash_hitbox.owner_entity = self
	xslash_hitbox.deactivate()
	quick_snip_hitbox.owner_entity = self
	quick_snip_hitbox.deactivate()

	ai.setup(self)
	vfx.setup(self)
	set_dash_lane_visible(false)


func _process(delta: float) -> void:
	super._process(delta)
	if _backstep_cooldown_remaining > 0.0:
		_backstep_cooldown_remaining = maxf(_backstep_cooldown_remaining - delta, 0.0)
	if _quick_snip_cooldown_remaining > 0.0:
		_quick_snip_cooldown_remaining = maxf(_quick_snip_cooldown_remaining - delta, 0.0)


func is_backstep_ready() -> bool:
	return _backstep_cooldown_remaining <= 0.0


func start_backstep_cooldown() -> void:
	_backstep_cooldown_remaining = dash_slash_data.backstep_cooldown if dash_slash_data != null else 2.4


func is_state_delay_active() -> bool:
	return _state_delay_remaining > 0.0


func clear_state_delay() -> void:
	_state_delay_remaining = 0.0


func is_quick_snip_ready() -> bool:
	return _quick_snip_cooldown_remaining <= 0.0 and not is_state_delay_active()


func start_quick_snip_cooldown() -> void:
	_quick_snip_cooldown_remaining = quick_snip_data.cooldown if quick_snip_data != null else 1.4


func set_locked_dash_direction(dir: Vector3) -> void:
	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.length_squared() > 0.0001:
		_locked_dash_direction = flat.normalized()
	else:
		_locked_dash_direction = -global_transform.basis.z.normalized()


func get_locked_dash_direction() -> Vector3:
	return _locked_dash_direction


func set_dash_lane_visible(visible_state: bool) -> void:
	if dash_lane_decal != null:
		dash_lane_decal.visible = visible_state


func _handle_non_lethal_hit(hit_data: HitData) -> void:
	if state_machine.current_state != null and state_machine.current_state.on_hit_received(hit_data):
		return
	ai.route_hit_reaction(hit_data)
