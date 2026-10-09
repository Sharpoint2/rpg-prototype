class_name TalkableNPC
extends Actor2D

# A stationary villager you can walk up to and talk to.
#
# It owns nothing but "who am I" and "what do I say": the conversation loop lives
# in the DialogueManager autoload and the presentation in
# res://ui/dialogue_box.tscn, exactly as the dialogue recipe prescribes (one
# runtime, one view, N NPCs that only call start()).
#
# Trigger convention (the recipe's NPC node tree):
#   Villager (CharacterBody2D, this script)
#     +- AnimatedSprite2D        reuses res://sprites/player_frames.tres + modulate
#     +- Collision               CollisionShape2D
#     +- InteractionArea         Area2D, named exactly "InteractionArea"
#        +- CollisionShape2D
#
# Extending Actor2D buys the shared can_move freeze gate and the idle/walk clip
# driver for free, so a villager freezes with the player during its own dialogue.

@export var speaker_id: StringName = &""
@export var dialogue: DialogueResource

# DIALOGUE_MANAGER_PATH is inherited from Actor2D, which already resolves the
# autoload by path for the shared freeze gate -- no need to redeclare it here
# (and redeclaring a parent const is a parse error).

@onready var _interaction_area: Area2D = get_node_or_null("InteractionArea") as Area2D

var _player_in_range: bool = false

func _on_actor_ready() -> void:
	add_to_group(&"talkable")
	if _interaction_area:
		_interaction_area.body_entered.connect(_on_body_entered)
		_interaction_area.body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group(&"player"):
		_player_in_range = true

func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group(&"player"):
		_player_in_range = false

func _unhandled_input(event: InputEvent) -> void:
	if not _player_in_range:
		return
	if event.is_action_pressed(&"interact"):
		interact(null)
		get_viewport().set_input_as_handled()

# The one thing an NPC does: hand its resource to the shared runtime.
func interact(_player: Node) -> void:
	var manager: Node = get_node_or_null(DIALOGUE_MANAGER_PATH)
	if dialogue == null or manager == null or manager.is_running:
		return
	_face_the_player()
	manager.start(dialogue, self)

func _face_the_player() -> void:
	var player: Node2D = get_tree().get_first_node_in_group(&"player") as Node2D
	if player == null:
		return
	var offset: Vector2 = player.global_position - global_position
	if absf(offset.x) > absf(offset.y):
		_facing = "right" if offset.x > 0.0 else "left"
	else:
		_facing = "down" if offset.y > 0.0 else "up"
	if sprite:
		sprite.play("idle_" + _facing)
