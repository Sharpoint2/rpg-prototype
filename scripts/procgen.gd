class_name ProcGen
extends RefCounted

# Procedural content generation.
#
# Two generators live here, as plain static functions so any system can roll
# content without owning an instance:
#   roll_encounter() - one enemy whose stats scale with a level
#   roll_bounty()    - one kill-quest against a rolled species
#
# The hand-authored content stays hand-authored. This only fills the world
# around it, so the village, its characters and the Elder's story are untouched:
# procedural scale wrapped around authored emotional beats.

const SPECIES: Array[Dictionary] = [
	{"id": &"meadow_slime", "name": "Meadow Slime", "hp": 34, "attack": 11, "defense": 3, "speed": 7, "xp": 14, "drop": &"moonpetal", "color": Color(0.42, 0.76, 0.4)},
	{"id": &"ember_slime", "name": "Ember Slime", "hp": 44, "attack": 14, "defense": 5, "speed": 8, "xp": 20, "drop": &"moonpetal", "color": Color(0.85, 0.45, 0.3)},
	{"id": &"moss_bat", "name": "Moss Bat", "hp": 28, "attack": 16, "defense": 2, "speed": 14, "xp": 18, "drop": &"", "color": Color(0.48, 0.58, 0.86)},
	{"id": &"stone_crab", "name": "Stone Crab", "hp": 60, "attack": 10, "defense": 10, "speed": 4, "xp": 24, "drop": &"moonpetal", "color": Color(0.62, 0.56, 0.5)},
]

const EPITHETS: Array[String] = [
	"Wandering", "Elder", "Feral", "Mossy", "Glimmering", "Restless", "Starving",
]

## How much a species' stats grow per level above the first.
const LEVEL_GROWTH: float = 0.18

static func species_by_id(id: StringName) -> Dictionary:
	for entry in SPECIES:
		if entry["id"] == id:
			return entry
	return SPECIES[0]

## One enemy, with stats scaled to `level`. Pass `prefer_species` to force a
## species (the wilds does this so an active bounty is always findable).
static func roll_encounter(level: int, prefer_species: StringName = &"") -> Dictionary:
	var base: Dictionary = species_by_id(prefer_species) if prefer_species != &"" else SPECIES[randi() % SPECIES.size()]
	var scale: float = 1.0 + LEVEL_GROWTH * float(maxi(0, level - 1))
	var epithet: String = EPITHETS[randi() % EPITHETS.size()]
	return {
		"id": StringName("%s_%d" % [base["id"], randi()]),
		"species": base["id"],
		"name": "%s %s" % [epithet, base["name"]],
		"hp": maxi(1, int(round(float(base["hp"]) * scale))),
		"attack": maxi(1, int(round(float(base["attack"]) * scale))),
		"defense": maxi(0, int(round(float(base["defense"]) * scale))),
		"speed": int(base["speed"]),
		"xp": maxi(1, int(round(float(base["xp"]) * scale))),
		"drop": base["drop"],
		"color": base["color"],
	}

## One kill-quest: hunt `count` of a rolled species for a rolled reward.
static func roll_bounty(level: int) -> Dictionary:
	var base: Dictionary = SPECIES[randi() % SPECIES.size()]
	var count: int = 2 + (level % 3)
	return {
		"species": base["id"],
		"species_name": base["name"],
		"count": count,
		"reward_xp": maxi(1, int(round(float(base["xp"]) * float(count) * 0.5))),
		"reward_petals": 1 + int(count / 2),
	}

## A short, readable objective line for the bounty panel.
static func bounty_text(bounty: Dictionary, progress: int) -> String:
	return "Hunt %d x %s   (%d / %d)" % [
		int(bounty.get("count", 0)),
		String(bounty.get("species_name", "?")),
		progress,
		int(bounty.get("count", 0)),
	]
