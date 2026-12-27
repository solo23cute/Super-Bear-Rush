# Armyverse Beast Tamer, World Climate & Familiar Integration

## Scope
Super Bear Rush becomes a single-player Beast Tamer journey across Armyverse planets. SpriteHollow remains the source of truth for its Puffle families, tiers, variants, habitats, guardians, and weather/climate rules. Candy Rush and Puffle Rush remain independent source projects; their content is ported with provenance rather than replacing their repositories.

## Climate and weather
The new `assets/world_climate_catalog.json` records all 18 SpriteHollow type biomes, their named guardians, habitat affinities, environment features, and seasonal weather pools. It carries the five broad climate presets described by SpriteHollow's weather guide (temperate, tropical, arid, arctic, highland), four seasons, day phases, and a three-hour weather rotation. Planet hemispheres may reverse seasons. Individual planets can contain multiple biome regions.

Weather is gameplay-aware: rain affects traction and water visibility; wind affects glide arcs; fog changes sight lines and can conceal routes; storms create timed traversal and rare encounter windows; heat/cold influence creature comfort; seasons alter vegetation, water, snow, and collectibles. Weather should be readable and adjustable for accessibility, and should not create unavoidable damage.

## Puffle collection and progression
Bring across all SpriteHollow families and named special creatures, not only the 164 passive ability definitions. Keep distinct source IDs and provenance. Include:
- the animal Puffle encyclopedia's eight rarity bands and 51 three-stage families (baby, sprite, guardian);
- the 1,000-tier age/rarity ladder and its ten age stages;
- the mythical Puffle wings and named creatures;
- biome guardians, special exotics, secret unlocks, hybrids/evolutions;
- deterministic 9,000-species / 300-family universe and millionfold family/world generators as codex-scale content, not millions of instantiated scene nodes.

Existing Super Bear Rush roster files currently contain 591 Beardex entries and 160 companion-chapter entries. Reconcile IDs, family labels, variants and duplicates against SpriteHollow before appending records; do not blindly concatenate rosters.

## Beast Tamer and familiars
A player explores a planet, reads habitat signs, tracks nests/calls/footprints, and encounters creatures during suitable climate/weather windows. Bonding/catching is a non-lethal skill encounter. Newly found creatures enter the Beardex and can be raised at the Den through feeding, rest, play, grooming, treatment, training, growth and evolution.

One primary familiar follows the bear during active 3D play. Its unlocked skills can scout habitats, warn of weather, reveal secret routes, find collectibles, help with healing, assist elemental traversal, or support den/crafting activities. Additional owned companions can be displayed or assigned to habitat tasks. Familiar effects depend on bond and growth stage; the system remains fully single-player.

## Implementation status
This commit adds the source-grounded data foundation and integration specification only. It does not yet mean all climates are active in the 3D renderer, every Puffle model is imported, or every family can be caught in-game. Next engineering steps are: import/reconcile the full source rosters; build a planet/region climate controller; add seasonal weather visuals and safe traversal modifiers; add habitat-weighted encounter tables; implement familiar follow AI and skill hooks; then add tests for deterministic weather, habitat eligibility, rarity odds, save migration, and familiar persistence.
