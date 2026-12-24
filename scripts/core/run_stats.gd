class_name RunStats
extends RefCounted
## What happened in this run, for the summary after a fall and for the pause menu. RunPowers.start_new_run() clears it.

static var seconds: float = 0.0
static var kills: int = 0
static var rooms: int = 0
static var bosses: int = 0
static var scrap_found: int = 0
static var seeds_found: int = 0


static func clear() -> void:
	seconds = 0.0
	kills = 0
	rooms = 0
	bosses = 0
	scrap_found = 0
	seeds_found = 0


static func time_text() -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]
