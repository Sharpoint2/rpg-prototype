class_name Combatant
extends Node2D

# One fighter in a turn-based battle: a hero or an enemy.
#
# Deliberately dumb -- it holds stats and hit points and emits when they change.
# All turn order, damage formulas, and win/lose logic live in BattleManager, so
# this class stays reusable for the player, an ally, or any enemy.
#
# The battle scene builds one hero and one enemy from this script; the manager
# copies the hero's stats out of GameState (the single owner of progression) so
# levelling up carries into the next fight.

signal hp_changed(current: int, maximum: int)
signal died

@export var display_name: String = "Foe"
@export var max_hp: int = 30
@export var attack: int = 8
@export var defense: int = 2
@export var speed: int = 8

var hp: int = 0

## Fill to full and announce it. Called once the manager has set the stats.
func sync_from_stats() -> void:
	hp = max_hp
	hp_changed.emit(hp, max_hp)

func set_hp(value: int) -> void:
	hp = clampi(value, 0, max_hp)
	hp_changed.emit(hp, max_hp)

func is_alive() -> bool:
	return hp > 0

## Returns the damage actually dealt (never less than 1).
func take_damage(amount: int) -> int:
	var dealt: int = maxi(1, amount)
	hp = maxi(0, hp - dealt)
	hp_changed.emit(hp, max_hp)
	if hp == 0:
		died.emit()
	return dealt
