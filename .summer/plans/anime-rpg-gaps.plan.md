---
name: anime-rpg-gaps
overview: >-
  Close the four known gaps in the anime RPG prototype: species-specific
  creature art, village tile art, audio, save/load plus menus, and broader
  procedural quest types.
createdAt: '2026-10-09T15:02:48.780Z'
todos:
  - id: creature-art
    content: >-
      Give each of the four wilds species its own distinct creature sprite in
      the overworld and in battle.
    status: completed
  - id: village-tiles
    content: >-
      Replace the flat floor, house and tree polygons with tile and prop art,
      keeping collision unchanged.
    status: completed
  - id: audio
    content: >-
      Add an AudioManager autoload with overworld and battle music plus the core
      SFX.
    status: in_progress
  - id: save-load
    content: >-
      Persist GameState to a versioned user:// save that loads on boot and
      autosaves at key beats.
    status: completed
  - id: menus
    content: >-
      Add a pause overlay (resume, save, settings, quit) and a main menu with
      New Game / Continue.
    status: completed
  - id: quest-types
    content: >-
      Broaden bounties beyond hunt-N into several quest kinds with kind-specific
      progress tracking.
    status: in_progress
---
# Anime RPG - gap-closing plan

## Where we are
The 7-milestone prototype is complete, playtested end to end, and pushed (`main` @ `db521b7`). Movement, dialogue, the Elder's quest, turn-based battles, leveling, bonds, the forge, drops, and the procedural wilds all work. Nothing is broken. This plan covers the four known gaps only.

## Grounding facts (verified, not assumed)
- **All 4 wilds species share one visual.** `ProcGen.SPECIES` has `meadow_slime`, `ember_slime`, `moss_bat`, `stone_crab`, but every spawn is `res://scenes/encounter_slime.tscn` recolored via `modulate`. The battle enemy is worse: `battle.tscn` hardcodes Polygon2D `Blob`/`Sheen`/`EyeLeft`/`EyeRight` slime shapes, so every fight shows a slime regardless of species.
- **The floor is flat polygons.** `Ground`/`Path`/`CrossPath` are Polygon2D fills; houses and trees are Polygon2D walls/roofs/canopies. Real collision is on separate StaticBody2D nodes.
- **No audio exists at all.** Zero `AudioStreamPlayer` instances and no bus configuration in the project.
- **No pause or menu exists.** No `get_tree().paused`, no `process_mode` in any script, and no main-menu scene. Progress lives only in `GameState` autoload memory, so it dies with the process. The protagonist's knight sprite in both overworld and battle is already real imported art, so the character is *not* a gap.

## Constraints for every milestone
- Do not restructure the working core: `Actor2D` movement, `DialogueManager`, `BattleManager`, `GameState`, `ProcGen`, `EncounterTrigger`.
- Preserve the canonical contracts: the `AnimatedSprite2D` child name, the eight `walk_*`/`idle_*` clip names, `class_name` ownership, and one-pinned-library-collection discipline for library assets.
- The hand-authored village, villagers, and Elder's story stay hand-authored. Procedural work is the supporting layer around them.
- House style is HD anime: smooth, vibrant, handcrafted - **not pixel art**.

## 1. Species-specific creature art (the weakest visual)
Give each of the four species a distinct creature so they stop reading as tinted slimes.
- Deliverable: one top-down sprite per species, transparent background, matching the knight's HD anime style. Single static frame each - no walk cycles, which sidesteps the frame-consistency trap that broke generated animation before.
- Overworld: replace the shared polygon scene with species-driven visuals. `EncounterTrigger` behavior is unchanged; only presentation moves. The spawner may need to pick a variant scene or set a texture by species.
- Battle: replace `battle.tscn`'s hardcoded slime polygons with the species sprite, driven from `pending_enemy_data`, so a Stone Crab fight shows a crab.
- Route: Asset Expert. Search first (fast, free, imports immediately); generate only if nothing fits. Per-species generation is four separate images, so confirm the spend before it starts.

## 2. Village floor and props
Replace flat color fills with tile and prop art without changing how the ground feels to walk on.
- Deliverable: a `TileMapLayer` floor (grass plus path) and sprite-based houses and trees.
- Prefer ready art over generation: the examples library ships top-down ground tiles and tilemap guidance, which imports immediately and costs nothing.
- Keep every existing collision footprint identical so movement and blocking are unchanged. Verify before deleting the polygon nodes.

## 3. Audio
The game is silent. Add sound as one system, not per-scene players.
- Deliverable: an `AudioManager` autoload with named buses and one-shots plus looping music.
- Music: an overworld loop and a battle loop.
- SFX: battle hit, skill, victory, defeat, dialogue blip, item pickup, menu move, menu confirm, footstep.
- Music and SFX volume are settings the pause menu surfaces in milestone 5.
- Prefer the library's ready music and sound packs before generating anything.

## 4. Save / load
Progress currently lasts one session. `GameState` already stores primitives in plain Dictionaries, deliberately built for this.
- Deliverable: a versioned save written to `user://`, loaded on boot.
- Persist: hero stats, level/XP, items, flags, bonds, weapon level, defeated encounters, active bounty.
- Autosave at meaningful beats: battle won, quest complete, bond change, forge upgrade.
- Include a `version` field so a future schema change migrates or refuses gracefully instead of corrupting a save.

## 5. Main menu and pause screen
- Pause overlay on Esc: Resume, Save, Settings (music/SFX volume), Quit to Menu. It must run while the tree is paused, following the `process_mode = ALWAYS` pattern the dialogue box already uses.
- Main menu scene: New Game, Continue (drives milestone 4), Quit.
- Only point the project's main scene at the menu once the pause screen works, so the game stays directly playable throughout.

## 6. Broader procedural quest types
Today the board only generates hunt-N-of-a-species bounties.
- Add quest *kinds* behind the existing board: gather-N-of-item, deliver-to-NPC, defeat-a-species-a-specific-way, timed bounty, multi-stage chain.
- `ProcGen.roll_bounty` grows a `kind` field; `BountyBoardNPC` dispatches on it; `GameState` tracks kind-specific progress alongside the existing kill counter.
- Keep bounties supporting the authored story, not replacing it.

## Check after each milestone
Static first: files written, every changed script parses clean (`state:script-errors`), diagnostics free of errors, and the main scene still boots. Then the user plays that milestone specifically and reports. A clean parse or boot is not proof the feature looks or feels right.

## Out of scope
Multiplayer, monetization, building/exporting a distributable, and localization.
