# Armyverse playable cosmos integration

Super Bear Rush remains its own explorable adventure. Its existing boss portal now advances through 10,000 generated worlds grouped into 100 galaxies (100 worlds per galaxy). Every portal arrival creates a destination record, a collectible Puffle bloodline encounter, and a collectible dish power-up.

## Millionfold content

- 1,000,000 stable Puffle bloodline IDs generated on demand.
- 100 galaxies and 10,000 playable portal world stages.
- 400 generated meals, drinks and snacks, each mapped to an existing collectible power effect.
- Every bloodline has a unique family identity and a reusable model-family index.

## Models

All 300 SpriteHollow model families reuse the Candy Rush / Puffle Rush GLB archetypes from assets/puffle_model_registry.json. The Puffle model factory creates visual variations from IDs, palette, rarity and family mapping. It does not allocate one model file per bloodline.

## Runtime entry points

- scripts/armyverse_cosmos.gd: deterministic galaxy/world/dish/bloodline generation.
- scripts/puffle_model_factory.gd: shared model loading and variation.
- scripts/course.gd: bloodline spawning and dish power-up pickup spawning.
- scripts/main.gd: portal destination progression, Beast Dex registration and arrival UI.

Portal stages advance in stable order, so all 10,000 world IDs can be reached through single-player progression. The catalogue is data-driven and does not require all worlds or Puffles to be loaded simultaneously.
