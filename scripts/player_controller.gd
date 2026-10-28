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

var _step_timer: float = 0.0

func _physics_process(delta: float) -> void:
	super(delta)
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
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")
