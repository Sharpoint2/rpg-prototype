class_name SpeakerDatabase
extends Resource

# The speaker lookup table. DialogueManager loads the single .tres built from
# this class; the View resolves display names and portraits through it.

@export var speakers: Array[SpeakerData] = []

var _index: Dictionary = {}

func get_speaker(id: StringName) -> SpeakerData:
	if _index.is_empty():
		for s in speakers:
			_index[s.id] = s
	return _index.get(id, null)
