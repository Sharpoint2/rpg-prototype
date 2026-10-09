class_name SpeakerData
extends Resource

# Per-speaker presentation. A DialogueLine's `speaker` is a KEY into
# SpeakerDatabase, not a display string -- renaming or localizing a character
# must never mean find-replacing hundreds of lines.

@export var id: StringName = &""
@export var display_name: String = ""          # localize via tr() at the View layer
@export var name_color: Color = Color.WHITE
## mood key -> portrait texture
@export var portraits: Dictionary = {}         # StringName -> Texture2D
@export var typing_sfx: AudioStream

func get_portrait(mood: StringName) -> Texture2D:
	return portraits.get(mood, portraits.get(&"neutral", null))
