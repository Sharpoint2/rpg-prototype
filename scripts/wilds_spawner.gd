class_name WildsSpawner
extends Node2D

# Procedurally stocks the wilds with enemies. On every overworld load it rolls a
# fresh set of encounters and parents them into a container node, so the wilds
# never runs dry: a beaten procedural enemy is simply not re-rolled, and the next
# load brings new ones. The hand-authored village and its story are never
# touched -- this only populates the region the player walks out into.
#
# Two placement rules keep it safe to load:
#   - nothing spawns inside `avoid_player_radius` of the player, or the scene
#     would open straight into a battle;
#   - placement is rejection-sampled so enemies spread out instead of clumping.
# Population is deferred one frame so the player is already standing at their
# returned-to spot (see world_spawn.gd) before that radius is measured.

@export var enemy_scene: PackedScene
## Node that receives the spawned enemies. Kept under the y-sorted village so
## they sort against the player and scenery correctly.
@export var container_path: NodePath = ^"../Village/Wilds"
@export var spawn_count: int = 5
@export var radius: float = 320.0
@export var band_min: int = 1
@export var band_max: int = 3
@export var min_spacing: float = 110.0
## Keep this much empty ground around the player, so loading never drops an
## enemy onto them and starts a fight unasked.
@export var avoid_player_radius: float = 160.0

func _ready() -> void:
	# After every _ready this frame, so the player has been placed by world_spawn
	# and its position is final.
	call_deferred("_populate")

func _populate() -> void:
	if enemy_scene == null:
		push_error("WildsSpawner: enemy_scene is not set")
		return
	var container: Node2D = get_node_or_null(container_path) as Node2D
	if container == null:
		push_error("WildsSpawner: container_path not found: %s" % container_path)
		return
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var center: Vector2 = global_position
	var player: Node2D = get_tree().get_first_node_in_group(&"player") as Node2D
	var player_pos: Vector2 = player.global_position if player != null else center
	# If a bounty is open, guarantee enough of its species appear here to finish
	# it. Without this the wilds rolls species at random and a hunt for a
	# specific one could never actually be completed.
	var hunt: StringName = &""
	var hunt_needed: int = 0
	if GameState.has_bounty() and not GameState.bounty_complete():
		hunt = GameState.active_bounty.get("species", &"")
		hunt_needed = int(GameState.active_bounty.get("count", 0)) - GameState.bounty_progress
	var hunt_spawned: int = 0
	var placed: Array[Vector2] = []
	var attempts: int = spawn_count * 16
	while placed.size() < spawn_count and attempts > 0:
		attempts -= 1
		var angle: float = rng.randf() * TAU
		# sqrt keeps points even across the disc instead of clustering at the centre.
		var dist: float = radius * sqrt(rng.randf())
		var world_pos: Vector2 = center + Vector2(cos(angle), sin(angle)) * dist
		if world_pos.distance_to(player_pos) < avoid_player_radius:
			continue
		var clear: bool = true
		for other in placed:
			if world_pos.distance_to(other) < min_spacing:
				clear = false
				break
		if not clear:
			continue
		placed.append(world_pos)
		var prefer: StringName = hunt if (hunt != &"" and hunt_spawned < hunt_needed) else &""
		if prefer != &"":
			hunt_spawned += 1
		_spawn(container, world_pos, rng, prefer)

func _spawn(container: Node2D, world_pos: Vector2, rng: RandomNumberGenerator, prefer_species: StringName = &"") -> void:
	var level: int = rng.randi_range(band_min, band_max)
	var data: Dictionary = ProcGen.roll_encounter(level, prefer_species)
	var enemy: Node2D = enemy_scene.instantiate() as Node2D
	enemy.position = container.to_local(world_pos)
	# A unique id per spawn, so no two wilds enemies share a defeat record with
	# each other or with a hand-placed one (see EncounterTrigger.persistent).
	enemy.set("encounter_id", StringName("wild_%d" % rng.randi_range(100000, 999999)))
	enemy.set("enemy_name", String(data.get("name", "Wild Enemy")))
	enemy.set("enemy_data", data)
	enemy.set("persistent", false)
	# The placeholder shape is recoloured from the species' own colour, so the
	# wilds reads as varied without a bespoke sprite for every rolled enemy.
	enemy.modulate = data.get("color", Color.WHITE)
	container.add_child(enemy)
