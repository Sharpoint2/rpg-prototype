extends CanvasLayer

# The View. Copy of the canonical dialogue view
# (Skill("examples") common/dialogue/dialogue_box.gd) -- attach it to the
# DialogueBox CanvasLayer root in res://ui/dialogue_box.tscn.
#
# It owns ONLY presentation state (how far the typewriter has advanced) and talks
# to the runtime through signals. It never reads game state.
# Expects the child nodes %DialogueText %SpeakerName %PortraitLeft
# %ContinueIndicator %ChoicePanel with unique_name_in_owner = true.

@export var chars_per_second: float = 40.0
@export var punctuation_pause: float = 0.12       # extra dwell after . ! ?
@export var choice_button_scene: PackedScene

@onready var _text: RichTextLabel = %DialogueText
@onready var _name: Label = %SpeakerName
@onready var _portrait: TextureRect = %PortraitLeft
@onready var _continue: Control = %ContinueIndicator
@onready var _choice_panel: VBoxContainer = %ChoicePanel

var _is_typing: bool = false
var _current_speaker: SpeakerData = null

func _ready() -> void:
	hide()
	DialogueManager.dialogue_started.connect(_on_started)
	DialogueManager.line_shown.connect(_on_line_shown)
	DialogueManager.choices_shown.connect(_on_choices_shown)
	DialogueManager.dialogue_ended.connect(_on_ended)

func _on_started(_speaker_id: StringName) -> void:
	show()
	_choice_panel.hide()

func _on_line_shown(speaker: SpeakerData, text: String, mood: StringName) -> void:
	_current_speaker = speaker
	_name.text = speaker.display_name if speaker else ""
	_name.modulate = speaker.name_color if speaker else Color.WHITE
	_portrait.texture = speaker.get_portrait(mood) if speaker else null
	_choice_panel.hide()
	_continue.hide()
	_text.text = text                # BBCode set ONCE
	_text.visible_characters = 0
	_run_typewriter()

func _run_typewriter() -> void:
	_is_typing = true
	var total: int = _text.get_total_character_count()
	var revealed: float = 0.0
	var blip_progress: int = 0
	while _text.visible_characters < total and _is_typing:
		revealed += chars_per_second * get_process_delta_time()
		var next_visible: int = int(revealed)
		blip_progress += next_visible - _text.visible_characters
		_text.visible_characters = next_visible
		# Blip every few characters instead of one voice per letter, which would
		# turn into a machine-gun rattle at this reveal speed.
		if blip_progress >= 4:
			blip_progress = 0
			AudioManager.play_sfx(&"dialogue", -16.0, randf_range(0.96, 1.04))
		await get_tree().process_frame
	_text.visible_characters = -1    # reveal all
	_is_typing = false
	_continue.show()

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"interact") or event.is_action_pressed(&"ui_accept"):
		if _is_typing:
			_is_typing = false               # first press: complete the line instantly
			_text.visible_characters = -1
			_continue.show()
		elif not _choice_panel.visible:
			DialogueManager.advance()        # second press: advance
		get_viewport().set_input_as_handled()

func _on_choices_shown(choices: Array[DialogueChoice]) -> void:
	if not choices.is_empty():
		AudioManager.play_sfx(&"confirm", -8.0)
	_continue.hide()
	for c in _choice_panel.get_children():
		c.queue_free()
	for choice in choices:
		var btn: Button = choice_button_scene.instantiate()
		btn.setup(choice, DialogueEffects.check_condition_all(choice.conditions))
		btn.pressed.connect(func() -> void: DialogueManager.select_choice(choice))
		_choice_panel.add_child(btn)
	_choice_panel.show()
	if _choice_panel.get_child_count() > 0:
		_choice_panel.get_child(0).grab_focus()   # gamepad/keyboard nav

func _on_ended() -> void:
	hide()
	_choice_panel.hide()
	_current_speaker = null
