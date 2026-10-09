extends CanvasLayer

# A tiny progression readout: how many of the tracked item the player holds
# against the quest goal, and the hero's current level and attack. It listens to
# GameState and never polls, so extra counters later are a line each rather than
# a per-frame cost.

@export var tracked_item: StringName = &"moonpetal"
@export var item_label: String = "Moonpetals"
@export var goal: int = 3

@onready var _label: Label = %CountLabel
@onready var _stats: Label = %StatsLabel
@onready var _result: Label = %ResultLabel

func _ready() -> void:
	GameState.item_collected.connect(_on_item_collected)
	GameState.hero_changed.connect(_refresh_stats)
	GameState.equipment_changed.connect(_refresh_stats)
	_refresh()
	_refresh_stats()
	_show_battle_outcome()

# The overworld is rebuilt by the scene change back from battle, so this runs
# fresh on return and reports the fight that just ended.
func _show_battle_outcome() -> void:
	var outcome: Dictionary = GameState.consume_battle_outcome()
	if outcome.is_empty():
		return
	var enemy: String = String(outcome.get("enemy", "The enemy"))
	if bool(outcome.get("victory", false)):
		_result.text = "%s defeated!  Lv.%d" % [enemy, GameState.level]
		_result.modulate = Color(0.8, 1.0, 0.8, 1)
	else:
		_result.text = "You were driven back by the %s." % enemy
		_result.modulate = Color(1.0, 0.82, 0.78, 1)
	_fade_result()

func _fade_result() -> void:
	var tween: Tween = create_tween()
	tween.tween_interval(2.5)
	tween.tween_property(_result, "modulate:a", 0.0, 1.0)
	tween.finished.connect(func() -> void: _result.text = "")

func _on_item_collected(item_id: StringName, _count: int) -> void:
	if item_id != tracked_item:
		return
	_refresh()
	_flash()

func _refresh() -> void:
	_label.text = "%s  %d / %d" % [item_label, GameState.item_count(tracked_item), goal]

# Level and attack are the two numbers a player can actually feel change, so
# they live on screen: level-ups and the smith's upgrade both land here.
func _refresh_stats() -> void:
	_stats.text = "%s  Lv.%d  ATK %d" % [GameState.hero_name, GameState.level, GameState.attack]

func _flash() -> void:
	_label.modulate = Color(1.7, 1.7, 1.7, 1.0)
	var tween: Tween = create_tween()
	tween.tween_property(_label, "modulate", Color.WHITE, 0.35)
