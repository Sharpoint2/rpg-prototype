extends Node2D

# Puts the player back where they were standing when a battle started, so
# returning from the battle scene does not dump them at the village centre.
#
# Runs on overworld load: if GameState has no stored position (the player has
# never been in a fight) the player simply keeps the position they were placed
# at in the scene.

## How far from the encounter the player is set down on return. It has to clear
## the trigger's contact radius, or arriving back inside the enemy starts the
## same fight again on the next physics frame.
const SAFE_DISTANCE: float = 56.0

func _ready() -> void:
	var target: Vector2 = GameState.overworld_position
	if target == Vector2.ZERO:
		return
	# Won fight: the enemy is gone, so this is a plain restore. Fled or lost: the
	# enemy is still standing, so set the player down outside its reach rather
	# than on top of it.
	var away: Vector2 = target - GameState.pending_enemy_pos
	if away.length() < SAFE_DISTANCE:
		if away.length() < 0.001:
			away = Vector2.DOWN
		target = GameState.pending_enemy_pos + away.normalized() * SAFE_DISTANCE
	var player: Node2D = get_tree().get_first_node_in_group(&"player") as Node2D
	if player == null:
		await get_tree().process_frame
		player = get_tree().get_first_node_in_group(&"player") as Node2D
	if player != null:
		player.global_position = target
	# One-shot handoff, consumed here so a later launch keeps the scene's own
	# spawn point instead of teleporting back to an old fight.
	GameState.overworld_position = Vector2.ZERO
