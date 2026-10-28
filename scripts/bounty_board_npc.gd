class_name BountyBoardNPC
extends TalkableNPC

# The village bounty board. It generates a fresh kill-quest on demand, tracks it
# through GameState, and pays out once the count is met -- then offers a new one.
#
# Unlike the other NPCs the board has no authored .tres: every line names a
# species, a count and a reward that only exist at runtime, so all three lines
# are composed through BountyDialogue. It still just calls the shared runtime,
# exactly like every other NPC.

const BOARD_SPEAKER: StringName = &"board"

var _offer: BountyDialogue
var _progress: BountyDialogue
var _pay: BountyDialogue

func _on_actor_ready() -> void:
	super()
	_offer = BountyDialogue.new()
	_progress = BountyDialogue.new()
	_pay = BountyDialogue.new()

func interact(player: Node) -> void:
	var expired: bool = false
	if GameState.has_bounty() and GameState.bounty_expired:
		GameState.clear_bounty()
		expired = true
	var rolled: bool = false
	if not GameState.has_bounty():
		_roll_bounty(expired)
		rolled = true
	if GameState.bounty_complete():
		_pay_out()
	elif rolled:
		dialogue = _offer
	elif GameState.bounty_progress > 0 or GameState.bounty_kind() in ["gather", "deliver"]:
		_show_progress()
	else:
		dialogue = _offer
	super(player)

func _roll_bounty(expired: bool = false) -> void:
	var bounty: Dictionary = ProcGen.roll_bounty(GameState.level)
	GameState.set_bounty(bounty)
	var text: String = ProcGen.bounty_offer_text(bounty)
	if expired:
		text = "That one slipped away. " + text
	_offer.set_line(BOARD_SPEAKER, text)

func _show_progress() -> void:
	_progress.set_line(BOARD_SPEAKER, ProcGen.bounty_text(
		GameState.active_bounty,
		GameState.bounty_progress,
		GameState.bounty_stage,
		GameState.bounty_time_left(),
		GameState.bounty_expired,
	))
	dialogue = _progress

func _pay_out() -> void:
	# claim_bounty clears the quest and adds the XP and petals, so capture the
	# numbers for the line before it empties.
	var reward: Dictionary = GameState.claim_bounty()
	AudioManager.play_sfx(&"confirm", -3.0)
	_pay.set_line(BOARD_SPEAKER, "Bounty complete. The village pays %d XP and %d moonpetals. There is always more work." % [
		int(reward.get("xp", 0)),
		int(reward.get("petals", 0)),
	])
	dialogue = _pay
