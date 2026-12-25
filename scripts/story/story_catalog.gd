class_name StoryCatalog
extends RefCounted
## Finds the beats. Every .tres in resources/story and its subfolders counts; nothing needs to be listed.

const FOLDER := "res://resources/story"

## Tests put their own beats here.
static var beats: Array[StoryBeat] = []
static var _loaded: bool = false


static func all() -> Array[StoryBeat]:
	if not _loaded:
		_loaded = true
		_read(FOLDER)
	return beats


static func find(id: StringName) -> StoryBeat:
	for beat in all():
		if beat.id == id:
			return beat
	return null


## The beat to tell now, or null.
static func pick(moment: StoryBeat.Moment, about: StringName) -> StoryBeat:
	var best: StoryBeat = null
	for beat in all():
		if beat.fits(moment, about) and (best == null or _rank(beat) > _rank(best)):
			best = beat
	return best


## Mistakes in the beats, in words. tests/test_story.gd fails when there are any.
static func find_problems() -> Array[String]:
	var problems: Array[String] = []
	var ids := {}
	for beat in all():
		if ids.has(beat.id):
			problems.append("%s: two beats have this name" % beat.id)
		ids[beat.id] = true
	for beat in all():
		if beat.get_speeches().is_empty():
			problems.append("%s: nobody says anything" % beat.id)
		for other in beat.after + beat.unless_told:
			if not ids.has(other):
				problems.append("%s: there is no beat '%s'" % [beat.id, other])
		if beat.conditions.has(null):
			problems.append("%s: has an empty condition" % beat.id)
		for line in beat.script_text.split("\n"):
			var speaker := line.get_slice(":", 0).strip_edges()
			# One lowercase word before a colon was meant to be a speaker.
			if line.contains(":") and speaker.is_valid_identifier() and speaker == speaker.to_lower() and not StoryCast.has(speaker):
				problems.append("%s: '%s' is not in StoryCast" % [beat.id, speaker])
	return problems


static func _rank(beat: StoryBeat) -> int:
	return beat.priority * 2 + (1 if beat.about != "" else 0)


static func _read(folder: String) -> void:
	# Unlike DirAccess, this also sees the files of an exported game.
	for entry in ResourceLoader.list_directory(folder):
		if entry.ends_with("/"):
			_read(folder.path_join(entry.trim_suffix("/")))
		elif entry.get_extension() == "tres":
			var beat := load(folder.path_join(entry)) as StoryBeat
			if beat != null:
				beats.append(beat)
