class_name BlacksmithNPC
extends TalkableNPC

# The village forge. Talking to the smith while you carry enough moonpetals
# tempers your blade: it spends the petals and permanently raises attack, which
# the battle scene reads on the next fight. Otherwise he asks you to bring some.
#
# Extends TalkableNPC, so the InteractionArea trigger, the turn-to-face and the
# can_move freeze come for free.

@export var ask_dialogue: DialogueResource
@export var forge_dialogue: DialogueResource
## Shown once the blade has taken every tempering it can hold.
@export var maxed_dialogue: DialogueResource

func interact(player: Node) -> void:
	if GameState.is_forge_maxed():
		dialogue = maxed_dialogue if maxed_dialogue != null else ask_dialogue
	elif GameState.can_forge() and GameState.forge_weapon():
		AudioManager.play_sfx(&"forge", -2.0)
		dialogue = forge_dialogue
	else:
		dialogue = ask_dialogue
	super(player)
