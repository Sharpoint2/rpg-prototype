class_name TopDownPlayer
extends Actor2D

# The player brain. All movement feel, collision, animation, and the can_move
# freeze gate live in Actor2D (actor_2d.gd) -- this file only answers "which way
# does the player want to go" by reading the input map.
#
# Set the feel tunables (move_speed, acceleration, friction) and start state
# (start_position, start_facing) on the Player node in the inspector; they are
# @export on the base.

# Other systems (the follower, camera triggers, save points) find the player
# through this group. Named, so it can be renamed in exactly one place.
@export var player_group: StringName = &"player"

# The painted ground covers Rect2(-900, -700, 2500, 1600) and the camera stops
# at those edges (main.tscn). Keep the hero EDGE_MARGIN inside the paint so the
# sprite never sits half off-screen and the view never leaves the field.
const GROUND_LEFT: float = -900.0
const GROUND_RIGHT: float = 1600.0
const GROUND_TOP: float = -700.0
const GROUND_BOTTOM: float = 900.0
const EDGE_MARGIN: float = 40.0

var _step_timer: float = 0.0

func _physics_process(delta: float) -> void:
	super(delta)
	_clamp_to_ground()
	if can_move and velocity.length() > 20.0:
		_step_timer -= delta
		if _step_timer <= 0.0:
			AudioManager.play_sfx(&"footstep", -14.0, randf_range(0.92, 1.06))
			_step_timer = 0.36
	else:
		_step_timer = 0.0

func _on_actor_ready() -> void:
	add_to_group(player_group)

func _get_desired_direction() -> Vector2:
	# Input.get_vector args are (neg_x, pos_x, neg_y, pos_y). In 2D up is -y, so
	# "move_up" is the negative-y action. The result is already normalized, which
	# is why diagonals are not faster than straight lines.
	var direction: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	# Stop pushing into the painted field's edge so the walk cycle rests instead
	# of running against an invisible wall.
	if global_position.x <= GROUND_LEFT + EDGE_MARGIN and direction.x < 0.0:
		direction.x = 0.0
	if global_position.x >= GROUND_RIGHT - EDGE_MARGIN and direction.x > 0.0:
		direction.x = 0.0
	if global_position.y <= GROUND_TOP + EDGE_MARGIN and direction.y < 0.0:
		direction.y = 0.0
	if global_position.y >= GROUND_BOTTOM - EDGE_MARGIN and direction.y > 0.0:
		direction.y = 0.0
	return direction.normalized() if direction != Vector2.ZERO else Vector2.ZERO

func _clamp_to_ground() -> void:
	var clamped := Vector2(
		clampf(global_position.x, GROUND_LEFT + EDGE_MARGIN, GROUND_RIGHT - EDGE_MARGIN),
		clampf(global_position.y, GROUND_TOP + EDGE_MARGIN, GROUND_BOTTOM - EDGE_MARGIN))
	if clamped.x != global_position.x:
		velocity.x = 0.0
	if clamped.y != global_position.y:
		velocity.y = 0.0
	global_position = clamped
