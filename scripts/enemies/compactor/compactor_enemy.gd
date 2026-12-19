class_name CompactorEnemy
extends EnemyBase
## 01 — The Compactor (Swarm / Fodder).
## Thin scene coordinator wiring Compactor-specific attack data, jaw Hitbox3D,
## ground-lunge telegraph visual, and CompactorAIController.

@export var leap_bite_attack: EnemyAttackData
@export var free_on_death: bool = false

@onready var ai: CompactorAIController = $CompactorAIController
@onready var jaw_hitbox: Hitbox3D = $JawHitbox3D
@onready var telegraph_chevron: MeshInstance3D = $TelegraphChevron


func _on_enemy_ready() -> void:
	if leap_bite_attack == null:
		leap_bite_attack = EnemyAttackData.new()

	jaw_hitbox.owner_entity = self
	jaw_hitbox.deactivate()

	ai.setup(self)
	set_telegraph_visible(false)


func set_telegraph_visible(visible_state: bool) -> void:
	if telegraph_chevron != null:
		telegraph_chevron.visible = visible_state


func _handle_non_lethal_hit(hit_data: HitData) -> void:
	if state_machine.current_state != null and state_machine.current_state.on_hit_received(hit_data):
		return
	ai.route_hit_reaction(hit_data)
