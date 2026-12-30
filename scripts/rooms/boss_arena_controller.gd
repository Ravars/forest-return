class_name BossArenaController
extends Node3D
## Shared base class for all Floor Boss Arena controllers (Harvester, Conduit-Centipede,
## Sovereign Glasshouse, Oasis Engine, and future bosses).
## Provides a uniform lifecycle, HUD-binding interface, and PerformanceDirector scene transitions
## so GameUIController never needs per-boss concrete branches.

signal boss_fight_started(boss: EnemyBase)
signal boss_fight_completed(boss: EnemyBase)
signal demo_exit_reached


func get_boss_node() -> EnemyBase:
	return null


func get_floor_room_code() -> String:
	return "FL-01 · BOSS"


func get_boss_title() -> String:
	return ""


func get_boss_subtitle() -> String:
	return ""


func get_exit_prompt() -> String:
	return "RETURN TO THE MOTHER TREE"


func grants_post_boss_reward() -> bool:
	return false


func bind_hud(_hud: HudScreen, _boss_node: EnemyBase) -> void:
	pass


func _resolve_or_spawn_player(p_player_path: NodePath) -> PlayerBase:
	return PlayerForms.resolve_spawn(self, p_player_path)


## Routes scene transitions through PerformanceDirector when present (threaded LoadingScreen + warmup),
## falling back to SceneTree.change_scene_to_file in headless tests.
func _transition_to_scene(scene_path: String) -> void:
	if scene_path.is_empty() or get_tree() == null:
		return
	if not scene_path.ends_with("base_level.tscn"):
		RunPowers.snapshot_players_health(get_tree())
	var perf := get_tree().root.get_node_or_null("PerformanceDirector")
	if perf != null and perf.has_method(&"change_scene"):
		perf.call_deferred(&"change_scene", scene_path)
	else:
		get_tree().call_deferred(&"change_scene_to_file", scene_path)
