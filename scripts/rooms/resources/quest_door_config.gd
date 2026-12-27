class_name QuestDoorConfig
extends Resource
## Reusable configuration for a form-gated Rat Rescue quest door on a floor.

@export var quest_id: StringName = &""
@export var floor_code: String = "FL-01"
@export var active_fact: StringName = &""
@export var rescued_fact: StringName = &""
@export var required_form: StringName = &""
@export var door_label: String = ""
@export var door_color: Color = Color("#FFC04D")
@export var blocked_beat_id: StringName = &""
@export var blocked_prompt: String = ""
@export var rescue_scene_path: String = ""
@export var guaranteed_on_required_form_room1: bool = true


func is_active_for_floor(p_floor_code: String) -> bool:
	if p_floor_code != floor_code or active_fact == &"" or rescued_fact == &"":
		return false
	return StoryState.count(active_fact) > 0 and StoryState.count(rescued_fact) == 0
