extends Button

# One reusable choice button, instanced N times by DialogueBox. Never hardcode a
# fixed number of these in the dialogue scene.

var _choice: DialogueChoice = null

func _ready() -> void:
	focus_entered.connect(func() -> void: AudioManager.play_sfx(&"move", -8.0))
	pressed.connect(func() -> void: AudioManager.play_sfx(&"confirm", -6.0))

func setup(choice: DialogueChoice, enabled: bool) -> void:
	_choice = choice
	text = choice.text if choice else ""
	disabled = not enabled
	# Locked-but-visible choices stay readable: dimmed, not hidden.
	modulate = Color(1, 1, 1, 1) if enabled else Color(1, 1, 1, 0.5)
