class_name PollenGyroEnemy
extends EnemyBase
## N2 — The Pollen-Gyro (Floor 3 — Orbiting Ring Shooter).
## Maintains strict mid-distance while orbiting 4 destructible glass seed-pods.
## Contracts its orbit (0.6s gold flash telegraph) then flings radial seed-orbs outward.
## Shattering 2 pods triggers PodBreak_Recoil and leaves permanent safe quadrants.

signal orb_fired(projectile: PollenSeedOrbProjectile)
signal pod_broken(broken_count: int)
signal symmetry_broken

@export var orbit_data: PollenGyroOrbitData
@export var free_on_death: bool = false

@onready var ai: PollenGyroAIController = $PollenGyroAIController

var orbit_pods: Array[PollenOrbitPod] = []
var broken_pod_count: int = 0
var symmetry_is_broken: bool = false
var current_orbit_angle: float = 0.0
var target_orbit_radius: float = 1.95
var current_orbit_radius: float = 1.95
var orbit_spin_multiplier: float = 1.0

var _pods_root: Node3D = null


func _on_enemy_ready() -> void:
	if orbit_data == null:
		orbit_data = PollenGyroOrbitData.new()
	target_orbit_radius = orbit_data.idle_orbit_radius
	current_orbit_radius = orbit_data.idle_orbit_radius
	ai.setup(self)
	_spawn_orbit_pods()


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if not health.is_dead:
		_update_orbit_pods(delta)


func clear_all_cooldowns() -> void:
	_attack_cooldown_remaining = 0.0
	_state_delay_remaining = 0.0


func get_active_pod_count() -> int:
	var count := 0
	for pod in orbit_pods:
		if is_instance_valid(pod) and not pod.is_broken:
			count += 1
	return count


func set_pods_telegraph_flash(flashing: bool) -> void:
	for pod in orbit_pods:
		if is_instance_valid(pod) and not pod.is_broken:
			pod.set_telegraph_flash(flashing)


func fire_radial_ring_wave() -> Array[PollenSeedOrbProjectile]:
	var fired: Array[PollenSeedOrbProjectile] = []
	var host := get_parent()
	if host == null:
		return fired

	for pod in orbit_pods:
		if not is_instance_valid(pod) or pod.is_broken:
			continue
		var dir := pod.global_position - Vector3(global_position.x, pod.global_position.y, global_position.z)
		dir.y = 0.0
		dir = dir.normalized() if dir.length_squared() > 0.001 else Vector3.FORWARD
		var proj := PollenSeedOrbProjectile.spawn_orb(
			host,
			pod.global_position,
			dir,
			orbit_data.ring_projectile_speed,
			orbit_data.ring_projectile_damage,
			orbit_data.ring_projectile_lifetime,
			self
		)
		fired.append(proj)
		orb_fired.emit(proj)
	return fired


func disable_all_pods() -> void:
	for pod in orbit_pods:
		if is_instance_valid(pod):
			pod.visible = false
			if pod.hurtbox != null:
				pod.hurtbox.set_active(false)


func _spawn_orbit_pods() -> void:
	_pods_root = Node3D.new()
	_pods_root.name = "OrbitPodsRoot"
	add_child(_pods_root)

	orbit_pods.clear()
	var count := maxi(orbit_data.pod_count, 1)
	for i in range(count):
		var pod := PollenOrbitPod.new()
		pod.name = "OrbitPod_%d" % i
		pod.setup(i, orbit_data.pod_hp)
		pod.pod_shattered.connect(_on_pod_shattered)
		_pods_root.add_child(pod)
		orbit_pods.append(pod)
	_position_pods_now()


func _update_orbit_pods(delta: float) -> void:
	current_orbit_radius = lerpf(current_orbit_radius, target_orbit_radius, clampf(8.0 * delta, 0.0, 1.0))
	current_orbit_angle = fmod(current_orbit_angle + orbit_data.orbit_spin_speed_rad * orbit_spin_multiplier * delta, TAU)
	_position_pods_now()


func _position_pods_now() -> void:
	var count := maxi(orbit_pods.size(), 1)
	for i in range(orbit_pods.size()):
		var pod := orbit_pods[i]
		if not is_instance_valid(pod) or pod.is_broken:
			continue
		var angle := current_orbit_angle + (TAU / float(count)) * float(i)
		pod.position = Vector3(cos(angle) * current_orbit_radius, orbit_data.orbit_height, sin(angle) * current_orbit_radius)


func _on_pod_shattered(_pod_index: int) -> void:
	broken_pod_count += 1
	pod_broken.emit(broken_pod_count)
	if not symmetry_is_broken and broken_pod_count >= orbit_data.broken_pods_for_recoil:
		symmetry_is_broken = true
		symmetry_broken.emit()
		if not health.is_dead and state_machine.has_state(&"PodBreak_Recoil"):
			state_machine.transition_to(&"PodBreak_Recoil", {}, true)
