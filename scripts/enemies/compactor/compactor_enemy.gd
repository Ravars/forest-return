class_name CompactorEnemy
extends EnemyBase
## 01 — The Compactor (Swarm / Fodder).
## Thin scene coordinator wiring Compactor-specific attack data, jaw Hitbox3D,
## ground-lunge telegraph visual, and CompactorAIController.

signal bite_missed
signal bowled_into(target: EnemyBase)
signal wall_slammed
signal scrap_eaten
signal scrap_spat(targets: Array)

@export var leap_bite_attack: EnemyAttackData
@export var pack_data: CompactorPackData
@export var free_on_death: bool = false

@onready var ai: CompactorAIController = $CompactorAIController
@onready var jaw_hitbox: Hitbox3D = $JawHitbox3D
@onready var telegraph_chevron: MeshInstance3D = $TelegraphChevron


var vfx: CompactorVfx = null
## Full of scrap: bigger, tougher, and spits instead of biting.
var is_crammed: bool = false


func _on_enemy_ready() -> void:
	if pack_data == null:
		pack_data = CompactorPackData.new()
	if leap_bite_attack == null:
		leap_bite_attack = EnemyAttackData.new()

	jaw_hitbox.owner_entity = self
	jaw_hitbox.deactivate()

	ai.setup(self)
	vfx = CompactorVfx.new()
	vfx.name = "CompactorVfx"
	add_child(vfx)
	vfx.setup(self)
	set_telegraph_visible(false)


func set_telegraph_visible(visible_state: bool) -> void:
	if telegraph_chevron != null:
		telegraph_chevron.visible = visible_state


func cram() -> void:
	if is_crammed:
		return
	is_crammed = true
	health.max_health = stats.max_health * pack_data.crammed_health_factor
	health.heal(health.max_health)
	create_tween().tween_property(model_root, ^"scale", Vector3.ONE * pack_data.crammed_scale, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	scrap_eaten.emit()
	emit_vfx_event(&"crammed", {})


## Back to normal size after spitting. Keeps the health it has left.
func empty_out() -> void:
	is_crammed = false
	health.max_health = maxf(stats.max_health, health.current_health)
	health.health_changed.emit(health.current_health, health.max_health)
	create_tween().tween_property(model_root, ^"scale", Vector3.ONE, 0.25)


## Three landing points across the player's position.
func get_spit_targets() -> Array[Vector3]:
	var center := sensor.target.global_position if sensor.has_valid_target() else global_position + movement.get_forward() * 4.0
	center.y = global_position.y
	var forward := center - global_position
	forward.y = 0.0
	forward = forward.normalized() if forward.length_squared() > 0.01 else movement.get_forward()
	var side := Vector3(-forward.z, 0.0, forward.x) * pack_data.spit_spacing
	return [center, center + side, center - side]


## Sliding from a heavy hit: knocks over every other enemy it meets, once each.
func sweep_bowling(direction: Vector3, already: Array, source: Node) -> void:
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var other := node as EnemyBase
		if other == null or other == self or other.health.is_dead or already.has(other):
			continue
		var offset := other.global_position - global_position
		if absf(offset.y) > 1.2:
			continue
		offset.y = 0.0
		if offset.length() > pack_data.bowl_radius or offset.dot(direction) < 0.0:
			continue
		already.append(other)
		var push := (direction + offset.normalized()).normalized()
		# Only the small ones go flying; anything bigger just takes the dent.
		var strength := HitData.HitStrength.HEAVY if other is CompactorEnemy else HitData.HitStrength.MID
		var hit := HitData.create(pack_data.bowl_damage, strength, 7.0, push, source, 24.0)
		hit.hit_position = other.global_position + Vector3(0.0, 0.5, 0.0)
		other.hurtbox.receive_hit(hit)
		bowled_into.emit(other)
		emit_vfx_event(&"bowl_impact", {"position": hit.hit_position})


func leave_remains(killing_hit: HitData) -> void:
	var host := get_parent()
	if host == null:
		return
	if not is_crammed:
		CompactorScrapPile.drop(host, global_position)
		return
	emit_vfx_event(&"crammed_burst", {})
	var source: Node = killing_hit.source if killing_hit != null and is_instance_valid(killing_hit.source) else null
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var other := node as EnemyBase
		if other == null or other == self or other.health.is_dead:
			continue
		var offset := other.global_position - global_position
		if offset.length() > pack_data.burst_radius:
			continue
		offset.y = 0.0
		var hit := HitData.create(pack_data.burst_damage, HitData.HitStrength.HEAVY, 8.0, offset.normalized(), source, 30.0)
		hit.hit_position = other.global_position + Vector3(0.0, 0.6, 0.0)
		other.hurtbox.receive_hit(hit)


func _handle_non_lethal_hit(hit_data: HitData) -> void:
	if state_machine.current_state != null and state_machine.current_state.on_hit_received(hit_data):
		return
	ai.route_hit_reaction(hit_data)
