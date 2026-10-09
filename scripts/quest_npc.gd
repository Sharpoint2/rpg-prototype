class_name QuestNPC
extends TalkableNPC

# A villager who reacts to what the player is carrying: an ask line while the
# quest is open, a thanks line once enough of the required item has been
# gathered.
#
# It extends TalkableNPC, so the InteractionArea trigger, the turn-to-face, the
# shared DialogueManager handoff, and the inherited can_move freeze all still
# come for free. This class only decides WHICH line to hand over -- it never
# runs a conversation loop of its own.

## Shown while the player is short of `required_item`.
@export var ask_dialogue: DialogueResource
## Shown once the player holds `required_item` x `required_amount`.
@export var thanks_dialogue: DialogueResource
## Item id to check in GameState. Empty = always show the thanks line.
@export var required_item: StringName = &""
@export var required_amount: int = 1

func interact(player: Node) -> void:
	if required_item != &"" and not GameState.has_item(required_item, required_amount):
		dialogue = ask_dialogue
	else:
		dialogue = thanks_dialogue if thanks_dialogue != null else ask_dialogue
	super(player)
