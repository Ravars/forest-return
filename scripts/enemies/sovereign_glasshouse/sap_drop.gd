class_name SapDrop
extends Node3D
## One glob of sap thrown out of the cracked dome. The disc on the floor fills as it falls; it bursts on the
## last frame and can leave a puddle.

const GLOB_COLOR := Color("#7CF03A")

var boss: SovereignGlasshouseBoss
var fall_time: float = 1.15
var leaves_puddle: bool = false

var _elapsed: float = 0.0
var _from: Vector3
var _glob: MeshInstance3D


static func throw_at(p_boss: SovereignGlasshouseBoss, at: Vector3, p_leaves_puddle: bool) -> SapDrop:
	var drop := SapDrop.new()
	drop.boss = p_boss
	drop.fall_time = p_boss.boss_data.sap_fall_time
	drop.leaves_puddle = p_leaves_puddle
	drop.position = (p_boss.get_parent() as Node3D).to_local(at)
	p_boss.get_parent().add_child(drop)
	return drop


func _ready() -> void:
	_from = boss.global_position + Vector3(0.0, 4.6, 0.0)
	CentipedeFx.telegraph(self, global_position + Vector3(0.0, 0.07, 0.0), boss.boss_data.sap_radius, fall_time, LightPainter.COLOR_HOT)
	_glob = MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.34
	ball.height = 0.8
	ball.radial_segments = 12
	ball.rings = 6
	var mat := StandardMaterial3D.new()
	mat.albedo_color = GLOB_COLOR
	mat.emission_enabled = true
	mat.emission = GLOB_COLOR * 0.6
	mat.roughness = 0.15
	ball.material = mat
	_glob.mesh = ball
	_glob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_glob)
	_glob.global_position = _from


func _physics_process(delta: float) -> void:
	_elapsed += delta
	var t := clampf(_elapsed / fall_time, 0.0, 1.0)
	_glob.global_position = _from.lerp(global_position, t) + Vector3(0.0, sin(t * PI) * 5.0, 0.0)
	if t >= 1.0:
		_burst()


func _burst() -> void:
	var data := boss.boss_data
	if not boss.health.is_dead:
		for player in boss.get_living_players():
			if Vector2(player.global_position.x - global_position.x, player.global_position.z - global_position.z).length() <= data.sap_radius:
				boss.hit_player(player, data.sap_damage, HitData.HitStrength.MID, 4.0, global_position)
		if leaves_puddle:
			CorrosiveMistHazard.spawn_at(get_parent(), global_position, data.sap_radius * 0.85, 4.0, data.sap_puddle_tick_damage, boss)
	CentipedeFx.burst(get_parent(), global_position + Vector3(0.0, 0.2, 0.0), CentipedeFx.DROP, GLOB_COLOR, 9, 5.5, 0.55, 0.3, 14.0, Vector3.UP, 55.0)
	CentipedeFx.shockwave(get_parent(), global_position + Vector3(0.0, 0.09, 0.0), data.sap_radius, GLOB_COLOR, 0.3)
	queue_free()
