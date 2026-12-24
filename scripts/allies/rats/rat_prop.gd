@tool
class_name RatProp
extends MeshInstance3D
## Any item of the rat kit standing in a scene: on a table, on the floor, on a wall.

@export var prop: StringName = &"Prop_Lantern":
	set(value):
		prop = value
		mesh = RatKit.build_prop(prop)


func _validate_property(property: Dictionary) -> void:
	if property.name == "prop" and Engine.is_editor_hint():
		property.hint = PROPERTY_HINT_ENUM_SUGGESTION
		property.hint_string = ",".join(RatKit.get_prop_names())
	elif property.name == "mesh":
		property.usage = PROPERTY_USAGE_NONE
