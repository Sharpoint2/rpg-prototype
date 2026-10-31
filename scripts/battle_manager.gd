class_name BattleManager
extends Node

# Turn-based battle orchestration.
#
# One fight is a strict alternating sequence of phases: the faster combatant
# acts first, then they trade turns until someone drops. The manager owns turn
# order, the damage formula, win/lose detection, and the handoff back to the
# overworld. The HUD owns nothing but presentation and relays the player's
# button press back through submit_action().
#
# Progression lives in GameState: the hero's stats are read from it on entry and
# written back on exit, so XP and levels persist between fights.

signal message(text: String)
signal player_turn_ready()
signal battle_over(victory: bool)
signal player_action(action: StringName)

const OVERWORLD_SCENE: String = "res://main.tscn"

# One table of enemy archetypes keyed by the encounter id the overworld sends.
const ENEMIES: Dictionary = {
	&"slime": {"name": "Meadow Slime", "hp": 34, "attack": 11, "defense": 3, "speed": 7, "xp": 14, "drop": &"moonpetal"},
}

const SKILL_MULTIPLIER: float = 1.8
const FLEE_CHANCE: float = 0.5

@export var hero_path: NodePath
@export var enemy_path: NodePath

var hero: Combatant
var enemy: Combatant

var _finished: bool = false
var _enemy_xp: int = 14
## The action the hero used on the turn that ended the fight, so a bounty that
## asks for a specific finishing move can verify it.
var _last_player_action: StringName = &""
## Item the enemy leaves behind on a win, if any. Empty = no drop.
var _enemy_drop: StringName = &""
## Skill picked in the HUD for the action being submitted right now.
var _requested_skill: StringName = &""

func _ready() -> void:
	add_to_group(&"battle_manager")
	AudioManager.play_music(&"battle")
	# MP is a per-fight resource: every battle opens with a full pool.
	GameState.refill_mp()
	hero = get_node_or_null(hero_path) as Combatant
	enemy = get_node_or_null(enemy_path) as Combatant
	if hero == null or enemy == null:
		push_error("BattleManager: hero_path and enemy_path must point at Combatant nodes")
		return
	_configure_hero()
	_configure_enemy()
	_run()

func _configure_hero() -> void:
	hero.display_name = GameState.hero_name
	hero.max_hp = GameState.max_hp
	hero.attack = GameState.attack
	hero.defense = GameState.defense
	hero.speed = GameState.speed
	hero.set_hp(GameState.hp)

func _configure_enemy() -> void:
	# A procedural encounter carries its own rolled stats; a hand-placed one
	# falls back to the archetype table above.
	var data: Dictionary = GameState.pending_enemy_data
	if data.is_empty():
		data = ENEMIES.get(GameState.pending_encounter, ENEMIES[&"slime"])
	enemy.display_name = String(data.get("name", GameState.pending_enemy_name))
	enemy.max_hp = int(data.get("hp", 30))
	enemy.attack = int(data.get("attack", 8))
	enemy.defense = int(data.get("defense", 2))
	enemy.speed = int(data.get("speed", 8))
	_enemy_xp = int(data.get("xp", 14))
	_enemy_drop = StringName(data.get("drop", &""))
	enemy.sync_from_stats()

# --- The fight loop ----------------------------------------------------------

func _run() -> void:
	await _pause(0.25)
	message.emit("A %s blocks the path!" % enemy.display_name)
	await _pause(0.9)
	# Speed decides who moves first, so the stat actually matters.
	var player_first: bool = hero.speed >= enemy.speed
	while not _finished:
		if player_first:
			await _player_turn()
			if _finished:
				return
			await _enemy_turn()
			if _finished:
				return
		else:
			await _enemy_turn()
			if _finished:
				return
			await _player_turn()
			if _finished:
				return

func _player_turn() -> void:
	message.emit("Your turn - choose an action.")
	player_turn_ready.emit()
	var action = await player_action
	var skill_id: StringName = _requested_skill
	_requested_skill = &""
	_last_player_action = StringName(action)
	match action:
		&"attack":
			var dealt: int = _resolve_attack(hero, enemy, 1.0)
			message.emit("%s strikes for %d!" % [hero.display_name, dealt])
		&"skill":
			_cast_skill(skill_id)
		&"flee":
			if randf() < FLEE_CHANCE:
				message.emit("You slip away into the tall grass...")
				await _pause(0.8)
				GameState.hp = hero.hp
				_conclude(false)
				return
			message.emit("You stumble - there is no escape!")
	await _pause(0.9)
	if not enemy.is_alive():
		await _victory()

## Resolve one catalog skill. Damage goes through the same formula as a normal
## attack so the balance of combat stays in one place; healing tops up the
## combatant and mirrors the new HP back into GameState.
func _cast_skill(skill_id: StringName) -> void:
	var skill: Dictionary = SkillCatalog.get_skill(skill_id)
	if skill.is_empty() or not SkillCatalog.is_unlocked(skill_id, GameState.level):
		skill = SkillCatalog.get_skill(&"moon_slash")
	if not GameState.spend_mp(int(skill.get("mp", 0))):
		message.emit("Not enough MP for %s." % skill.get("name", "that skill"))
		return
	AudioManager.play_sfx(&"skill", -2.0, randf_range(0.98, 1.02))
	if String(skill.get("kind", "damage")) == "heal":
		var before: int = hero.hp
		var healed: int = int(round(float(hero.max_hp) * float(skill.get("ratio", 0.35))))
		hero.set_hp(mini(hero.max_hp, hero.hp + healed))
		GameState.hp = hero.hp
		message.emit("%s casts %s and recovers %d HP!" % [
			hero.display_name, skill.get("name", "a spell"), hero.hp - before,
		])
	else:
		var dealt: int = _resolve_attack(hero, enemy, float(skill.get("multiplier", SKILL_MULTIPLIER)))
		message.emit("%s unleashes %s for %d!" % [
			hero.display_name, skill.get("name", "a skill"), dealt,
		])

func _enemy_turn() -> void:
	message.emit("%s attacks!" % enemy.display_name)
	await _pause(0.5)
	var dealt: int = _resolve_attack(enemy, hero, 1.0)
	message.emit("%s takes %d damage." % [hero.display_name, dealt])
	await _pause(0.9)
	if not hero.is_alive():
		await _defeat()

func _resolve_attack(source: Combatant, target: Combatant, multiplier: float) -> int:
	var raw: float = float(source.attack) * multiplier - float(target.defense) * 0.5
	var dealt: int = target.take_damage(maxi(2, int(round(raw))))
	AudioManager.play_hit(0.92 if source == enemy else 1.0)
	return dealt

func _victory() -> void:
	message.emit("%s is defeated!" % enemy.display_name)
	AudioManager.play_sfx(&"victory", -3.0)
	await _pause(0.9)
	GameState.hp = hero.hp
	GameState.gain_xp(_enemy_xp)
	# A defeated enemy leaves something behind, so the forge's moonpetal cost
	# stays payable and the Elder's quest can never be locked out.
	if _enemy_drop != &"":
		GameState.collect_item(_enemy_drop, 1)
		message.emit("Victory! You gained %d XP and a %s." % [_enemy_xp, _enemy_drop])
	else:
		message.emit("Victory! You gained %d XP." % _enemy_xp)
	await _pause(1.0)
	_conclude(true)

func _defeat() -> void:
	message.emit("You collapse... the village healers carry you home.")
	AudioManager.play_sfx(&"defeat", -2.0)
	await _pause(1.2)
	GameState.revive_after_defeat()
	_conclude(false)

# --- Ending the fight --------------------------------------------------------

func _conclude(victory: bool) -> void:
	if _finished:
		return
	_finished = true
	GameState.finish_battle(victory, _last_player_action if victory else &"")
	battle_over.emit(victory)
	_return_after_delay()

func _return_after_delay() -> void:
	await _pause(0.8)
	get_tree().change_scene_to_file(OVERWORLD_SCENE)

func _pause(seconds: float) -> void:
	# process_always=false makes the battle clock stop while the pause overlay
	# has the tree paused, so a paused fight cannot resolve behind the menu.
	await get_tree().create_timer(seconds, false).timeout

# --- Called by the HUD -------------------------------------------------------

func submit_action(action: StringName, skill_id: StringName = &"") -> void:
	if _finished:
		return
	_requested_skill = skill_id
	player_action.emit(action)
