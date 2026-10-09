class_name DialogueChoice
extends Resource

# One branch option. Pure content, no logic (the dialogue recipe's Data layer).
# Referenced by DialogueLine.choices; saved inline as a sub_resource of a
# conversation .tres.

@export var text: String = ""
## Line id to jump to when picked. Empty = end dialogue.
@export var next_id: StringName = &""
## Condition ids that must ALL pass for this choice to be offered.
@export var conditions: Array[StringName] = []
## If true and a condition fails, show the choice disabled instead of hiding it.
@export var show_when_locked: bool = false
## Effect ids fired when this choice is selected.
@export var effects: Array[StringName] = []
