class_name OasisWaterDrop
extends Node3D
## One heavy drop from the broken tanks. The disc on the floor fills as it falls; it bursts on the last frame.

var boss: OasisEngineBoss

var _elapsed: float = 0.0
var _from: Vector3
var _drop: MeshInstance3D


static func throw_at(p_boss: OasisEngineBoss, at: Vector3) -> OasisWaterDrop:
	var drop := OasisWaterDrop.new()
	drop.boss = p_boss
	drop.position = (p_boss.get_parent() as Node3D).to_local(at)
	p_boss.get_parent().add_child(drop)
	return drop


func _ready() -> void:
	_from = boss.global_position + Vector3(0.0, 4.4, 0.0)
	var data := boss.boss_data
	CentipedeFx.telegraph(self, global_position + Vector3(0.0, 0.09, 0.0), data.drop_radius, data.drop_fall_time, LightPainter.COLOR_HOT)
	_drop = MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.36
	ball.height = 0.85
	ball.radial_segments = 12
	ball.rings = 6
	var mat := StandardMaterial3D.new()
	mat.albedo_color = OasisEngineBoss.COLOR_WATER
	mat.emission_enabled = true
	mat.emission = OasisEngineBoss.COLOR_WATER * 0.5
	mat.roughness = 0.1
	ball.material = mat
	_drop.mesh = ball
	_drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_drop)
	_drop.global_position = _from


func _physics_process(delta: float) -> void:
	if not is_instance_valid(boss):
		queue_free()
		return
	_elapsed += delta
	var t := clampf(_elapsed / boss.boss_data.drop_fall_time, 0.0, 1.0)
	_drop.global_position = _from.lerp(global_position, t) + Vector3(0.0, sin(t * PI) * 5.0, 0.0)
	if t < 1.0:
		return
	if not boss.health.is_dead:
		boss.hit_disc(global_position, boss.boss_data.drop_radius, boss.boss_data.drop_damage, HitData.HitStrength.MID, 4.0)
		CentipedeFx.burst(get_parent(), global_position + Vector3.UP * 0.2, CentipedeFx.DROP, OasisEngineBoss.COLOR_WATER, 12, 6.0, 0.6, 0.3, 15.0)
		CentipedeFx.shockwave(get_parent(), global_position + Vector3.UP * 0.1, boss.boss_data.drop_radius, OasisEngineBoss.COLOR_WATER, 0.35)
		boss.play_sound("p3_drop_splash", -2.0)
	queue_free()
