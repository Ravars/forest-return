class_name DemoMode
extends RefCounted
## Central check for the Web (itch.io) Floor 1 Demo build.

## Optional test override: -1 = use OS feature tag, 0 = force off, 1 = force on.
static var _override: int = -1


static func is_web_demo() -> bool:
	if _override != -1:
		return _override == 1
	return OS.has_feature("web_demo")


static func set_override_for_test(value: int) -> void:
	_override = value
