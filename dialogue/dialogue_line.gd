
class_name DialogueLine
extends Resource

# One node in a conversation graph. Pure content, no logic.
# Jumps are by stable StringName id (never an array index), so writers can
# insert and reorder lines without silently rerouting the conversation.

## Stable jump target. Unique within a DialogueResource.
@export var id: StringName = &""
## Key into SpeakerDatabase, NOT a display string.
@export var speaker: StringName = &""
@export_multiline var text: String = ""            # BBCode allowed
@export var portrait_mood: StringName = &"neutral" # key into the speaker's portrait set
## Where to go after this line when there are NO choices. Empty = end.
@export var next_id: StringName = &""
## Choices; if non-empty, they override next_id.
@export var choices: Array[DialogueChoice] = []
## Effect ids fired the moment this line is shown.
@export var effects: Array[StringName] = []
## Conditions gating this line; if any fail, jump to fallback_id instead.
@export var conditions: Array[StringName] = []
@export var fallback_id: StringName = &""
