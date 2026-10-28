extends CanvasLayer

# Autoload pause overlay. It runs while the tree is paused, so it can be opened
# from the overworld or a battle and still respond to its own buttons.

@onready var _main_buttons: VBoxContainer = %MainButtons
@onready var _settings_panel: VBoxContainer = %SettingsPanel
@onready var _resume: Button = %ResumeButton
@onready var _save: Button = %SaveButton
@onready var _settings: Button = %SettingsButton
@onready var _quit: Button = %QuitButton
@onready var _back: Button = %BackButton
@onready var _music_slider: HSlider = %MusicSlider
@onready var _sfx_slider: HSlider = %SfxSlider
@onready var _music_value: Label = %MusicValue
@onready var _sfx_value: Label = %SfxValue
@onready var _status: Label = %StatusLabel

var _settings_open: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	for button in [_resume, _save, _settings, _quit, _back]:
		button.focus_entered.connect(func() -> void: AudioManager.play_sfx(&"move", -8.0))
		button.pressed.connect(func() -> void: AudioManager.play_sfx(&"confirm", -6.0))
	_resume.pressed.connect(_on_resume)
	_save.pressed.connect(_on_save)
	_settings.pressed.connect(_open_settings)
	_quit.pressed.connect(_on_quit_to_menu)
	_back.pressed.connect(_close_settings)
	_music_slider.value_changed.connect(_on_music_changed)
	_sfx_slider.value_changed.connect(_on_sfx_changed)

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if get_tree().current_scene != null and get_tree().current_scene.scene_file_path == "res://ui/main_menu.tscn":
		return
	if visible:
		if _settings_open:
			_close_settings()
		else:
			_on_resume()
	else:
		open()
	get_viewport().set_input_as_handled()

func open() -> void:
	if DialogueManager.is_running:
		return
	get_tree().paused = true
	_settings_open = false
	_settings_panel.hide()
	_main_buttons.show()
	_status.text = ""
	show()
	_resume.grab_focus()

func _on_resume() -> void:
	hide()
	get_tree().paused = false

func _on_save() -> void:
	_status.text = "Saved." if SaveManager.save_game() else "Could not save."

func _open_settings() -> void:
	_settings_open = true
	_main_buttons.hide()
	_settings_panel.show()
	_music_slider.value = AudioManager.music_volume_db
	_sfx_slider.value = AudioManager.sfx_volume_db
	_on_music_changed(_music_slider.value)
	_on_sfx_changed(_sfx_slider.value)
	_back.grab_focus()

func _close_settings() -> void:
	_settings_open = false
	_settings_panel.hide()
	_main_buttons.show()
	SaveManager.save_game()
	_settings.grab_focus()

func _on_music_changed(value: float) -> void:
	AudioManager.set_music_volume_db(value)
	_music_value.text = "%d%%" % int(remap(value, -40.0, 0.0, 0.0, 100.0))

func _on_sfx_changed(value: float) -> void:
	AudioManager.set_sfx_volume_db(value)
	_sfx_value.text = "%d%%" % int(remap(value, -40.0, 0.0, 0.0, 100.0))

func _on_quit_to_menu() -> void:
	hide()
	get_tree().paused = false
	SaveManager.save_game()
	get_tree().change_scene_to_file("res://ui/main_menu.tscn")

