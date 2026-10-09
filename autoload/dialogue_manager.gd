extends Node

# Autoload: DialogueManager. Copy of the canonical dialogue runtime
# (Skill("examples") common/dialogue/dialogue_manager.gd), with the documented
# bare-script speaker-table load added in _ready().
#
# The one object that knows the graph-walking rules. It emits typed signals and
# never touches a UI node -- swap the entire View and this file is unchanged.
# NPCs only ever call start(); they never run a conversation loop.

signal dialogue_started(speaker_id: StringName)
signal line_shown(speaker: SpeakerData, text: String, mood: StringName)
signal choices_shown(choices: Array[DialogueChoice])
signal dialogue_ended

@export var speaker_db: SpeakerDatabase

# This autoload is a bare script rather than a one-node scene, so the @export
# cannot be set in the Inspector -- load the speaker table here instead.
const SPEAKER_DB_PATH: String = "res://dialogue/speaker_database.tres"

var _active: DialogueResource = null
var _current: DialogueLine = null
var _source: Node = null          # the NPC/trigger, for cleanup callbacks
var is_running: bool = false

func _ready() -> void:
	if speaker_db == null and ResourceLoader.exists(SPEAKER_DB_PATH):
		speaker_db = load(SPEAKER_DB_PATH) as SpeakerDatabase

func start(resource: DialogueResource, source: Node = null) -> void:
	if is_running:
		return                     # never start over an active conversation
	if resource == null or resource.get_line(resource.start_id) == null:
		push_error("Invalid DialogueResource or missing start_id")
		return
	_active = resource
	_source = source
	is_running = true
	var first: DialogueLine = _active.get_line(_active.start_id)
	dialogue_started.emit(first.speaker)
	_go_to(_active.start_id)

func _go_to(id: StringName) -> void:
	if id == &"":
		_end()
		return
	var line: DialogueLine = _active.get_line(id)
	if line == null:
		push_error("Dialogue jump to missing id '%s'" % id)
		_end()
		return
	# Line-level conditions: divert to fallback if any fail.
	if not DialogueEffects.check_condition_all(line.conditions):
		_go_to(line.fallback_id)
		return
	_current = line
	for eff in line.effects:
		DialogueEffects.run_effect(eff)
	var speaker: SpeakerData = speaker_db.get_speaker(line.speaker) if speaker_db else null
	line_shown.emit(speaker, line.text, line.portrait_mood)

func advance() -> void:
	# Called by the View when the player presses continue on a choiceless line.
	if not is_running or _current == null:
		return
	if not _current.choices.is_empty():
		_present_choices()
	else:
		_go_to(_current.next_id)

func _present_choices() -> void:
	var visible_choices: Array[DialogueChoice] = []
	for c in _current.choices:
		if DialogueEffects.check_condition_all(c.conditions) or c.show_when_locked:
			visible_choices.append(c)
	choices_shown.emit(visible_choices)

func select_choice(choice: DialogueChoice) -> void:
	if not is_running:
		return
	for eff in choice.effects:
		DialogueEffects.run_effect(eff)
	_go_to(choice.next_id)

func _end() -> void:
	is_running = false
	_active = null
	_current = null
	_source = null
	dialogue_ended.emit()
