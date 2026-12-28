# Super Bear Rush — Adventure Expansion Roadmap

**Product rule:** one single-player 3D bear adventure. This is a port of the user's own game systems and content into Godot, not a wholesale merge of incompatible Android, Three.js, and web runtimes. Source games and repositories remain intact.

- A verified source-game power-up import now contains 19 Candy Rush active power-ups, 21 Puffle Rush active power-ups and all 164 SpriteHollow companion ability definitions. The proof course places all 40 Candy/Puffle active-power pickups; the main controller maps them to bear abilities, with shared behavior for timed buffs, shields, magnet coin attraction, coin/XP multipliers, jump/glide, and freeze. The Godot smoke test now checks all 40 source IDs resolve to a visible bear power. See `assets/powerup_catalog.json` and `docs/ROLL_AND_POWER_UP_CATALOG.md`.
- Mario research now records 86 franchise power-up references and 48 attributed fan-concept/mod references. These are mechanic inspirations only; they are not Nintendo assets or promises that all 134 are implemented. Each will be translated into original bear-themed gameplay as it is built.

## Current foundation (verified in this repository)

The current project is explicitly a proof slice, not a finished full game. It already contains:
- One 3D bear, a start plaza, one connected course, checkpoints, a bridge, tunnel, enemy flats, a walkable hill, a secret ledge, and an enterable Bear Den Keep.
- Coins, three Star Coins, power blocks and four power effects, tuck-and-roll combat, swimming, health, enemies and a boss encounter.
- A Beardex data layer for 591 base entries in 96 families plus a 160-entry companion chapter; Puffles are collected as Den keepsakes/pets, not level followers.
- A Den collection/care foundation. Companion-follow AI, battle buddies and autonomous Puffle combat are explicitly excluded.
- A title/loading flow and a Super Bear Rush-specific pause overlay are in the current feature branch, including Save & Return to Title and Save & Quit confirmation from both title and pause menus. The first XP/profile save foundation, Bear Den Plinko, once-per-day Lucky Drop, a master-volume settings slider, and a first Puffle egg/hatch loop are also implemented in that branch. Three eggs are placed in the current proof course (house, Bear Den Keep and hill cave).
- The bear has a dedicated tucked-ball roll form with faster movement, momentum steering, enemy-contact protection and a separate spinning visual. The first cross-game movement-power pass adds extra air-jump/glide behavior (wing/cloud/bee/squirrel family), Frost Dash ground speed, and a stronger Boulder Roll/roll-hop. A research catalogue now maps SpriteHollow skills, Puffle Rush/Candy Rush mechanics, Mario power-up inspirations and non-canonical fan-concept families to original Super Bear Rush abilities. These new controller abilities are not all collectible or fully animated yet; see `docs/ROLL_AND_POWER_UP_CATALOG.md` and `assets/powerup_catalog.json`.
- A first Den care prototype is available from the pause menu: individual companions have saved hunger, energy, cleanliness, mood, growth-stage and sickness fields, with Feed, Rest, Play, Clean and Treat actions. Older companion saves receive default care data when opened. This is a first care-loop foundation, not the full SpriteHollow needs simulation, evolution or home/decor system.

Known proof limitations must not be mistaken for finished content: the current portal returns to the meadow rather than loading a separate world; there is only one playable course slice; the collection and companion state is not yet a complete cross-session save; the proof does not yet contain the full requested world/level catalogue or all minigames.

## Source-game feature families to port

### SpriteHollow
The current source README describes a pet-life/collection game rather than listing a separate arcade mini-game catalogue. Its egg-to-elder/cosmic growth stages, needs/care, sickness/mood, evolution, home/decor, species and variant systems should therefore become the adventure's raising and collection layer; do not mislabel those systems as a source mini-game.
Port the *systems and owned content* as native Godot features:
- Puffle/species roster, rarity tiers, elemental variants, evolution lines, species/variant collection and discovery.
- Puffle homes/den customization, decorations and furniture progression.
- Biome exploration with weather, day/night, transitions and distinct home/world presentation.
- Companion animations, expressions, abilities, collection completion and achievements.

Reference material in the source repo: `assets/lumi/art/` briefs, especially `puffle-collection-brief.md`, `animal-puffle-reference.md`, `puffle-elemental-brief.md`, `evolution-prompt-pack.md`, `world-biome-atlas.md`, and `home-ui-wireframes.md`.

### Puffle Rush 2
Port the *play patterns and progression concepts* into the 3D exploration game:
- Runner challenge courses, jump/double-jump where appropriate, slide/dive, board/trail cosmetics and special Puffle moves.
- Puffle and variant galleries, 26 trails, biome gallery, achievements with tiers, player profile stats, completion milestones and reward payouts.
- Plinko as an in-world arcade activity; daily gift and seasonal rewards; Puffle/board/trail shop and equip flow.
- Boss encounters and biome-specific course generation.

### Candy Rush
Port the *gameplay families and content breadth* while keeping Super Bear Rush's camera, movement and art direction:
- Candy-themed worlds, stage themes, obstacles, ramps, launch pads, bouncy surfaces, night stages, picture/design worlds and stage-to-stage progression.
- The source README currently documents 113 themed worlds and 707 stages, 14 power-ups, Plinko, Daily Lucky Drop, Speed Rush, character lab/model import, custom trails and pet companions. This is a source inventory, not a claim that these are already present in Super Bear Rush.
- Bring over the candy level environments and gameplay patterns as playable 3D regions, not as banners or menu thumbnails.

## Core game architecture — explorable Armyverse + portal levels

Super Bear Rush is one standalone single-player game. Its main space is a genuinely explorable 3D Armyverse overworld with connected roads, trails, settlements, wilderness, caves, water, mountains, interiors and distinct points of interest. The player explores as a Beast Tamer, discovers locations and creatures, and travels between regions/planets.

**Runner and challenge levels are separate destinations reached through physical portals in the overworld.** Portals load individual replayable stage scenes (Candy Rush-themed stages, Puffle Rush runner courses, platform challenges, time trials, boss arenas, secret stages and special events). Clearing or exiting a level returns the player to the correct overworld portal/checkpoint with rewards, collection discoveries and unlock progress saved. The overworld itself is not one endless runner track, and Super Bear Rush is not a launcher for separate source games.

Source project roles:
- Super Bear Rush owns the hero, overworld, portal network, unified save, world navigation, Beast Tamer loop and overall game identity.
- SpriteHollow supplies Puffle/familiar families, rarity/tier systems, special and mythical species, habitats, climates, weather, care, growth, evolution, homes and abilities.
- Puffle Rush supplies creature content, runner/challenge stage patterns, trails, achievements, rewards and boss/course ideas for portal destinations.
- Candy Rush supplies the larger themed-world/stage catalogue, candy environments, obstacles, power-ups and progression patterns for portal destinations and overworld discoveries.
- Legacy bear projects supply owned bear-world content and mechanics where provenance permits; source projects remain intact.

The climate catalog is assigned to overworld regions and can be inherited or overridden by portal levels. Creature collection and Den care are core supporting systems: discover, collect, hatch, raise and care for pets while preserving stable IDs and provenance. Puffles do not follow the bear, form a battle party or provide autonomous combat/support skills. Their source abilities may inspire bear-controlled power-ups, environmental interactions and Den activities. The complete source roster must be reconciled by stable IDs and provenance before importing; do not merely append the current 591 Beardex + 160 companion records or the separate APK extraction roster.

## New Super Bear Rush systems requested

1. **Pause and in-game navigation:** resume, restart, return to title, Bear Dex/collection, world map, settings, audio controls, save status and accessibility.
2. **XP and player progression:** award XP for exploration, collectibles, secrets, Puffle discoveries, mini-games, bosses and stage clears; level thresholds, unlock rewards and persistent profile.
3. **Hatching:** discover/find eggs, take them to a den/nest, hatch with a clear animation, reveal a Puffle with weighted rarity, then add that individual to the collection. Duplicate handling must grant a useful alternative (bond/variant progress), not erase a find.
4. **Collection and care:** species, variants, elemental forms, appropriate growth/evolution, individual care, Den display, favourites and completion rewards. No follower AI or battle-buddy combat.
5. **Mini-games:** Plinko, Daily Lucky Drop, time-trial/speed rush, obstacle trials, collection challenges and source-game mini-game variants. Each must be playable, reward XP/currency/items, and save results.
6. **World exploration:** a connected hub and multiple explorable regions, enterable houses/shops/den spaces, NPC interactions, caves, rooftops, lakes, landmarks and secret rooms.
7. **Secrets:** hidden Star Coins/stars, eggs, Puffles, treasure, shortcut routes, breakable/hidden entrances, multi-stage puzzles and secret pathways. Place clues and alternate routes so secrets are discoverable rather than random.
8. **Stages and bosses:** a much larger Candy Rush-weighted stage catalogue plus Puffle Rush stages, themed boss arenas, boss patterns, unlock requirements and meaningful rewards.

## Delivery order

### Phase A — safe playable foundation
- [x] First title/loading and pause flow with resume/restart/return-to-title, save-aware Quit Game confirmation, Bear Dex/world map navigation and master-volume settings.
- [x] Add first versioned local profile save for XP, level, coins, Star Coins, Puffle seen/caught state, companion individuals, mastery and extraction spots.
- [ ] Extend the profile with full stage/world unlocks, egg inventory/hatch state, settings, achievements and migration tests.
- [ ] Add XP/profile automated round-trip and level-threshold tests.
- Add tests for pause/resume, restart, save/load round-trip, XP thresholds, and duplicate collection behavior.

### Phase B — collection and rewards
- [x] Add a first egg inventory/hatch loop with three hidden egg pickups and weighted companion outcomes.
- [x] Add a first saved Den-care prototype with individual needs, mood, sickness/treatment and simple growth-stage feedback.
- [ ] Expand egg placement across all regions and stages; add hatch animations, egg types, variant/evolution chains, duplicate rewards and den display.
- [ ] Complete collection pages and companion abilities.
- Add Plinko and Lucky Drop as independent, testable activities with deterministic reward tests and daily-claim protection.

### Phase C — explorable world
- Build the connected explorable Armyverse overworld with distinct named locations, roads/trails, interiors and region/planet travel. Replace the proof portal stand-in with physical in-world portals that load separate level scenes and return to the correct overworld checkpoint.
- Add multiple enterable houses, dens, shops, caves, secrets, collectibles, environmental clues and persistent world completion.
- Add Puffle Rush exploration and runner challenges as separate portal destinations reached from the overworld; keep the overworld freely explorable between portals.

### Phase D — Candy Rush stage library and bosses
- Inventory all source stages/assets and map each stage to a playable 3D environment and gameplay pattern.
- Candy Rush contributes the larger share of the stage catalogue; Puffle Rush contributes its own stage families.
- Port boss encounters, difficulty ramps, power-ups, rewards and replay progression.

### Phase E — polish and release validation
- Mobile-first controls/HUD, pause/settings/audio/accessibility, performance, asset budgets, save migration, controller support and physical-device testing.
- Build a signed Android package only after CI, asset validation, save migration tests and physical-device checks pass.

## Non-negotiable boundaries
- Single-player only; do not add multiplayer or online PvP.
- Keep Super Bear Run (the separate 2D project) and all source-game repositories untouched.
- Preserve original assets and histories. Copy/convert assets into Super Bear Rush only with provenance and checksums; do not delete source files.
- Do not list internal source repositories as consumer apps.
- Do not claim a feature, stage, world, hatch mechanic, save migration, test, or release is complete until its implementation and evidence exist.
- Prefer original Super Bear Rush presentation and controls; source games contribute mechanics/content, not a pasted UI skin or incompatible runtime.

## Full SpriteHollow Bestiary Scale (verified 2026-12-27)

The prior 751-entry / 97-family Super Bear Rush registry is only an existing-project subset, not the complete SpriteHollow roster. SpriteHollow's `src/data-puffle-universe.js` explicitly defines 9,000 procedural Sprite Puffle species across 300 families (30 root themes × 10 habitat families). Its separate `src/data-puffle-cosmos.js` defines one million procedural bloodlines, 100 galaxies and 10,000 worlds; these are procedural indices and world data, not one million stored Puffle models. Additional distinct catalogues include 1,035 Freebuff variant rows, a 23-family × 12-tier Puffle Book, 51 Animal Puffle families with 153 evolution stages, 9 Muffle clans / 27 breeds, 41 Ruffle families, mythical/event/guardian rosters, and the explicit cross-catalogue species-family taxonomy. These catalogues overlap and must not be naively added into one total. See `assets/spritehollow_master_catalog.json` for source paths, verified counts and reconciliation rules.

Integration rule: retain source-system + stable source ID, tier, family, stage, variant, event eligibility, habitat and art provenance. Make the 9,000 Puffles addressable by deterministic number; treat millionfold bloodlines/worlds as procedural systems. The previous `assets/beast_habitat_catalog.json` is a provisional habitat map for the existing Super Bear Rush Beardex and companion chapter only; it is not the complete 9,000-species SpriteHollow registry.
