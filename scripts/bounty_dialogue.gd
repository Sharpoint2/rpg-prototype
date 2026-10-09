class_name BountyDialogue
extends DialogueResource

# A DialogueResource whose single line is composed at runtime, so a board can
# name the exact species, count and reward it is offering. Nothing downstream
# changes: it is still an ordinary DialogueResource with one line in it, so the
# manager walks it and the dialogue box types it like any other conversation.
#
# Building the line in code is the right call here only because the text depends
# on state nobody knew at authoring time. Authored conversations stay as .tres.

func set_line(speaker_id: StringName, body: String) -> void:
	var line := DialogueLine.new()
	line.id = &"start"
	line.speaker = speaker_id
	line.text = body
	start_id = &"start"
	var arr: Array[DialogueLine] = []
	arr.append(line)
	lines = arr
