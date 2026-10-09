class_name Actor2D
extends CharacterBody2D

# Shared base for EVERY top-down kinematic character: player and non-combat NPCs.
# It owns the 80% they all share -- accel/friction integration, move_and_slide(),
# the can_move freeze gate, and the 4-direction AnimatedSprite2D driver.
# Subclasses override exactly ONE method, _get_desired_direction(), to say which
# way they want to go. No gravity, no combat -- pure planar motion.
#
# The AnimatedSprite2D child is a hard contract: name it exactly "AnimatedSprite2D".
# Its SpriteFrames must define all eight clips:
#   walk_up  walk_down  walk_left  walk_right
#   idle_up  idle_down  idle_left  idle_right

# --- Feel tunables. Shared by all actors; each subclass sets its own values. ---
@export_group("Movement")
@export var move_speed: float = 120.0
@export var acceleration: float = 1200.0   # units/sec ramped toward target speed
@export var friction: float = 1400.0       # units/sec bled off when idle

# --- Start state. Set per placement in the inspector; _ready() applies them. ---
@export_group("Spawn")
# Leave start_position at (0, 0) to keep wherever the node sits in the scene.
# Set it to teleport to a spawn point on load (common for level entry).
@export var start_position: Vector2 = Vector2.ZERO
@export_enum("down", "up", "left", "right") var start_facing: String = "down"

# get_node_or_null so an actor that legitimately has no sprite yet does not crash.
@onready var sprite: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D")

# Flip this off during cutscenes, dialogue, or menus to freeze the actor without
# disabling the node (disabling stops move_and_slide mid-motion and can tunnel).
# The base zeroes the desired direction when false, so NPCs get this for free.
var can_move: bool = true

var _facing: String = "down"

func _ready() -> void:
	_facing = start_facing
	if start_position != Vector2.ZERO:
		global_position = start_position
	_connect_dialogue_freeze()
	_on_actor_ready()
	if sprite:
		sprite.play("idle_" + _facing)

func _physics_process(delta: float) -> void:
	var desired: Vector2 = Vector2.ZERO if not can_move else _get_desired_direction()
	# desired is a UNIT vector (or ZERO). Speed is applied HERE so subclasses
	# never touch velocity math -- they only answer "which way".
	if desired != Vector2.ZERO:
		velocity = velocity.move_toward(desired * move_speed, acceleration * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
	move_and_slide()
	_update_animation(velocity)

# OVERRIDE THIS. Return a normalized direction, or Vector2.ZERO to stop.
func _get_desired_direction() -> Vector2:
	return Vector2.ZERO

# Optional per-subclass init hook. Runs after spawn placement, before first play().
func _on_actor_ready() -> void:
	pass

# Drive animation from actual VELOCITY, not raw input. This is the key scaling
# decision: it works identically for input, wander, and follow, and it keeps the
# walk cycle playing through the accel/decel coast so feet do not stop while the
# body is still sliding.
func _update_animation(motion: Vector2) -> void:
	if sprite == null or sprite.sprite_frames == null:
		return
	if motion.length() < 5.0:   # deadzone so tiny residual drift reads as idle
		sprite.play("idle_" + _facing)
		return
	# Resolve a diagonal to one cardinal by dominant axis so an up-right press
	# picks a single walk clip instead of flickering between two every frame.
	if absf(motion.x) > absf(motion.y):
		_facing = "right" if motion.x > 0.0 else "left"
	else:
		_facing = "down" if motion.y > 0.0 else "up"
	sprite.play("walk_" + _facing)

# --- Dialogue freeze gate -----------------------------------------------------
# ONE listener for EVERY actor (the dialogue recipe's convention): the runtime
# opens and closes a conversation, this flips the can_move gate that already
# zeroes the desired direction above. No new movement math -- the walk is
# unchanged, it just stops while a line is open.
# Resolved by path rather than by the autoload identifier so this base script
# keeps compiling on its own.
const DIALOGUE_MANAGER_PATH: NodePath = ^"/root/DialogueManager"

func _connect_dialogue_freeze() -> void:
	var manager: Node = get_node_or_null(DIALOGUE_MANAGER_PATH)
	if manager == null:
		return
	if not manager.dialogue_started.is_connected(_on_dialogue_started):
		manager.dialogue_started.connect(_on_dialogue_started)
	if not manager.dialogue_ended.is_connected(_on_dialogue_ended):
		manager.dialogue_ended.connect(_on_dialogue_ended)

func _on_dialogue_started(_speaker_id: StringName) -> void:
	can_move = false

func _on_dialogue_ended() -> void:
	can_move = true
