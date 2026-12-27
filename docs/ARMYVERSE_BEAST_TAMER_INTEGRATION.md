# Super Bear Rush — Armyverse Explorable World, Portal Levels & Beast Tamer Collection

## Product identity — the central design rule
Super Bear Rush is its own standalone game with its own original bear hero, identity, controls, progression, story, UI, and persistent world. It is not a launcher for separate games, not a collection of disconnected minigames, and not merely an endless runner.

The main experience is a continuous, explorable 3D Armyverse world. The player explores on foot and through traversal abilities, discovers distinct locations, meets characters, finds Puffles and other familiars, uncovers secrets, and travels between regions and planets. **Portals inside the explorable world lead to separate playable levels**: runner courses, platform challenges, boss arenas, themed stages, trials, and other activities. Completing portal levels rewards the player and can unlock new routes, locations, creatures, and world progression.

All imported content from SpriteHollow, Puffle Rush, Candy Rush, and the legacy bear projects is adapted into this one Super Bear Rush game. Their original repositories and source games remain intact. Their features are not presented as separate consumer apps inside Super Bear Rush.

## Core world structure
1. **Armyverse overworld:** one connected, walkable 3D world made of regions, roads, trails, settlements, landmarks, wilderness, caves, rivers, mountains, interiors, and secret spaces. The overworld is for exploration, discovery, Beast Tamer activities, and travel—not an endless runner track.
2. **Distinct locations:** each settlement, habitat, den, shop, landmark, dungeon, arena, and special point of interest has its own identity and purpose. Locations can contain NPCs, creature signs, collectibles, quests, shops, mini-games, and entrances.
3. **Planet and region travel:** portals, gates, vehicles, or other in-world travel points connect Armyverse planets and regions. Each planet has its own geography, climate, weather, habitats, discoveries, and progression.
4. **Portals to levels:** visible portals in the overworld open separate, replayable level scenes. Level families include Candy Rush-inspired themed stages, Puffle Rush-inspired runner challenges, platforming courses, time trials, boss encounters, secret stages, and special events. The player returns to the overworld after a clear, failure, or exit according to the level's checkpoint/return rules.
5. **Progression loop:** explore → discover a location or portal → collect clues/items/creatures → enter a level or activity → earn rewards and mastery → unlock new places, portal destinations, familiars, and story progress → continue exploring.

## The role of each source project
- **Super Bear Rush:** owns the overall game, Armyverse world, bear protagonist, camera, movement, overworld, portals, unified save, UI, progression, Beast Tamer loop, and integration architecture.
- **SpriteHollow:** supplies the Puffle/familiar universe: species, families, tiers, rarity, special and mythical creatures, abilities, care, needs, mood, sickness, growth, evolution, homes, decor, habitats, climates, and weather/environment references.
- **Puffle Rush:** supplies its Puffle roster/content and runner-course patterns, challenges, trails, achievements, rewards, boss and course ideas, all adapted as portal levels or overworld unlocks.
- **Candy Rush:** supplies its larger themed-world and stage catalogue, candy environments, obstacles, power-ups, progression and activity patterns, adapted as portal levels and discoverable overworld locations.
- **Legacy bear projects:** contribute owned bear-world content, characters, collectibles, mechanics and reference assets where source/provenance checks permit. They do not replace Super Bear Rush's central game identity.

## Climate, weather and habitats
The `assets/world_climate_catalog.json` data foundation records all 18 SpriteHollow type biomes, named guardians, five broad climate presets, four seasons, day phases, weather pools, habitat affinities, and environmental features. SpriteHollow's weather guide informs seasonal and time-based weather variation. A planet can contain multiple biome regions; a planet is not restricted to one biome.

Climate and weather belong to the **overworld locations and portal levels**. A portal level can inherit its region's current conditions or use a designed stage-specific weather schedule. Examples:
- Rain changes surface traction, water visibility, puddles and ambience.
- Wind changes gliding, airborne movement, leaves, flags and flying routes.
- Fog changes visibility and can conceal trails, landmarks or secret entrances.
- Storms can open timed traversal routes and special encounter windows.
- Heat and cold influence suitable creature comfort and encounter availability without creating unavoidable player damage.
- Seasons change vegetation, water levels, snow cover, lighting, ambience, and collectibles.

Use deterministic planet/region climate seeds so saved locations remain coherent across visits. The catalog currently documents climate and habitat rules; it does not mean weather is already active in every scene.

## Puffles, familiars and Beast Tamer collection
The collection is a major game system throughout the overworld and portal levels, not a menu-only feature.

- Find Puffles and other familiar creatures in the wild, at nests, caves, settlements, special landmarks, hidden routes, and portal stages.
- Spawn encounters using the correct family, biome/habitat affinity, climate, season, time of day, rarity, and unlock conditions.
- Use tracking clues—footprints, calls, nests, environmental signs, tracks, and companion reactions—to locate creatures.
- Bond with or catch creatures through a non-lethal skill encounter. A successful encounter adds that individual and its discovery record to the unified collection.
- Hatch eggs found through exploration, quests, rewards, and portal stages.
- Raise collected individuals at the Den with feeding, rest, grooming/cleaning, play, treatment, training, growth, bond, mood, sickness and evolution.
- Preserve family, tier, rarity, variant, age/growth stage, source ID, and provenance. Duplicates become additional individuals or meaningful bond/variant progress; they never silently overwrite an existing creature.

### Familiar party and abilities
The player can choose a primary familiar to follow the bear through the explorable world. Its follow AI must handle navigation, jumping, slopes, doors, portals, water, and temporary separation/rejoining. Additional owned familiars are stored in the collection and can be assigned to den/habitat tasks or displayed where appropriate.

Familiar skill roles can include:
- habitat and creature scouting;
- weather warnings and climate adaptation;
- secret-route, treasure and collectible detection;
- traversal support such as gliding, swimming, climbing or elemental interactions;
- protection, recovery and support during boss/portal challenges;
- den care, gathering and crafting assistance.

Skills unlock through bond, growth, rarity, training, and family abilities. Familiar support should enhance the player's skill, not automate every challenge. The game remains single-player; no multiplayer or online PvP.

## Roster completeness and data integrity
Do not stop at the 164 SpriteHollow passive ability definitions. Import and reconcile the full SpriteHollow source roster: all named families/species, rarity/tier bands, animal families, mythical Puffles, exotic biome creatures, special/secret variants, evolution forms, and generated codex families. Generated universes should be represented by deterministic data/generation and unlock rules, not millions of pre-instantiated scene nodes.

Existing Super Bear Rush assets contain 591 Beardex entries and 160 companion-chapter entries. Reconcile them against SpriteHollow and the APK-extracted reference roster using stable IDs, family names, variant IDs, and provenance before appending. Preserve distinct source identities and avoid duplicate records.

## Current implementation status
- The project is still a proof slice with one playable course.
- The feature branch has a first title/loading and pause flow, profile/XP foundation, Plinko, Daily Lucky Drop, egg hatch prototype, Den care prototype, bear roll, and 40 Candy/Puffle source-game power pickups with partially shared effects.
- `assets/world_climate_catalog.json` is a data foundation for climate, habitat and Armyverse planet design.
- This is **not yet** a fully explorable Armyverse overworld, portal network, planet travel system, live weather simulation, complete Puffle roster, or familiar-follow system. The current proof portal is not a completed level portal network.
- No claim is made that every world, species, stage, weather condition, or familiar is playable until implemented and verified.

## Engineering sequence
1. Build the explorable Armyverse overworld architecture: region graph, walkable world spaces, named locations, roads/trails, interiors, saveable discovery state, NPC/interaction framework.
2. Build in-world portal objects and a portal destination registry. Portals load separate level scenes and return the player to the correct overworld entrance/checkpoint with rewards and progression intact.
3. Import and reconcile all source rosters and assets with stable IDs and provenance.
4. Implement planet/region climate state, day/night, seasons, weather visuals/audio, and gameplay modifiers.
5. Implement habitat-weighted Puffle/familiar spawn tables and clue/tracking encounters.
6. Implement bonding/catching, egg hatching, collection persistence, care/growth/evolution and den/home systems.
7. Implement primary familiar selection, follow/navigation AI, companion animation and unlocked ability hooks.
8. Port Candy Rush-heavy and Puffle Rush portal-level catalogues, bosses, trials, mini-games, rewards and replay progression.
9. Add automated tests for portal travel/return, save persistence, climate determinism, weather changes, habitat eligibility, rarity, encounter outcomes, roster identity, familiar navigation and ability cooldowns.
10. Validate Godot headless CI and Android packaging/signing before asking the user to test a physical build.

## Non-negotiable boundaries
- Single-player only.
- Super Bear Rush remains one standalone game with one unified save and one coherent identity.
- The overworld is genuinely explorable; runner and challenge stages are separate destinations entered through in-world portals.
- Source games and repositories remain intact; only owned/licensed content is ported with provenance.
- No false completion, test, build, merge, or release claims.

## Candy Rush / Puffle Rush 3D model reuse

The Beast Tamer visual library uses the original GLB companion models from Candy Rush and the matching model assets mirrored by Puffle Rush. Twenty-three GLB models are now present under `assets/puffles/models/`: classic/base Puffles, blue Puffles, bunny, crystal creatures, penguins, fluffy creatures, galaxy rams, and donut-shaped Puffles. Twelve of these have matching public GLB copies in Puffle Rush; the remaining models are Candy Rush-only. The model source paths and provenance are recorded in `assets/puffle_model_registry.json`.

The catalogue maps all 300 SpriteHollow procedural families to a base model, elemental identity, habitat, and family accent palette. Species #1–#9,000 resolve deterministically to a family and instantiate that family's model on demand. Rarity finishes and hybrid/tri-brid family accents alter the presentation without creating 9,000 separate mesh assets. `scripts/puffle_model_factory.gd` caches the imported PackedScenes, applies family tinting, and exposes `build_for_species()` for the collection, wild encounter and familiar systems. The full 9,000 roster is not preloaded at startup.

This is a model-library integration step: actual encounter spawning, capture/bonding UI, follower AI and in-world use still need their separate runtime connections and verification. Puffle Rush's source `src/puffle.js` also documents its procedural Puffle construction (soft gradient body, fur fringe, face, species headpieces); it remains a source reference for future richer family-specific procedural detail, not a claim that all those JS animations have already been ported into Godot.


## Candy Rush + Puffle Rush model assignment for the full SpriteHollow roster

The runtime bestiary uses `assets/puffle_model_registry.json` and `scripts/puffle_model_factory.gd`. All 300 SpriteHollow procedural families have a model assignment, covering the full 9,000 deterministic species through `((species_id - 1) % 300) + 1`. The current Super Bear Rush branch contains 23 imported Candy Rush GLB model variants under `assets/puffles/models/`; every model referenced by the 300-family registry exists in the repository. Family theme/habitat selects an archetype (space/nebula → galaxy ram; crystal → crystal creature; aquatic/ice → penguin; candy → donut; nature → bunny/fluffy; remaining families → classic Puffle variants). Species palettes, rarity finishes, and deterministic scale variations distinguish individual entries without duplicating 9,000 mesh files.

Puffle Rush mirrors 12 of the shared Candy Rush GLB assets and also contributes its separate `src/puffle.js` / `src/shapes.js` procedural Puffle design reference, preserved under `assets/puffle_models/source_reference/`. The Godot factory currently provides an original native fallback with a soft rounded body, fur fringe, expressive face, and crystal headpiece; the complete Three.js procedural generator has not yet been ported one-to-one. Two additional Candy Rush GLBs (`fluffy_creature3.glb`, `pink_fluffy.glb`) remain outside the imported set because binary transfer failed; they are not referenced by any family. Do not claim these two are imported.
