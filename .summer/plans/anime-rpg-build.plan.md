---
name: anime-rpg-build
overview: >-
  Build the anime RPG in playable milestones: explore a top-down world, talk to
  characters, quest and collect, fight turn-based battles, grow stronger, then
  procedural discovery.
createdAt: '2026-10-06T03:22:36.217Z'
todos:
  - id: overworld-movement
    content: >-
      Walkable overworld: res://main.tscn with a 4-direction player, camera,
      bound move actions, set as the main scene.
    status: completed
  - id: character-art
    content: >-
      Import anime-style top-down character art with 8-clip SpriteFrames
      (walk/idle x 4 directions) and wire it to the Player.
    status: completed
  - id: villagers-dialogue
    content: >-
      Add the dialogue system (DialogueManager autoload + typewriter dialogue
      box) and villagers you can talk to.
    status: completed
  - id: quests-collection
    content: >-
      Add a quest loop with pickups, quest flags, and a small inventory for
      collected items.
    status: completed
  - id: turn-based-battle
    content: >-
      Add a turn-based battle scene: party vs enemy, turn order, attack and
      skill actions, victory returns to the overworld.
    status: completed
  - id: progression-bonds
    content: >-
      Add XP, levels, stat growth, equipment upgrades, and ally bond levels that
      change dialogue.
    status: completed
  - id: procedural-discovery
    content: >-
      Add procedural encounter and quest generation so the world stays
      replayable around the hand-authored story beats.
    status: completed
template: 2d-game/topdown/top-down-rpg-slice
---
# Anime RPG - build plan

## Direction (fixed)

- **2D top-down**, anime-styled HD art (smooth sprites, not pixel art). Turn-based combat, exploration, collection, character bonds.
- Genre DNA: exploration (Zelda), world-building and quests (Skyrim/BG3), collection and bonding (Pokemon), relationship depth (Persona).
- Tone: whimsical, vibrant, warm. Handcrafted rather than photorealistic.

## Architecture decisions

- **Entry scene:** `res://main.tscn` is the overworld. Scripts live in `res://scripts/`, extra scenes in `res://scenes/`.
- **One actor base:** every top-down character extends `res://scripts/actor_2d.gd` (`class_name Actor2D`) and overrides only `_get_desired_direction()`. Never re-implement movement per entity.
- **Hard contracts:** the sprite child is named exactly `AnimatedSprite2D`; clip names are `walk_up/down/left/right` and `idle_up/down/left/right`. Any new character SpriteFrames must reuse those eight names.
- **Combat:** when battles arrive, damage flows through the canonical `HealthComponent` / `DamageArea2D` path. Never fork a parallel damage path.
- **Freeze gate:** `Actor2D.can_move` is flipped off during dialogue, menus, and battle transitions instead of disabling nodes.
- **Battle flow:** overworld -> `res://scenes/battle.tscn` (turn-based) -> back to the overworld with the result in a small game-state autoload.

## Scene layout (milestone 1)

```
World (Node2D)                  res://main.tscn
├── Ground (Polygon2D)          grass floor
├── Path / CrossPath (Polygon2D) sandy roads
└── Village (Node2D, y_sort_enabled)
    ├── House1 / House2         StaticBody2D + collision
    ├── Tree1..5                StaticBody2D + collision
    └── Player (CharacterBody2D) res://scripts/player_controller.gd
        ├── Body (Polygon2D)    placeholder art until milestone 2
        ├── Collision (CircleShape2D r=9)
        └── Camera (Camera2D)   follows the player
```

Primitives and flat colors are scaffolding for milestone 1 only - the character is replaced by real art in milestone 2.

## Checks per milestone

- `callEditorState` `state:script-errors` is clean after every script write.
- The main scene is set, input actions are bound, and exported paths resolve in the saved scene text.
- Then the user presses Play and reports how it actually feels - movement, collision, pacing.

## Not yet

Menus, save/load, audio, cutscenes, and multi-scene structure stay out until the core loop (explore -> talk -> quest -> battle -> grow) is playable end to end.
