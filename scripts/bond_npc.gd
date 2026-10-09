class_name BondNPC
extends TalkableNPC

# A villager whose conversation deepens the more you talk to them.
#
# Every chat raises a bond count in GameState; crossing a threshold swaps in a
# warmer line. It extends TalkableNPC, so the InteractionArea trigger, the
# turn-to-face, the shared DialogueManager handoff and the inherited can_move
# freeze all still come for free -- this class only picks WHICH line to offer.

@export var bond_id: StringName = &""
@export var first_dialogue: DialogueResource
@export var mid_dialogue: DialogueResource
@export var close_dialogue: DialogueResource
## Talks needed to reach the mid and the close line.
@export var mid_talks: int = 2
@export var close_talks: int = 4

func interact(player: Node) -> void:
	var talks: int = GameState.increase_bond(bond_id)
	if close_dialogue != null and talks >= close_talks:
		dialogue = close_dialogue
	elif mid_dialogue != null and talks >= mid_talks:
		dialogue = mid_dialogue
	else:
		dialogue = first_dialogue
	super(player)
