extends Node

# Autoload: SaveManager.
#
# One versioned JSON file under user://. GameState stays plain data, so saving
# is a snapshot and loading is a guarded restore. A save from a newer build is
# refused rather than half-applied.

signal game_saved
signal game_loaded
signal save_failed(reason: String)

const SAVE_PATH: String = "user://anime_rpg_save.json"
const SAVE_VERSION: int = 2
# Version 1 is still readable: its missing bounty-stage fields fall back to a
# quiet hunt state instead of failing the whole save.
const MIN_SUPPORTED_VERSION: int = 1

var _loading: bool = false

func _ready() -> void:
	if has_save():
		load_game()
	# Every meaningful beat writes through. The file is tiny and JSON writes are
	# cheap, so there is no debounce to lose progress on a quick quit.
	GameState.battle_finished.connect(func(_victory: bool) -> void: save_game())
	GameState.bond_changed.connect(func(_speaker: StringName, _talks: int) -> void: save_game())
	GameState.equipment_changed.connect(save_game)
	GameState.flag_changed.connect(func(_flag: StringName, _value: bool) -> void: save_game())
	GameState.item_collected.connect(func(_item: StringName, _count: int) -> void: save_game())
	GameState.bounty_changed.connect(save_game)

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func save_game() -> bool:
	if _loading:
		return false
	var data: Dictionary = {
		"version": SAVE_VERSION,
		"saved_at": int(Time.get_unix_time_from_system()),
		"hero": {
			"name": GameState.hero_name,
			"level": GameState.level,
			"xp": GameState.xp,
			"xp_to_next": GameState.xp_to_next,
			"max_hp": GameState.max_hp,
			"hp": GameState.hp,
			"attack": GameState.attack,
			"defense": GameState.defense,
			"speed": GameState.speed,
			"weapon_level": GameState.weapon_level,
		},
		"items": _to_plain_keys(GameState.items),
		"flags": _to_plain_keys(GameState.flags),
		"bonds": _to_plain_keys(GameState.bonds),
		"defeated_encounters": _stringname_array_to_strings(GameState.defeated_encounters),
		"active_bounty": _to_plain_keys(GameState.active_bounty),
		"bounty_progress": GameState.bounty_progress,
		"bounty_stage": GameState.bounty_stage,
		"bounty_expired": GameState.bounty_expired,
		"bounty_time_left": GameState.bounty_time_left(),
		"settings": {
			"music_db": AudioManager.music_volume_db,
			"sfx_db": AudioManager.sfx_volume_db,
		},
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		var reason := "Could not open %s for writing (error %d)" % [SAVE_PATH, FileAccess.get_open_error()]
		push_error("SaveManager: " + reason)
		save_failed.emit(reason)
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	game_saved.emit()
	return true

func load_game() -> bool:
	if not has_save():
		return false
	var text := FileAccess.get_file_as_string(SAVE_PATH)
	if text.is_empty():
		save_failed.emit("Save file is empty")
		return false
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		save_failed.emit("Save file is not valid JSON")
		return false
	var data: Dictionary = parsed
	var version: int = int(data.get("version", 0))
	if version < MIN_SUPPORTED_VERSION or version > SAVE_VERSION:
		# Keep the file untouched. A future migration can add its branch here.
		var reason := "Save version %d is not supported (expected %d-%d)" % [version, MIN_SUPPORTED_VERSION, SAVE_VERSION]
		push_warning("SaveManager: " + reason)
		save_failed.emit(reason)
		return false

	_loading = true
	_apply_hero(data.get("hero", {}))
	GameState.items = _to_stringname_dict(data.get("items", {}))
	GameState.flags = _to_stringname_dict(data.get("flags", {}))
	GameState.bonds = _to_stringname_dict(data.get("bonds", {}))
	GameState.defeated_encounters.clear()
	for id in data.get("defeated_encounters", []):
		GameState.defeated_encounters.append(StringName(id))
	GameState.load_bounty_state(
		_to_bounty(data.get("active_bounty", {})),
		maxi(0, int(data.get("bounty_progress", 0))),
		maxi(0, int(data.get("bounty_stage", 0))),
		bool(data.get("bounty_expired", false)),
		maxf(0.0, float(data.get("bounty_time_left", 0.0))),
	)
	var settings: Dictionary = data.get("settings", {})
	AudioManager.set_music_volume_db(float(settings.get("music_db", AudioManager.music_volume_db)))
	AudioManager.set_sfx_volume_db(float(settings.get("sfx_db", AudioManager.sfx_volume_db)))
	GameState.pending_encounter = &""
	GameState.pending_enemy_name = ""
	GameState.pending_enemy_data = {}
	GameState.pending_persistent = true
	GameState.overworld_position = Vector2.ZERO
	GameState.pending_enemy_pos = Vector2.ZERO
	GameState.last_battle_victory = false
	_loading = false
	GameState.hero_changed.emit()
	GameState.equipment_changed.emit()
	GameState.bounty_changed.emit()
	game_loaded.emit()
	return true

func delete_save() -> void:
	if has_save():
		var dir := DirAccess.open("user://")
		if dir != null:
			dir.remove("anime_rpg_save.json")

func _apply_hero(hero: Dictionary) -> void:
	GameState.hero_name = str(hero.get("name", "Kael"))
	GameState.level = maxi(1, int(hero.get("level", 1)))
	GameState.xp = maxi(0, int(hero.get("xp", 0)))
	GameState.xp_to_next = maxi(1, int(hero.get("xp_to_next", 24)))
	GameState.max_hp = maxi(1, int(hero.get("max_hp", 60)))
	GameState.hp = clampi(int(hero.get("hp", GameState.max_hp)), 1, GameState.max_hp)
	GameState.attack = maxi(1, int(hero.get("attack", 12)))
	GameState.defense = maxi(0, int(hero.get("defense", 5)))
	GameState.speed = maxi(1, int(hero.get("speed", 9)))
	GameState.weapon_level = clampi(int(hero.get("weapon_level", 0)), 0, GameState.FORGE_MAX_LEVEL)

func _to_plain_keys(source: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for key in source.keys():
		out[String(key)] = source[key]
	return out

func _to_stringname_dict(source: Variant) -> Dictionary:
	var out: Dictionary = {}
	if not (source is Dictionary):
		return out
	for key in source.keys():
		var value: Variant = source[key]
		if typeof(value) == TYPE_BOOL:
			out[StringName(key)] = bool(value)
		else:
			out[StringName(key)] = int(value)
	return out

func _to_bounty(source: Variant) -> Dictionary:
	var out: Dictionary = {}
	if not (source is Dictionary):
		return out
	for key in source.keys():
		out[String(key)] = source[key]
	if out.has("species"):
		out["species"] = StringName(out["species"])
	if out.has("item"):
		out["item"] = StringName(out["item"])
	if out.has("target"):
		out["target"] = StringName(out["target"])
	if out.has("method"):
		out["method"] = StringName(out["method"])
	var stages: Variant = out.get("stages", [])
	if stages is Array:
		for stage in stages:
			if stage is Dictionary:
				if stage.has("species"):
					stage["species"] = StringName(stage["species"])
				if stage.has("method"):
					stage["method"] = StringName(stage["method"])
	return out

func _stringname_array_to_strings(source: Array[StringName]) -> Array:
	var out: Array = []
	for id in source:
		out.append(String(id))
	return out
