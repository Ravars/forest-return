class_name ConduitCentipedeBoss
extends EnemyBase
## Floor 2 Boss: B2 — The Conduit-Centipede (Multi-Segment Hydroponics Spine).
## 2-phase boss with 12 animation-driven states, Segment Break Recoil (at 75%/25% HP or Heavy
## guard-break), CoilShield_Guard, AcidVent_Barrage, Phase 2 PipeDive_Submerge -> PipeErupt_Ambush,
## poise-break Stagger_Overheat, and Death_Liberation freeing the Floor 2 Plant.

signal phase2_started
signal segment_broken(broken_count: int)
@warning_ignore("unused_signal")
signal poise_broken
@warning_ignore("unused_signal")
signal plant_liberated(boss: ConduitCentipedeBoss)

const COLOR_SAP_MINT := Color(0.301961, 1.0, 0.745098, 1.0) # #4DFFBE
const COLOR_ACID_LIME := Color(0.682353, 0.909804, 0.117647, 1.0) # #AEE81E
const COLOR_MANDIBLE_AMBER := Color(1.0, 0.619608, 0.172549, 1.0) # #FF9E2C

@export var boss_data: ConduitCentipedeData

@onready var ai: ConduitCentipedeAIController = $ConduitCentipedeAIController
@onready var mandible_hitbox: Hitbox3D = $MandibleHitbox3D
@onready var tail_sweep_hitbox: Hitbox3D = $TailSweepHitbox3D
@onready var erupt_hitbox: Hitbox3D = $PipeEruptHitbox3D

var current_phase: int = 1
var segments_broken: int = 0
var poise_accumulated: float = 0.0
var ambush_target_pos: Vector3 = Vector3.ZERO

var _ambush_marker: MeshInstance3D = null


func _on_enemy_ready() -> void:
	# Uses top-center HudScreen Boss GlassGauge instead of overhead bar.
	show_overhead_health_bar = false
	if boss_data == null:
		boss_data = ConduitCentipedeData.new()

	health.threshold_ratios = [0.75, boss_data.phase2_hp_ratio, 0.25]
	health.initialize(stats.max_health)
	if not health.threshold_crossed.is_connected(_on_health_threshold_crossed):
		health.threshold_crossed.connect(_on_health_threshold_crossed)

	mandible_hitbox.owner_entity = self
	tail_sweep_hitbox.owner_entity = self
	erupt_hitbox.owner_entity = self
	deactivate_all_attack_hitboxes()

	ai.setup(self)


func _exit_tree() -> void:
	clear_ambush_marker()


func _process(delta: float) -> void:
	super._process(delta)
	ai.tick_cooldowns(delta)


func deactivate_all_attack_hitboxes() -> void:
	if mandible_hitbox != null:
		mandible_hitbox.deactivate()
	if tail_sweep_hitbox != null:
		tail_sweep_hitbox.deactivate()
	if erupt_hitbox != null:
		erupt_hitbox.deactivate()


func get_base_damage_multiplier() -> float:
	# Each broken armor segment increases vulnerability by +10%
	return 1.0 + float(segments_broken) * 0.10


func spawn_acid_vent_clouds() -> int:
	var host := get_parent()
	if host == null:
		return 0
	var count := maxi(boss_data.acid_vent_cloud_count, 1)
	for i in range(count):
		var angle := (TAU / float(count)) * float(i) + 0.35
		var pos := global_position + Vector3(cos(angle) * 3.4, 0.0, sin(angle) * 3.4)
		CorrosiveMistHazard.spawn_at(
			host,
			pos,
			boss_data.acid_vent_radius,
			4.2,
			boss_data.acid_vent_tick_damage,
			self,
			false,
			self
		)
	return count


func spawn_ambush_marker(world_pos: Vector3) -> void:
	clear_ambush_marker()
	ambush_target_pos = Vector3(world_pos.x, 0.0, world_pos.z)
	var host := get_parent()
	if host == null:
		return
	var ring := MeshInstance3D.new()
	ring.name = "CentipedePipeAmbushMarker"
	var torus := TorusMesh.new()
	torus.inner_radius = 2.2
	torus.outer_radius = 2.75
	torus.rings = 28
	torus.ring_segments = 8
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(COLOR_SAP_MINT.r, COLOR_SAP_MINT.g, COLOR_SAP_MINT.b, 0.8)
	torus.material = mat
	ring.mesh = torus
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position = Vector3(ambush_target_pos.x, 0.08, ambush_target_pos.z)
	host.add_child(ring)
	ring.global_position = Vector3(ambush_target_pos.x, 0.08, ambush_target_pos.z)
	_ambush_marker = ring


func clear_ambush_marker() -> void:
	if is_instance_valid(_ambush_marker):
		_ambush_marker.queue_free()
	_ambush_marker = null


func spawn_erupt_shockwave_vfx() -> void:
	var host := get_parent()
	if host == null:
		return
	var ring := MeshInstance3D.new()
	ring.name = "CentipedeEruptShockwaveVFX"
	var torus := TorusMesh.new()
	torus.inner_radius = 0.8
	torus.outer_radius = 1.25
	torus.rings = 28
	torus.ring_segments = 8
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(COLOR_SAP_MINT.r, COLOR_SAP_MINT.g, COLOR_SAP_MINT.b, 0.9)
	torus.material = mat
	ring.mesh = torus
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(ring)
	ring.global_position = global_position + Vector3(0.0, 0.14, 0.0)

	var tw := host.create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(4.8, 1.5, 4.8), 0.36).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.36)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(ring):
			ring.queue_free()
	)
	_add_camera_trauma(0.35)


func _add_camera_trauma(amount: float) -> void:
	if get_tree() == null:
		return
	var cam := get_tree().get_first_node_in_group(&"main_camera")
	if cam != null and cam.has_method(&"add_trauma"):
		cam.call(&"add_trauma", amount)


func _on_health_threshold_crossed(ratio: float) -> void:
	if health.is_dead:
		return
	if is_equal_approx(ratio, boss_data.phase2_hp_ratio) and current_phase < 2:
		current_phase = 2
		phase2_started.emit()
		state_machine.transition_to(&"PipeDive_Submerge", {}, true)
	elif is_equal_approx(ratio, 0.75) or is_equal_approx(ratio, 0.25):
		segments_broken += 1
		health.damage_multiplier = get_base_damage_multiplier()
		segment_broken.emit(segments_broken)
		if state_machine.get_current_state_name() != &"PipeDive_Submerge" and state_machine.get_current_state_name() != &"PipeErupt_Ambush":
			state_machine.transition_to(&"SegmentBreak_Recoil", {}, true)


func _handle_non_lethal_hit(hit_data: HitData) -> void:
	if state_machine.current_state != null and state_machine.current_state.on_hit_received(hit_data):
		return
	ai.handle_hit_and_poise(hit_data)


func _on_health_died(killing_hit: HitData) -> void:
	disable_combat_collisions()
	deactivate_all_attack_hitboxes()
	clear_ambush_marker()
	if state_machine.has_state(&"Death_Liberation"):
		state_machine.transition_to(&"Death_Liberation", {"hit_data": killing_hit}, true)
	died.emit(self)
