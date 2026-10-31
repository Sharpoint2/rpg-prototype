extends Node

# Autoload: GameState.
#
# The one small home for what the player has done -- collected items and story
# flags. Quests and dialogue read and write it here rather than stuffing state
# into Resources (shared, cached assets) or node metadata, so a single place
# owns progression and a single signal stream feeds the HUD.
#
# `items` and `flags` are deliberately plain Dictionaries of primitives: that is
# what makes persisting them to a save file a one-liner later.

## A pickup was collected. `count` is the new total for that item.
signal item_collected(item_id: StringName, count: int)
## A story flag flipped.
signal flag_changed(flag: StringName, value: bool)

var _bounty_timer: Timer

func _ready() -> void:
	_bounty_timer = Timer.new()
	_bounty_timer.one_shot = true
	_bounty_timer.process_mode = Node.PROCESS_MODE_PAUSABLE
	_bounty_timer.timeout.connect(_on_bounty_timeout)
	add_child(_bounty_timer)
	item_collected.connect(_on_item_collected)

## Item id -> how many the player is carrying.
var items: Dictionary = {}
## Story flag id -> bool.
var flags: Dictionary = {}

func collect_item(item_id: StringName, amount: int = 1) -> int:
	if item_id == &"" or amount <= 0:
		return item_count(item_id)
	var count: int = item_count(item_id) + amount
	items[item_id] = count
	item_collected.emit(item_id, count)
	return count

func item_count(item_id: StringName) -> int:
	return int(items.get(item_id, 0))

func has_item(item_id: StringName, amount: int = 1) -> bool:
	return item_count(item_id) >= amount

## Take items away, e.g. paying a smith. Returns false and changes nothing if
## the player is short, so a caller never has to check twice.
func spend_item(item_id: StringName, amount: int = 1) -> bool:
	if amount <= 0 or item_count(item_id) < amount:
		return false
	items[item_id] = item_count(item_id) - amount
	item_collected.emit(item_id, items[item_id])
	return true

func set_flag(flag: StringName, value: bool = true) -> void:
	if bool(flags.get(flag, false)) == value:
		return
	flags[flag] = value
	flag_changed.emit(flag, value)

func get_flag(flag: StringName) -> bool:
	return bool(flags.get(flag, false))

# --- Hero stats ---------------------------------------------------------------
# The hero's persistent numbers. The battle scene reads these on entry and
# writes them back on exit, so levels and health survive between fights.

signal hero_changed()
## A battle ended. `victory` is the outcome; the overworld reads the detail
## from consume_battle_outcome() when it resumes.
signal battle_finished(victory: bool)

var hero_name: String = "Kael"
var level: int = 1
var xp: int = 0
var xp_to_next: int = 24
var max_hp: int = 60
var hp: int = 60
## Battle mana. It is a per-fight resource: every battle starts full and it is
## never saved, so adding skills needs no save migration.
var max_mp: int = 18
var mp: int = 18
var attack: int = 12
var defense: int = 5
var speed: int = 9

## Return the hero and progression to a brand-new game. The save manager calls
## this for New Game; it is also the one place that knows every starting value.
func reset() -> void:
	items.clear()
	flags.clear()
	bonds.clear()
	defeated_encounters.clear()
	active_bounty = {}
	bounty_progress = 0
	bounty_stage = 0
	bounty_expired = false
	if _bounty_timer != null:
		_bounty_timer.stop()
	hero_name = "Kael"
	level = 1
	xp = 0
	xp_to_next = 24
	max_hp = 60
	hp = 60
	max_mp = mp_cap_for_level(1)
	mp = max_mp
	attack = 12
	defense = 5
	speed = 9
	weapon_level = 0
	pending_encounter = &""
	pending_enemy_name = ""
	pending_enemy_data = {}
	pending_persistent = true
	overworld_position = Vector2.ZERO
	pending_enemy_pos = Vector2.ZERO
	last_battle_victory = false
	_battle_outcome = {}
	hero_changed.emit()
	equipment_changed.emit()
	bounty_changed.emit()

func gain_xp(amount: int) -> void:
	if amount <= 0:
		return
	xp += amount
	while xp >= xp_to_next:
		xp -= xp_to_next
		level += 1
		max_hp += 12
		attack += 2
		defense += 1
		speed += 1
		xp_to_next = int(round(xp_to_next * 1.4))
		hp = max_hp
		max_mp = mp_cap_for_level()
		mp = max_mp
	hero_changed.emit()

# --- Skills and MP ------------------------------------------------------------
# MP refills at the start of every fight, so skills are a tactical choice inside
# a battle rather than another number to manage on the map.

func mp_cap_for_level(at_level: int = 0) -> int:
	var lv: int = level if at_level <= 0 else at_level
	return 12 + 6 * lv

func refill_mp() -> void:
	max_mp = mp_cap_for_level()
	mp = max_mp
	hero_changed.emit()

func spend_mp(amount: int) -> bool:
	if amount <= 0:
		return true
	if mp < amount:
		return false
	mp -= amount
	hero_changed.emit()
	return true

func unlocked_skills() -> Array[StringName]:
	return SkillCatalog.for_level(level)

func revive_after_defeat() -> void:
	hp = max_hp
	hero_changed.emit()

# --- Equipment ----------------------------------------------------------------
# Forge upgrades, paid for with collected moonpetals. Each raises attack for
# good, and the battle scene reads the new value on the next fight -- so the
# upgrade is something the player feels, not just a number on a screen.
#
# The forge is deliberately capped. It is a petal sink and the Elder's quest also
# needs petals, so an uncapped sink could spend the last three in the world and
# leave the quest impossible to finish. Capped, the most that can ever be spent
# here is FORGE_MAX_LEVEL * FORGE_COST, which is always fewer than the petals the
# world pickups and the slime drops together provide.

signal equipment_changed()

const FORGE_COST: int = 3
const FORGE_ATTACK: int = 4
const FORGE_CURRENCY: StringName = &"moonpetal"
const FORGE_MAX_LEVEL: int = 3

var weapon_level: int = 0

func is_forge_maxed() -> bool:
	return weapon_level >= FORGE_MAX_LEVEL

func can_forge() -> bool:
	return not is_forge_maxed() and has_item(FORGE_CURRENCY, FORGE_COST)

func forge_weapon() -> bool:
	if not can_forge():
		return false
	if not spend_item(FORGE_CURRENCY, FORGE_COST):
		return false
	weapon_level += 1
	attack += FORGE_ATTACK
	equipment_changed.emit()
	hero_changed.emit()
	return true

# --- Bonds --------------------------------------------------------------------
# How many times the player has talked to each character. A character swaps in a
# warmer line as the count crosses a threshold, so relationships visibly deepen
# from the conversation itself rather than from a menu.

signal bond_changed(speaker_id: StringName, talks: int)

var bonds: Dictionary = {}

func get_bond(speaker_id: StringName) -> int:
	return int(bonds.get(speaker_id, 0))

func increase_bond(speaker_id: StringName) -> int:
	var talks: int = get_bond(speaker_id) + 1
	bonds[speaker_id] = talks
	bond_changed.emit(speaker_id, talks)
	return talks

# --- Encounters ---------------------------------------------------------------
# The overworld writes the pending encounter here and switches to the battle
# scene; the battle scene reads it back. An encounter is marked defeated only
# once it is actually beaten, so fleeing or losing leaves the enemy standing in
# the world to be tried again.

var pending_encounter: StringName = &""
var pending_enemy_name: String = ""
## Full generated stats for a procedural encounter, rolled by ProcGen. Empty for
## a hand-placed enemy, which uses the battle scene's own archetype table.
var pending_enemy_data: Dictionary = {}
## True for a hand-placed enemy that stays gone once beaten; false for a
## procedurally spawned one, which the wilds is free to replace.
var pending_persistent: bool = true
## Where the player stood when the current battle began. The overworld reads
## this on load to put them back, instead of at the scene's spawn point.
var overworld_position: Vector2 = Vector2.ZERO
var pending_enemy_pos: Vector2 = Vector2.ZERO
## Encounters already beaten. A defeated enemy is removed from the world.
var defeated_encounters: Array[StringName] = []

func begin_encounter(encounter_id: StringName, enemy_name: String, player_pos: Vector2, enemy_pos: Vector2, enemy_data: Dictionary = {}, persistent: bool = true) -> void:
	pending_encounter = encounter_id
	pending_enemy_name = enemy_name
	pending_enemy_data = enemy_data
	pending_persistent = persistent
	overworld_position = player_pos
	pending_enemy_pos = enemy_pos

# --- Battle outcome -----------------------------------------------------------
# The battle scene records the result and returns to the overworld, which is
# rebuilt by the scene change -- so the overworld consumes the outcome once on
# load and shows it, leaving one authoritative record of what just happened.

var _battle_outcome: Dictionary = {}
## True after a won fight, until the next one ends. Read by the battle HUD.
var last_battle_victory: bool = false

func finish_battle(victory: bool, method: StringName = &"") -> void:
	last_battle_victory = victory
	_battle_outcome = {"victory": victory, "enemy": pending_enemy_name}
	if victory:
		# A beaten hand-placed encounter is spent for good. A procedural one is
		# replaced by its spawner on the next overworld load, so recording it
		# here would only grow the list forever.
		if pending_persistent and pending_encounter != &"" and not defeated_encounters.has(pending_encounter):
			defeated_encounters.append(pending_encounter)
		# Count the kill toward the board's bounty, if it matches.
		var species: StringName = pending_enemy_data.get("species", &"")
		if species != &"":
			record_kill(species, method)
	pending_encounter = &""
	pending_enemy_name = ""
	pending_enemy_data = {}
	pending_persistent = true
	battle_finished.emit(victory)

## Returns {victory: bool, enemy: String}, or an empty dictionary if no battle
## has finished since the last time this was called.
func consume_battle_outcome() -> Dictionary:
	var outcome: Dictionary = _battle_outcome
	_battle_outcome = {}
	return outcome

# --- Bounties -----------------------------------------------------------------
# Procedurally generated kill-quests, offered by the village board. The bounty
# itself is a plain dictionary rolled by ProcGen; the count lives here so the
# board, the HUD and the battle result all read one number instead of each
# keeping its own tally.

signal bounty_changed()

var active_bounty: Dictionary = {}
var bounty_progress: int = 0
var bounty_stage: int = 0
var bounty_expired: bool = false

func has_bounty() -> bool:
	return not active_bounty.is_empty()

func bounty_kind() -> String:
	return ProcGen.kind(active_bounty)

func set_bounty(bounty: Dictionary) -> void:
	active_bounty = bounty
	bounty_progress = 0
	bounty_stage = 0
	bounty_expired = false
	if _bounty_timer != null:
		_bounty_timer.stop()
	if bounty_kind() == "gather":
		_refresh_gather_progress()
	if bounty_kind() == "timed" and _bounty_timer != null:
		_bounty_timer.start(float(bounty.get("time_limit", 120.0)))
	bounty_changed.emit()

func clear_bounty() -> void:
	active_bounty = {}
	bounty_progress = 0
	bounty_stage = 0
	bounty_expired = false
	if _bounty_timer != null:
		_bounty_timer.stop()
	bounty_changed.emit()

func bounty_complete() -> bool:
	if not has_bounty() or bounty_expired:
		return false
	match bounty_kind():
		"gather":
			var item: StringName = StringName(active_bounty.get("item", &"moonpetal"))
			return item_count(item) >= int(active_bounty.get("count", 0))
		"deliver":
			return bounty_progress >= int(active_bounty.get("count", 0))
		"chain":
			var stages: Array = active_bounty.get("stages", [])
			return bounty_stage >= stages.size()
		_:
			return bounty_progress >= int(active_bounty.get("count", 0))

## Count one kill toward the active bounty. Returns true if it counted.
func record_kill(species: StringName, method: StringName = &"") -> bool:
	if not has_bounty() or bounty_complete() or bounty_expired:
		return false
	if bounty_kind() == "chain":
		return _record_chain_kill(species, method)
	if bounty_kind() not in ["hunt", "special", "timed"]:
		return false
	var target: StringName = StringName(active_bounty.get("species", &""))
	if target != species:
		return false
	if bounty_kind() == "special" and method != StringName(active_bounty.get("method", &"skill")):
		return false
	bounty_progress += 1
	if bounty_kind() == "timed" and bounty_complete() and _bounty_timer != null:
		_bounty_timer.stop()
	bounty_changed.emit()
	return true

func _record_chain_kill(species: StringName, method: StringName) -> bool:
	var stages: Array = active_bounty.get("stages", [])
	if bounty_stage < 0 or bounty_stage >= stages.size() or not (stages[bounty_stage] is Dictionary):
		return false
	var stage: Dictionary = stages[bounty_stage]
	var target: StringName = StringName(stage.get("species", &""))
	if target != species:
		return false
	if String(stage.get("kind", "hunt")) == "special" and method != StringName(stage.get("method", &"skill")):
		return false
	bounty_progress += 1
	if bounty_progress >= int(stage.get("count", 0)):
		bounty_stage += 1
		bounty_progress = 0
		if bounty_stage < stages.size():
			var next: Dictionary = stages[bounty_stage]
			active_bounty["species"] = next.get("species", &"")
			active_bounty["species_name"] = next.get("species_name", "")
			active_bounty["count"] = int(next.get("count", 0))
			active_bounty["method"] = next.get("method", &"")
		else:
			active_bounty["count"] = 0
	bounty_changed.emit()
	return true

## Hand the required item to the named villager. Returns true only when the
## delivery actually happened, so an NPC can swap in its own thank-you line.
func try_deliver_bounty(speaker_id: StringName) -> bool:
	if not has_bounty() or bounty_complete() or bounty_expired or bounty_kind() != "deliver":
		return false
	if StringName(active_bounty.get("target", &"")) != speaker_id:
		return false
	var item: StringName = StringName(active_bounty.get("item", &"moonpetal"))
	var needed: int = int(active_bounty.get("count", 0))
	if needed <= 0 or item_count(item) < needed:
		return false
	if not spend_item(item, needed):
		return false
	bounty_progress = needed
	bounty_changed.emit()
	return true

## Pay out a finished bounty and clear it. Returns the reward, or {} if the
## bounty was not actually complete.
func claim_bounty() -> Dictionary:
	if not bounty_complete():
		return {}
	var kind: String = bounty_kind()
	var item: StringName = StringName(active_bounty.get("item", &"moonpetal"))
	var required: int = int(active_bounty.get("count", 0))
	var reward: Dictionary = {
		"xp": int(active_bounty.get("reward_xp", 0)),
		"petals": int(active_bounty.get("reward_petals", 0)),
	}
	# A gather bounty is turned in, so its stock leaves the bag. A delivery was
	# already spent in the villager's hands.
	if kind == "gather" and required > 0:
		spend_item(item, required)
	gain_xp(int(reward["xp"]))
	if int(reward["petals"]) > 0:
		collect_item(&"moonpetal", int(reward["petals"]))
	clear_bounty()
	return reward

func bounty_time_left() -> float:
	if not has_bounty() or bounty_kind() != "timed" or bounty_expired or _bounty_timer == null:
		return 0.0
	return _bounty_timer.time_left

func _refresh_gather_progress() -> void:
	var item: StringName = StringName(active_bounty.get("item", &"moonpetal"))
	bounty_progress = mini(item_count(item), int(active_bounty.get("count", 0)))

func _on_item_collected(item_id: StringName, _count: int) -> void:
	if not has_bounty() or bounty_expired or bounty_kind() != "gather":
		return
	var wanted: StringName = StringName(active_bounty.get("item", &"moonpetal"))
	if item_id != wanted:
		return
	var before: int = bounty_progress
	_refresh_gather_progress()
	if bounty_progress != before:
		bounty_changed.emit()

func _on_bounty_timeout() -> void:
	if not has_bounty() or bounty_kind() != "timed" or bounty_complete():
		return
	bounty_expired = true
	AudioManager.play_sfx(&"error", -8.0)
	bounty_changed.emit()

## Restore a saved bounty without resetting its stage or clock. Used by the save
## manager, which knows the remaining seconds from the file.
func load_bounty_state(bounty: Dictionary, progress: int, stage: int, expired: bool, time_left: float) -> void:
	active_bounty = bounty
	bounty_progress = maxi(0, progress)
	bounty_stage = maxi(0, stage)
	bounty_expired = expired
	if _bounty_timer != null:
		_bounty_timer.stop()
	if not bounty.is_empty() and bounty_kind() == "timed" and not expired and time_left > 0.0:
		_bounty_timer.start(time_left)
	bounty_changed.emit()
