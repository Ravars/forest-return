class_name RootBindEffect
extends Node3D
## Pins an enemy in place for a short time after the Tank's Seismic Root-Slam.
## Movement is held and new attacks are delayed; reactions and damage still work normally.

const NODE_NAME := "RootBindEffect"

var _enemy: EnemyBase = null
var _remaining: float = 0.0


static func apply(enemy: EnemyBase, duration: float) -> RootBindEffect:
	if enemy == null or enemy.health == null or enemy.health.is_dead or duration <= 0.0:
		return null
	if enemy is HarvesterBoss or enemy is ConduitCentipedeBoss or enemy is SovereignGlasshouseBoss:
		return null
	var existing := enemy.get_node_or_null(NODE_NAME) as RootBindEffect
	if existing != null:
		existing._remaining = maxf(existing._remaining, duration)
		return existing
	var bind := RootBindEffect.new()
	bind.name = NODE_NAME
	bind._enemy = enemy
	bind._remaining = duration
	enemy.add_child(bind)
	enemy.start_state_delay(duration)
	TankFx.root_ring(bind, enemy.global_position, 0.75, 5, 0.62, duration)
	return bind


func _physics_process(delta: float) -> void:
	_remaining -= delta
	if _remaining <= 0.0 or not is_instance_valid(_enemy) or _enemy.health.is_dead:
		queue_free()
		return
	_enemy.movement.halt_immediately()
