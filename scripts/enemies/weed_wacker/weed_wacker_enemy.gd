class_name WeedWackerEnemy
extends EnemyBase
## 02 — The Weed-Wacker (Melee Rusher).
## Its charge mows down other enemies too; hits bend it, and bent far enough it fights for the player.
## Thin scene coordinator wiring ChargeData, SawHitbox3D, floor charge rail decal,
## and WeedWackerAIController.

signal ally_mowed(target: EnemyBase)
signal charge_taken_over(direction: Vector3)
signal spin_landed(hit_player: bool)

const LANE_PROBE_RADIUS := 0.5

@export var charge_attack: WeedWackerChargeData
@export var free_on_death: bool = false

@onready var ai: WeedWackerAIController = $WeedWackerAIController
@onready var saw_hitbox: Hitbox3D = $SawHitbox3D
@onready var charge_rail_decal: MeshInstance3D = $ChargeRailDecal

var vfx: WeedWackerVfx = null
## True after a spin until the next charge.
var just_spun: bool = false
var _flinch_remaining: float = 0.0
var _flinch_resume_clip: StringName = &""


func _on_enemy_ready() -> void:
	if charge_attack == null:
		charge_attack = WeedWackerChargeData.new()

	saw_hitbox.owner_entity = self
	saw_hitbox.deactivate()
	ai.setup(self)
	vfx = WeedWackerVfx.new()
	vfx.name = "WeedWackerVfx"
	add_child(vfx)
	vfx.setup(self)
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


## Metres a charge along `direction` can run before a solid wall. Breakable props do not stop it.
func measure_charge(direction: Vector3) -> float:
	var shape := SphereShape3D.new()
	shape.radius = LANE_PROBE_RADIUS
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 1
	query.transform = Transform3D(Basis.IDENTITY, global_position + Vector3(0.0, 0.85, 0.0))
	query.motion = direction * charge_attack.max_charge_distance
	var excluded: Array[RID] = [get_rid()]
	for prop in get_tree().get_nodes_in_group(&"breakable") + get_tree().get_nodes_in_group(ThornBush.GROUP):
		if prop is CollisionObject3D:
			excluded.append((prop as CollisionObject3D).get_rid())
	query.exclude = excluded
	return charge_attack.max_charge_distance * get_world_3d().direct_space_state.cast_motion(query)[0]


## True when the last move ran into the flat metal of a trash cube or dumpster (pillars are round).
func hit_scrap_metal() -> bool:
	for i in range(get_slide_collision_count()):
		var col := get_slide_collision(i)
		var collider := col.get_collider() as Node
		var shape := col.get_collider_shape() as CollisionShape3D
		if collider != null and collider.is_in_group(&"cover") and shape != null and shape.shape is BoxShape3D:
			return true
	return false


## Throws `ally` aside. `credit` is whoever gets the hit: the player once they steer the charge.
func mow_ally(ally: EnemyBase, direction: Vector3, damage: float, credit: Node) -> void:
	var offset := ally.global_position - global_position
	offset.y = 0.0
	var push := (direction + offset.normalized() * 0.8).normalized()
	var strength := HitData.HitStrength.MID if ally.health.max_health >= charge_attack.heavy_health else HitData.HitStrength.HEAVY
	var hit := HitData.create(damage, strength, charge_attack.mow_knockback, push, credit, 40.0)
	hit.hit_position = ally.global_position + Vector3(0.0, 0.6, 0.0)
	ally.hurtbox.receive_hit(hit)
	ally_mowed.emit(ally)
	emit_vfx_event(&"mow_impact", {"position": hit.hit_position})


## Compactor scrap in the way becomes shrapnel. It never hurts the player.
func shred_scrap(credit: Node) -> void:
	for node in get_tree().get_nodes_in_group(CompactorScrapPile.GROUP):
		var pile := node as Node3D
		if pile == null or pile.is_queued_for_deletion() or pile.global_position.distance_to(global_position) > charge_attack.mow_radius:
			continue
		var at := pile.global_position
		pile.queue_free()
		emit_vfx_event(&"scrap_shredded", {"position": at})
		for ally in find_allies_within(charge_attack.shrapnel_radius + charge_attack.mow_radius):
			var away := ally.global_position - at
			away.y = 0.0
			if away.length() > charge_attack.shrapnel_radius:
				continue
			var hit := HitData.create(charge_attack.shrapnel_damage, HitData.HitStrength.LIGHT, 4.0, away.normalized(), credit)
			hit.hit_position = ally.global_position + Vector3(0.0, 0.6, 0.0)
			ally.hurtbox.receive_hit(hit)


func resolve_spin() -> void:
	var attack := charge_attack
	var landed := false
	for node in get_tree().get_nodes_in_group(&"player"):
		var player := node as Node3D
		var target_hurtbox := player.get_node_or_null(^"Hurtbox3D") as Hurtbox3D if player != null else null
		if target_hurtbox == null:
			continue
		var offset := player.global_position - global_position
		if absf(offset.y) > 1.5:
			continue
		offset.y = 0.0
		if offset.length() > attack.spin_radius:
			continue
		var away := offset.normalized() if offset.length() > 0.05 else movement.get_forward()
		var hit := HitData.create(attack.spin_damage, HitData.HitStrength.MID, 8.0, away, self, 20.0)
		hit.hit_position = player.global_position + Vector3(0.0, 0.8, 0.0)
		landed = target_hurtbox.receive_hit(hit) or landed
	for ally in find_allies_within(attack.spin_radius):
		mow_ally(ally, (ally.global_position - global_position).normalized(), attack.mow_damage, self)
	spin_landed.emit(landed)
