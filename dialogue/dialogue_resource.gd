class_name DialogueResource
extends Resource

# One conversation. Saved as its own .tres -- never one monolithic file for the
# whole game (merge conflicts, slow loads, unreviewable diffs).

@export var dialogue_id: StringName = &""
@export var start_id: StringName = &""
@export var lines: Array[DialogueLine] = []

var _index: Dictionary = {}   # StringName -> DialogueLine, built lazily

func get_line(id: StringName) -> DialogueLine:
	if _index.is_empty():
		_build_index()
	return _index.get(id, null)

func _build_index() -> void:
	for line in lines:
		if line.id in _index:
			push_warning("Duplicate dialogue line id '%s' in '%s'" % [line.id, dialogue_id])
		_index[line.id] = line
