extends CanvasLayer

# A small readout of the active bounty, so a kill-quest stays visible out in the
# wilds instead of only at the board. Hidden entirely when no bounty is active.

@onready var _panel: Control = %Panel
@onready var _label: Label = %BountyLabel

var _tick: float = 0.0

func _ready() -> void:
	GameState.bounty_changed.connect(_refresh)
	_refresh()

func _process(delta: float) -> void:
	if not GameState.has_bounty() or GameState.bounty_kind() != "timed":
		return
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.2
		_refresh()

func _refresh() -> void:
	if not GameState.has_bounty():
		_panel.hide()
		return
	_panel.show()
	var text: String = ProcGen.bounty_text(
		GameState.active_bounty,
		GameState.bounty_progress,
		GameState.bounty_stage,
		GameState.bounty_time_left(),
		GameState.bounty_expired,
	)
	if GameState.bounty_complete():
		_label.text = "Bounty ready - return to the board"
		_label.modulate = Color(0.82, 1.0, 0.82, 1.0)
	elif GameState.bounty_expired:
		_label.text = text
		_label.modulate = Color(1.0, 0.68, 0.62, 1.0)
	elif GameState.bounty_kind() == "timed" and GameState.bounty_time_left() <= 20.0:
		_label.text = text
		_label.modulate = Color(1.0, 0.82, 0.55, 1.0)
	else:
		_label.text = text
		_label.modulate = Color.WHITE
