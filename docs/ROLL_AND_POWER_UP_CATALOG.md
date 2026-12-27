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

The machine-readable catalogue lives in `assets/powerup_catalog.json`. It records provenance, bear-facing names, effects and implementation status. A direct audit of the source repositories added **19 Candy Rush active power-ups**, **21 Puffle Rush active power-ups**, and **164 SpriteHollow companion abilities**. SpriteHollow's 164 entries are companion passives/skills and care/economy perks, not all active runner pickups; the catalogue preserves that distinction.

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

### Source-game systems now audited and partially integrated
- **Candy Rush:** the exact 19 `PowerUpKind` entries are imported from `CandyRushEngine.kt`, including Candy Magnet, Bubblegum Shield, Double Score, Double Coins, Gummy Bounce, Sugar Rush, Candy Rain, Mint Chill, Jawbreaker Crush, Caramel Glide, Triple Sprinkle Fever, Cane Combo Lock, Taffy Turbo, Candy Comet, Sugar Wings, Berry Bonanza, Star Stomp, Marshmallow Float and Caramel Slowdown.
- **Puffle Rush:** the exact 21 `POWERUPS` entries are imported from `Puffle-Rush2/src/hollow.js`, including Magmelon, Hollow Shield, Galaxy Boost, Celestial Flight, Jump Plum, Boomberry, Freeze Time, Magma Dash, Radio Burst, Crystal Collector, Rainbow Dash, Crystal Booster, Giant Growth, Double Rewards, Triple XP, Rocket Launch, Galaxy Warp, Lucky Star, Infinite Jump, Ghost Bloom and Mega Coin.
- **SpriteHollow:** all 164 entries from `src/sprite-abilities.js` are imported with their IDs, names, blurbs and aura types. These are companion passive/skill abilities, not a single set of runner power pickups; they need to be assigned to individual companion species and surfaced as companion-assisted abilities.
- Puffle Rush trails and boards remain cosmetics/movement equipment and are not misclassified as temporary power-ups.

### Mario mechanic inspirations translated into original bear powers
Growth/mega size; fire; ice; tail glide; cape/glide; frog-like swimming; hammer; boomerang; propeller lift; mini-size passages; shell dash; cloud platforms; bee-like hover/cling; ghost phasing; rock rolling; drill burrowing; squirrel glide; cat-like climbing/pounce; bubble attacks; ricochet shots; temporary echoes; cannon shots; light/secret reveal; ground-pound shockwaves; coin-generating gear; invulnerability; temporary flight; royal recovery form; heavy trunk-like dash/water spray; temporary world-rule changes; lucky coin spin; spring bounce.

The complete mapping and IDs are in the JSON catalogue. Some abilities require new collision tags, traversal geometry, enemies, projectile logic, VFX and animations before they can be considered playable.


## Mario research index

The structured catalogue now includes an **86-entry official franchise reference index** derived from the Super Mario Wiki's cross-game power-up list, which covers 2D platformers, 3D platformers, Maker styles and related franchise titles. It includes special forms and equipment used by Mario, Luigi, Wario, Toadette and Yoshi, plus crossover content in Maker; not every entry is a standard Mario transformation. Examples include the classic Mushroom and Fire Flower, Raccoon/Tanooki and Cape flight, Frog/Penguin swimming, Bee and Cloud traversal, Boo/Vanish phasing, Shell/Drill/Rock forms, Cat climbing, Elephant heavy form, Wonder-era flower effects, and Maker-only equipment such as Cannon Box, Light Box, Red POW Box and Super Hammer.

The official index is a reference, not an instruction to copy Nintendo's protected expression. Every adaptation must have original Super Bear Rush names, bear models, icons, animation, sound, effects and course design. Source index: [Super Mario Wiki — List of power-ups](https://www.mariowiki.com/List_of_power-ups).

The catalogue also includes **48 attributed fan-concept/mod references**. Examples include the Tyrus Ward custom-power-up series (Biddybud, Blooper, Bob-Omb, Bowser, Brush, Bulb, Burning, Cheep-Cheep, Chicken, Earth, Frosty, Gravity, Magic, Vine, Volt, Clawshotter, Cosmic, Laser, Liquid, Mole, Octoboo, Paper, Poison, Shark, Speed and Stopwatch concepts), Manx Ninja Pig's custom Odyssey concepts (Blooper Mushroom, Shadow Mushroom, Koopa Clown Car, Super Rock, Grass Flower, FLUDD, Chicken Suit and Super Flame), and community mod ideas such as Time Suit, Pocket Mushroom, Pickaxe and Anti-Goomba Flower.

Fan concepts have no single canonical exhaustive index. They are tagged as fan-made, not official Mario content. Reference sources: [Tyrus Ward's Custom Mario Power Ups part 3](https://www.youtube.com/watch?v=NQBgfl-OB10), [Manx Ninja Pig's custom power-up video](https://www.youtube.com/watch?v=KIXsfMs0heM), [community power-up concept discussion](https://www.reddit.com/r/MarioMaker/comments/1gjn912/), and [custom power-up mod repository discussion](https://forum.stabyourself.net/viewtopic.php?p=135100).

## Implementation order

1. Validate the expanded movement code in the Godot headless smoke workflow.
2. Add a reusable power definition/activation layer and make each pickup display a unique readable silhouette.
3. Add pickup placements and save/equip behavior; test every power on a dedicated obstacle course.
4. Implement projectile powers (boomerang, bubble, ricochet, hammer/cannon), traversal powers (climb, drill, phase, cloud platforms), and temporary world modifiers.
5. Translate the 86 official reference entries and 48 fan-concept references into original bear abilities, prioritizing mechanics that fit the course; treat crossover-only, character-specific and unrelated Wario forms as optional inspiration rather than mandatory direct ports.
5. Audit Candy Rush's source repository for the exact fourteen power-up definitions and Puffle Rush assets/abilities; preserve source provenance and do not infer missing names.
6. Add mobile controls, HUD timers, accessibility settings, effects and balance tests.

## Validation truth

A catalogue entry is not proof of a playable feature. The current proof course now contains 40 collectible pickups (19 Candy Rush + 21 Puffle Rush), and the player controller accepts their source IDs through a mapping layer. Shared behavior already wired includes timed movement buffs, extra jumps/glide, shields, magnet attraction, coin/XP multipliers and temporary enemy freeze. Several source powers still resolve to shared approximations rather than their full original bespoke behavior; unique projectile, world-warp, stomp, collector, animation and VFX implementations remain incomplete. The latest changes are committed on the open feature branch and require the Godot smoke workflow to pass. No Android APK, physical-device test, merge or release is claimed by this document.
