---
name: anime-rpg-next
overview: >-
  Remove the last placeholder art, then deepen the two layers that carry an
  anime RPG: the characters who talk to you (portraits) and the fight you take
  with them (level-gated skills with MP). A village backdrop for the main menu
  comes along the way.
createdAt: '2026-10-31T17:33:46.907Z'
todos:
  - id: board-prop
    content: >-
      Replace the bounty board's recolored hero sprite with a real wooden
      noticeboard prop.
    status: completed
  - id: dialogue-portraits
    content: >-
      Give Mira, Tomo, the Elder and the smith front-facing portraits in the
      dialogue box.
    status: completed
  - id: menu-backdrop
    content: >-
      Put the village behind the main menu instead of the flat gradient.
    status: completed
  - id: hero-skills
    content: >-
      Turn the single Moon Slash action into a level-gated skill list with MP
      and a real skill menu in battle.
    status: completed
---
# Anime RPG - next pass

## Where we are
Both earlier plans are complete and pushed (`main` @ `d0e6f29`). The village,
creature art, music, SFX, saves, menus and six bounty kinds all work, and every
villager now has a distinct painted sprite. What is left is one placeholder
prop, and then depth: portraits, a menu that sells the world, and combat that
grows past one button.

## Grounding facts (verified, not assumed)
- **The bounty board is still the hero.** `scenes/bounty_board.tscn` draws the
  hero's own SpriteFrames tinted brown. The earlier generation of a board prop
  never delivered (no `res://art/generated/bounty_board_prop` on disk).
- **The portrait slot exists and is empty.** `dialogue_box.gd` already sets
  `%PortraitLeft.texture = speaker.get_portrait(mood)`; the frame is a 96x96
  `TextureRect`. Every `dialogue/speakers/*.tres` (`tomo`, `mira`, `elder`,
  `smith`, `board`) has an empty `portraits` dictionary.
- **The main menu is a gradient.** `ui/main_menu.tscn` `Background` is a
  `GradientTexture2D`; the panel, title and buttons are already styled.
- **Combat has one skill.** `battle_manager.gd` has a single `SKILL_MULTIPLIER`
  behind the `&"skill"` action, and `%SkillButton` in `ui/battle_hud.tscn`
  fires it. There is no MP, no skill data, and `GameState.gain_xp()` only adds
  flat stats. Bounties of kind `special` check `_last_player_action == &"skill"`,
  so that action name must keep working.

## Working order
1. Board prop - small, removes the last clone sprite.
2. Portraits - the biggest visible character payoff for one art batch.
3. Menu backdrop - quick, and it reuses a frame captured from the real game.
4. Hero skills - the only gameplay-sized piece; do it last, on its own branch
   of commits, so the rest stays shippable while it lands.

## 1. Bounty board prop
- One prop in the village painterly style: two posts, plank board, parchment
  notes. Try the image generator once into a fresh `res://art/generated/...`
  folder, cut the background, and import it.
- If generation fails to deliver again, fall back to a drawn board built from
  the same palette as `sprites/props/house_*.png` - a correct prop beats a
  delayed perfect one.
- In `scenes/bounty_board.tscn`, replace the `AnimatedSprite2D` with a
  `Sprite2D` (Actor2D already null-checks a missing sprite) scaled so the board
  stands about one and a half hero-heights tall. Keep the body and 46 px talk
  radii untouched, and keep the origin at the board's feet.

## 2. Dialogue portraits
- Art: four front-facing bust portraits (Mira, Tomo, the Elder, the smith) in
  the painted anime style of `library/characters/painted-characters`, warm
  palette, plain background removed to alpha. This is the only paid step in the
  plan - confirm the batch before it starts.
- Wire each texture into the matching `dialogue/speakers/*.tres` as the
  `neutral` entry of `portraits`; the board speaker stays text-only or reuses a
  crop of the new board prop.
- Keep the frame square; a 3:4 bust is fine because `PortraitLeft` already uses
  `stretch_mode` = keep aspect centered.
- Moods stay out of scope for now: one neutral portrait per speaker is enough
  to stop the box feeling empty.

## 3. Main-menu backdrop
- Capture the real village at 1152x648 through a verification probe with the
  HUD hidden, frame the houses and the crossroads, and save it into
  `sprites/ui/`. Free, and it can never drift from the actual game.
- Swap `Background` to that `TextureRect` and keep a dark vertical gradient on
  top of it so the title and buttons stay readable; do not touch the panel,
  title or button wiring.
- Check at the default window size and once at 1920x1080 for stretching.

## 4. Hero skills
Goal: the Skill button opens a list, each skill costs MP, and new skills unlock
with level - the first real build choice in combat.
- Data: one small catalog (`skill_catalog.gd`, `class_name SkillCatalog`) with
  three entries:
  - `moon_slash` - level 1, 6 MP, 1.8x damage (today's behaviour).
  - `petal_mend` - level 3, 8 MP, heals 35% of max HP, capped at max.
  - `crescent_rush` - level 5, 12 MP, 2.4x damage.
- `GameState`: add `max_mp`/`mp` (refilled at the start of every battle and on
  level-up, so no save schema change is needed), plus `unlocked_skills()`
  filtered by level. Level is already saved, so unlocks survive restarts for
  free.
- `BattleManager`: `submit_action(action, skill_id)` and a matching
  `player_action` signature. Keep the action name `&"skill"` so the `special`
  bounty still verifies. Spend MP before resolving, heal through the existing
  `Combatant` API, and print a clear message line for each skill.
- `BattleHUD`: an MP bar beside the HP bar, and `%SkillButton` opens a submenu
  of unlocked skills built from the catalog, each row showing name and cost,
  greyed with a reason when MP is short, plus a Back row that returns focus to
  Attack. Escape should back out rather than start nothing.
- Balance check: at level 1 the hero can cast Moon Slash three times; a Meadow
  Slime should still be winnable with attack alone.

## Check after each milestone
Static first (`state:script_errors` on every changed script, then
`state_diagnostics`), then runtime evidence: a probe with assertions for logic
and a screenshot of the actual screen for looks. Commit and push each milestone
to `origin/main` as it lands, so the person always has a working build to play.

## Out of scope
Branching skill trees, portrait mood variants, multi-enemy battles, new regions,
and anything that touches the save schema.
