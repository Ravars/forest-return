class_name ChollaBurrVfx
extends DesertEnemyVfx
## Effects of 19 The Cholla-Burr.


func _eye_look() -> Array:
	match _state:
		&"Throw_Windup": return blinking(true)
		&"Regrow", &"Hit_React": return blinking(false)
		&"Death": return [COLOR_WARN, 0.0]
	return [COLOR_WARN, 1.5]


func _puff(host: Node) -> float:
	match _state:
		&"Scuttle":
			CentipedeFx.burst(host, ground(), CentipedeFx.PUFF, Color(COLOR_SAND, 0.4), 1, 1.0, 0.35, 0.3, -0.4)
			return 0.3
		&"Regrow":
			CentipedeFx.burst(host, _enemy.global_position + Vector3(0.0, 0.8, 0.0), CentipedeFx.GLOW, Color("#A6E07A"), 2, 1.2, 0.5, 0.16, -2.0)
			return 0.15
	return 0.2


func _on_vfx_event(event_name: StringName, _payload: Dictionary) -> void:
	var host := _enemy.get_parent()
	var top := _enemy.global_position + Vector3(0.0, 1.0, 0.0)
	match event_name:
		&"throw":
			star(top, COLOR_WARN, 1.0)
			CentipedeFx.burst(host, top, CentipedeFx.SHARD, ChollaBurrProjectile.COLOR_TRAIL, 5, 4.0, 0.35, 0.1, 10.0)
		&"regrown":
			star(top, Color("#A6E07A"), 1.2)
		&"death":
			CentipedeFx.burst(host, top - Vector3(0.0, 0.4, 0.0), CentipedeFx.SHARD, COLOR_CACTUS, 14, 6.0, 0.6, 0.22, 13.0)
			CentipedeFx.burst(host, top - Vector3(0.0, 0.4, 0.0), CentipedeFx.SHARD, ChollaBurrProjectile.COLOR_TRAIL, 12, 7.0, 0.5, 0.12, 12.0)
