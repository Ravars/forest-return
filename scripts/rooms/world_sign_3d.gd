class_name WorldSign3D
extends RefCounted
## Shared billboard 3D icon and label builders for world interactables
## (RewardPod, RoomExitDoor, HubSpot, RatNpc) without cross-domain imports.


static func make_icon(texture: Texture2D, size: float) -> Sprite3D:
	var icon := Sprite3D.new()
	icon.texture = texture
	icon.pixel_size = size / float(texture.get_width())
	icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	icon.no_depth_test = true
	icon.render_priority = 2
	return icon


static func make_label(text: String, color: Color) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.modulate = color
	label.font_size = 64
	label.outline_size = 18
	label.pixel_size = 0.006
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 2
	return label
