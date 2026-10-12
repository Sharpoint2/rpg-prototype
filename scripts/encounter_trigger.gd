class_name EncounterTrigger
extends Area2D

# An enemy standing in the overworld. Walking into it starts a battle in the
# dedicated battle scene.
#
# It hands the encounter id and the player's position to GameState (which owns
# progression) and switches scenes; the battle scene reads that request back.
# The player is nudged a step further away from the enemy on return, so walking
# back out of a fight does not immediately drag them into the same one.

@export var encounter_id: StringName = &"slime"
@export var enemy_name: String = "Meadow Slime"
## Full generated stats for a procedurally spawned encounter, rolled by ProcGen.
## Empty for a hand-placed one, which uses the battle scene's archetype table.
@export var enemy_data: Dictionary = {}
## Hand-placed enemies stay gone once beaten; procedural ones are replaced by
## their spawner, so they must not record a permanent defeat.
@export var persistent: bool = true

func _ready() -> void:
	# A beaten enemy does not come back. The overworld is rebuilt by a scene
	# change on the way home from battle, so this is where a spent encounter
	# takes itself out of the world instead of standing there as a leftover
	# sprite with nothing behind it.
	if persistent and GameState.defeated_encounters.has(encounter_id):
		queue_free()
		return
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group(&"player"):
		return
	# Safety net for re-entering the area before the scene change lands.
	if persistent and GameState.defeated_encounters.has(encounter_id):
		return
	GameState.begin_encounter(encounter_id, enemy_name, body.global_position, global_position, enemy_data, persistent)
	# Deferred: this runs inside a physics callback (body_entered), and changing
	# the scene frees this Area2D immediately. Removing a CollisionObject2D
	# during its own physics callback is not allowed, so hand the switch to the
	# end of the frame instead.
	get_tree().change_scene_to_file.call_deferred("res://scenes/battle.tscn")
