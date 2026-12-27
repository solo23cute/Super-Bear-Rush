# Super Bear Rush — roll and power-up catalogue

## Scope and attribution

This is a single-player bear-adventure adaptation. It combines the user's own SpriteHollow companion skills, Puffle Rush runner mechanics, Candy Rush candy mechanics, and broad mechanic inspirations researched across Mario platform games and maker/custom concepts. Mario entries are inspiration labels only: Super Bear Rush uses original bear names, models, icons, sounds, animation and level design. No Nintendo assets or character transformations are copied.

The Mario reference index documents power-ups across 2D platformers, 3D platformers, Maker styles and other appearances. It includes classic growth/fire/flight forms and later mechanics such as cloud platforms, rock rolling, bubble attacks, drills, climbing and gliding. See [Super Mario Wiki — List of power-ups](https://www.mariowiki.com/List_of_power-ups) and [Power-up](https://www.mariowiki.com/Power-up). Fan-made Mario power-up concepts do not have one authoritative complete catalogue: they are community-created and vary by creator, so this project records them as broad concept families rather than falsely claiming an exhaustive list.

## Bear rolling

The player controller already has a real tucked-ball bear form: the upright bear is hidden, a separate round bear model with cream belly/ears/scarf is shown, the ball spins around the direction of travel, roll speed exceeds run speed, steering and momentum are retained, the bear can uncurl with Jump, and rolling protects the bear during enemy contact. The expanded Rock/Boulder power makes the roll faster and adds a stronger roll-hop launch. Swimming and celebration cancel the roll.

Planned roll upgrades:
- charge-and-release burst with a short cooldown;
- slope-aware acceleration and safe speed cap;
- distinct forward roll, side roll, downhill tumble and landing recovery animations;
- roll-breakable obstacle tags, enemy knockback and destructible secret walls;
- mobile touch/controller roll button, haptic/audio feedback and accessibility remapping;
- trails, dust, sparks, snow spray, water splash and surface-specific sound.

## Power families

The machine-readable catalogue lives in `assets/powerup_catalog.json`. It records provenance, bear-facing names, effects and implementation status.

### Already present in the project
- Bear Berry / growth form
- Ember Bloom / fire projectile
- Honey Star / timed invulnerability
- Crystal Guard / shield
- tuck-and-roll ball form
- SpriteHollow companion effects: Cheer, Splash, Shadow Veil, Prism Ward and Healing Pollen

### Movement abilities added to the player controller in this change
- Sky Wings / Cloud Hopper / Honey Wings / Glider Suit: one additional mid-air jump; hold Jump while descending to glide more slowly.
- Frost Dash: increased ground movement speed.
- Boulder Roll: increased roll speed and stronger roll-hop.
  
These are controller-side abilities. They are not all yet represented by collectible pickups, unique models, complete animations, or stage placements. The catalogue's status fields deliberately distinguish existing, partial and planned work.

### Source-game systems to complete
- SpriteHollow: Treasure Sense, companion Flame Burst, all individual companion skills and evolved/elemental variants.
- Puffle Rush: trail surge, board dash, bounce and dive moves, course challenges and cosmetic trail unlocks.
- Candy Rush: candy-chain scoring, Sugar Rush, Gummy Bounce, Candy Magnet, Lollipop Shield, Jelly Float, Choco Smash, Sour Burst, Mint Phase, Taffy Grapple, Pop Rocket, Caramel Shell and Prism Candy. The source game's exact fourteen power-up definitions still need a source-asset/code audit before their names are treated as verified.

### Mario mechanic inspirations translated into original bear powers
Growth/mega size; fire; ice; tail glide; cape/glide; frog-like swimming; hammer; boomerang; propeller lift; mini-size passages; shell dash; cloud platforms; bee-like hover/cling; ghost phasing; rock rolling; drill burrowing; squirrel glide; cat-like climbing/pounce; bubble attacks; ricochet shots; temporary echoes; cannon shots; light/secret reveal; ground-pound shockwaves; coin-generating gear; invulnerability; temporary flight; royal recovery form; heavy trunk-like dash/water spray; temporary world-rule changes; lucky coin spin; spring bounce.

The complete mapping and IDs are in the JSON catalogue. Some abilities require new collision tags, traversal geometry, enemies, projectile logic, VFX and animations before they can be considered playable.

## Implementation order

1. Validate the expanded movement code in the Godot headless smoke workflow.
2. Add a reusable power definition/activation layer and make each pickup display a unique readable silhouette.
3. Add pickup placements and save/equip behavior; test every power on a dedicated obstacle course.
4. Implement projectile powers (boomerang, bubble, ricochet, hammer/cannon), traversal powers (climb, drill, phase, cloud platforms), and temporary world modifiers.
5. Audit Candy Rush's source repository for the exact fourteen power-up definitions and Puffle Rush assets/abilities; preserve source provenance and do not infer missing names.
6. Add mobile controls, HUD timers, accessibility settings, effects and balance tests.

## Validation truth

A catalogue entry is not proof of a playable feature. The latest controller changes are committed on the open feature branch; they still require the pending Godot smoke workflow to pass. No Android APK, physical-device test, merge or release is claimed by this document.
