class_name SkillCatalog

# The hero's combat skills, in the order the battle menu lists them.
#
# One table so the menu, the balance numbers and any future quest that asks for
# "a specific skill" all read the same source. Unlocks are derived from level,
# which is already saved, so no save schema change is needed for a new skill.

const ORDER: Array[StringName] = [&"moon_slash", &"petal_mend", &"crescent_rush"]

const SKILLS: Dictionary = {
	&"moon_slash": {
		"name": "Moon Slash",
		"level": 1,
		"mp": 6,
		"kind": "damage",
		"multiplier": 1.8,
		"blurb": "A crescent of moonlight. 1.8x attack damage.",
	},
	&"petal_mend": {
		"name": "Petal Mend",
		"level": 3,
		"mp": 8,
		"kind": "heal",
		"ratio": 0.35,
		"blurb": "Moonpetal light closes wounds. Restores 35% of max HP.",
	},
	&"crescent_rush": {
		"name": "Crescent Rush",
		"level": 5,
		"mp": 12,
		"kind": "damage",
		"multiplier": 2.4,
		"blurb": "Two slashes in one breath. 2.4x attack damage.",
	},
}

static func get_skill(id: StringName) -> Dictionary:
	return SKILLS.get(id, {})

static func is_unlocked(id: StringName, level: int) -> bool:
	var skill: Dictionary = get_skill(id)
	return not skill.is_empty() and int(skill.get("level", 99)) <= level

static func for_level(level: int) -> Array[StringName]:
	var unlocked: Array[StringName] = []
	for id in ORDER:
		if is_unlocked(id, level):
			unlocked.append(id)
	return unlocked

