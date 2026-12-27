# Super Bear Rush — repair plan

This plan tracks the work required to turn the uploaded Godot 4.4 proof project into the intended single-player 3D adventure. The original `main` branch is preserved; changes are being made on `fix/single-player-no-puffle-followers`.

## Non-negotiable design rules

- Single-player only. No multiplayer features.
- The player explores connected 3D spaces; this is not a lane-based endless runner.
- Puffles found in levels are optional collectibles. They do not follow the bear, attack enemies, heal the bear, grant automatic combat skills, or generate bonus coins while accompanying the player.
- Collected Puffles belong in the Bear Den as keepsakes/pets outside levels. The mirrored shadow-clone ability is a separate gameplay power, not a Puffle follower.
- Preserve the uploaded proof and original Super Bear Run APK/project. Do not overwrite the original source.

## Work started on this branch

- [x] Create a separate repair branch from the uploaded `main`.
- [x] Disable the Bear Dex action that selected a Puffle as a battle buddy.
- [x] Replace the Bear Dex battle-buddy action with a keepsake-only notice.
- [x] Disable course-side follower spawning, following, and automatic companion combat through compatibility stubs.
- [x] Change the boss smoke assertion to expect bear-only damage and no companion damage.
- [ ] Run Godot import, parser, and headless smoke checks. A GitHub Actions workflow has been added, but no run has appeared yet; do not treat historical log files as fresh verification.
- [x] Add a ConfigFile-based save foundation for coins, Star Coins, clear state, portal travel count, caught/seen Puffles, and extracted hiding spots.
- [x] Restore saved counters and course-clear HUD state on launch.

## Remaining implementation work

### 1. Finish the Puffle/companion redesign
- Remove obsolete buddy/bond/mastery language and UI.
- Replace the old Glitch Nest/battle-buddy progression with a collection/keepsake interaction that works without a level follower.
- Update all smoke/capture scenarios to test discovery, optional collection, persistence, and no-followers.
- Verify boss fights can only be damaged by the bear's own actions.

### 2. Make a complete game shell
- Add title screen, New Game, Continue, world map, level select, pause, settings, credits, and clear/game-over screens.
- Add proper level transitions, checkpoints, replay, three-star completion, and unlock conditions.
- Add persistent versioned save data for settings, unlocks, collectibles, character choices, and Bear Den state.

### 3. Build the actual playable bear
- Replace primitive-only placeholder bear geometry with an original upright, rigged 3D bear model.
- Add and verify idle, run, jump, fall, land, roll, swim, hit, celebrate, and power-up animations.
- Add the second playable bear and per-bear progression.
- Implement customization and equipment without breaking the approved bear silhouette.

### 4. Convert the proof course into a level system
- Split the single procedural course into reusable level scenes/data definitions.
- Make each level a traversable 3D platform-adventure space with side paths, secrets, vertical routes, caves, buildings, portals, and boss arenas.
- Add the three Star Coins per level and optional hidden Puffle placements.
- Add reliable checkpoints, respawns, collision tuning, and completion triggers.

### 5. Build out the worlds and source content
- Implement the 23-world framework as playable environments, not just Bear Dex names.
- Adapt the 24 Super Bear Run levels, 115 Candy Rush designs, and 92 Puffle Rush level types into distinct 3D levels.
- Convert the supplied Puffle Rush artwork into matching 3D world palettes, terrain, props, lighting, and atmosphere.
- Import and validate the 13 Puffle GLB models and screenshot-derived references; add proper materials, collision, scale, and placement rules.

### 6. Add the wider adventure systems
- Bear Den hub and builder; collected Puffles displayed as keepsakes/pets there, never level followers.
- Original rideable mount/creature.
- Bear Flag, Paw Blocks, Den Tunnels, secret rooms, bonus stages, boss encounters, weather, and world-specific music.
- Collectible journal/Bear Dex, secret routes, hidden rewards, and replay challenges.

### 7. Mobile readiness and quality
- Add touch controls, responsive HUD, safe areas, scalable UI, accessibility options, audio/music controls, and gamepad support.
- Add collision/route/collectible/save regression tests.
- Add GitHub Actions for Godot import, script validation, headless smoke tests, and Android export.
- Build a QA APK through GitHub Actions. Signing/release publication is a separate step and requires valid release credentials and approval.
- Test the APK on the user's physical Android devices; emulator testing is not a release gate.

## Verification policy

A feature is marked complete only after its code is present and the relevant automated check passes. A historical screenshot or log is useful evidence of an earlier proof, not proof that the current branch builds. No APK, successful Android export, or physical-device test is claimed by this plan.
