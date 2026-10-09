extends CanvasLayer

# A small readout of the active bounty, so a kill-quest stays visible out in the
# wilds instead of only at the board. Hidden entirely when no bounty is active.

@onready var _panel: Control = %Panel
@onready var _label: Label = %BountyLabel

func _ready() -> void:
	GameState.bounty_changed.connect(_refresh)
	_refresh()

func _refresh() -> void:
	if not GameState.has_bounty():
		_panel.hide()
		return
	_panel.show()
	var name: String = String(GameState.active_bounty.get("species_name", "enemies"))
	var count: int = int(GameState.active_bounty.get("count", 0))
	if GameState.bounty_complete():
		_label.text = "Bounty ready - return to the board  (%d / %d)" % [GameState.bounty_progress, count]
		_label.modulate = Color(0.82, 1.0, 0.82, 1.0)
	else:
		_label.text = "Bounty: %s  %d / %d" % [name, GameState.bounty_progress, count]
		_label.modulate = Color.WHITE
