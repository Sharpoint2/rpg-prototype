class_name ItemPickup
extends Area2D

# A collectible lying in the world. Walk into it and it hands itself to GameState
# (the single owner of collected items), then pops and vanishes.
#
# Prefab: res://scenes/item_pickup.tscn -- an Area2D with a Gem visual and a
# CollisionShape2D. It recognises the player by GROUP, not by node path, so the
# same prefab drops into any level with no wiring.

## Item handed to GameState. Must match the id a quest checks for.
@export var item_id: StringName = &""
@export var amount: int = 1
## Gentle idle float so a collectible reads as "pick me up".
@export var bob_height: float = 5.0
@export var bob_time: float = 1.6

var _home_y: float = 0.0
var _taken: bool = false

func _ready() -> void:
	_home_y = position.y
	body_entered.connect(_on_body_entered)
	_start_bob()

func _start_bob() -> void:
	var tween: Tween = create_tween().set_loops()
	tween.tween_property(self, "position:y", _home_y - bob_height, bob_time * 0.5)
	tween.tween_property(self, "position:y", _home_y, bob_time * 0.5)

func _on_body_entered(body: Node2D) -> void:
	if _taken or not body.is_in_group(&"player"):
		return
	_taken = true
	AudioManager.play_sfx(&"pickup", -4.0)
	GameState.collect_item(item_id, amount)
	_pop_and_vanish()

func _pop_and_vanish() -> void:
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector2(1.5, 1.5), 0.2)
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	tween.finished.connect(queue_free)
