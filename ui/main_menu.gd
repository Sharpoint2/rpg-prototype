extends Control

# The front door. Continue restores the one save; New Game resets GameState and
# overwrites it at once, so the two buttons always leave a defined state.

@onready var _continue: Button = %ContinueButton
@onready var _new_game: Button = %NewGameButton
@onready var _quit: Button = %QuitButton
@onready var _status: Label = %StatusLabel

func _ready() -> void:
	AudioManager.play_music(&"overworld")
	var has_save := SaveManager.has_save()
	_continue.disabled = not has_save
	_continue.text = "Continue  •  Lv. %d" % GameState.level if has_save else "Continue"
	_status.text = "" if has_save else "No journey yet."
	for button in [_continue, _new_game, _quit]:
		button.focus_entered.connect(func() -> void: AudioManager.play_sfx(&"move", -8.0))
		button.pressed.connect(func() -> void: AudioManager.play_sfx(&"confirm", -6.0))
	_continue.pressed.connect(_on_continue)
	_new_game.pressed.connect(_on_new_game)
	_quit.pressed.connect(_on_quit)
	if has_save:
		_continue.grab_focus()
	else:
		_new_game.grab_focus()

func _on_continue() -> void:
	if SaveManager.load_game():
		get_tree().change_scene_to_file("res://main.tscn")
	else:
		_status.text = "That save could not be loaded."

func _on_new_game() -> void:
	GameState.reset()
	SaveManager.save_game()
	get_tree().change_scene_to_file("res://main.tscn")

func _on_quit() -> void:
	SaveManager.save_game()
	get_tree().quit()

