class_name CreatureView
extends Sprite2D

# Draws the creature of whichever wilds species owns this node.
#
# The scene stays species-blind: it never hardcodes a creature. The species comes
# from encounter data that already exists upstream, never from a parallel path:
#   overworld -> the parent EncounterTrigger's enemy_data (set by wilds_spawner.gd)
#   battle    -> GameState.pending_enemy_data (set by begin_encounter)
# An empty or unknown species resolves to the Meadow Slime, which is what the
# four hand-placed overworld encounters use.

## Loaded by path rather than by global class name, so this script always parses
## even before the editor has rescanned the class cache.
const ART := preload("res://scripts/creature_art.gd")

## Read the species from GameState (battle scene) instead of the parent encounter.
@export var use_battle_state: bool = false
## Drawn height of the creature in pixels, matched to the knight's footprint.
@export var target_height: float = 58.0

func _ready() -> void:
	apply_species(resolve_species())

## Which species this node should be drawing, from the encounter that owns it.
func resolve_species() -> StringName:
	if use_battle_state:
		return _species_from(GameState.pending_enemy_data)
	var encounter: Node = get_parent()
	if encounter == null:
		return &""
	return _species_from(encounter.get("enemy_data"))

func _species_from(source: Variant) -> StringName:
	if typeof(source) != TYPE_DICTIONARY:
		return &""
	return StringName((source as Dictionary).get("species", &""))

## Point the sprite at `species`' art, scaled and offset so the visible creature -
## not its transparent padding - is `target_height` tall and centred on the node.
func apply_species(species: StringName) -> void:
	var tex: Texture2D = ART.texture_for(species)
	texture = tex
	if tex == null:
		return
	centered = true
	var full: Vector2 = Vector2(tex.get_width(), tex.get_height())
	var rect: Rect2 = ART.content_rect(tex)
	var factor: float = target_height / maxf(1.0, rect.size.y)
	scale = Vector2(factor, factor)
	# centered = true draws the texture from -size/2, so this offset lands the
	# middle of the visible creature exactly on the node origin.
	offset = full * 0.5 - (rect.position + rect.size * 0.5)
