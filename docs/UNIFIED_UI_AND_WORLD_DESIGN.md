# Super Bear Rush — Unified UI and World Design Blueprint

**Status:** implementation specification; not a claim that the complete catalogue or all screens are already playable.

## Product identity

Super Bear Rush is one single-player 3D adventure. It combines the user's own Puffle Rush, Candy Rush, and SpriteHollow systems while retaining a distinct Super Bear Rush identity. The visual target is a colourful, readable 3D platform-adventure presentation with the clarity and playful scale of a family-friendly console platformer. Use broad design principles associated with Super Mario 3D Land—clear silhouettes, compact readable stages, bold world-map progression, layered 3D environments, cheerful colour blocking, and legible collectible cues—without copying Nintendo characters, logos, exact interface artwork, level layouts, or proprietary assets.

## Unified interface system

The UI should feel like one game, not three pasted skins:

- **Super Bear Rush frame:** forest-green and warm wood panels, paw motifs, scarf-red accents, golden trim, friendly bear typography, rounded controls.
- **Candy Rush information layer:** bright candy colour accents, prominent stage/score/coin/star counters, power-up feedback, reward popups, daily reward and arcade entry points.
- **Puffle Rush collection layer:** bold Puffle portraits, rarity/variant chips, trail and cosmetic previews, achievement tiers, profile statistics, biome cards and stage challenge markers.
- **SpriteHollow care layer:** species-family pages, growth-stage timelines, needs/mood/sickness indicators, care actions, evolution/variant views, home/decor placement and companion journals.
- **Shared interaction rules:** consistent button sizes, focus/hover/pressed/disabled states, safe-area margins, touch targets, text contrast, pause behavior and confirmation dialogs.

### Required screens and menus

1. Title screen: Start Adventure, Continue, World Map, Bear Dex, Den/Home, Arcade, Settings, How to Play, **Quit Game**.
2. Loading screen: selected world/stage name, themed illustration, progress indicator, rotating gameplay tip; never freeze without feedback.
3. Pause screen: Resume, Restart Stage, World Map, Bear Dex, Den/Care, Arcade, Settings, Save & Return to Title, **Quit Game**.
4. Quit confirmation: Save & Quit / Keep Playing; save profile before closing.
5. World map: connected themed nodes, stage gates, stars earned, hidden-Puffle markers only after discovery, boss gates and secret exits.
6. Stage select: preview, difficulty, objectives, three Star Coins, hidden discoveries, best time/score, replay.
7. Results: clear/fail, stars, score, XP, coins, discoveries, unlocks, retry/next stage/map.
8. Bear Dex and family catalogue: search/filter, family grouping, rarity, seen/caught, colour/element variants and provenance.
9. Den/Home: companion display, care, growth, decoration, furniture, eggs and hatchery.
10. Arcade: Plinko, Daily Lucky Drop, Speed Rush/time trials, obstacle trials and collection challenges.
11. Profile/Achievements: level, XP, milestones, stats, badges and rewards.
12. Settings: master/music/SFX volume, controls, camera, graphics, accessibility, language and save status.

The title and pause menus now include a save-aware Quit Game confirmation in the current feature branch. Other listed screens remain roadmap scope unless explicitly marked implemented in the PR.

## World and stage architecture

Use data-driven world definitions and reusable 3D stage modules. Each region should have its own ground materials, sky, lighting, props, soundscape, hazards, traversal rules, secrets, collectibles and boss logic. Stage art must be playable geometry and scenery—not menu banners.

### Source content balance

- **Candy Rush:** larger contribution. Inventory the current source's 113 themed worlds / 707 stages and map the stage designs into 3D platforming families. Preserve candy environments, power-ups, ramps, launch pads, bouncy surfaces, night stages, themed hazards and stage progression.
- **Puffle Rush:** add its distinct stage families and challenge patterns, collection/reward loops, trails/cosmetics, profile stats, achievements, biome challenges and boss encounters. Verify source stage counts against the current repository before final import; older audit snapshots contain different counts.
- **Super Bear Run:** fold in its 24 stages across six worlds as 3D adventure stages while leaving the separate 2D source project untouched.
- **SpriteHollow:** all recovered families/species become the collection and pet-life layer. Families should be discoverable in habitats that fit their family/world data, with unique silhouettes, palettes, animations, personalities and evolution/care data.

### Super Bear Rush world-map and stage feel

- Use a connected overworld hub with visible paths, landmarks, bridges, lakes, ponds, caves, rooftops, castles, houses and secret entrances.
- Build compact, replayable stages with clear start/goal landmarks, optional exploration loops, vertical routes, moving platforms, slopes, tunnels, launch pads, water traversal and hidden chambers.
- Every stage should support three Star Coin objectives, optional hidden Puffle discoveries, shortcuts and a distinct completion reward.
- Boss arenas should be themed to their world and use readable attack tells, safe zones, multiple phases and fair checkpoints.
- Use world-specific environmental palettes and lighting; do not make every world a recolour of the same course.

## SpriteHollow family and pet-life systems

The recovered audit identifies a 591-entry Bear Dex across 96 families, plus a separate 160-entry companion chapter. A legacy APK extraction yielded a separate 487-record cross-game roster (380 SpriteHollow, 67 Puffle Rush, 40 Candy Rush). These datasets must be reconciled by stable IDs and provenance before importing or counting the final roster; do not blindly concatenate them.

Required systems:
- Egg, baby, young, adult, elder and cosmic growth stages where supported by the source data.
- Hunger, energy, cleanliness, health, mood and social needs with clear, optional care loops.
- Sickness and recovery with understandable symptoms and non-punitive treatment.
- Species families, colour/element variants, rarity, evolution paths and collection completion.
- Den rooms, habitats, furniture, decorations, toys and display slots.
- Individual bonds, personality, expressions, animations, skills and achievements.
- Eggs and family members placed as discoverable secrets throughout worlds and stages.

Follow the existing project rule that companions are collected and displayed/raised in the Den; do not turn them into automatic level followers. The existing shadow-clone exception remains a distinct gameplay mechanic, not a companion follower.

## Integration and quality gates

- Keep source repositories, APKs and archives unchanged. Copy/convert only into Super Bear Rush with source attribution and checksums.
- Use native Godot scenes/resources and data definitions rather than embedding incompatible app runtimes.
- Resolve duplicate identities across the 591/160/487 data sets before final catalogue import.
- Add automated tests for stage loading, world unlocks, save migration, family lookup, egg hatch/duplicate handling, care/growth transitions, menu navigation, quit confirmation and reward persistence.
- Use Godot headless CI and static/build validation; do not make emulator testing a blocker. Physical-device validation remains an owner-run gate.
- Do not claim a stage, family, world, screen, animation or mini-game complete until it is implemented and verified in-game.
