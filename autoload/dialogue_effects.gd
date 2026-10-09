extends Node

# Autoload: DialogueEffects.
# The bridge between dialogue content and game systems: a registry of Callables
# keyed by StringName. Dialogue data references verbs by id; the game registers
# implementations at startup. Dialogue never imports QuestManager/Inventory, and
# the game never imports dialogue. No string parsing, no growing match block.
#
# Nothing is registered yet on purpose: milestone 4 (quests/pickups/inventory)
# owns the verb list. Until then every id fails open with a warning, which is the
# documented behaviour for content that references a verb nobody handles.

var _effects: Dictionary = {}     # StringName -> Callable
var _conditions: Dictionary = {}  # StringName -> Callable that returns bool

func register_effect(id: StringName, fn: Callable) -> void:
	_effects[id] = fn

func register_condition(id: StringName, fn: Callable) -> void:
	_conditions[id] = fn

func run_effect(id: StringName) -> void:
	var fn: Callable = _effects.get(id, Callable())
	if fn.is_valid():
		fn.call()
	else:
		push_warning("Unknown dialogue effect: %s" % id)

func check_condition(id: StringName) -> bool:
	var fn: Callable = _conditions.get(id, Callable())
	if fn.is_valid():
		return bool(fn.call())
	push_warning("Unknown dialogue condition: %s" % id)
	return true   # fail-open: a missing condition must not hard-block content

func check_condition_all(ids: Array[StringName]) -> bool:
	for id in ids:
		if not check_condition(id):
			return false
	return true
