extends Node

# The overworld's audio hand-off. The AudioManager autoload outlives scene
# changes, so the world only has to name the track it wants on entry.

func _ready() -> void:
	AudioManager.play_music(&"overworld")

