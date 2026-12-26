class_name NightCereusVfx
extends DesertEnemyVfx
## Effects of 22 The Night-Cereus.

const COLOR_MOON := Color("#BFE0FF")


## Thin lanes: one for each petal.
func show_fan() -> void:
	var cereus := _enemy as NightCereusEnemy
	var data := cereus.cereus_data
	for direction in cereus.get_petal_directions():
		add_warning(CentipedeFx.lane(cereus.get_parent(), PackedVector3Array([ground() + direction * 0.7, ground() + direction * minf(data.petal_speed * data.petal_lifetime, 7.0)]), 0.4, data.aim_duration, COLOR_WARN))


func _eye_look() -> Array:
	match _state:
		&"Aim": return blinking(true)
		&"Wilt", &"Hit_React": return blinking(false)
		&"Death": return [COLOR_WARN, 0.0]
	return [COLOR_WARN, 1.3]


func _puff(host: Node) -> float:
	var flower := _enemy.global_position + Vector3(0.0, 1.5, 0.0)
	match _state:
		&"Idle_Open", &"Open":
			CentipedeFx.burst(host, flower, CentipedeFx.GLOW, COLOR_MOON, 2, 0.8, 0.9, 0.16, -0.6)
			return 0.22
		&"Aim":
			CentipedeFx.burst(host, flower, CentipedeFx.GLOW, NightCereusEnemy.COLOR_PETAL, 2, 1.4, 0.35, 0.24, 0.0)
			return 0.08
		&"Wilt":
			CentipedeFx.burst(host, flower - Vector3(0.0, 0.5, 0.0), CentipedeFx.PUFF, Color(0.95, 0.9, 0.85, 0.4), 1, 0.9, 0.7, 0.45, -1.6)
			star(_enemy.global_position + Vector3(cos(_clock * 5.0) * 0.5, 1.7, sin(_clock * 5.0) * 0.5), COLOR_GOLD, 0.5)
			return 0.2
	return 0.3


func _on_vfx_event(event_name: StringName, _payload: Dictionary) -> void:
	var host := _enemy.get_parent()
	var flower := _enemy.global_position + Vector3(0.0, 1.4, 0.0)
	match event_name:
		&"armour":
			CentipedeFx.burst(host, flower, CentipedeFx.SPARK, Color.WHITE, 6, 6.0, 0.22, 0.16, 8.0)
		&"fire":
			star(flower - Vector3(0.0, 0.3, 0.0), NightCereusEnemy.COLOR_PETAL, 2.0)
		&"wilt":
			star(flower, DesertEnemyVfx.COLOR_GOLD, 2.4)
			CentipedeFx.burst(host, flower, CentipedeFx.PETAL, NightCereusEnemy.COLOR_PETAL, 12, 3.0, 1.0, 0.22, 3.0)
			FloatingDamageNumber3D.spawn_text(host, _enemy.global_position + Vector3.UP * 2.4, "WILTED", DesertEnemyVfx.COLOR_GOLD, 1.1)
		&"death":
			CentipedeFx.burst(host, flower, CentipedeFx.PETAL, NightCereusEnemy.COLOR_PETAL, 22, 4.5, 1.1, 0.26, 3.0)
			CentipedeFx.burst(host, flower, CentipedeFx.GLOW, COLOR_MOON, 12, 3.0, 0.8, 0.3, -1.0)
