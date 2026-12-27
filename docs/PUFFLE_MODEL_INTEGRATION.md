# Candy Rush + Puffle Rush models for the SpriteHollow bestiary

## Family coverage

assets/puffle_model_registry.json maps all 300 procedural SpriteHollow universe families to reusable model archetypes. Every one of the 9,000 numbered species resolves to its family with:

family_id = ((species_id - 1) % 300) + 1

The model is reused; species identity, palette, rarity, hybrid status, and accessories are data-driven. This avoids storing 9,000 duplicate GLBs.

## Source assets

- Candy Rush (solo23cute/Candy-Rush-mobile-game-): 25 GLB files under app/src/main/assets/models/.
- Puffle Rush (solo23cute/Puffle-Rush2): 15 GLB files, 12 of which are byte-identical shared Candy Rush models; the registry records their source paths.
- Puffle Rush's own procedural renderer (src/puffle.js and src/shapes.js) is also included as a design/implementation reference for its soft Sprite Puffle body, fluffy gradient fur, expressive face, forehead crystal and species headpieces.

## Runtime

scripts/puffle_model_factory.gd loads a selected GLB from res://assets/companions/candy_rush/<model>.glb.b64, applies the family palette and rarity glow, and caches the packed model. It provides a Puffle Rush-inspired procedural fallback while a source GLB is unavailable.

scripts/course.gd now routes generated SpriteHollow species through that factory and exposes spawn_spritehollow_species(species_data, position) for biome encounter systems.

## Asset synchronization

.github/workflows/sync-puffle-models.yml checks out both source repositories, base64-encodes all source GLBs for Godot's existing GLTFDocument.append_from_buffer loader, copies Puffle Rush's procedural renderer reference files, and commits the assets to this feature branch.

The sync workflow is queued after the workflow file was committed. Until it completes, the registry and runtime loader are committed but the source GLB payloads are not yet present in this repository. Do not call the models imported or runtime-tested until the workflow completes and Godot smoke passes.
