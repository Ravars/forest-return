class_name IntroState
extends RefCounted
## How far the intro was played, and handing its last scene over to the hub. The story save remembers it, so
## "start the story over" in the story panel brings the intro back too.

## How the player comes down the pipe. IntroArrival picks it up in the hub.
enum Arrival {
	NONE,
	LESSON, ## The first death: they meet the Mother Tree.
	FELL, ## Down again, before the captive was freed.
	RESCUED, ## With the captive's seed, which becomes the first real form.
}

const SCENE := "res://scenes/intro/intro_run.tscn"
const RESCUE := "res://scenes/intro/rescue_run.tscn"
const HUB := "res://scenes/rooms/base_level.tscn"
const SEEN := &"intro_seen"
const RESCUED := &"intro_rescued"
## Counts how often the rescue was tried.
const TRIES := &"rescue_tries"

static var arriving: Arrival = Arrival.NONE
## Played again from the Playtest drawer: until the rescue is done again, it counts as not done. Nothing is lost.
static var replaying: bool = false


## Always true in tests and tools, which have no story.
static func is_seen() -> bool:
	return not StoryState.is_on() or StoryState.was_told(SEEN)


static func is_rescued() -> bool:
	return not StoryState.is_on() or (StoryState.was_told(RESCUED) and not replaying)


## Whether the way out of the hub leads to the captive instead of Floor 1.
static func needs_rescue() -> bool:
	return PlayerForms.has_locks() and not is_rescued()


static func finish() -> void:
	if StoryState.is_on() and not StoryState.was_told(SEEN):
		StoryState.mark_told(SEEN)


static func finish_rescue() -> void:
	replaying = false
	if StoryState.is_on() and not StoryState.was_told(RESCUED):
		StoryState.mark_told(RESCUED)
