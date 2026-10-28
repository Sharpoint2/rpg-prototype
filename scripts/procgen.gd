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

## Every kind of work the board can pin up. Hunt is weighted higher because it
# is the loop the wilds already supports best; the others add variety around it.
const BOUNTY_KINDS: Array[String] = [
	"hunt", "hunt", "hunt", "gather", "gather", "deliver", "special", "timed", "chain",
]

const DELIVERY_TARGETS: Array[Dictionary] = [
	{"id": &"mira", "name": "Mira"},
	{"id": &"tomo", "name": "Tomo"},
	{"id": &"elder", "name": "the Elder"},
]

## One bounty for the board. Every kind carries the same display and reward
## fields, plus whichever target fields its progress rule needs.
static func roll_bounty(level: int) -> Dictionary:
	var bounty_kind: String = BOUNTY_KINDS[randi() % BOUNTY_KINDS.size()]
	match bounty_kind:
		"gather":
			var gather_count: int = 2 + int(level / 4.0)
			return {
				"kind": bounty_kind,
				"item": &"moonpetal",
				"count": gather_count,
				"reward_xp": 10 + 4 * gather_count,
				"reward_petals": gather_count + 1,
			}
		"deliver":
			var target: Dictionary = DELIVERY_TARGETS[randi() % DELIVERY_TARGETS.size()]
			var deliver_count: int = 2
			return {
				"kind": bounty_kind,
				"item": &"moonpetal",
				"target": target["id"],
				"target_name": target["name"],
				"count": deliver_count,
				"reward_xp": 14 + 5 * deliver_count,
				"reward_petals": deliver_count + 1,
			}
		"special":
			var special_base: Dictionary = SPECIES[randi() % SPECIES.size()]
			return {
				"kind": bounty_kind,
				"species": special_base["id"],
				"species_name": special_base["name"],
				"method": &"skill",
				"count": 1,
				"reward_xp": 30 + 4 * level,
				"reward_petals": 3,
			}
		"timed":
			var timed_base: Dictionary = SPECIES[randi() % SPECIES.size()]
			var timed_count: int = 2 + int(level / 5.0)
			return {
				"kind": bounty_kind,
				"species": timed_base["id"],
				"species_name": timed_base["name"],
				"count": timed_count,
				"time_limit": 120.0,
				"reward_xp": maxi(1, int(round(float(timed_base["xp"]) * float(timed_count) * 0.8))),
				"reward_petals": 3,
			}
		"chain":
			var first: Dictionary = SPECIES[randi() % SPECIES.size()]
			var second: Dictionary = SPECIES[randi() % SPECIES.size()]
			var first_count: int = 2
			var second_count: int = 1
			return {
				"kind": bounty_kind,
				"species": first["id"],
				"species_name": first["name"],
				"count": first_count,
				"method": &"",
				"stages": [
					{"kind": "hunt", "species": first["id"], "species_name": first["name"], "count": first_count},
					{"kind": "hunt", "species": second["id"], "species_name": second["name"], "count": second_count},
				],
				"reward_xp": 30 + 8 * level,
				"reward_petals": 4,
			}
		_:
			var base: Dictionary = SPECIES[randi() % SPECIES.size()]
			var count: int = 2 + (level % 3)
			return {
				"kind": "hunt",
				"species": base["id"],
				"species_name": base["name"],
				"count": count,
				"reward_xp": maxi(1, int(round(float(base["xp"]) * float(count) * 0.5))),
				"reward_petals": 1 + int(count / 2.0),
			}

static func kind(bounty: Dictionary) -> String:
	return String(bounty.get("kind", "hunt"))

static func current_stage(bounty: Dictionary, stage: int) -> Dictionary:
	var stages: Array = bounty.get("stages", [])
	if stage >= 0 and stage < stages.size() and stages[stage] is Dictionary:
		return stages[stage]
	return {}

## The line the board speaks when offering a bounty.
static func bounty_offer_text(bounty: Dictionary) -> String:
	var reward: String = "The village pays %d XP and %d moonpetals." % [
		int(bounty.get("reward_xp", 0)),
		int(bounty.get("reward_petals", 0)),
	]
	match kind(bounty):
		"gather":
			return "A bounty is pinned here: gather %d moonpetals for the healers. %s" % [int(bounty.get("count", 0)), reward]
		"deliver":
			return "A bounty is pinned here: carry %d moonpetals to %s. %s" % [int(bounty.get("count", 0)), String(bounty.get("target_name", "a villager")), reward]
		"special":
			return "A bounty is pinned here: defeat %d x %s with Moon Slash. %s" % [int(bounty.get("count", 0)), String(bounty.get("species_name", "?")), reward]
		"timed":
			return "A timed bounty is pinned here: hunt %d x %s in %d seconds. %s" % [int(bounty.get("count", 0)), String(bounty.get("species_name", "?")), int(bounty.get("time_limit", 120.0)), reward]
		"chain":
			var first: Dictionary = current_stage(bounty, 0)
			var second: Dictionary = current_stage(bounty, 1)
			return "A bounty is pinned here: first hunt %d x %s, then %d x %s. %s" % [
				int(first.get("count", 0)), String(first.get("species_name", "?")),
				int(second.get("count", 0)), String(second.get("species_name", "?")),
				reward,
			]
		_:
			return "A bounty is pinned here: hunt %d x %s. %s" % [int(bounty.get("count", 0)), String(bounty.get("species_name", "?")), reward]

## A short, readable objective line for the bounty panel. For a chain this says
## which stage is active; the board keeps the later stages hidden until reached.
static func bounty_text(bounty: Dictionary, progress: int, stage: int = 0, time_left: float = -1.0, expired: bool = false) -> String:
	if expired:
		return "Bounty expired - return to the board"
	match kind(bounty):
		"gather":
			return "Gather %d moonpetals  (%d / %d)" % [int(bounty.get("count", 0)), progress, int(bounty.get("count", 0))]
		"deliver":
			return "Deliver %d moonpetals to %s  (%d / %d)" % [int(bounty.get("count", 0)), String(bounty.get("target_name", "a villager")), progress, int(bounty.get("count", 0))]
		"special":
			return "Defeat %d x %s with Moon Slash  (%d / %d)" % [int(bounty.get("count", 0)), String(bounty.get("species_name", "?")), progress, int(bounty.get("count", 0))]
		"timed":
			var clock: String = "  -  %ds left" % int(maxf(0.0, time_left))
			return "Hunt %d x %s  (%d / %d)%s" % [int(bounty.get("count", 0)), String(bounty.get("species_name", "?")), progress, int(bounty.get("count", 0)), clock]
		"chain":
			var stages: Array = bounty.get("stages", [])
			var active: Dictionary = current_stage(bounty, stage)
			var label: String = "Hunt %d x %s  (%d / %d)" % [
				int(active.get("count", 0)),
				String(active.get("species_name", "?")),
				progress,
				int(active.get("count", 0)),
			]
			return "Chain %d/%d: %s" % [mini(stage + 1, stages.size()), stages.size(), label]
		_:
			return "Hunt %d x %s  (%d / %d)" % [int(bounty.get("count", 0)), String(bounty.get("species_name", "?")), progress, int(bounty.get("count", 0))]
