class_name VialHaulerEnemy
extends EnemyBase
## 09 — The Vial-Hauler (Floor 2 — Ranged Lobber / Hazard Spawner).
## Reverse-jointed lab walker that lobs 3 staggered chemical flasks onto telegraphed splash decals.
## Heavy strikes to its rear wire rack trigger RackExplode_Stagger, splashing corrosive mist
## onto nearby enemies and sending the empty-racked walker into Panic_Run.

signal flask_thrown(flask: ChemicalFlaskProjectile, index: int)
signal rack_exploded(enemies_damaged: int)

const COLOR_CHEMICAL_LIME := Color(0.682353, 0.909804, 0.117647, 1.0) # #AEE81E
const COLOR_HEADLIGHT_WARM := Color(1.0, 0.952941, 0.690196, 1.0) # #FFF3B0
const COLOR_GLASS_WHITE := Color(0.9, 0.95, 0.96, 0.85)

@export var salvo_data: VialHaulerSalvoData
@export var free_on_death: bool = false

@onready var ai: VialHaulerAIController = $VialHaulerAIController

var is_rack_broken: bool = false
var salvo_targets: Array[Vector3] = []

var _telegraph_decals: Array[MeshInstance3D] = []


func _on_enemy_ready() -> void:
	if salvo_data == null:
		salvo_data = VialHaulerSalvoData.new()
	ai.setup(self)


func _exit_tree() -> void:
	clear_salvo_telegraphs()


func clear_all_cooldowns() -> void:
	_attack_cooldown_remaining = 0.0
	_state_delay_remaining = 0.0


func is_hit_from_rear(hit_data: HitData) -> bool:
	if hit_data == null:
		return false
	var forward := movement.get_forward()
	var knock_dir := Vector3(hit_data.knockback_direction.x, 0.0, hit_data.knockback_direction.z)
	if knock_dir.length_squared() < 0.0001:
		return false
	knock_dir = knock_dir.normalized()
	# If knockback pushes the Hauler forward (same direction as its forward vector), the strike came from behind!
	return forward.dot(knock_dir) >= 0.25


func compute_salvo_targets() -> Array[Vector3]:
	salvo_targets.clear()
	var count := maxi(salvo_data.salvo_count, 1)
	var center := global_position + movement.get_forward() * 6.5
	var dir := movement.get_forward()
	if sensor.has_valid_target():
		center = sensor.target.global_position
		dir = sensor.get_direction_to_target()
		if dir.length_squared() < 0.0001:
			dir = movement.get_forward()

	var spacing := salvo_data.salvo_line_spacing
	for i in range(count):
		var offset := (float(i) - float(count - 1) * 0.5) * spacing
		var pt := center + dir * offset
		salvo_targets.append(Vector3(pt.x, 0.05, pt.z))
	return salvo_targets


func spawn_salvo_telegraphs() -> void:
	clear_salvo_telegraphs()
	var host := get_parent()
	if host == null:
		return
	for pt in salvo_targets:
		var ring := MeshInstance3D.new()
		ring.name = "VialSplashTelegraph"
		var torus := TorusMesh.new()
		torus.inner_radius = maxf(salvo_data.mist_radius - 0.14, 0.3)
		torus.outer_radius = salvo_data.mist_radius
		torus.rings = 20
		torus.ring_segments = 8
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(COLOR_CHEMICAL_LIME.r, COLOR_CHEMICAL_LIME.g, COLOR_CHEMICAL_LIME.b, 0.65)
		torus.material = mat
		ring.mesh = torus
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.position = pt
		host.add_child(ring)
		ring.global_position = pt
		_telegraph_decals.append(ring)


func clear_salvo_telegraphs() -> void:
	for d in _telegraph_decals:
		if is_instance_valid(d):
			d.queue_free()
	_telegraph_decals.clear()


func launch_salvo_flask(index: int) -> ChemicalFlaskProjectile:
	var host := get_parent()
	if host == null or index < 0 or index >= salvo_targets.size():
		return null
	var origin := global_position + Vector3(0.0, 1.35, 0.0) + movement.get_forward() * 0.55
	var flask := ChemicalFlaskProjectile.launch_flask(
		host,
		origin,
		salvo_targets[index],
		salvo_data.flask_flight_time,
		salvo_data.flask_arc_height,
		salvo_data.flask_impact_damage,
		salvo_data.mist_tick_damage,
		salvo_data.mist_radius,
		salvo_data.mist_duration,
		self
	)
	flask_thrown.emit(flask, index)
	return flask


## Critical Back-Hit chain reaction: shatters back rack, damages nearby enemies, and spawns wide lime mist!
func trigger_rack_explosion(attacker: Node) -> int:
	if is_rack_broken:
		return 0
	is_rack_broken = true
	clear_salvo_telegraphs()

	var damaged_enemies := 0
	var radius := salvo_data.rack_explode_radius
	if get_tree() != null:
		for node in get_tree().get_nodes_in_group(&"enemies"):
			if node == self or not (node is EnemyBase):
				continue
			var other := node as EnemyBase
			if other.health == null or other.health.is_dead:
				continue
			var diff := other.global_position - global_position
			diff.y = 0.0
			if diff.length() <= radius:
				var dir := diff.normalized() if diff.length_squared() > 0.001 else Vector3.FORWARD
				var hd := HitData.create(salvo_data.rack_explode_enemy_damage, HitData.HitStrength.HEAVY, 6.0, dir, attacker)
				if other.hurtbox != null and other.hurtbox.receive_hit(hd):
					damaged_enemies += 1

	var host := get_parent()
	if host != null:
		CorrosiveMistHazard.spawn_at(
			host,
			global_position,
			radius * 0.72,
			salvo_data.mist_duration,
			salvo_data.mist_tick_damage,
			attacker if attacker != null else self,
			true,
			self
		)
		FloatingDamageNumber3D.spawn_text(
			host,
			global_position + Vector3(0.0, 2.2, 0.0),
			"RACK BREAK!",
			COLOR_CHEMICAL_LIME,
			1.2
		)

	# Apply bonus self-damage from the exploding rack (non-fatal floor or lethal if low HP)
	if not health.is_dead and salvo_data.rack_explode_self_bonus_damage > 0.0:
		var self_hd := HitData.create(salvo_data.rack_explode_self_bonus_damage, HitData.HitStrength.MID, 0.0, Vector3.ZERO, attacker)
		health.apply_damage(self_hd)

	rack_exploded.emit(damaged_enemies)
	return damaged_enemies


func _handle_non_lethal_hit(hit_data: HitData) -> void:
	if state_machine.current_state != null and state_machine.current_state.on_hit_received(hit_data):
		return
	ai.route_hit_reaction(hit_data)
