# Super Bear Rush 3D — PROOF

**Name (Solo's decision, 2026-12-25): the 3D game is Super Bear Rush.**
The 2D game keeps its own name, Super Bear Run — don't mix them up.

**Merge decision (Solo, 2026-12-25): the two bear games become ONE.**
Super Bear Run (the shipped 2D game) folds into Super Bear Rush (3D).
Going forward there is a single bear game named **Super Bear Rush**, and
its full-game scope includes carrying over the 2D game's content (see the
scope section below). The 2D project/APK itself stays untouched in this
proof round — the merge is a full-game scope decision, not a code merge
today.

A small proof built for Solo's verdict **before** any full 3D game is
built. The shipped 2D game in `~/workspace/bear-run/` is **not touched**
by this project.

## What's in the proof

- **A real 3D bear** built from Godot primitives to the approved design:
  brown bear standing upright, cream belly and muzzle, red scarf with a
  knot and tail (round 1 fix: the scarf ring now sits ON the neck with
  clear daylight around it instead of clipping into the body, and the
  arms start further out from the body in a relaxed A-pose), red shoes
  with white soles, pink-red inner ears, chunky dark outlines. He runs
  with a procedural bob, lean, arm swing and squash — no animation clips
  (see the honest notes below).
- **One longer course slice** (~100 units): start plaza → rising steps →
  bridge over a water gap → Den Tunnel you run through → descent → enemy
  flats with two patrolling purple blobs → zigzag climb → Bear Flag
  plaza. Coins to collect (56), a bonkable Paw Block, and 3 Star Coins
  (pink over the water, gold inside the tunnel, black in the secret).
- **A secret area in the 3D Land spirit**: a ledge tucked under the
  tunnel plateau's right edge, screened by a hedge. Drop off either end
  of the hedge to find the black Star Coin and a ring of 8 coins; step
  blocks lead back up (no soft-lock).
- **A Bear Flag finish**: touch it and it lowers with a "COURSE CLEAR!"
- **Four power-up blocks**, each a different shape (Solo's ask: the
  block's shape tells you the power). Bonk from below:
  - cube **Paw Block → Bear Berry** — the bear GROWS (1.45×)
  - **honey pot → Honey Star** — golden GLOW, invincible for 12 s
  - **tall ember crystal → Ember Berry** — FIRE mode: press **F** to
    throw real fireballs that bonk enemies
  - **wrapped candy → Crystal Candy** — a crystal SHIELD bubble; the
    next hit pops the shield instead of hurting the bear
  A hit while powered spends the power instead of knockback (classic
  rule). Blocks can be re-bonked after a short cooldown.
- **Mouth-toss blocks (round 2, Solo's ask)**: every power-up block now
  has a visible **mouth** — they are little characters. Bonk one and the
  item pops **out of the block's mouth and is tossed in an arc toward
  the bear**. Catch it mid-air (once it has flown clear of the mouth)
  or grab it where it lands — it sits bobbing on the ground until
  collected; it never rolls away and can't be lost.
- **Tuck & roll (round 2, Solo's ask)**: press **Shift** or **K** (or
  gamepad X) and the bear tucks into a **ball form** — a round brown
  ball with the cream belly patch tucked under, ears poking out, and
  the red scarf wrapped around the ball — and ROLLS. Rolling is faster
  than running (9.6 vs 6.4), the ball visibly spins at true rolling
  speed, steering works, and momentum carries when you let go. Press
  jump or the roll key again (or just stop) to uncurl. **Rolling HITS
  enemies** (Solo: "tuck and hit and roll through the level, just like
  Sonic" — original bear implementation): a rolling bear bowls enemies
  away for +1 coin each and **takes no damage while rolling**. Normal
  un-rolled contact rules are unchanged.
- **An enterable castle — the Bear Den Keep (round 2, Solo's ask)**: a
  little original stone keep on its own lawn east of the enemy flats.
  Walk in through the west doorway (red banners, gold paw medallion)
  into a real room: stone walls, a roof overhead that blocks the sun,
  wooden floor, red rug, flickering torches, glowing windows, a coin
  arc and a Paw Block inside — and the same door back out. The game
  camera pulls closer and lower indoors so the roof stays out of the
  shot. No Nintendo designs, layouts, or assets — an original bear den.
- **Swimming**: a sandy dip beside the start plaza. The bear floats at
  the surface and doggy-paddles (lean, paddling arms, gentle bob), at
  55% speed, with a splash and ripple ring on entry; 5 coins sit under
  the surface and the jump button is a paddle stroke to hop out.
- **Light & shadow pass (round 2, Solo's verdict on round 1: "too
  greeny, too lighty")**: deeper, richer grass (lime `0.15/0.72/0.17` →
  deep green `0.09/0.47/0.13`) with darker/lighter mow patches so no
  lawn is one flat tone; ambient fill cut from 0.50 warm white to 0.30
  cool so shadow sides read blue-dark; the sun dropped lower
  (`-50° → -56°` pitch, swung to `-38°`) at slightly less energy (1.35 →
  1.25) so trees, the tunnel, the castle and the bear throw long,
  readable shadows and highlights stop blowing out; contrast up
  (1.07 → 1.13), saturation slightly down (1.28 → 1.16). Four big
  wide-canopy shade trees throw deliberate pools of shadow over the
  steps, the enemy flats, the flag plaza and the castle lawn, so sunny
  and shady stretches alternate like a Mario course — cheerful, not grim.
- **Mountains (round 4, Solo's ask)**: a real mountain range now rings
  the course — seven peaked backdrop mountains (tapered rock tiers,
  shoulder cones, snow caps on the tall ones) replacing the round-3
  mesas, plus **one climbable mountain** on its own island west of the
  hill, reached by a grass causeway from the hill lawn: four terraced
  tiers climbed by a winding switchback of two-step stairs (every rise
  0.83) to a snowy summit plateau with a little snow peak, a coin arc
  and a coin ring. Terrain is for walking on, summit included.
- Working movement (WASD/arrows + Space, gamepad too), a fixed-angle
  follow camera, coin / Star Coin HUD, stomp-or-knockback enemies,
  checkpoint respawns, and a flag finish. Windows + Android export
  presets are configured (package `com.thatladybear.superbearrun3d`);
  no APK is built in this proof round — the deliverable is screenshots.

## Honest notes about the bear

The vendored Armyverse "Bear" GLB (madtrollstudio, CC-BY 3.0) was tried
first and **rejected as the player**: it is a realistic low-poly
**quadruped wild bear** (four legs, no upright pose, no rig, no
animation clips) — wrong silhouette entirely for a mascot platformer,
so it was removed from this project. The proof bear is primitives,
art-directed to the approved design. A full game needs a properly
modelled upright bear with real animation clips; this bear's
proportions and colours are the reference for that model. The roll
form is likewise a purpose-built **ball form** (sphere body, tucked
belly patch, ears, scarf wrap), not the standing bear re-posed.

## Opening screen and game entry

The normal play launch now opens on a Super Bear Rush title screen over the
3D start plaza. It uses the game's own bear/world presentation with a bright,
rounded, candy-colour menu treatment inspired by the clarity and energy of
Candy Rush (no Candy Rush assets or branding are copied). The menu includes
**Start Adventure**, **How to Play**, and a short loading transition with a
progress indicator before the gameplay HUD and player controls are enabled.
Press Enter to start from a keyboard. The controls card documents movement,
jumping and tuck-and-roll.

The in-game pause menu has a separate Super Bear Rush identity: forest-green
panels, warm wood/gold edging and scarf-red accents. Use the on-screen
**PAUSE** button or press **Esc / P**. The pause panel offers resume, the
Beardex/collection, world map and restart. The scene tree pauses during the
menu, while the pause controls remain interactive.

The same pause menu includes **Game Settings** with a working master-volume
slider, plus the **Puffle Egg Hatchery**. Three mystery eggs are currently
hidden in a house, the Bear Den Keep and the hill cave. Finding an egg adds it
to the saved inventory; hatching uses a weighted companion pool, adds the new
individual to the Beardex/companion collection, and awards XP. Duplicate
species can still hatch as a new individual, supporting the existing bond and
mastery system.

The pause menu also opens two first-pass arcade activities: **Bear Den Plinko**
(drop a paw-coin through the peg board for a coin payout and XP) and **Daily
Lucky Drop** (choose one of three capsules once per calendar day). XP is
awarded for collected coins, Star Coins, discoveries, catches, companion
extractions, boss defeats and course completion. A versioned local profile
stores the XP/level, currencies and current collection discoveries.

The broader requested systems (XP/profile persistence, egg hatching, source
mini-games, full world exploration, houses, secrets and the expanded stage
and boss catalogue) are tracked in
[docs/ADVENTURE_EXPANSION_ROADMAP.md](docs/ADVENTURE_EXPANSION_ROADMAP.md).
They are not being represented as finished by the current proof build.

The title/loading overlays are intentionally skipped by the existing
`-- --smoke` and `-- --capture` automation modes so those checks remain
deterministic and the proof screenshots stay focused on the 3D world.

## Run it

- Godot 4.4.1: `~/workspace/tools/godot/Godot_v4.4.1-stable_linux.x86_64`
- Play: `--path ~/workspace/bear-run-3d-proof`
- Headless smoke test: `--headless --path ~/workspace/bear-run-3d-proof -- --smoke`
  (builds the course, runs, jumps, bonks all four blocks and chases each
  tossed item down, enters and exits the castle, tucks and rolls into
  an enemy and checks the enemy is hit and the bear unharmed, swims
  (in the start pond and in the lake), climbs the walkable hill tier
  by tier to the summit, walks the cave tunnel through the hill end
  to end, then genuinely walks and jumps the climbable mountain's
  whole winding path — island lawn, entry stair, tier ledges,
  switchback stairs — to the snowy summit and back down the same way,
  walks the lake bridge end to end, collects all three hidden
  puffles and checks each grants its colour power, walks the
  run-up buildings from the ground steps up across all three
  roofs to the highest and back down the annex steps to the
  ground, finishes at the flag — prints SMOKE lines, zero script
  errors)
- Screenshot capture (needs a display / Xvfb):
  `--path ~/workspace/bear-run-3d-proof -- --capture --out=<dir>`

Deliverable screenshots (1280×720, from the running game) in
`~/workspace/bear-run/screenshots/`:
`3d-proof-bear.png`, `3d-proof-course.png`, `3d-proof-flag.png`,
`3d-proof-secret.png`, `3d-proof-powerups.png`, `3d-proof-swim.png`,
plus round 2: `3d-proof-castle.png` (the keep outside),
`3d-proof-inside.png` (the bear inside it), `3d-proof-toss.png` (a
berry mid-arc out of the Paw Block's mouth), `3d-proof-roll.png` (the
bear mid-roll as a ball), plus round 3: `3d-proof-bridge.png` (the
bridge over the river channel), `3d-proof-water.png` (close on the
channel water and its sandy shallows), `3d-proof-cave.png` (the bear
inside the hill tunnel), `3d-proof-hill.png` (the bear on the walkable
hill's summit, tunnel mouth below), plus round 4:
`3d-proof-mountains.png` (the bear on the climbable mountain's snowy
summit, terraced tiers below him and the snow-capped range behind),
plus round 5: `3d-proof-land.png` (from over the eastern sea, looking
back west: shoreline, meadow, course and range — land and water
combined) — superseded in round 6, whose `3d-proof-land.png` shows
the wide land from the south-east: meadow in every direction, the
lake and its bridge in the middle distance, the castle and course
behind, the range on the horizon. Round 8 reframed it again (closer
and lower): the rooftop buildings in the left foreground, the lake
and bridge centre, the fortress at the end of its road on the right,
the solid ring behind — plus a new round-8 shot,
`3d-proof-rooftops.png` (the bear on the tower house's roof, the
whole run-up cluster below, the roads running past and the fortress
standing in the background).
Round-1 versions kept as `*-v1.png`, pre-round-2 versions as
`*-v2.png`, pre-round-3 course and swim shots as `*-v3prev.png`, the
pre-round-4 course shot as `3d-proof-course-v4prev.png`, the
pre-round-5 course shot as `3d-proof-course-v5prev.png`, the
pre-round-6 course and swim shots as `3d-proof-course-v6prev.png`
and `3d-proof-swim-v6prev.png`, the pre-round-7 course and
land shots as `3d-proof-course-v7prev.png` and
`3d-proof-land-v7prev.png`, and the pre-round-8 course and land
shots as `3d-proof-course-v8prev.png` and
`3d-proof-land-v8prev.png`.

## Revision round (Solo's verdict on the first screenshots)

Solo approved the direction ("other than that I think that's good")
with three fixes, all done: scarf rebuilt to sit ON the neck (chunky
ring + knot + chest tail, verified from front/back/side), arms moved
out into an A-pose with daylight between arm and body, and a pop pass
(more saturated palette, stronger warmer sun + ACES, chunkier outlines,
glinting emissive coins, more trees/bushes/flowers/toadstools, pennant
banners, hills, clouds, floating sparkle motes).

## Revision round 2 (Solo's verdict on round 1)

Solo: the bear fixes are fine, but the level is "too greeny, too
lighty" — flat light, no dark and shadows — and she asked for walls:
an enterable building/castle with an inside. Done in this round: the
light & shadow pass and the Bear Den Keep described above, plus the
mouth-toss blocks, the tuck & roll move with enemy hits, and the
rename to **Super Bear Rush**. Everything from before still works —
smoke test covers scarf-era features, all 4 power blocks (now via the
toss), the swim dip, the secret ledge, and the flag clear.

## Revision round 3 (Solo's verdict on round 2 + the web shot)

Solo: "The world is too blue. And its water is not even on the actual
level itself and the islands are just puff balls and the ground
beneath the water is too low to the ground and it looks weird." Plus
the world-shape direction: visible bridges, levels, caves to go
through, one connected walkable world — and the traversal principle
behind it: ground and hills you actually walk on, tunnels through
them, swimming in the real water. All fixed in this round:

- **Blue cast removed**: sky softened to a warm azure, ambient fill is
  warm neutral daylight (shadows read warm-grey now), saturation eased
  1.16 → 1.08, water recoloured from electric blue to muted teals and
  stripped of its glow. Deep greens and round 2's shadows stay.
- **The river sits IN the level**: the bridge gap is now a real
  channel — rock cliffs, sandy floor at y 1.12, water surface at
  y 1.58, just 1.1 under the deck. It is swimmable (fall in, paddle to
  the sandy steps at either end and climb out). The swim pool's floor
  rose from −1.6 to −1.05: a shallow sandy bottom half a unit under
  the surface everywhere, no more deep drop.
- **A real bridge**: deck with plank seams, side girders, two stone
  piers standing in the water, railed sides, gold-capped corner posts.
- **Islands are landforms now**: the distant squashed-sphere hills are
  terraced mesas — stepped rock tiers, flat grass tops, defined edges.
- **A walkable hill with a cave through it**: west of the enemy flats,
  a terraced hill the bear climbs (step → tier → tier → summit, coins
  and a tree up top), and a tunnel straight through it — rock-lined,
  stalactites, glowing crystals, a coin line — in the south mouth, out
  the north. The camera tucks in close inside, like the castle.
- The course now reads as one connected world on foot: plaza → steps
  → bridge → tunnel plateau → flats (castle east, hill + cave west) →
  climb → flag. The secret ledge is still the only tucked-away spot.

## Revision round 4 (Solo's verdict on round 3)

Solo: "Okay, I like that" — then: "Make where it has more mountains
inside the world though too." Done in this round:

- **A mountain range inside the world**: the seven distant mesas are
  now seven proper peaks — four strongly tapered rock tiers rising to
  a pointed cone, two shoulder cones on the flanks for a ridged
  silhouette, snow caps on the four tall ones. A western wall the
  course runs alongside, a snow-capped ridge behind the flag plaza
  (crowned by the tallest peak at 16), and eastern peaks balancing
  the castle side. Clearly mountains — not mesas, not blobs.
- **One climbable mountain**: on its own island west of the hill,
  joined to the hill lawn by a grass causeway. Four terraced rock
  tiers (tops 1.66 / 3.32 / 4.98 / 6.64) with grass ledges, climbed by
  a winding switchback of two-step stairs — up the south face, up the
  west face, switch back up the next west face, then east along the
  snowy north ledge — to a snow-capped summit plateau with a little
  snow peak, a coin arc and a coin ring (11 new coins; the smoke test
  counts 84 pickups). Same terraced construction language as the
  walkable hill, so the two read as one family.
- The smoke test now **genuinely climbs it**: a steering driver walks
  and jumps the bear up all 16 path spots to the summit
  (`mountain_climb=true`, summit y 6.61) and back down the same path
  (`mountain_descent=true`) — no teleporting mid-climb. Composition
  kept: castle, bridge, river, hill and cave all still read clearly,
  and rounds 2–3's deep greens and warm palette are untouched.

## Revision round 5 (Solo's verdict on round 4)

Solo, on the round-4 course shot: "It looks like there's so much
water in the level it looks like it's flooding" — and the fix, in her
words: "Make it where there's land and different stuff surrounding
the water and make it where it doesn't fill up the whole level like
that. Make it where it has actual land and water? Combined?" Done:

- **The world sits on land now**: the endless sea plane that wrapped
  the course on all four sides is gone. Big meadow platforms — the
  same `_platform` build as the course pads, tops a hair below course
  level (alternating −0.04 / −0.06 so neighbouring caps never
  z-fight) — run out past the course on the west, south and north,
  out beyond the feet of the mountain range. From the course camera
  the horizon reads land + mountains. The range's peaks, the castle,
  the hill and the climbable mountain's island all stand on the
  landmass now, and the flag plaza crowns a grass mound instead of
  floating over the void (low grass shoulders also tuck under the
  tunnel plateau and the last river step, whose dirt skirts ended
  just above meadow level).
- **Water is a place, not the background**: the only open sea is
  along the **east** side, behind a real shoreline — meadow → sand
  shelf (−0.35) → rock step (−0.95) → sea (−1.45, round 3's muted
  teal, unchanged). The two eastern peaks now stand as coastal
  headlands at the shore. The round-3 river channel is untouched,
  and the swim pool became a **pond in the land**: sand shore
  terraces (−0.30) step the meadow down toward its surface on the
  west, north and south; the plaza side keeps its original step-off
  edge and entry step.
- **Dressing on the surrounding land**: shade trees and plain trees
  scattered on the meadows, three low terraced hillocks built with
  the climbable mountain's `_step` language (each with a tree on
  top), boulders, bushes and flower clusters — all kept clear of the
  peaks' feet and of every path the smoke driver walks.
- The five clouds that used to drift **below** the course (the
  floating-islands look) moved up into the sky with the rest.
- Everything from rounds 1–4 is intact and the smoke test is green
  with the same numbers as round 4: 84 pickups, all four power
  blocks, castle in/out, roll hit, `swim=true`, `hill_climb=true`,
  `cave_through=true`, `mountain_climb=true` (summit y 6.61),
  `mountain_descent=true`, `flag_cleared=true`, zero script errors.
  A side effect Solo's world direction will like: the meadows connect
  the world on foot — drop off the secret ledge and you land on grass
  and can walk round to the castle lawn and back onto the course.
- New screenshot: `3d-proof-land.png` (capture shot 16), staged from
  over the eastern sea looking back west — sea and shoreline in
  front, the bear on the east meadow, the course and the range
  behind.

## Revision round 6 (Solo's verdict on round 5)

Solo, on the round-5 shots: "Still watery" — then the direction:
"Make it where the land is WIDER and you have LAKES AND PONDS
inside of the world," plus "add bridges and different stuff just
like in other Mario games" (inspiration only, all original). Done:

- **The land is much wider**: the meadows now run out to
  x −80..74 (round 5 stopped at −52..28), broader plains around the
  course in every direction, dressed with tree clusters, two more
  terraced hillocks, boulders, bushes and clouds overhead.
- **The sea is gone**: round 5's east shoreline and sea plane are
  removed — the far-east meadow runs where the water used to be, so
  no view frames open water at the world's edge. From both standard
  screenshots the world reads as a green land valley with
  mountains; water shows only where it belongs.
- **Water lives inside the land now**: a proper **lake** in the
  east meadow (15×11, sandy shore terraces all round, entry steps,
  lily pads, reeds, a swimmable registered swim zone) and a second
  small **pond** in the west meadow past the climbable mountain
  (reeds, lily pads, swimmable too). The start-plaza pond **shrank**
  (basin 12.6 → 8.6 long) so it reads as a pond in the meadow, not
  a lake. The river channel is untouched. Land clearly dominates;
  water is places you come across while crossing it.
- **A bridge over the lake + paths + varied features**: the lake
  bridge carries the castle path over the water — the river
  bridge's language at meadow scale (wooden deck, plank seams,
  girders, two stone piers, rails with gold-capped posts, stone
  entry steps) — and dirt paths connect castle lawn → bridge →
  far-shore stone circle, and the mountain island → west pond. A
  little wooden **dock** stands on the lake's south shore (solid:
  stand on it and look at the lake), and a **stone circle** marks
  the lake's far shore.
- **A first taste of the collectible system** (see the scope
  notes): three **hidden puffles** are placed as the bonus finds —
  a crystal puffle at the cave's north mouth, a red puffle on the
  climbable mountain's tier-2 ledge, a yellow puffle inside the
  far-shore stone circle. Each grants its colour power on pickup
  (crystal → shield, red → fire, yellow → honey glow), and the HUD
  gains a **PUFFLES 0/3** counter. The course's three Star Coins
  stay exactly three — they are the level's three stars (the
  goal), per the completion system in the scope notes.
- Smoke test extended and green: 87 pickups (84 + 3 puffles), the
  new `swim_in_lake=true`, `lake_bridge=true` (the bear genuinely
  walks the bridge end to end), `hidden_puffles=true found=3/3`
  (each collected, each power verified), and every prior check —
  power blocks, castle, roll hit, pond swim, hill, cave, mountain
  climb/descent, flag — still passing, zero script errors.
- `3d-proof-land.png` reframed (capture shot 16): from the
  south-east across the wide land — the lake and its bridge in the
  middle distance with the bear standing on it, castle and course
  behind, the range on the horizon. `3d-proof-course.png` updated;
  `3d-proof-swim.png` refreshed for the shrunken pond.

## Revision round 7 (Solo's verdict on round 6)

Solo, on the round-6 shots: "It still looks like it's water
surrounding the world itself in these images." Lilbear read the
two shots directly and confirmed the read: the water bodies were
fine — the problem was the **world's edge and the horizon**. The
land was a bright green slab ending at a hard edge, and beyond
and above that edge on every side sat the flat pale-blue sky; at
the horizon line the blue wrapped the land exactly like a sea
around an island. Fixed:

- **Distant LAND at the horizon in every direction**: a ring of
  far-off land stands well beyond the playable land — nine big
  **far peaks** (the round-4 `_peak` tiered language at horizon
  scale: r 30–42, h 22–34, snow on the tall ones), six wide low
  **far hills** between them, a nearer step of eight rolling
  mid-distance hills, and **tree-line masses** (dark hazy-green
  mounds) in the gaps — all with their colours pre-blended toward
  the horizon haze so they sit *in* the distance. From both
  screenshot cameras the eye now lands on layered land at the
  horizon, never a bare blue band meeting the green.
- **The hard slab edge is gone**: a cheap flat **ground skirt**
  (visual only) runs from just outside the land's bounding box
  out to ±600 in every direction, tops at −0.12 — a hair below the
  meadow caps, in a grass tone hazed 20% toward the horizon
  colour — so the meadow edge is a small step onto more land and
  no "end of the world" line survives inside any frame.
- **The horizon wears a warm haze, not blue**: the flat
  `BG_COLOR` sky is now a gradient sky (ProceduralSkyMaterial) —
  the round-3 warm azure kept up high, a **warm pale haze**
  (light warm grey-green/tan, `0.85/0.86/0.77`) at the horizon
  band above and below — plus a gentle warm fog (density 0.0016,
  same haze colour, sky affect 0) that softens distance into
  that tone. Blue lives up high where sky belongs; where sky
  meets land it's haze and land.
- Everything else is untouched — course, castle, river, lake +
  bridge, ponds, mountains, climbable mountain, three stars,
  three hidden puffles, HUD — and the horizon dressing is all
  decoration with no collision, standing on no smoke path. The
  full smoke test is green with zero script errors and every
  round-6 number unchanged: 87 pickups, `swim_in_pool=true`,
  `swim_in_lake=true`, `lake_bridge=true`,
  `hidden_puffles=true found=3/3`, `mountain_climb=true`
  (summit y 6.61), `mountain_descent=true`, `cave_through=true`,
  `flag_cleared=true`.
- `3d-proof-course.png` and `3d-proof-land.png` recaptured from
  the **same camera angles as round 6** for a like-for-like
  comparison (the round-6 versions are kept as
  `3d-proof-course-v7prev.png` and `3d-proof-land-v7prev.png`).

## Revision round 8 (Solo's verdict on round 7 + added scope)

Solo, on the round-7 shots: "Water around that whole level — that
whole world still is surrounded by water. You need to fix it where
it has more [land] there some kind of way." Third "surrounded by
water" verdict running. Lilbear read the round-7 shots directly:
the far peaks were blended so far into the pale haze they read as
mist-ghosts, the sky was a flat pale wash filling the top and
sides of the frame, and the mid-distance was one flat untextured
green — a green island floating in pale blue, whatever the
geometry said. **The fix this time is solidity, not haze:**

- **The horizon is a wall of land now**: the far ring came CLOSER
  (~130–200 units out, was ~190–250) and BIGGER (peaks to r 48 /
  h 46), and it wears its REAL colours — the near range's saturated
  rock browns and greens with the distance blend cut to **0.10–0.15
  (round 7: 0.33–0.40)**. Snow sits only on the very tallest peaks.
  The far and mid hills wear **woods** — dark green tree masses on
  their tops and feet — and tree-line bands fill the gaps, so the
  horizon reads as forested country, not shapes in fog.
- **The mid-distance is textured land**: field patches in three
  greens and a warm hay tone checker the outer meadows and the
  skirt beyond them, with woods clumps scattered across the skirt —
  between the course and the ring the eye crosses varied, worked
  LAND the whole way. No flat single-green expanse reaches a frame
  edge.
- **The sky is sky again**: a richer blue gradient (deep blue up
  top, lighter only in a thin band at the horizon that the solid
  ring now mostly hides), land greens on the sky's ground side,
  thinner steel-blue fog (density 0.0016 → 0.0009), and ten more
  clouds, big ones over the far ring. Both standard cameras sit
  slightly lower and closer, so land dominates the frame the way
  it does in gameplay (noted here per the round's instructions:
  the course camera dropped from y 6.6 to 5.0; the land camera
  moved from (58, 8, -40) to (66, 7.5, -28) and re-aimed).

**Added scope (Solo, while the round ran):** "Make it where it
actually has like roads and land, like different things. Make it
where you can run up buildings or something that makes it
different. And castles like in Mario." (Inspiration only;
everything below is original.)

- **ROADS**: proper roads — grey stone surface, pale edge lines,
  dashed centre line — now run through the land. In the east, the
  **Castle Road** network: castle lawn → lake bridge → far-shore
  stone circle (the road passes the circle) → the **Fortress
  Road** north to the new fortress's gate, with an avenue of shade
  trees along it. In the west, the **Mountain Road** paves the
  mountain-island path, with a dirt trail stub closing the last
  gap to the west pond's shore. The two systems stay separate — a
  single continuous road would have to cross the course itself —
  and the dirt paths remain as the smaller trails (a new one runs
  south from the start plaza; an L-trail drops from the Castle
  Road to the rooftop buildings).
- **RUN-UP BUILDINGS**: a three-house cluster on the east meadow
  (cream house, tan house, stone tower house) built to be climbed:
  stone steps up the first house's west side, across its roof, a
  step up to the second roof, steps north to the tower house's
  roof (the highest, 4.4), then an east step down to an annex
  terrace and steps back to the ground. Every rise is 0.55 or
  less; parapet lips guard the edges the route doesn't use. The
  reward on top is **coins** — two on each lower roof and a ring
  of six on the highest. The hidden puffles were NOT moved (their
  smoke checks are untouched); the houses are solid rooftop
  landmarks, not enterable — the Bear Den Keep stays the
  enterable building. The smoke test proves the run:
  `rooftop_traverse=true` (ground → highest roof → ground, walked
  and jumped for real, highest y 4.37).
- **THE FORTRESS**: a second, larger castle in the fortress
  spirit at the end of the Fortress Road — stone curtain walls
  with battlements, four crenellated corner towers, a gate with a
  lintel, red banners and gate torches, and a tall keep with the
  big red flag and a gold paw medallion. The walls are solid and
  the gate opens into a walkable courtyard (three welcome coins);
  the keep itself is a solid landmark, NOT enterable — stated
  plainly.
- Pickup count: **87 → 100** (10 rooftop coins + 3 courtyard
  coins). The three stars and three hidden puffles are unchanged,
  and the full smoke test is green with zero script errors: every
  round-7 check still passing (`swim_in_pool`, `swim_in_lake`,
  `lake_bridge`, `hidden_puffles 3/3`, `mountain_climb` summit
  6.61, `mountain_descent`, `cave_through`, `flag_cleared`) plus
  the new `rooftop_traverse=true`.
- New screenshot: `3d-proof-rooftops.png` — the bear on the tower
  house's roof, the cluster below him, the roads running past and
  the fortress standing in the background. `3d-proof-land.png`
  now frames the buildings in the left foreground and the
  fortress at its road's end on the right.

## Revision round 9 (Solo: "enter all the different buildings" + items, wild puffles, the Beardex, skills, a boss, SpriteHollow's worlds, portals)

The biggest round yet — Solo kept adding scope while it ran, and
all of it is in:

- **EVERY BUILDING IS ENTERABLE NOW.** The three rooftop houses
  and the fortress keep were rebuilt hollow, each with a real
  door at ground level (the round-8 note above — "the houses are
  solid rooftop landmarks, not enterable" — is superseded). The
  end castle's room was already enterable and is now furnished
  like the others. Interiors, dressed per building: houses get a
  rug, table, chairs, bed, bookshelf, lamp (one has a fireplace);
  the keep is a great hall — long feasting table with benches and
  goblets, red banners, wall torches, gold treasure stacks; the
  castle room gains a table, chairs and a shelf alongside its Paw
  Block. **Camera behaviour inside:** the camera pulls in close
  (the same framing the castle room already used, now applied to
  every interior), and the building's **roof hides while the bear
  is inside**, so the room is never blocked by the roof; the roof
  comes back when the bear steps out. Rooftop traversal is
  unchanged — same steps, same roofs, same coin rings
  (`rooftop_traverse=true` still). Coins were added inside (4 in
  the houses, 2 in the keep): **pickups 100 → 106**. The 3 stars
  and 3 hidden puffles did not move. Smoke proves the doors:
  `enter_house=true`, `enter_keep=true` (walked in and back out
  through the door, for real).
- **EXPLORABLE ITEMS + HEALTH.** The bear has hearts now (HUD:
  `HEALTH 3/3`): enemy contact costs a heart — rolling still
  takes no damage, a held power still absorbs a hit, exactly the
  damage rules the game already had. Running out of hearts pops
  the bear back to the last checkpoint with full hearts (no fail
  state in the proof). Five original berry/honey items are hidden
  around the world — inside houses and the keep, on the dock, in
  the cave, on a mountain tier, at the stone circle, by the west
  pond, in the fortress courtyard: **Honey Pot** (+2 hearts),
  **Berry Bunch** (+1 heart), **Heart Jar** (+1 max health, to
  5), **Honey Star Treat** (brief speed boost), **Crystal Candy**
  (restores the crystal shield power). None are required to
  finish. Smoke: `damage_taken=true`, `heal_item=true`,
  `heart_jar=true`, `boost_item=true`, `shield_restore=true`.
- **WILD PUFFLES + CATCHING.** Wild puffles roam sensible
  habitats — and they are **Solo's own SpriteHollow puffles**:
  their names, colours and Beardex facts come straight from
  SpriteHollow's collections as ported into Puffle Rush
  (`spritehollow-puffles.js` + `spritehollow-wilds.js`), not
  invented for this game. Seven types roam this course: Bobble
  (south meadow), Water Sprite Puffle (lake shore), Earth Sprite
  Puffle (mountain foot), Umbra (cave mouth, skittish), Prism ·
  Crystal (stone circle), Dryad Puffle (east woods), Fire Sprite
  Puffle (Fortress Road, skittish). Skittish ones bolt only when
  the bear RUNS at them; a gentle approach scares nobody. They
  are never enemies. Catch one by tossing a **Honey Orb** (E key;
  the game's own golden honey globe, unlimited in the proof): a
  calm puffle is caught — sparkle poof, happy bounce, and it
  joins the collection (`CAUGHT` counter on the HUD, separate
  from the hidden-puffle counter). A bolting puffle dodges the
  orb. Caught puffles are pets/mementos in the Den — in this
  proof the Beardex entry is the collection record and says so.
  Smoke: `catch_puffle=true`.
- **THE BEARDEX (B key).** A full creature book, organised **by
  family**, holding **every SpriteHollow puffle family: 591
  entries in 96 families** — the whole ported roster (Puffle
  Book, Animal Puffle Encyclopedia, Mythical Sprite Puffles,
  Sprite bestiary; the third-party parody species that were never
  ported stay excluded). The count is verified against the source
  files (`beardex_roster=true`). Each entry: a drawn portrait in
  the puffle's own colours, its SpriteHollow name and fact,
  habitat, and skill. Unseen = dark silhouette + "???"; getting
  close marks it **Seen**; catching it stamps it **Caught**.
  Header: "Caught X of 591". The data lives in
  `assets/beardex_data.json`, generated from the source
  collections.
- **SKILLS + BATTLE BUDDY.** Every roaming type has a battle
  skill assigned **from its SpriteHollow nature** (the Beardex
  skill line says so): Classic Cheer → bear speed boost; Healing
  Waters → a splash that stuns; Treasure Sensing → digs up
  coins; Nightfall → a shadow veil that keeps the bear safe;
  Prism Hide → a shield bubble; Plant Growth → healing pollen;
  Flame Burst → fire that hurts foes. From the Beardex, pick ONE
  caught puffle as the **battle buddy**: it runs beside the bear
  (the chosen buddy is the standing exception to the
  no-followers rule) and uses its skill by itself on a readable
  cooldown.
- **THE BOSS.** The course ends with a boss now: the **Boss
  Sprite Puffle** from SpriteHollow (sprite-advanced family —
  "Huge · Gentle · Takes up the doorway", skill: Massive Stat
  Scaling), grown giant and grumpy at the flag plaza. Health bar
  on the HUD; three readable patterns — a telegraphed charge, a
  hop whose landing sends a shockwave, and summoning two blob
  minions. The bear hurts it by rolling into it or pouncing on
  it; the buddy's skills hurt or stun it too (the buddy's hits
  visibly count). Beat it and the stone gate to the flag drops.
  Smoke: `boss_fight=true` (boss took damage from BOTH the bear
  and the buddy, reached zero, gate opened).
- **WORLDS.** Super Bear Rush's worlds **are SpriteHollow's
  worlds** — all 23 of them, named from SpriteHollow's own data.
  Every Beardex family's habitat line names its **domain world**
  (e.g. Crystal Puffies → Crystal Empire). This proof course is
  the first world, **Rainbow Meadows** (the HUD says so; the M
  key opens the world list — Rainbow Meadows "you are here", the
  rest "coming in the full game"). Two honest gaps: SpriteHollow's
  **Radiation Wastes** and **Frozen Kingdom** have no families in
  the ported collections yet, so no Beardex family claims them.
- **THE PORTAL — Solo's design, exactly:** "a brick type, round
  circle type thing — you enter it and it glows before you enter
  it, and it glows after you enter it, and disappears after you
  enter it." A round ring of terracotta bricks stands by the
  flag. **Standing level rules (Solo, hard rules):** a level
  WITH a boss — the portal stays a **dark, unlit ring that does
  nothing** until the boss falls; only then does it light and
  glow. A level WITHOUT a boss — **touching the flag is the
  key** that lights it. Stepping through flares it bright, the
  bear travels, and the ring is **gone** (one-way, spent). The
  gate is a per-level setting; this course is boss-gated, and the
  smoke suite also runs the course in flag-gated configuration
  to prove the other rule. Smoke: `portal_locked_before_boss=true`,
  `portal_open_after_boss=true`, `portal_travel=true`,
  `portal_flag_gate=true`. Proof honesty: only one world is
  built, so the portal's travel lands on a named **arrival
  moment** for the next world — **Dream Realm**, shown with its
  domain families "awaiting" — then returns the bear to the
  course start. That panel is the proof's stand-in for the full
  world hop; no second world is faked.
- **Full-game scope notes (standing, from this round):** every
  SpriteHollow family appears in the full game across its domain
  worlds, each with its Beardex page, habitat and skill; the
  gameplay loop is travel to a world → explore its levels → find
  the families who live there → catch them, fill the Beardex,
  battle with your buddy to each level's boss — Solo's phrase
  for the design goal: the **"unlimited-ness of gameplay"** the
  roster × worlds structure creates. **Every level ends with a
  boss**, and the standing level structure is **boss → portal →
  next world**, world after world (flag → portal on boss-less
  levels).
- **Full-game scope note (Solo, 2026-12-25 — the runner games'
  level sets):** Super Bear Rush also gets the **Puffle Rush and
  Candy Rush level sets** — their themes and worlds become
  **explorable 3D levels** in Super Bear Rush that the player can
  roam and explore freely, **not runner tracks**. They join the
  SpriteHollow worlds structure above as more places to travel
  to, explore, catch puffles in and fill the Beardex from.
  (Scope note only — the proof course itself is unchanged by it;
  see also "Runner level styles" in the scope sketch below.)
- New screenshots: `3d-proof-interior-house.png` (inside the
  cream house — rug, table, chairs, lamp light, the bear on the
  rug), `3d-proof-interior-keep.png` (the great hall — long
  table, goblets, banners, treasure, the Heart Jar in the
  corner), `3d-proof-item-find.png` (the bear by the Honey Pot
  in the tan house, HEALTH 2/3), `3d-proof-catch.png` (the
  moment Bobble is caught — "CAUGHT BOBBLE!", counter at 1),
  `3d-proof-beardex.png` (the Beardex open on Classic Puffies,
  Bobble's entry complete), `3d-proof-beardex-skill.png` (the
  Sprite family pages — skill lines, Fire Sprite Puffle caught),
  `3d-proof-boss.png` (the boss fight — health bar dented, bear
  and Fire buddy facing the giant), `3d-proof-portal.png` (the
  glowing brick ring, bear about to step through). All previous
  screenshots were re-captured unchanged in framing.
- Smoke: the full suite is green with **zero script errors** —
  every round-8 check still passing plus all the round-9 checks
  above; final line `flag_cleared=true`, pickups **106**.

## Revision round 10 (Solo: "make the portal look like a REAL portal" + the ceiling rule)

Two verdicts from Solo on the round-9 screenshots, both fixed:

- **THE PORTAL LOOKS LIKE A PORTAL NOW.** Solo's round brick
  ring stays exactly as designed — what changed is what fills
  it. The flat gold disc is gone; the ring now holds a real
  energy surface, all original shader work
  (`assets/portal_swirl.gdshader` + `assets/portal_halo.gdshader`):
  a **swirling cyan vortex** — three spiral arms turning around
  a bright white-cyan core, with a lit rim where the energy
  meets the bricks — drawn fully opaque inside the ring, so it
  occludes whatever stands behind it like a real doorway. A
  soft **additive halo** bleeds glow past the ring's silhouette
  (the renderer is GL Compatibility, so there is no post-process
  bloom; the halo is the in-world half of the glow), the
  portal's **OmniLight turned cyan** and spills real light onto
  the ground and bricks in front of it, and **spark motes**
  (GPUParticles3D) rise off the rim while the portal waits.
  The three states read at a glance: **locked** = the swirl
  asleep — dark slate, barely turning, a faint shimmer at most,
  no halo, no motes, no light; **open** = full glow, spin,
  halo, motes and the breathing pulse (light + shader intensity
  pulse together); **entry** = a flare burst (light spike,
  intensity spike, the FX swell, cyan spark burst) and then the
  ring is gone, exactly as round 9 behaved. Both gate rules are
  untouched and still proven: `portal_locked_before_boss=true`,
  `portal_open_after_boss=true`, `portal_travel=true`,
  `portal_flag_gate=true`. New comparison screenshots, same
  camera as round 9: `3d-proof-portal.png` (open) and
  `3d-proof-portal-locked.png` (dormant).
- **EVERY ENCLOSED SPACE HAS A CEILING NOW.** Solo, on the
  round-9 house interior: "It's supposed to have a ceiling.
  You're not supposed to see the next coin over your head."
  Because the roof hides while the bear is inside, the rooms
  were open to the sky — you could see out over the walls, and
  the roof coins floating above. Each interior now has a real
  ceiling: a face-down skin just under the roof at the top of
  the walls, spanning wall to wall (warm timber in the houses
  and the keep's great hall, a finished stone skin in the
  castle room), lit by the room's own lamps and torches. From
  inside, it reads as a proper ceiling and blocks any view of
  sky or outside objects overhead; from above it is culled
  away, so the close-in interior camera and the roof-hide
  behaviour work exactly as before, and rooftop traversal is
  untouched (`rooftop_traverse=true`, `enter_house=true`,
  `enter_keep=true` still). **The cave got the same
  treatment:** its rock ceiling skin is now deliberately
  oversized — wider than the corridor (edges tucked into both
  rock blocks), longer (running in under both mouth lintels),
  its top overlapping the cap slab — so no seam lets sky show
  through overhead while inside; cave traversal and the hidden
  puffles are untouched (`cave_through=true`). New smoke check:
  `ceilings_present=true` — the suite stands the bear in a
  house, the keep, the castle room and the cave and confirms a
  registered ceiling is overhead in each. Re-captured:
  `3d-proof-interior-house.png`, `3d-proof-interior-keep.png`
  (framed a touch higher so the timber ceiling shows), and a
  new `3d-proof-cave-ceiling.png` from inside the corridor.
- **Full-game scope note (standing rule, Solo 2026-12-25 —
  the enclosure rule):** every enclosed space in ANY level of
  the full game — houses, keeps, castle rooms, caves,
  **underwater caves**, tunnels, any interior at all — has a
  real ceiling/enclosure overhead while the player is inside
  it. From inside an enclosed space you never see the sky or
  outside objects through the top. (This proof applies it to
  the spaces that exist here: the three houses, the fortress
  keep, the castle room, the hill cave — and the green arch
  tunnel already reads enclosed by construction.)
- **Full-game scope note (Solo, 2026-12-25 — branching
  worlds):** the Puffle Rush / Candy Rush level sets in Super
  Bear Rush are explorable 3D worlds where **all the different
  places in those places branch off** — each place branches
  into further explorable places, so worlds and levels open
  outward like branches rather than running in one straight
  line. (Scope note only — no proof-course change.)
- **Full-game scope note (Solo, 2026-12-25 — the union
  game):** ALL the different features from **SpriteHollow,
  Candy Rush and Puffle Rush** go into Super Bear Rush — it is
  the union game carrying all three games' features, alongside
  the level sets, the branching explorable worlds, the puffle
  roster and the Beardex already noted. (Scope note only — no
  proof-course change.)

## If Solo says yes: full-game scope sketch

- Longer levels and more of them, across the same 6 worlds as the 2D
  game (Honey Meadow, Candy Caves, Crystal Cliffs, Spooky Pines, Sky
  Den, Lava Bear Den), with this proof course as the quality bar.
- **Traversal principle (Solo, round 3 — SCOPE NOTE, proof slice only
  built so far)**: Mario-series-style traversal and play throughout —
  terrain is for walking on: hills and landforms are real climbable
  ground, tunnels pass through them, water is for swimming in,
  climbing, secrets tucked into the terrain itself. The proof round
  carries one slice of it (walkable terraced hill + through-tunnel,
  bridge over a swimmable river, the swim dip); the full game builds
  it everywhere. **World variety** likewise follows the Mario series'
  spread — grass, water, cave, snow, lava, sky worlds — all
  re-imagined in Super Bear Rush's own original bear style. Standing
  IP line: inspiration only — no Nintendo assets, names, layouts, or
  music.
- **The 2D fold-in (merge decision)**: the full game carries over Super
  Bear Run's content as 3D courses — its 24 levels across the 6 worlds,
  gold coins + pink/purple/black coin sets + 3 Star Coins per level,
  Paw Blocks, Den Tunnels, Bear Flag goals, Rally vs Ghost, Remix
  Endless, the Bear Den Builder, and the 20 unlockable characters +
  puffle roster.
- **Runner level styles**: every distinct level DESIGN/theme from
  Candy Rush (**115 designs**) and Puffle Rush (**92 level types**)
  becomes a course style/theme family in Super Bear Rush — same names,
  palettes, decor and collectible flavour, rebuilt as 3D platform
  courses. (The runner levels are lane-runner layouts and don't
  transfer 1:1; the designs do.) A content plan in families/worlds,
  not 1,400 literal courses. **Solo's framing (2026-12-25): these
  level sets arrive as explorable 3D levels the player roams and
  explores — not runner tracks; the runner layouts stay behind,
  and the themes/worlds are what carry over.**
- Secret areas in every course, plus secret bonus levels.
- **Sprite variety in levels**: levels are populated by the wide
  puffle/sprite cast (the 487-puffle roster) as background characters,
  set dressing and enemy variety, varying level to level rather than
  the same two blobs everywhere — as scenery and encounters, **not**
  as followers (see the no-companions rule below).
- A properly modelled animated bear (see honest notes), with the
  character step-up: second playable bear, customisation (below).
- Touch controls + gamepad for the Android build.
- **Colored puffle powers — PICKUPS, not followers** (Solo's
  correction): a puffle sitting in a level is a **pickup** — "grab a
  colored puffle → get its color's power-up," instantly, with the same
  swap/wear-off rules as the block powers. No trail of helper puffles,
  no connecting mechanic. Draft mapping (Solo can re-pick later;
  original names/mechanics, no Sega Wisp designs or names):
  Red → fire dash burst; Blue → swim/ice power; Yellow → lightning
  speed + magnet coins; Pink → floaty hover jump; Green → super
  bounce; Purple → shadow powers (shadow roll through grates/low
  gaps, and the shadow clone below); White/Crystal → glow shield.
  The 487-puffle roster gives this system a deep bench of colors.
- **Level completion = THREE STARS; hidden puffles = the BONUS**
  (Solo, round 6): every level carries exactly **three stars**, and
  completing a level means completing its three stars — the stars
  are the goal, earned across the level's feats and areas (finishing
  the course, exploration finds, challenge feats). Separately,
  **different types of puffles are hidden inside each level** for
  the player to search out and FIND; grabbing one grants its
  color's power on the spot (above), and found puffles unlock as
  pets/mementos in the Den (below). Finding **all** the hidden
  puffles in a level is a **bonus — never required to finish**.
  Stars = the goal, puffles = the hidden bonus. The proof course
  carries the shape of it: its three Star Coins are the level's
  three stars, and three hidden puffles (crystal at the cave's end,
  red on the climbable mountain, yellow across the lake bridge)
  are the bonus, tracked on the HUD as PUFFLES 0/3.
- **DESIGN RULE — no companions** (Solo): no free-roaming companion
  followers anywhere in Super Bear Rush. Solo did not like the
  companion/follower code in their last game ("it didn't work right,
  it was scattered"). The ONE exception is the **shadow clone**.
- **Shadow clone** (anime-style): a translucent dark copy of the BEAR
  ITSELF that mirrors the bear's exact movements — a deterministic
  echo of the player's own inputs, no independent AI, no wandering.
  It runs **side by side** with the bear, offset on its own parallel
  path, shoulder to shoulder — NOT trailing behind. When the bear
  runs, the clone runs beside him; when the bear tucks and rolls, the
  clone rolls beside him too. It can hit enemies and weigh down
  switches alongside the bear, and it **collects the coins and
  power-ups on its own path** — everything the clone touches counts
  for the player. Recorded as a power (the purple/shadow puffle slot).
- **Shadow clone is a Rush-family feature**: the same clone belongs in
  **Super Bear Rush, Puffle Rush, and Candy Rush** — in each, a shadow
  clone of the roller runs/rolls on the parallel path beside the
  player, mirroring them exactly and collecting the coins/power-ups on
  its path for the player. Same rules everywhere: mirrors the player,
  runs beside not behind, no independent companion AI.
- **Full bear customisation** (Solo: "customize your character to the
  T — just like you [lilbear]"): a character customiser with fur
  color, scarf color, **shoes — styles + colors, not just the default
  red** — clothing items (hoodies, shirts, pants) each with color
  choices, hats (caps, crowns, beanies…), glasses and accessories.
  The chosen look saves and carries into every course, and applies to
  the second playable bear too, each with their own saved look. The
  inspiration is personal: Solo customised lilbear's own look the same
  way (red-and-black dreadlocks in a ponytail, red-and-black glasses,
  black hoodie, red pants) — the customiser should feel that personal.
- **Puffle keepsakes**: puffles the player unlocks can be KEPT inside
  the game as little mementos/pets — a home space (the Bear Den / the
  castle room) where unlocked puffles live as tiny pets you can visit
  and look at; the collection made visible. **At-home pets in the den
  space only — they do NOT follow the bear through levels** (the
  no-companion rule stands; the shadow clone remains the only in-level
  double).
- **Puffle design source**: Super Bear Rush's puffles (pickups and Den
  pets alike) use **the 3D puffle design from Puffle Rush** — its
  in-game 3D puffles, including the alien puffle pass — recolored/
  reskinned per puffle from the roster. One consistent puffle look
  across the Rush family, not a new invented design. The full-game
  build starts by lifting that puffle model/design language from the
  Puffle Rush project.
- **Puffle roster = ALL of them**: every puffle from SpriteHollow AND
  Candy Rush AND Puffle Rush — the same deduped union the 2D game
  carries: **487 puffles (380 SpriteHollow Puffle Book + 40 unique to
  Candy Rush's 424 + 67 unique to Puffle Rush's 417)**, each keeping
  its own colors/look from its home game's data, all rendered in
  Puffle Rush's 3D puffle design.
- **Bright puffles (new set)**: a new puffle set inspired by Fortnite's
  new season — BRIGHT puffles (bright/neon colors, high-energy
  battle-season vibe) as puffle sprites/roster members. Inspiration
  only: original puffle designs in bright season-style colors — NO
  copied Fortnite skins, characters, names, or assets. The set is a
  **shared family addition across all four puffle games —
  SpriteHollow, Puffle Rush, Candy Rush, and Super Bear Rush** — each
  game getting it in its own art style.
- **Armyverse note (Solo's corrected decision)**: puffles DO go into
  Armyverse — **as PETS only**. All of them join Armyverse's pet
  system as pet creatures, alongside its 22 animal species; the
  player's own customised pets. Puffles appear in Armyverse ONLY as
  pets — still no puffle roster/pickup features there, and the bright
  set's roster homes remain the four puffle games. The puffle pets get
  **city-fitting animations**: idle, hop/waddle walk, following at the
  player's heel on sidewalks, sit/wait, nap, happy bounce. Honest
  note: Armyverse's current animal GLBs are static/low-poly, so
  animated puffle pets are a real work item for Armyverse's
  detailed-models pass, not a switch to flip. (This is an Armyverse
  plan note recorded here because this README holds the family notes;
  the bear game itself is unchanged by it.)
- From the fix-up round, still in scope: swimming + water levels as
  full level types; the item family grows (Bear Berry grow, Ember
  Berry fire, Honey Star glow, Honey Candy speed, Crystal Candy
  shield); level types — grass, water/underwater, candy, crystal,
  spooky, sky, snow/ice (slippery), lava, desert; a second playable
  bear in the Luigi role (taller, slimmer, higher floatier jump, own
  colors TBD); and a rideable mount buddy in the Yoshi role (original
  creature, signature move while ridden — a designed mount, not a
  follower companion).

## Companion Puffles — sprite rollout (2026-12-26)

Solo approved the sprite-inspired Companion Puffle look on 2026-12-26
("Okay you can add these. I like them.", fix pass 2 of
`~/workspace/puffle-sprite-preview/`) and directed the rollout. This
copy (`~/workspace/sbr-sprite-puffles/`) adds, per DESIGN.md §2–§6:

- **The 13 approved GLB models** in `assets/companions/` (Dripple /
  Emburr / Booberry / Paige × Classic / Frozen / Infinite + Mastered
  Dripple), stored as `.glb.b64` base64 text (see the storage note at
  the end of this README), decoded and loaded at runtime with
  GLTFDocument and fitted to puffle size. Verified mechanically by `tools/verify_models.py`: every
  model's body vertex positions are byte-identical to the source
  Puffle GLB, and face-region texels match the source atlas exactly
  (max diff 0) — one true body, clean skin, face untouched.
- **A Companion Puffles chapter in the Beardex**: 20 types × 8
  finishes = 160 data-driven entries (`assets/companion_data.json`,
  generated by `tools/gen_companion_data.py`) on top of the base
  591 entries / 96 families (totals now 751 / 97). Unseen =
  silhouette + "???"; extracted = stamped with its finish; Mastered
  = Mastered stamp. Only the 13 approved combos have 3D models —
  entries without a model show the Beardex portrait and use the
  primitive puffle visual in the Den; no unapproved model finishes
  were fabricated.
- **Extraction (§5)**: wild companions hide in the level's secret
  spots — Dripple Classic inside the Den Tunnel tube, Emburr Frozen
  under the river bridge, Booberry Infinite on the highest rooftop,
  Paige Classic behind the new lake waterfall (north shore). Coax,
  don't grab: approach slowly and a treat toss + hop-along builds
  trust until the puffle hops into the carrier and its Beardex page
  is stamped. Rush it (running or rolling up close) and it dives
  back into hiding — lost for that level attempt. Companions count
  toward the hidden-puffle bonus total (now 7) once per spot; the
  bonus is never required. After an extraction, one new young wild
  companion of the same type+finish wanders back to the spot once
  the bear leaves the area — the young half a duet pair needs.
- **The Puffle Glitch (§4)**: the Glitch Nest (fizzy static ring)
  sits on the secret ledge beneath the Den Tunnel tube. Raising is
  a minimal honest bond track: a fresh extraction is young (bond
  0/5); adventuring with the companion as battle buddy raises it
  (+1 per 20 coins gathered alongside, +2 for finishing the course
  together). Bring a young + a fully-raised companion of the same
  type+finish to the Nest and `play_static_duet()` masters BOTH:
  Mastered stamp, crown of light + glow trail as EFFECT layers
  (never baked into skin; Mastered Dripple uses its real mastered
  GLB), and the Mastered companion can be the battle buddy with the
  Mastered Sparkle (glow trail + bonus treat coins). The Nest gives
  the friendly humming hint when no pair is ready — never an error,
  never a cost, never takes a puffle away.
- Smoke: all round-10 lines still true, plus companion_chapter,
  companion_extraction, companion_spooked, companion_respawn_young,
  glitch_duet, mastered_buddy, companion_bonus_total and
  beardex_companions — all true, zero script errors.

## Repository storage note (.b64 files — Solo's choice, 2026-12-26)

This repo is pushed through a text-only path, so its binary files are
stored as base64 text — the same convention as Solo's Armyverse
project:

- **Models:** `assets/companions/*.glb.b64` (13 files). The game
  decodes them at runtime (`scripts/course.gd`, GLTFDocument — no raw
  `.glb` files are needed or referenced). Each one decodes
  byte-identical to the original `.glb`; recover one with
  `base64 -d <stem>.glb.b64 > <stem>.glb`.
- **Screenshots:** `screenshots/*.png.b64` (30 files) — see
  `screenshots/SCREENSHOTS.md`.

Everything in the project is in the repo in this text form; no file
was dropped.
