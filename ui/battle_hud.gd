extends CanvasLayer

# The battle View. It owns presentation only: the two HP bars, the message line,
# and the action buttons. It never decides turn order or damage -- it relays the
# player's button press to BattleManager.submit_action() and mirrors the stats
# the manager and combatants report.
#
# Expects the child nodes %EnemyName %EnemyBar %Message %HeroName %HeroBar
# %ActionPanel %AttackButton %SkillButton %FleeButton with
# unique_name_in_owner = true.

@onready var _message: Label = %Message
@onready var _enemy_name: Label = %EnemyName
@onready var _enemy_bar: ProgressBar = %EnemyBar
@onready var _hero_name: Label = %HeroName
@onready var _hero_bar: ProgressBar = %HeroBar
@onready var _actions: Control = %ActionPanel
@onready var _mp_bar: ProgressBar = %HeroMpBar
@onready var _mp_label: Label = %MpLabel
@onready var _skill_panel: PanelContainer = %SkillPanel
@onready var _skill_rows: VBoxContainer = %SkillRows

var _manager: BattleManager = null

func _ready() -> void:
	_actions.hide()
	_skill_panel.hide()
	for button in [%AttackButton, %SkillButton, %FleeButton]:
		button.focus_entered.connect(func() -> void: AudioManager.play_sfx(&"move", -8.0))
		button.pressed.connect(func() -> void: AudioManager.play_sfx(&"confirm", -6.0))
	%AttackButton.pressed.connect(func() -> void: _choose(&"attack"))
	%SkillButton.pressed.connect(_open_skills)
	%FleeButton.pressed.connect(func() -> void: _choose(&"flee"))
	GameState.hero_changed.connect(_refresh_mp)
	_refresh_mp()
	# Wait a frame so the manager has run its own _ready and joined the group.
	_connect_manager()

func _unhandled_input(event: InputEvent) -> void:
	if _skill_panel == null or not _skill_panel.visible:
		return
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_close_skills()

func _connect_manager() -> void:
	_manager = get_tree().get_first_node_in_group(&"battle_manager") as BattleManager
	if _manager == null:
		await get_tree().process_frame
		_manager = get_tree().get_first_node_in_group(&"battle_manager") as BattleManager
	if _manager == null:
		push_error("BattleHUD: no BattleManager found in the scene")
		return
	_manager.message.connect(_on_message)
	_manager.player_turn_ready.connect(_on_player_turn_ready)
	_manager.battle_over.connect(_on_battle_over)
	_manager.hero.hp_changed.connect(_on_hero_hp)
	_manager.enemy.hp_changed.connect(_on_enemy_hp)
	_hero_name.text = _manager.hero.display_name
	_hero_bar.max_value = _manager.hero.max_hp
	_on_hero_hp(_manager.hero.hp, _manager.hero.max_hp)
	_enemy_name.text = _manager.enemy.display_name
	_enemy_bar.max_value = _manager.enemy.max_hp
	_on_enemy_hp(_manager.enemy.hp, _manager.enemy.max_hp)

func _choose(action: StringName) -> void:
	if _manager == null:
		return
	_actions.hide()
	_manager.submit_action(action)

# --- Skill menu ---------------------------------------------------------------

func _open_skills() -> void:
	if _manager == null:
		return
	_actions.hide()
	for child in _skill_rows.get_children():
		child.queue_free()
	var focus_target: Control = null
	for skill_id in GameState.unlocked_skills():
		var skill: Dictionary = SkillCatalog.get_skill(skill_id)
		var cost: int = int(skill.get("mp", 0))
		var row := Button.new()
		row.custom_minimum_size = Vector2(0, 52)
		row.focus_mode = Control.FOCUS_ALL
		row.text = "%s   %d MP" % [skill.get("name", "Skill"), cost]
		row.tooltip_text = String(skill.get("blurb", ""))
		row.disabled = GameState.mp < cost
		if row.disabled:
			row.text += "  (needs %d MP)" % (cost - GameState.mp)
		row.focus_entered.connect(func() -> void: AudioManager.play_sfx(&"move", -8.0))
		row.pressed.connect(func() -> void: AudioManager.play_sfx(&"confirm", -6.0))
		row.pressed.connect(_on_skill_chosen.bind(skill_id))
		_skill_rows.add_child(row)
		if focus_target == null and not row.disabled:
			focus_target = row
	var back := Button.new()
	back.custom_minimum_size = Vector2(0, 40)
	back.focus_mode = Control.FOCUS_ALL
	back.text = "Back"
	back.focus_entered.connect(func() -> void: AudioManager.play_sfx(&"move", -8.0))
	back.pressed.connect(func() -> void: AudioManager.play_sfx(&"confirm", -6.0))
	back.pressed.connect(_close_skills)
	_skill_rows.add_child(back)
	_skill_panel.show()
	if focus_target == null:
		focus_target = back
	await get_tree().process_frame
	if is_instance_valid(focus_target) and focus_target.is_visible_in_tree():
		focus_target.grab_focus()

func _on_skill_chosen(skill_id: StringName) -> void:
	_skill_panel.hide()
	if _manager == null:
		return
	_manager.submit_action(&"skill", skill_id)

func _close_skills() -> void:
	_skill_panel.hide()
	_actions.show()
	await get_tree().process_frame
	var attack_button: Button = %AttackButton
	if is_instance_valid(attack_button) and attack_button.is_visible_in_tree():
		attack_button.grab_focus()

func _refresh_mp() -> void:
	_mp_bar.max_value = maxi(1, GameState.max_mp)
	_mp_bar.value = GameState.mp
	_mp_label.text = "MP %d / %d" % [GameState.mp, GameState.max_mp]

func _on_message(text: String) -> void:
	_message.text = text

func _on_player_turn_ready() -> void:
	_skill_panel.hide()
	_refresh_mp()
	_actions.show()
	# Give the panel a frame to become visible before moving focus, and only
	# focus a control that can actually take it. Grabbing focus on the same frame
	# a control is shown, or on one that cannot hold focus, emits an engine
	# warning - so both are guarded here rather than left to chance.
	await get_tree().process_frame
	var attack_button: Button = %AttackButton
	if is_instance_valid(attack_button) and attack_button.is_visible_in_tree() \
			and attack_button.focus_mode != Control.FOCUS_NONE:
		attack_button.grab_focus()

func _on_battle_over(_victory: bool) -> void:
	_actions.hide()
	_skill_panel.hide()

func _on_hero_hp(current: int, maximum: int) -> void:
	_hero_bar.max_value = maximum
	_hero_bar.value = current
	_hero_name.text = "%s  %d / %d" % [_manager.hero.display_name, current, maximum]

func _on_enemy_hp(current: int, maximum: int) -> void:
	_enemy_bar.max_value = maximum
	_enemy_bar.value = current
	_enemy_name.text = "%s  %d / %d" % [_manager.enemy.display_name, current, maximum]
