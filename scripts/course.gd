extends Node3D

const PuffleModelFactoryScript := preload("res://scripts/puffle_model_factory.gd")
const ArmyverseCosmosScript := preload("res://scripts/armyverse_cosmos.gd")
## Super Bear Run 3D proof — course builder.
## One continuous 3D-Land-style course, ~100 units long (the 2D game's
## levels are one ~16-unit screen): start plaza -> steps -> bridge over
## water -> Den Tunnel plateau -> enemy flats -> zigzag climb -> flag.
## SECRET: a hidden ledge tucked below the tunnel plateau's right edge,
## behind a hedge, holding the black Star Coin and a coin ring.

signal pickup_collected(kind: String)
signal flag_reached
signal paw_bonked
signal power_collected(item_kind: String)
# ROUND 9 signals
signal item_collected(kind: String)
signal puffle_caught(type_id: String)
signal boss_health_changed(hp: int, max_hp: int)
signal boss_defeated
signal portal_traveled(galaxy_id: int, world_id: int, dish_id: int)
signal dish_power_collected(dish_name: String)
# COMPANION PUFFLES (sprite rollout): extraction + glitch nest
signal companion_extracted(dex_id: String, spot: String)
signal companion_spooked(dex_id: String, spot: String)

# ROUND 2 palette (Solo: "too greeny, too lighty"). Round 1's grass was a
# lime-yellow green that the warm ambient washed even paler. Grass is now
# a deeper, richer mid-green with a dark shade tone and a light tone used
# for mow patches, so the ground has depth instead of one flat lime tone.
const GRASS := Color(0.09, 0.47, 0.13)
const GRASS_DARK := Color(0.045, 0.315, 0.09)
const GRASS_LIGHT := Color(0.17, 0.60, 0.18)
const DIRT := Color(0.40, 0.235, 0.105)
const WOOD := Color(0.52, 0.34, 0.16)
const TUNNEL_GREEN := Color(0.03, 0.44, 0.135)
const TUNNEL_GREEN_LIGHT := Color(0.15, 0.65, 0.20)
const GOLD := Color(0.98, 0.68, 0.05)
const PINK := Color(0.97, 0.40, 0.66)
const INK := Color(0.13, 0.13, 0.16)
const PURPLE := Color(0.58, 0.36, 0.82)
const POOL_SURFACE := -0.55
# ROUND 3 (Solo: "the water is not even on the actual level itself... the
# ground beneath the water is too low"): the river under the bridge is now
# a real channel IN the course — surface just below the bridge deck, a
# shallow sandy floor right under it — and the swim pool's floor rose to
# match. Water colours are muted natural teals, not electric blue.
const CHANNEL_SURFACE := 1.58
const SAND := Color(0.87, 0.76, 0.47)
const ROCK := Color(0.38, 0.30, 0.24)
const ROCK_DARK := Color(0.24, 0.19, 0.16)
# ROUND 4 (Solo: "more mountains inside the world"): snow for the high
# caps — the range's tall peaks and the climbable mountain's summit.
const SNOW := Color(0.95, 0.96, 1.0)
# ROUND 7: the warm pale haze the horizon wears (the same tone as
# main.gd's sky horizon colour and fog colour) — distant land is
# pre-blended toward it so the horizon reads as land through haze.
# ROUND 8: the haze is now main.gd's light steel-blue distance tone,
# and the pre-blends toward it are a light touch only (0.08–0.15,
# down from round 7's 0.26–0.40) — distant land keeps its real
# colours and reads SOLID, not as mist.
const HAZE := Color(0.70, 0.79, 0.89)

var _pickups: Array[Area3D] = []
var _power_items: Array[Area3D] = []
var _torches: Array[OmniLight3D] = []
var _sparkles: Array[MeshInstance3D] = []
var _enemies: Array[Area3D] = []
var _flag_cloth: Node3D
var _flag_done := false
var _bonk_ready_at := 0.0
var _t := 0.0

# ROUND 9 state: enterable buildings, explorable items, wild puffles,
# the battle buddy, the boss and the portal.
var _buildings: Array = [] ## {name, min: Vector2, max: Vector2, roof_top, roof_bodies}
var _last_interior := ""
var _items: Array[Area3D] = []
var _wilds: Array = [] ## {node, id, home, ground_y, skittish, fleeing, target, wait}
var _buddy: Node3D = null
var _buddy_type := ""
var _buddy_skill := ""
var _buddy_cd := 2.0
var _player_ref: Node3D = null
const BOSS_MAX_HP := 12
var _boss: Node3D = null
var _boss_hp := BOSS_MAX_HP
var _boss_state := "idle"
var _boss_t := 1.0
var _boss_pattern := 0
var _boss_vel := Vector3.ZERO
var _boss_hit_cd := 0.0
var _boss_stun_until := 0.0
var _boss_last_source := ""
var _boss_dead := false
var _boss_home := Vector3(0, 3.6, -88.3)
var _gate: StaticBody3D = null
var _gate_down := false ## the flag gate has sunk (boss defeat or capture staging)
var _portal: Node3D = null
var _portal_state := "locked" ## locked | open | gone
var _portal_mode := "boss" ## boss | flag (per-level setting)
var _portal_built_at := -10.0
var _flag_touch_at := -10.0
var _portal_light: OmniLight3D = null
var _portal_disc: MeshInstance3D = null
var _portal_brick_mat: StandardMaterial3D = null
var _portal_disc_mat: ShaderMaterial = null ## the swirl, OPEN state
var _portal_dormant_mat: ShaderMaterial = null ## the swirl, LOCKED state
var _portal_fx: Node3D = null ## swirl + halo + motes, flared on entry
var _portal_halo: MeshInstance3D = null
var _portal_halo_mat: ShaderMaterial = null
var _portal_motes: GPUParticles3D = null
var _portal_center := Vector3(3.6, 3.6, -93.0)
## ROUND 10: Solo's ceiling rule — every enclosed space registers
## its ceiling here ({name, min, max, y}); ceiling_overhead() is
## what the smoke suite asks while the bear stands inside.
var _ceilings: Array = []
## COMPANION PUFFLES state: wild companions in secret spots, the
## Glitch Nest, and the companion battle buddy's mastered flag.
var _companions: Array = [] ## {node, spot, id, home, ground_y, trust, state, generation, respawn_pending, treated}
var _buddy_mastered := false
var _sparkle_cd := 5.0
var _trail_cd := 0.0
var _nest_pos := Vector3(7.4, 1.15, -44)
var _cosmos_world_id := 1

func _ready() -> void:
	add_to_group("course")
	_build_course()
	_build_decor()
	_build_horizon()

## The camera (and the smoke test) ask this: is a position inside the
## Bear Den Keep's room? Room interior: x 7.6..13.4, z -67..-61, under
## the roof slab at y 3.4.
func is_inside_castle(pos: Vector3) -> bool:
	return pos.x >= 7.5 and pos.x <= 13.5 and pos.z >= -67.2 and pos.z <= -60.8 and pos.y < 3.3

## The player asks this every physics frame: a swim water surface height
## at a position, or a far-below sentinel when not over water. Four swim
## spots: the pond by the start plaza (shrunk in round 6), the river
## channel under the bridge (fall in, paddle to the sandy steps at
## either end), and round 6's two interior water bodies — the lake in
## the east meadow and the little pond in the west meadow.
func swim_surface_at(pos: Vector3) -> float:
	if pos.x >= -9.7 and pos.x <= -4.3 and pos.z >= -8.4 and pos.z <= 0.4:
		return POOL_SURFACE
	if pos.x >= -5.3 and pos.x <= 5.3 and pos.z >= -33.6 and pos.z <= -25.4:
		return CHANNEL_SURFACE
	if pos.x >= 36.2 and pos.x <= 51.8 and pos.z >= -69.8 and pos.z <= -58.2:
		return POOL_SURFACE # the lake
	if pos.x >= -61.2 and pos.x <= -53.8 and pos.z >= -67.2 and pos.z <= -60.8:
		return POOL_SURFACE # the west pond
	return -9999.0

## How many hidden puffles this course hides (round 6 — the bonus
## collectibles; the HUD shows found/total).
func puffle_total() -> int:
	var n := 0
	for area in _pickups:
		if is_instance_valid(area) and String(area.get_meta("kind")).begins_with("puffle"):
			n += 1
	# COMPANIONS: the hidden wild companions count toward the same
	# hidden-puffle BONUS total (finding them is a bonus, never a
	# requirement — the flag never checks this number).
	n += COMPANION_SPOTS.size()
	return n

## Is a position inside the hill tunnel west of the enemy flats? The
## corridor runs along z through the walkable hill: x -11.7..-9.3,
## z -69..-59, under the cap slab at y 2.0.
func is_inside_cave(pos: Vector3) -> bool:
	return pos.x >= -11.8 and pos.x <= -9.2 and pos.z >= -69.3 and pos.z <= -58.7 and pos.y < 2.1

# ---------------------------------------------------------------- platforms
func _platform(cx: float, top_y: float, cz: float, sx: float, sz: float, top_color: Color = GRASS) -> StaticBody3D:
	var body := StaticBody3D.new()
	var depth := 2.4
	var dirt := SBRUtil.box(Vector3(sx, depth, sz), SBRUtil.mat(DIRT, 0.95))
	dirt.position = Vector3(cx, top_y - 0.16 - depth * 0.5, cz)
	body.add_child(dirt)
	var grass := SBRUtil.box(Vector3(sx + 0.24, 0.17, sz + 0.24), SBRUtil.outlined_mat(top_color, 0.014))
	grass.position = Vector3(cx, top_y - 0.085, cz)
	body.add_child(grass)
	# mow patches: flat darker/lighter grass quads so a big lawn never
	# reads as one flat tone (deterministic per-platform placement)
	if top_color == GRASS and sx >= 4.0 and sz >= 4.0:
		var seed := int(absf(cx * 12.9898 + cz * 78.233)) % 4
		var patch_cols := [GRASS_DARK, GRASS_LIGHT]
		for i in range(3):
			var pw := clampf(sx * 0.34, 1.2, 3.2)
			var pd := clampf(sz * 0.30, 1.2, 3.0)
			var px := cx + (float((seed + i * 2) % 3) - 1.0) * sx * 0.26
			var pz := cz + (float((seed + i) % 3) - 1.0) * sz * 0.26
			var patch := SBRUtil.box(Vector3(pw, 0.035, pd), SBRUtil.mat(patch_cols[(seed + i) % 2], 0.95))
			patch.position = Vector3(px, top_y + 0.012, pz)
			body.add_child(patch)
	var shape := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(sx, depth + 0.17, sz)
	shape.shape = b
	shape.position = Vector3(cx, top_y - (depth + 0.17) * 0.5 + 0.0, cz)
	body.add_child(shape)
	add_child(body)
	return body

func _solid_box(size: Vector3, pos: Vector3, material: Material, collide: bool = true) -> StaticBody3D:
	var body := StaticBody3D.new()
	var mi := SBRUtil.box(size, material)
	body.add_child(mi)
	if collide:
		var shape := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = size
		shape.shape = b
		body.add_child(shape)
	body.position = pos
	add_child(body)
	return body

func _deco_box(size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var mi := SBRUtil.box(size, material)
	mi.position = pos
	add_child(mi)
	return mi

# ------------------------------------------------------------------ pickups
func _make_pickup(kind: String, pos: Vector3) -> Area3D:
	var area := Area3D.new()
	area.position = pos
	area.set_meta("kind", kind)
	area.set_meta("base_y", pos.y)
	area.set_meta("phase", randf() * TAU)
	var shape := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.85 if kind != "coin" else 0.6
	shape.shape = s
	area.add_child(shape)
	var gold_mat := SBRUtil.outlined_mat(GOLD, 0.010, 0.35)
	gold_mat.emission_enabled = true
	gold_mat.emission = GOLD
	gold_mat.emission_energy_multiplier = 0.85
	match kind:
		"coin":
			var c := SBRUtil.cylinder(0.30, 0.30, 0.09, gold_mat, 20)
			c.rotation.x = PI / 2.0
			area.add_child(c)
			# bright glint dot so every coin sparkles as it spins
			var glint := SBRUtil.sphere(0.055, SBRUtil.mat(Color(1, 1, 1), 0.4, 1.4))
			glint.position = Vector3(0.13, 0.14, 0.055)
			c.add_child(glint)
		"star_gold":
			var star := MeshInstance3D.new()
			star.mesh = SBRUtil.star_mesh(0.72, 0.33, 0.16)
			star.material_override = gold_mat
			area.add_child(star)
		"star_pink", "star_black":
			var disc_mat := SBRUtil.outlined_mat(PINK if kind == "star_pink" else INK, 0.008, 0.4)
			var disc := SBRUtil.cylinder(0.48, 0.48, 0.10, disc_mat, 28)
			disc.rotation.x = PI / 2.0
			area.add_child(disc)
			var star := MeshInstance3D.new()
			star.mesh = SBRUtil.star_mesh(0.30, 0.135, 0.15)
			star.material_override = SBRUtil.mat(Color(0.98, 0.98, 0.98), 0.5)
			area.add_child(star)
		"puffle_red", "puffle_yellow", "puffle_crystal":
			_build_puffle_visual(area, kind)
	area.body_entered.connect(_on_pickup_body.bind(area))
	area.add_to_group("pickup")
	add_child(area)
	_pickups.append(area)
	return area

func _on_pickup_body(body: Node3D, area: Area3D) -> void:
	if not body.is_in_group("player"):
		return
	if not is_instance_valid(area) or area.is_queued_for_deletion():
		return
	_pickups.erase(area)
	emit_signal("pickup_collected", String(area.get_meta("kind")))
	area.queue_free()

## A hidden puffle (round 6): a little round fluff ball in its roster
## colour — squashed sphere body, pale belly patch, a hair tuft and
## two eyes — from the same primitives as everything else. The full
## game uses Puffle Rush's 3D puffle design (see the README scope
## notes); the proof's stand-in keeps the silhouette and the colours.
func _build_puffle_visual(area: Area3D, kind: String) -> void:
	var body_col := Color(0.92, 0.22, 0.18) # red
	var tuft_col := Color(0.98, 0.45, 0.20)
	if kind == "puffle_yellow":
		body_col = Color(0.98, 0.78, 0.14)
		tuft_col = Color(0.98, 0.88, 0.30)
	elif kind == "puffle_crystal":
		body_col = Color(0.82, 0.93, 0.99)
		tuft_col = Color(0.55, 0.85, 0.95)
	var body := SBRUtil.sphere(0.34, SBRUtil.outlined_mat(body_col, 0.010, 0.55), Vector3(1, 0.88, 1))
	area.add_child(body)
	var belly := SBRUtil.sphere(0.23, SBRUtil.mat(Color(0.99, 0.97, 0.92), 0.6), Vector3(1, 0.85, 0.55))
	belly.position = Vector3(0, -0.06, 0.22)
	area.add_child(belly)
	# hair tuft: three little spikes on top
	for off in [Vector3(0, 0.36, 0), Vector3(0.10, 0.32, 0.04), Vector3(-0.10, 0.32, -0.03)]:
		var tuft := SBRUtil.cylinder(0.015, 0.05, 0.16, SBRUtil.outlined_mat(tuft_col, 0.006, 0.6), 8)
		tuft.position = off
		tuft.rotation.z = -off.x * 2.2
		area.add_child(tuft)
	# eyes on the front (the pickup slowly spins, like the coins do)
	for ex in [-0.12, 0.12]:
		var white := SBRUtil.sphere(0.075, SBRUtil.mat(Color(0.99, 0.99, 0.99), 0.35))
		white.position = Vector3(ex, 0.08, 0.28)
		area.add_child(white)
		var pupil := SBRUtil.sphere(0.038, SBRUtil.mat(Color(0.10, 0.09, 0.10), 0.3))
		pupil.position = Vector3(ex, 0.08, 0.345)
		area.add_child(pupil)
	if kind == "puffle_crystal":
		# a soft glow so the crystal puffle reads in dim corners
		var glow := OmniLight3D.new()
		glow.light_color = Color(0.65, 0.88, 0.98)
		glow.light_energy = 0.5
		glow.omni_range = 2.2
		area.add_child(glow)

# ------------------------------------------------------------------ items (ROUND 9)
## Explorable ITEMS (Solo: "find different items: health items and
## heal items and all different types of stuff that can help you,
## while you explore"). Original berry/honey-themed finds, tucked
## inside the new interiors and out in the world's corners — none
## of them required to finish. Effects live in main.gd (hearts,
## boosts) and player.gd; the course just places and reports them.
##   honey_pot       — a big heal (2 hearts)
##   berry_bunch     — a small heal (1 heart)
##   heart_jar       — +1 max heart (and mends 1)
##   honey_treat     — a Honey Star treat: brief speed boost
##   crystal_candy   — restores the crystal shield power
func _make_item(kind: String, pos: Vector3) -> Area3D:
	var area := Area3D.new()
	area.position = pos
	area.set_meta("kind", kind)
	area.set_meta("base_y", pos.y)
	area.set_meta("phase", randf() * TAU)
	var shape := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.8
	shape.shape = s
	area.add_child(shape)
	match kind:
		"honey_pot":
			var pot := SBRUtil.cylinder(0.24, 0.31, 0.42, SBRUtil.outlined_mat(Color(0.72, 0.42, 0.22), 0.010), 14)
			area.add_child(pot)
			var honey := SBRUtil.sphere(0.21, SBRUtil.mat(Color(1.0, 0.72, 0.15), 0.25, 1.1), Vector3(1, 0.45, 1))
			honey.position = Vector3(0, 0.20, 0)
			area.add_child(honey)
			var dipper := SBRUtil.cylinder(0.03, 0.03, 0.4, SBRUtil.mat(Color(0.55, 0.36, 0.16), 0.8), 8)
			dipper.position = Vector3(0.10, 0.32, 0)
			dipper.rotation.z = -0.5
			area.add_child(dipper)
		"berry_bunch":
			var stem := SBRUtil.cylinder(0.02, 0.03, 0.3, SBRUtil.mat(Color(0.3, 0.45, 0.15), 0.9), 6)
			stem.position = Vector3(0, 0.22, 0)
			stem.rotation.z = 0.4
			area.add_child(stem)
			var leaf := SBRUtil.sphere(0.13, SBRUtil.mat(Color(0.25, 0.6, 0.2), 0.7), Vector3(1, 0.35, 0.6))
			leaf.position = Vector3(0.10, 0.36, 0)
			area.add_child(leaf)
			var cols := [Color(0.85, 0.15, 0.2), Color(0.5, 0.2, 0.62), Color(0.85, 0.15, 0.2), Color(0.95, 0.35, 0.3), Color(0.5, 0.2, 0.62)]
			var offs := [Vector3(0, 0.02, 0), Vector3(0.13, -0.05, 0.05), Vector3(-0.12, -0.05, 0.06), Vector3(0.05, -0.06, -0.11), Vector3(-0.06, -0.13, -0.02)]
			for i in range(5):
				var berry := SBRUtil.sphere(0.105, SBRUtil.outlined_mat(cols[i], 0.006, 0.35))
				berry.position = offs[i]
				area.add_child(berry)
		"heart_jar":
			var glass_mat := StandardMaterial3D.new()
			glass_mat.albedo_color = Color(0.75, 0.9, 1.0, 0.35)
			glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			glass_mat.roughness = 0.15
			var jar := SBRUtil.cylinder(0.23, 0.25, 0.5, glass_mat, 14)
			area.add_child(jar)
			var heart_mat := SBRUtil.mat(Color(0.92, 0.12, 0.22), 0.35, 0.9)
			for hx in [-0.075, 0.075]:
				var lobe := SBRUtil.sphere(0.095, heart_mat)
				lobe.position = Vector3(hx, 0.06, 0)
				area.add_child(lobe)
			var point := SBRUtil.cylinder(0.155, 0.02, 0.24, heart_mat, 4)
			point.position = Vector3(0, -0.08, 0)
			point.rotation.y = PI * 0.25
			area.add_child(point)
			var lid := SBRUtil.cylinder(0.25, 0.25, 0.07, SBRUtil.outlined_mat(GOLD, 0.006, 0.3), 14)
			lid.position = Vector3(0, 0.28, 0)
			area.add_child(lid)
		"honey_treat":
			var star := MeshInstance3D.new()
			star.mesh = SBRUtil.star_mesh(0.34, 0.16, 0.09)
			var sm := SBRUtil.outlined_mat(Color(1.0, 0.72, 0.15), 0.006, 0.3)
			sm.emission_enabled = true
			sm.emission = Color(1.0, 0.72, 0.15)
			sm.emission_energy_multiplier = 0.7
			star.material_override = sm
			area.add_child(star)
		"puffle_egg":
			var shell := SBRUtil.sphere(0.34, SBRUtil.outlined_mat(Color(0.96, 0.87, 0.65), 0.012, 0.35), Vector3(0.82, 1.18, 0.82))
			area.add_child(shell)
			var band := SBRUtil.sphere(0.25, SBRUtil.outlined_mat(Color(0.97, 0.42, 0.68), 0.008, 0.5), Vector3(1.0, 0.42, 0.92))
			band.position = Vector3(0, 0.02, 0.015)
			area.add_child(band)
			var fleck := SBRUtil.sphere(0.07, SBRUtil.mat(Color(1.0, 0.96, 0.78), 0.25, 0.9))
			fleck.position = Vector3(0.10, 0.20, 0.24)
			area.add_child(fleck)
		"crystal_candy":
			var cm := SBRUtil.mat(Color(0.55, 0.85, 0.98), 0.3, 0.8)
			for off in [Vector3(0, 0.1, 0), Vector3(0.16, 0.02, 0.08), Vector3(-0.15, 0.0, -0.06)]:
				var spike := SBRUtil.cylinder(0.02, 0.11, 0.42, cm, 6)
				spike.position = off
				spike.rotation.z = -off.x * 1.2
				area.add_child(spike)
			var base := SBRUtil.sphere(0.16, SBRUtil.outlined_mat(Color(0.82, 0.93, 0.99), 0.008), Vector3(1, 0.6, 1))
			base.position = Vector3(0, -0.12, 0)
			area.add_child(base)
	area.body_entered.connect(_on_item_body.bind(area))
	area.add_to_group("item")
	add_child(area)
	_items.append(area)
	return area

func _on_item_body(body: Node3D, area: Area3D) -> void:
	if not body.is_in_group("player"):
		return
	if not is_instance_valid(area) or area.is_queued_for_deletion():
		return
	_items.erase(area)
	emit_signal("item_collected", String(area.get_meta("kind")))
	area.queue_free()

## Where the round-9 items hide: inside the houses and the keep,
## and out in the world's corners (roofs, cave, mountain, dock,
## pond shore, stone circle). Called at the end of _build_course.
func _build_items() -> void:
	# inside the houses
	_make_item("berry_bunch", Vector3(34.2, 0.55, -43.6)) # B1, by the shelf
	_make_item("honey_pot", Vector3(43.1, 0.55, -40.7)) # B2, by the rug
	_make_item("crystal_candy", Vector3(46.9, 0.55, -53.9)) # B3, back corner
	_make_item("honey_treat", Vector3(43.0, 0.55, -48.95)) # B3, by the lamp
	# inside the two castles
	_make_item("heart_jar", Vector3(9.6, 0.55, -66.4)) # Bear Den Keep treasure
	_make_item("heart_jar", Vector3(62.1, 0.55, -105.2)) # fortress keep treasure
	_make_item("honey_pot", Vector3(66.3, 0.55, -100.3)) # fortress keep hall
	# out in the world
	_make_item("berry_bunch", Vector3(-10.5, 0.55, -64.0)) # in the cave tunnel
	_make_item("berry_bunch", Vector3(59.9, 0.55, -61.3)) # stone circle edge
	_make_item("berry_bunch", Vector3(-33.0, 3.95, -63.8)) # mountain tier 2
	_make_item("honey_treat", Vector3(40.0, 0.5, -57.9)) # the lake dock
	_make_item("honey_treat", Vector3(57.6, 0.6, -95.6)) # fortress courtyard
	_make_item("crystal_candy", Vector3(-53.65, 0.3, -64.0)) # west pond shore
	# Three discoverable Puffle eggs: tucked into a house, the Bear Den Keep,
	# and the hill cave. They are carried to the pause-menu hatchery.
	_make_item("puffle_egg", Vector3(46.1, 0.55, -53.0)) # house loft corner
	_make_item("puffle_egg", Vector3(11.8, 0.55, -65.2)) # Bear Den Keep alcove
	_make_item("puffle_egg", Vector3(-10.5, 0.55, -67.1)) # cave recess

# ------------------------------------------------------------------ wild puffles (ROUND 9)
## Wild puffles roaming Rainbow Meadows (Solo: "you can see
## different creatures and you can capture them"). The types are
## SOLO'S OWN SpriteHollow puffles — names, colours and facts come
## from SpriteHollow's collections (see assets/beardex_data.json);
## the battle skill each one brings is assigned from its
## SpriteHollow nature, and its Beardex skill line says so.
## They are NOT enemies: no damage, ever. The 3 hidden puffle
## pickups and their colour powers are a separate, older system
## and stay exactly where they were.
##   id / name / SpriteHollow skill -> battle effect as a buddy
##   Bobble (Classic Cheer)        -> cheer: the bear runs faster
##   Water Sprite Puffle (Healing Waters) -> splash: stuns foes
##   Earth Sprite Puffle (Treasure Sensing) -> digs up coins
##   Umbra (Nightfall)             -> shadow veil: bear untouchable
##   Prism (Prism Hide)            -> shield bubble for the bear
##   Dryad Puffle (Plant Growth)   -> healing pollen: mends a heart
##   Fire Sprite Puffle (Flame Burst)     -> fire spit: real damage
const ROAMING := [
	{"id": "pb_classic_common", "name": "Bobble", "body": Color(0.561, 0.788, 0.949), "tuft": Color(1.0, 0.827, 0.431), "home": Vector3(5.5, 0.0, 7.5), "skittish": false, "skill": "cheer"},
	{"id": "sp_water", "name": "Water Sprite Puffle", "body": Color(0.310, 0.765, 0.969), "tuft": Color(0.702, 0.898, 0.988), "home": Vector3(33.5, -0.30, -60.6), "skittish": false, "skill": "splash"},
	{"id": "sp_earth", "name": "Earth Sprite Puffle", "body": Color(0.631, 0.533, 0.498), "tuft": Color(0.545, 0.765, 0.290), "home": Vector3(-24.5, 0.02, -54.6), "skittish": false, "skill": "treasure"},
	{"id": "pb_shadow_common", "name": "Umbra", "body": Color(0.290, 0.247, 0.420), "tuft": Color(0.420, 0.360, 0.580), "home": Vector3(-10.5, 0.02, -55.4), "skittish": true, "skill": "veil"},
	{"id": "pb_crystal_common", "name": "Prism", "body": Color(0.561, 0.914, 1.0), "tuft": Color(0.750, 0.950, 1.0), "home": Vector3(55.5, -0.04, -59.3), "skittish": false, "skill": "shield"},
	{"id": "mp_forestguardian_dryad", "name": "Dryad Puffle", "body": Color(0.498, 0.690, 0.412), "tuft": Color(0.850, 0.550, 0.650), "home": Vector3(24.0, -0.05, -79.0), "skittish": false, "skill": "pollen"},
	{"id": "sp_fire", "name": "Fire Sprite Puffle", "body": Color(1.0, 0.439, 0.263), "tuft": Color(1.0, 0.620, 0.150), "home": Vector3(57.0, -0.04, -86.5), "skittish": true, "skill": "fire"},
]

func roaming_types() -> Array:
	return ROAMING

## A puffle visual as a free-standing node — the same construction
## as the hidden-puffle pickups (round body, pale belly, hair tuft,
## eyes), in any SpriteHollow palette.
func _make_puffle_visual(body_col: Color, tuft_col: Color) -> Node3D:
	var root := Node3D.new()
	var body := SBRUtil.sphere(0.34, SBRUtil.outlined_mat(body_col, 0.010, 0.55), Vector3(1, 0.88, 1))
	root.add_child(body)
	var belly := SBRUtil.sphere(0.23, SBRUtil.mat(Color(0.99, 0.97, 0.92), 0.6), Vector3(1, 0.85, 0.55))
	belly.position = Vector3(0, -0.06, 0.22)
	root.add_child(belly)
	for off in [Vector3(0, 0.36, 0), Vector3(0.10, 0.32, 0.04), Vector3(-0.10, 0.32, -0.03)]:
		var tuft := SBRUtil.cylinder(0.015, 0.05, 0.16, SBRUtil.outlined_mat(tuft_col, 0.006, 0.6), 8)
		tuft.position = off
		tuft.rotation.z = -off.x * 2.2
		root.add_child(tuft)
	for ex in [-0.12, 0.12]:
		var white := SBRUtil.sphere(0.075, SBRUtil.mat(Color(0.99, 0.99, 0.99), 0.35))
		white.position = Vector3(ex, 0.08, 0.28)
		root.add_child(white)
		var pupil := SBRUtil.sphere(0.038, SBRUtil.mat(Color(0.10, 0.09, 0.10), 0.3))
		pupil.position = Vector3(ex, 0.08, 0.345)
		root.add_child(pupil)
	return root

func _build_wilds() -> void:
	for r in ROAMING:
		var node := Node3D.new()
		node.position = r["home"]
		var vis := _make_puffle_visual(r["body"], r["tuft"])
		vis.position.y = 0.34 # the visual's origin is its centre
		node.add_child(vis)
		node.add_to_group("wild_puffle")
		node.set_meta("type_id", String(r["id"]))
		add_child(node)
		_wilds.append({
			"node": node, "id": String(r["id"]), "home": r["home"],
			"ground_y": float((r["home"] as Vector3).y), "skittish": bool(r["skittish"]),
			"skill": String(r["skill"]), "fleeing": false,
			"target": r["home"], "wait": randf() * 2.0, "hop": randf() * TAU,
		})

func _player() -> Node3D:
	if _player_ref == null or not is_instance_valid(_player_ref):
		_player_ref = get_tree().get_first_node_in_group("player") as Node3D
	return _player_ref

## Wander / flee step for the wild puffles, called from _process.
func _update_wilds(delta: float) -> void:
	var bear := _player()
	for w in _wilds:
		var node := w["node"] as Node3D
		if not is_instance_valid(node):
			continue
		var fleeing := false
		var move_dir := Vector3.ZERO
		var speed := 0.0
		if bear != null:
			var to_bear := bear.global_position - node.global_position
			to_bear.y = 0
			var bear_speed := 0.0
			if bear is CharacterBody3D:
				var bv := (bear as CharacterBody3D).velocity
				bear_speed = Vector2(bv.x, bv.z).length()
			# skittish puffles bolt when the bear RUNS at them; a bear
			# who walks up gently (or stands still) doesn't scare them
			if bool(w["skittish"]) and to_bear.length() < 4.5 and bear_speed > 3.2:
				fleeing = true
				move_dir = -to_bear.normalized()
				speed = 5.2
		w["fleeing"] = fleeing
		if not fleeing:
			if float(w["wait"]) > 0.0:
				w["wait"] = float(w["wait"]) - delta
			else:
				var target := w["target"] as Vector3
				var to := target - node.global_position
				to.y = 0
				if to.length() < 0.25:
					var home := w["home"] as Vector3
					w["target"] = home + Vector3(randf_range(-3.0, 3.0), 0, randf_range(-3.0, 3.0))
					w["wait"] = randf_range(0.8, 3.0)
				else:
					move_dir = to.normalized()
					speed = 1.5
		if speed > 0.0:
			node.global_position += move_dir * speed * delta
			node.rotation.y = lerp_angle(node.rotation.y, atan2(move_dir.x, move_dir.z), delta * 8.0)
			w["hop"] = float(w["hop"]) + delta * 7.0
			node.position.y = float(w["ground_y"]) + absf(sin(float(w["hop"]))) * 0.13
		else:
			node.position.y = float(w["ground_y"]) + sin(_t * 2.0 + float(w["hop"])) * 0.02

## The player asks this when a Honey Orb lands somewhere: is a wild
## puffle within reach of the orb? A puffle that is bolting dodges
## (the orb is spent); a calm one is CAUGHT — sparkle poof, happy
## bounce, and off it goes to the collection (the Beardex, and in
## the full game a pet in the Den). Returns true if the orb hit.
func attempt_catch_at(pos: Vector3) -> bool:
	for i in range(_wilds.size()):
		var w: Dictionary = _wilds[i]
		var node := w["node"] as Node3D
		if not is_instance_valid(node):
			continue
		# measure to the puffle's body centre, not its ground point
		if (node.global_position + Vector3(0, 0.4, 0)).distance_to(pos) > 1.35:
			continue
		if bool(w["fleeing"]):
			# it dodges: a startled hop away from the bear
			var bear := _player()
			var away := node.global_position - (bear.global_position if bear != null else pos)
			away.y = 0
			w["target"] = node.global_position + away.normalized() * 4.0
			w["wait"] = 0.0
			return true
		_wilds.remove_at(i)
		_catch_sequence(node, String(w["id"]))
		return true
	return false

func _catch_sequence(node: Node3D, type_id: String) -> void:
	_burst(node.global_position + Vector3(0, 0.4, 0), Color(1.0, 0.8, 0.3), 9)
	var tw := create_tween()
	tw.tween_property(node, "position:y", node.position.y + 0.55, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "position:y", node.position.y, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(node, "scale", Vector3(1.25, 0.7, 1.25), 0.10)
	tw.tween_property(node, "scale", Vector3(0.01, 0.01, 0.01), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(node.queue_free)
	emit_signal("puffle_caught", type_id)

## A little poof of sparkles (used by catches and buddy skills).
func _burst(at: Vector3, col: Color, count: int = 7) -> void:
	for i in range(count):
		var s := SBRUtil.sphere(0.06, SBRUtil.mat(col, 0.4, 1.2))
		s.position = at
		add_child(s)
		var dir := Vector3(randf_range(-1.0, 1.0), randf_range(0.4, 1.2), randf_range(-1.0, 1.0)).normalized()
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(s, "position", at + dir * randf_range(0.5, 0.95), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(s, "scale", Vector3(0.01, 0.01, 0.01), 0.45)
		tw.chain().tween_callback(s.queue_free)


# ------------------------------------------------------------------ companion puffles (SPRITE ROLLOUT)
## Companion Puffles (DESIGN.md §2-§6): the approved 13 GLB models
## (one true Puffle body, clean skin, face untouched — verified by
## tools/verify_models.py) enter the game here. Wild companions hide
## in the level's secret spots and are collected by EXTRACTION (§5):
## coax, don't grab — approach slowly (treat toss + a short hop-along
## as trust builds) and the puffle hops into the carrier; RUSH it
## (running or rolling up close) and it is spooked: it dives back
## into hiding and that level attempt loses it. Extraction is NOT
## the Honey Orb — roaming SpriteHollow puffles still use the orb.
## The Glitch Nest (§4) sits on the secret ledge under the Den
## Tunnel tube: bring a young + a fully-raised companion of the same
## type+finish there and play the Static Duet — BOTH come out
## Mastered (radiant finish, crown of light + glow trail as EFFECT
## layers, never baked into the skin).
const COMPANION_SPOTS := [
	{"spot": "tube", "id": "comp_dripple_classic", "model": "dripple_classic", "home": Vector3(0, 2.7, -44), "body": Color(0.31, 0.66, 0.88), "tuft": Color(0.75, 0.89, 0.97), "where": "inside the Den Tunnel tube"},
	{"spot": "bridge", "id": "comp_emburr_frozen", "model": "emburr_frozen", "home": Vector3(2.9, 1.12, -29.5), "body": Color(0.75, 0.89, 0.95), "tuft": Color(0.85, 0.93, 0.97), "where": "under the river bridge"},
	{"spot": "rooftop", "id": "comp_booberry_infinite", "model": "booberry_infinite", "home": Vector3(44.5, 4.42, -51.5), "body": Color(0.55, 0.40, 0.85), "tuft": Color(0.85, 0.75, 1.0), "where": "the highest rooftop"},
	{"spot": "waterfall", "id": "comp_paige_classic", "model": "paige_classic", "home": Vector3(44, -0.04, -71.9), "body": Color(0.31, 0.63, 0.55), "tuft": Color(1.0, 0.91, 0.66), "where": "behind the lake waterfall"},
]
## The source Puffle body's bounding box (measured from the GLB):
## the approved models share it exactly, so one fit serves all.
const BODY_MIN := Vector3(-1.622, -0.040, -1.503)
const BODY_MAX := Vector3(1.624, 2.961, 1.268)

func companion_spots() -> Array:
	var out: Array = []
	for c in COMPANION_SPOTS:
		out.append(String(c["spot"]))
	return out

func companion_state(spot: String) -> String:
	for c in _companions:
		if String(c["spot"]) == spot:
			return String(c["state"])
	return ""

func companion_home(spot: String) -> Vector3:
	for c in COMPANION_SPOTS:
		if String(c["spot"]) == spot:
			return c["home"]
	return Vector3.ZERO

func nest_position() -> Vector3:
	return _nest_pos

## Load an approved companion GLB at runtime and fit it to puffle
## size — feet on the ground, body proportions untouched. The models
## ship as .glb.b64 text (base64) because the GitHub push path is
## UTF-8-only — the same convention as the Armyverse work: the file
## is decoded here and imported with GLTFDocument. Each .glb.b64
## decodes byte-identical to the original .glb (recover it with
## `base64 -d <stem>.glb.b64 > <stem>.glb`).
func _load_companion_model(stem: String) -> Node3D:
	var path := "res://assets/companions/" + stem + ".glb.b64"
	if stem == "" or not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var raw := Marshalls.base64_to_raw(f.get_as_text().strip_edges())
	if raw.size() == 0:
		return null
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_buffer(raw, "", state) != OK:
		return null
	var scene := doc.generate_scene(state)
	if scene == null:
		return null
	var sc := 0.66 / (BODY_MAX.y - BODY_MIN.y)
	var centre := (BODY_MIN + BODY_MAX) * 0.5
	scene.scale = Vector3(sc, sc, sc)
	scene.position = Vector3(-centre.x * sc, -BODY_MIN.y * sc, -centre.z * sc)
	var wrap := Node3D.new()
	wrap.add_child(scene)
	return wrap

## The Mastered crown of light: an EFFECT layer floating over the
## puffle (a glowing gold ring + a soft light) — never part of the
## model's skin or body.
func _crown_of_light() -> Node3D:
	var root := Node3D.new()
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.13
	torus.outer_radius = 0.20
	torus.rings = 20
	torus.ring_segments = 8
	ring.mesh = torus
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.80, 0.25)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.78, 0.22)
	m.emission_energy_multiplier = 1.6
	ring.material_override = m
	ring.rotation.x = PI / 2.0
	root.add_child(ring)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.85, 0.4)
	light.light_energy = 0.55
	light.omni_range = 1.8
	root.add_child(light)
	root.position.y = 0.78
	return root

func _companion_visual(c: Dictionary, mastered: bool) -> Node3D:
	var vis: Node3D = null
	# SpriteHollow's 9,000 procedural species use one shared Candy Rush /
	# Puffle Rush GLB archetype per family, with individual palette and rarity.
	if c.has("species_id"):
		var factory := PuffleModelFactoryScript.new()
		vis = factory.build_for_species(
			int(c.get("species_id", 1)),
			int(c.get("family_id", -1)),
			String(c.get("rarity", "common"))
		)
	if vis == null:
		var stem := String(c.get("mastered_model", "")) if mastered else String(c.get("model", ""))
		if mastered and stem == "":
			stem = String(c.get("model", ""))
		vis = _load_companion_model(stem)
	if vis == null:
		vis = _make_puffle_visual(c.get("body", Color(0.55, 0.72, 0.92)), c.get("tuft", Color(0.9, 0.9, 1.0)))
		vis.position.y = 0.34
	if mastered:
		vis.add_child(_crown_of_light())
	return vis

## Runtime spawn hook for SpriteHollow's 300 families.
func spawn_spritehollow_species(species_data: Dictionary, at: Vector3) -> Node3D:
	var species_id := int(species_data.get("species_id", species_data.get("id", 1)))
	var family_id := int(species_data.get("family_id", species_data.get("familyId", ((species_id - 1) % 300) + 1)))
	var visual_data := species_data.duplicate(true)
	visual_data["species_id"] = species_id
	visual_data["family_id"] = family_id
	var node := Node3D.new()
	node.position = at
	node.add_child(_companion_visual(visual_data, false))
	node.add_to_group("wild_puffle")
	var type_id := "spritehollow_%04d" % species_id
	node.set_meta("type_id", type_id)
	add_child(node)
	_wilds.append({
		"node": node, "id": type_id, "home": at, "ground_y": at.y,
		"skittish": String(species_data.get("rarity", "common")) in ["mythic", "ancient", "divine", "cosmic", "celestial"],
		"skill": String(species_data.get("ability", "cheer")), "fleeing": false,
		"target": at, "wait": randf() * 2.0, "hop": randf() * TAU,
	})
	return node

func _spawn_companion(c: Dictionary, generation: int) -> void:
	var node := Node3D.new()
	node.position = c["home"]
	node.add_child(_companion_visual(c, false))
	node.add_to_group("wild_puffle")
	node.add_to_group("companion_wild")
	node.set_meta("type_id", String(c["id"]))
	add_child(node)
	_companions.append({
		"node": node, "spot": String(c["spot"]), "id": String(c["id"]),
		"home": c["home"], "ground_y": float((c["home"] as Vector3).y),
		"trust": 0.0, "state": "wild", "generation": generation,
		"respawn_pending": false, "treated": false, "data": c,
	})

func _build_companions() -> void:
	for c in COMPANION_SPOTS:
		_spawn_companion(c, 0)
	_build_waterfall()
	_build_glitch_nest()

## A small waterfall on the lake's north shore — rocks, a falling
## sheet, foam at the base. Paige hides behind it.
func _build_waterfall() -> void:
	var rock := SBRUtil.outlined_mat(ROCK, 0.012)
	_solid_box(Vector3(1.2, 1.9, 1.1), Vector3(42.6, 0.55, -70.7), rock)
	_solid_box(Vector3(1.2, 1.9, 1.1), Vector3(45.4, 0.55, -70.7), rock)
	_solid_box(Vector3(4.0, 0.7, 1.1), Vector3(44, 1.75, -70.7), rock)
	var fall_mat := StandardMaterial3D.new()
	fall_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fall_mat.albedo_color = Color(0.62, 0.84, 0.96, 0.55)
	fall_mat.roughness = 0.25
	var fall := SBRUtil.box(Vector3(2.6, 1.9, 0.22), fall_mat)
	fall.position = Vector3(44, 0.62, -70.35)
	add_child(fall)
	for i in range(5):
		var foam := SBRUtil.sphere(0.14, SBRUtil.mat(Color(0.97, 0.99, 1.0), 0.5))
		foam.position = Vector3(42.9 + float(i) * 0.55, -0.02, -70.0)
		add_child(foam)

## The Glitch Nest: a fizzy ring of friendly static on the secret
## ledge beneath the Den Tunnel tube.
func _build_glitch_nest() -> void:
	var nest := Node3D.new()
	nest.position = _nest_pos
	add_child(nest)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.72
	torus.outer_radius = 0.92
	torus.rings = 28
	torus.ring_segments = 10
	ring.mesh = torus
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.62, 0.45, 0.95)
	m.emission_enabled = true
	m.emission = Color(0.55, 0.35, 1.0)
	m.emission_energy_multiplier = 1.1
	ring.material_override = m
	ring.rotation.x = PI / 2.0
	ring.position.y = 0.10
	nest.add_child(ring)
	var light := OmniLight3D.new()
	light.light_color = Color(0.66, 0.5, 1.0)
	light.light_energy = 0.9
	light.omni_range = 4.5
	light.position.y = 0.7
	nest.add_child(light)
	for i in range(9):
		var a := float(i) / 9.0 * TAU
		var mote := SBRUtil.sphere(0.055, SBRUtil.mat(Color(0.75, 0.62, 1.0), 0.35, 1.3))
		mote.position = _nest_pos + Vector3(cos(a) * 0.85, 0.35 + float(i % 3) * 0.22, sin(a) * 0.85)
		mote.set_meta("base_y", mote.position.y)
		mote.set_meta("phase", randf() * TAU)
		add_child(mote)
		_sparkles.append(mote)

## The Static Duet's little celebration (main.gd decides the rules).
func duet_fx() -> void:
	_burst(_nest_pos + Vector3(0, 0.6, 0), Color(0.72, 0.55, 1.0), 14)
	_burst(_nest_pos + Vector3(0, 0.9, 0), Color(1.0, 0.85, 0.3), 10)

## Extraction step (§5): coax, don't grab. Called from _process.
func _update_companions(delta: float) -> void:
	var bear := _player()
	for c in _companions:
		if String(c["state"]) == "done" and bool(c["respawn_pending"]):
			# a NEW young wild one of the same type+finish wanders
			# back to the spot once the bear has left the area —
			# the young half a future duet pair needs (§4)
			if bear != null and bear.global_position.distance_to(c["home"]) > 16.0:
				c["respawn_pending"] = false
				c["state"] = "wild"
				c["trust"] = 0.0
				c["treated"] = false
				var fresh := Node3D.new()
				fresh.position = c["home"]
				fresh.add_child(_companion_visual(c["data"], false))
				fresh.add_to_group("wild_puffle")
				fresh.add_to_group("companion_wild")
				fresh.set_meta("type_id", String(c["id"]))
				add_child(fresh)
				c["node"] = fresh
			continue
		if String(c["state"]) != "wild" or not is_instance_valid(c["node"]):
			continue
		var node := c["node"] as Node3D
		if bear == null:
			continue
		var dist := node.global_position.distance_to(bear.global_position)
		var bear_speed := 0.0
		var rushing := false
		if bear is CharacterBody3D:
			var bv := (bear as CharacterBody3D).velocity
			bear_speed = Vector2(bv.x, bv.z).length()
		rushing = bool(bear.get("rolling")) if bear.get("rolling") != null else false
		if dist < 3.2 and (rushing or bear_speed > 3.4):
			# SPOOKED: dives back into hiding — lost for this attempt
			c["state"] = "gone"
			emit_signal("companion_spooked", String(c["id"]), String(c["spot"]))
			_burst(node.global_position + Vector3(0, 0.3, 0), Color(0.8, 0.8, 0.85), 5)
			var tw := create_tween()
			tw.set_parallel(true)
			tw.tween_property(node, "scale", Vector3(0.01, 0.01, 0.01), 0.25)
			tw.tween_property(node, "position:y", float(c["ground_y"]) - 0.5, 0.25)
			tw.chain().tween_callback(node.queue_free)
			c["node"] = null
			continue
		if dist < 2.3:
			if not bool(c["treated"]):
				c["treated"] = true # the treat toss that starts the coax
				_burst(node.global_position + Vector3(0, 0.45, 0), Color(1.0, 0.72, 0.15), 4)
			c["trust"] = float(c["trust"]) + delta
			# the hop-along: as trust builds the puffle hops in
			# toward the bear, bound for the carrier
			if float(c["trust"]) > 0.35:
				var to_bear := bear.global_position - node.global_position
				to_bear.y = 0
				if to_bear.length() > 0.55:
					node.global_position += to_bear.normalized() * delta * 1.1
				node.position.y = float(c["ground_y"]) + absf(sin(_t * 9.0)) * 0.10
			if float(c["trust"]) >= 1.1:
				# EXTRACTED: safely in the carrier, Beardex-stamped
				c["state"] = "done"
				c["respawn_pending"] = int(c["generation"]) == 0
				if int(c["generation"]) == 0:
					c["generation"] = 1
				emit_signal("companion_extracted", String(c["id"]), String(c["spot"]))
				_burst(node.global_position + Vector3(0, 0.45, 0), Color(1.0, 0.85, 0.3), 10)
				var tw2 := create_tween()
				tw2.tween_property(node, "position:y", node.position.y + 0.5, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				tw2.tween_property(node, "scale", Vector3(0.01, 0.01, 0.01), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
				tw2.tween_callback(node.queue_free)
				c["node"] = null
		else:
			c["trust"] = maxf(0.0, float(c["trust"]) - delta * 0.5)
			node.position.y = float(c["ground_y"]) + sin(_t * 2.0) * 0.02

# ------------------------------------------------------------------ battle buddy (ROUND 9)
## The ONE caught puffle Solo picks in the Beardex as the battle
## buddy (Solo's standing rule stands: this chosen buddy is the
## exception — puffle pickups in levels are still pickups, never
## follower trails). It runs beside the bear and uses its own
## skill on a readable cooldown, all by itself.
func _clear_buddy() -> void:
	if _buddy != null and is_instance_valid(_buddy):
		_buddy.queue_free()
	_buddy = null
	_buddy_type = ""
	_buddy_skill = ""
	_buddy_mastered = false

func set_buddy(type_id: String) -> void:
	_clear_buddy()
	if type_id == "":
		return
	for r in ROAMING:
		if String(r["id"]) == type_id:
			_buddy = Node3D.new()
			var bvis := _make_puffle_visual(r["body"], r["tuft"])
			bvis.position.y = 0.34
			_buddy.add_child(bvis)
			_buddy.scale = Vector3(0.92, 0.92, 0.92)
			var bear := _player()
			_buddy.position = (bear.global_position + Vector3(1.2, 0, 0.8)) if bear != null else r["home"]
			add_child(_buddy)
			_buddy_type = type_id
			_buddy_skill = String(r["skill"])
			_buddy_cd = 2.5
			return

func buddy_type() -> String:
	return _buddy_type

func buddy_mastered() -> bool:
	return _buddy != null and is_instance_valid(_buddy) and _buddy_mastered

## A Companion Puffle as the battle buddy (DESIGN §6): the chosen
## companion follows with its own type skill; a MASTERED companion
## also carries the Mastered Sparkle (bonus coins + glow bursts,
## an effect layer) and wears its crown of light.
func set_companion_buddy(dex_id: String, data: Dictionary, mastered: bool) -> void:
	_clear_buddy()
	_buddy = Node3D.new()
	var vis := _companion_visual(data, mastered)
	_buddy.add_child(vis)
	_buddy.scale = Vector3(0.92, 0.92, 0.92)
	var bear := _player()
	_buddy.position = (bear.global_position + Vector3(1.2, 0, 0.8)) if bear != null else Vector3.ZERO
	add_child(_buddy)
	_buddy_type = dex_id
	_buddy_skill = String(data.get("skill_key", "cheer"))
	_buddy_mastered = mastered
	_buddy_cd = 2.5
	_sparkle_cd = 6.0

func _update_buddy(delta: float) -> void:
	if _buddy == null or not is_instance_valid(_buddy):
		return
	var bear := _player()
	if bear == null:
		return
	var yaw := 0.0
	if bear.has_method("facing_yaw"):
		yaw = float(bear.call("facing_yaw"))
	var fwd := Vector3(sin(yaw), 0, cos(yaw))
	var side := Vector3(fwd.z, 0, -fwd.x)
	var ground_y := bear.global_position.y
	var target := bear.global_position - fwd * 0.55 + side * 0.95
	target.y = ground_y
	var before := _buddy.global_position
	_buddy.global_position = before.lerp(target, clampf(delta * 5.5, 0.0, 1.0))
	var moved := (_buddy.global_position - before).length()
	_buddy.position.y = ground_y + (absf(sin(_t * 9.0)) * 0.12 if moved > 0.01 else sin(_t * 2.2) * 0.02)
	_buddy.rotation.y = lerp_angle(_buddy.rotation.y, yaw, delta * 8.0)
	# ---- Mastered Sparkle (companions): a glow-trail shimmer and,
	# every little while, a bonus treat coin found along the way ----
	if _buddy_mastered:
		_trail_cd -= delta
		if _trail_cd <= 0.0:
			_trail_cd = 0.55
			_burst(_buddy.global_position + Vector3(0, 0.35, 0), Color(1.0, 0.85, 0.3), 1)
		_sparkle_cd -= delta
		if _sparkle_cd <= 0.0:
			_sparkle_cd = 8.0
			_make_pickup("coin", _buddy.global_position + Vector3(0, 0.75, 0))
			_burst(_buddy.global_position + Vector3(0, 0.5, 0), Color(1.0, 0.85, 0.3), 7)
	# ---- the skill, auto-used on its cooldown ----
	_buddy_cd -= delta
	if _buddy_cd > 0.0:
		return
	match _buddy_skill:
		"fire", "splash":
			if _buddy_skill_target():
				_buddy_cd = 6.0
			else:
				_buddy_cd = 1.0
		"cheer":
			bear.call("apply_speed_boost", 4.0)
			_burst(_buddy.global_position + Vector3(0, 0.5, 0), Color(1.0, 0.85, 0.3), 6)
			_buddy_cd = 9.0
		"pollen":
			if int(bear.get("health")) < int(bear.get("max_health")):
				bear.call("heal", 1)
				_burst(bear.global_position + Vector3(0, 1.2, 0), Color(0.55, 0.95, 0.5), 7)
				_buddy_cd = 8.0
			else:
				_buddy_cd = 2.0
		"shield":
			if String(bear.get("power")) == "":
				bear.call("apply_power", "crystal")
				_burst(bear.global_position + Vector3(0, 1.0, 0), Color(0.55, 0.85, 1.0), 7)
				_buddy_cd = 10.0
			else:
				_buddy_cd = 2.0
		"veil":
			bear.call("apply_shadow_veil", 3.0)
			_burst(_buddy.global_position + Vector3(0, 0.5, 0), Color(0.45, 0.4, 0.65), 6)
			_buddy_cd = 10.0
		"treasure":
			_make_pickup("coin", _buddy.global_position + Vector3(0, 0.75, 0))
			_burst(_buddy.global_position + Vector3(0, 0.3, 0), Color(1.0, 0.72, 0.15), 5)
			_buddy_cd = 9.0

## Fire spit / splash against the nearest foe: the boss first when
## it is close, else a blob enemy near the bear. Returns true when
## the skill actually fired.
func _buddy_skill_target() -> bool:
	var bear := _player()
	if bear == null:
		return false
	var from := _buddy.global_position
	if not _boss_dead and _boss != null and is_instance_valid(_boss) \
			and from.distance_to(_boss.global_position) < 9.5:
		if _buddy_skill == "fire":
			_skill_shot(from, _boss.global_position + Vector3(0, 1.2, 0), Color(1.0, 0.5, 0.1))
			damage_boss(1, "buddy")
		else:
			_skill_shot(from, _boss.global_position + Vector3(0, 1.2, 0), Color(0.4, 0.75, 1.0))
			boss_stun(2.5)
		return true
	var best: Area3D = null
	var best_d := 6.5
	for e in _enemies:
		if is_instance_valid(e):
			var d := from.distance_to(e.global_position)
			if d < best_d:
				best_d = d
				best = e
	if best == null:
		return false
	if _buddy_skill == "fire":
		_skill_shot(from, best.global_position, Color(1.0, 0.5, 0.1))
		_defeat_enemy(best, true)
	else:
		_skill_shot(from, best.global_position, Color(0.4, 0.75, 1.0))
		best.set_meta("stun_until", _t + 3.0)
		_burst(best.global_position + Vector3(0, 0.4, 0), Color(0.4, 0.75, 1.0), 6)
	return true

func _skill_shot(from: Vector3, to: Vector3, col: Color) -> void:
	var s := SBRUtil.sphere(0.13, SBRUtil.mat(col, 0.3, 1.2))
	s.position = from + Vector3(0, 0.45, 0)
	add_child(s)
	var tw := create_tween()
	tw.tween_property(s, "position", to, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(s.queue_free)

## Squash a blob enemy flat (the stomp's visual, shared with the
## buddy's fire spit). `credit` pays the stomp coin like a stomp.
func _defeat_enemy(enemy: Area3D, credit: bool) -> void:
	_enemies.erase(enemy)
	var tw := create_tween()
	tw.tween_property(enemy, "scale", Vector3(1.35, 0.15, 1.35), 0.16)
	tw.tween_callback(enemy.queue_free)
	if credit:
		emit_signal("pickup_collected", "stomp")

func _coin_row(from: Vector3, to: Vector3, count: int) -> void:
	for i in range(count):
		var p := from.lerp(to, float(i) / float(maxi(count - 1, 1)))
		_make_pickup("coin", p)

func _coin_arc(center: Vector3, count: int, span: float, height: float, along_z: bool) -> void:
	for i in range(count):
		var t := float(i) / float(maxi(count - 1, 1))
		var off := (t - 0.5) * span
		var y := center.y + sin(t * PI) * height
		var p := center + (Vector3(0, 0, off) if along_z else Vector3(off, 0, 0))
		p.y = y
		_make_pickup("coin", p)

# ------------------------------------------------------------------- course
func _build_course() -> void:
	# A — start plaza
	_platform(0, 0, -4, 9, 16)
	# B — steps up
	_platform(0, 0.9, -14.5, 7, 4)
	_platform(0, 1.8, -19, 7, 4)
	_platform(0, 2.7, -23.5, 7, 4)
	# C — the river channel + bridge (z -25.5 .. -33.5). ROUND 3: this was
	# a plank floating 4.4 units above a blue sheet. Now the river is a
	# real channel cut through the course: rock cliffs on both sides, a
	# shallow sandy floor at 1.12, water surface at 1.58 (just 1.1 below
	# the deck), sandy steps out at both ends — and a proper bridge over
	# it: deck, plank seams, side girders, two stone piers standing in
	# the water, railed sides with gold-capped corner posts.
	_platform(0, 1.12, -29.5, 11, 8.8, SAND) # channel floor
	for side in [-6.2, 6.2]:
		_solid_box(Vector3(1.4, 2.9, 8.8), Vector3(side, 1.28, -29.5), SBRUtil.outlined_mat(ROCK, 0.012))
		_solid_box(Vector3(1.6, 0.16, 9.0), Vector3(side, 2.80, -29.5), SBRUtil.outlined_mat(GRASS, 0.012))
	var chan := MeshInstance3D.new()
	var cp := PlaneMesh.new()
	cp.size = Vector2(11, 8.8)
	chan.mesh = cp
	chan.material_override = _water_material()
	chan.position = Vector3(0, CHANNEL_SURFACE, -29.5)
	add_child(chan)
	# sandy steps out of the river at both ends, east side of the bridge
	for zc in [-26.6, -32.4]:
		_solid_box(Vector3(1.2, 0.66, 1.4), Vector3(2.9, 1.45, zc), SBRUtil.outlined_mat(SAND, 0.012))
	for zc in [-25.3, -33.7]:
		_solid_box(Vector3(1.2, 0.6, 1.2), Vector3(2.9, 1.9, zc), SBRUtil.outlined_mat(SAND, 0.012))
	_build_bridge()
	# D — tunnel plateau
	_platform(0, 2.7, -41.5, 10, 16)
	_build_tunnel()
	# SECRET ledge — below/right of the tunnel plateau, behind the hedge
	_platform(7.4, 1.15, -44, 4.8, 9)
	_solid_box(Vector3(0.5, 1.5, 6.0), Vector3(4.85, 3.45, -44), SBRUtil.outlined_mat(GRASS_DARK, 0.008)) # the hedge
	_platform(6.1, 1.75, -49.6, 1.5, 1.8) # secret return step A
	_platform(6.1, 2.35, -51.6, 1.5, 1.8) # secret return step B
	# E — descent + enemy flats
	_platform(0, 1.8, -51.5, 7, 3.5)
	_platform(0, 0.9, -55, 7, 3)
	_platform(0, 0, -64, 11, 13)
	# F — zigzag climb
	_platform(-2.2, 1.2, -73.5, 4.5, 4)
	_platform(2.2, 2.4, -78, 4.5, 4)
	_platform(-2.2, 3.6, -82.5, 4.5, 4)
	# G — flag plaza
	_platform(0, 3.6, -90.5, 11, 11)
	_build_flag(Vector3(0, 3.6, -93.8))
	# H — the Bear Den Keep: an enterable little castle on its own lawn
	# east of the enemy flats (a side detour; the main path is untouched)
	_platform(10.5, 0, -64, 9.5, 13.5)
	_build_castle()
	# I — the walkable hill west of the enemy flats, mirror of the castle
	# lawn: real terraced terrain the bear climbs, with a cave tunnel
	# straight through it (in the south mouth, out the north)
	_platform(-10.4, 0.02, -64, 10.4, 14.5)
	_build_hill()
	# J — the climbable mountain (ROUND 4): its own island west of the
	# hill, joined to the hill lawn by a grass causeway, so the bear
	# walks there on foot and climbs it like the hill — only bigger.
	_platform(-27.5, 0.02, -64, 20, 22)
	_platform(-16.5, 0.02, -64, 5.5, 6)
	_build_mountain()
	# back hedge so the player can't run off behind the start
	_solid_box(Vector3(9.4, 1.1, 0.5), Vector3(0, 0.55, 4.35), SBRUtil.outlined_mat(GRASS_DARK, 0.008))

	# ROUND 5: the world sits on real LAND now, with open water kept in
	# its places (the river channel, the swim pond, the sea along the
	# east shore only) — see _build_land(). Rounds 1-4 wrapped the whole
	# course in one endless sea plane, which read as a flood.
	_build_land()

	# ---- SWIM DIP: a pond beside the start plaza (side excursion; the main
	# path, bridge and checkpoints are untouched). Step off the plaza's west
	# edge, paddle across, hop out via the sandy step. ROUND 3: the basin
	# floor rose from -1.6 to -1.05 — a shallow sandy bottom half a unit
	# under the surface, not a deep drop. ROUND 6: the basin shrank
	# (12.6 -> 8.6 long) so it reads as a pond in the meadow, not a lake. ----
	_platform(-7.1, -1.05, -4, 5.2, 8.6, SAND) # basin floor (raised, shrunk)
	_platform(-5.15, -0.75, -4, 1.3, 3.6, SAND) # entry / exit step
	var pool := MeshInstance3D.new()
	var pp := PlaneMesh.new()
	pp.size = Vector2(5.2, 8.6)
	pool.mesh = pp
	pool.material_override = _water_material()
	pool.position = Vector3(-7.1, POOL_SURFACE, -4)
	add_child(pool)
	_coin_row(Vector3(-7.6, -0.85, 0.0), Vector3(-7.6, -0.85, -8.0), 5)
	for lp in [Vector3(-6.1, -0.52, -1.0), Vector3(-8.2, -0.52, -6.6), Vector3(-6.4, -0.52, -7.6)]:
		var pad := SBRUtil.cylinder(0.36, 0.36, 0.05, SBRUtil.outlined_mat(Color(0.10, 0.55, 0.22), 0.006), 18)
		pad.position = lp
		add_child(pad)
	_flower(Vector3(-6.1, -0.50, -1.0), Color(0.98, 0.6, 0.8))
	for rx in [-8.9, -8.65, -9.15]:
		var reed := SBRUtil.cylinder(0.028, 0.035, 1.0, SBRUtil.mat(Color(0.12, 0.55, 0.20), 0.9), 8)
		reed.position = Vector3(rx, -0.55, 0.05)
		add_child(reed)

	# Paw Block on the start plaza (bonk it -> Bear Berry -> grow)
	_build_paw_block(Vector3(2.6, 2.05, -8))
	# the shaped power-up blocks: honey pot, ember crystal, crystal candy
	_build_power_block("honey", Vector3(-3.4, 2.05, -62))
	_build_power_block("ember", Vector3(3.6, 2.30, -66.5))
	_build_power_block("candy", Vector3(-3.4, 5.65, -88))

	# Source-audited Candy Rush + Puffle Rush power pickups. They are
	# arranged as a visible alternating trail through the proof course.
	var imported_power_ids := [
		"candy_magnet", "candy_shield", "candy_double_score", "candy_double_coins",
		"candy_super_jump", "candy_sugar_rush", "candy_candy_rain", "candy_peppermint_freeze",
		"candy_jawbreaker", "candy_caramel_glide", "candy_triple_sprinkle", "candy_cane_combo_lock",
		"candy_turbo_taffy", "candy_candy_comet", "candy_sugar_wings", "candy_berry_bonus",
		"candy_star_stomp", "candy_marshmallow_float", "candy_caramel_time",
		"puffle_magnet", "puffle_shield", "puffle_boost", "puffle_glide", "puffle_spring",
		"puffle_berry", "puffle_freeze", "puffle_dash", "puffle_radio", "puffle_collector",
		"puffle_rainbowDash", "puffle_crystalBooster", "puffle_giant", "puffle_doubleRewards",
		"puffle_tripleXp", "puffle_rocket", "puffle_warp", "puffle_luckyStar",
		"puffle_infiniteJump", "puffle_invisible", "puffle_megaCoin"
	]
	for i in range(imported_power_ids.size()):
		var lane: float = -2.35 if i % 3 == 0 else (0.0 if i % 3 == 1 else 2.35)
		var z := -11.5 - float(i) * 2.05
		var y := 1.05 + (0.42 if i % 4 == 1 else 0.0)
		_build_catalog_power_pickup(imported_power_ids[i], Vector3(lane, y, z))


	# ---- coins & star coins ----
	_coin_row(Vector3(0, 0.65, 1.5), Vector3(0, 0.65, -5.5), 5)
	_coin_row(Vector3(1.2, 0.65, -6.5), Vector3(2.2, 0.65, -7.2), 2)
	_coin_row(Vector3(0, 1.55, -14.5), Vector3(0, 2.45, -19), 3)
	_coin_row(Vector3(0, 3.35, -23.5), Vector3(0, 3.35, -27.5), 3)
	_coin_row(Vector3(0, 3.35, -31.5), Vector3(0, 3.35, -35), 3)
	_make_pickup("star_pink", Vector3(2.3, 3.6, -29.5)) # risky grab over the water
	_coin_row(Vector3(0, 3.35, -38), Vector3(0, 3.35, -41), 3)
	_make_pickup("star_gold", Vector3(0, 3.95, -44)) # inside the Den Tunnel
	_coin_row(Vector3(0, 3.35, -47), Vector3(0, 3.35, -50.5), 3)
	# secret stash
	_make_pickup("star_black", Vector3(7.4, 2.15, -44))
	for i in range(8):
		var a := float(i) / 8.0 * TAU
		_make_pickup("coin", Vector3(7.4 + cos(a) * 1.35, 1.8, -44 + sin(a) * 1.35))
	_make_pickup("coin", Vector3(7.4, 1.8, -40.6))
	_make_pickup("coin", Vector3(7.4, 1.8, -47.4))
	# enemy flats rows
	_coin_row(Vector3(-3.4, 0.65, -61), Vector3(3.4, 0.65, -61), 5)
	_coin_row(Vector3(3.4, 0.65, -67), Vector3(-3.4, 0.65, -67), 5)
	# zigzag + final run
	_make_pickup("coin", Vector3(-2.2, 1.85, -73.5))
	_make_pickup("coin", Vector3(2.2, 3.05, -78))
	_make_pickup("coin", Vector3(-2.2, 4.25, -82.5))
	_coin_arc(Vector3(0, 4.2, -89.5), 5, 5.0, 0.5, true)

	# enemies
	_make_enemy(Vector3(0, 0.45, -61), 2.6, 1.5, 0.0)
	_make_enemy(Vector3(0, 0.45, -67), 2.6, 1.9, 2.2)

	# ROUND 9: explorable items, the wild puffles, the boss at the
	# flag plaza (with its gate), and the dark portal ring beside
	# the flag
	_build_items()
	_build_wilds()
	_build_boss()
	_build_portal()
	_build_companions()

## ROUND 6 (Solo, on the round-5 shots: "Still watery" — then: "Make
## it where the land is WIDER and you have LAKES AND PONDS inside of
## the world"). The landmass is much wider now — meadows run out to
## x -80..74 — and the open sea is GONE: round 5's east shoreline and
## its sea plane are removed, so no view frames open water at the
## world's edge. Water lives INSIDE the land now, as places you come
## across while crossing it:
##   - the round-3 river channel through the course (unchanged),
##   - the swim pond by the start plaza (shrunk in round 6 so it
##     reads as a pond in the meadow, not a lake),
##   - a proper LAKE in the east meadow: sandy shores all round, a
##     wooden bridge over it on the castle path, a little dock, and
##     a stone circle on its far shore — swimmable, like the pond,
##   - a second small POND in the west meadow, past the climbable
##     mountain, with reeds and lily pads — swimmable too.
## Dirt paths (the castle path's own language) connect the areas:
## castle lawn -> lake bridge -> far-shore circle, and the mountain
## island -> west pond. Meadow tops sit a hair below the course pads
## (-0.04 / -0.06, alternating per tile) so neighbouring caps never
## z-fight, and the flag plaza crowns a grass mound instead of
## floating over the void.
func _build_land() -> void:
	# meadow tiles (the start-pond notch x -11.5..-4.2, z -11.3..3.3
	# is left open for the pool + its shores below)
	_platform(-12, -0.04, 10.65, 80, 14.7) # south meadow, behind the start
	_platform(-31.75, -0.06, -4, 40.5, 14.6) # mid-west meadow (pool level)
	_platform(11.9, -0.06, -4, 32.2, 14.6) # mid-east meadow (pool level)
	_platform(-12, -0.04, -66.65, 80, 110.7) # north meadow: under and far
	# beyond the whole back course, out past the range's feet
	# ROUND 6 — the land reaches much wider. West meadows (the west
	# pond's notch x -62..-53, z -68..-60 is left open for its body):
	_platform(-71, -0.05, -52, 18, 140) # far-west meadow
	_platform(-57.5, -0.04, -95, 9, 54) # west meadow, north of the pond
	_platform(-57.5, -0.06, -21, 9, 78) # west meadow, south of the pond
	# ROUND 6 — east meadows where the shoreline + sea used to be
	# (the lake's notch x 35.2..52.8, z -70.8..-57.2 is left open):
	_platform(31.6, -0.05, -64, 7.2, 13.6) # strip west of the lake
	_platform(40.4, -0.06, -96.4, 24.8, 51.2) # east meadow, north of the lake
	_platform(40.4, -0.04, -19.6, 24.8, 75.2) # east meadow, south of the lake
	_platform(63.4, -0.05, -52, 21.2, 140) # far-east meadow
	# start-pond shores: sand terraces stepping down toward the pool
	# surface (-0.55) on the west, north and south; the plaza side
	# keeps its original step-off edge and sandy entry step. ROUND 6:
	# the pond shrank (basin z -8.3..0.3), so the north/south terraces
	# grew longer to meet it.
	_platform(-10.55, -0.30, -4, 1.9, 14.6, SAND) # west shore
	_platform(-7.1, -0.30, -9.75, 5.4, 3.2, SAND) # north shore
	_platform(-7.1, -0.30, 1.8, 5.4, 3.2, SAND) # south shore
	# low grass shoulders closing the hairline gap under the two pads
	# whose dirt skirts end just above meadow level (tops 2.7, skirts
	# bottom out at 0.13): a shoulder at 0.12 tucks in underneath
	_platform(0, 0.12, -41.5, 10.6, 16.6) # under the tunnel plateau
	_platform(0, 0.12, -23.5, 7.6, 4.6) # under the last step before the river
	# the flag plaza crowns a grass mound instead of floating
	_platform(0, 1.0, -90.5, 12.0, 12.0)
	# ---- ROUND 6: the interior water bodies and their features ----
	# (round 5's east shoreline + sea plane are gone — the land runs
	# out to the far-east meadow instead)
	_build_water_body(44, -64, 15, 11, 1.6, true, true) # the lake
	_build_water_body(-57.5, -64, 7, 6, 1.3, false, true) # the west pond
	_build_lake_bridge()
	_build_lake_dock()
	# ROUND 8 — ROADS (Solo: "make it where it actually has like
	# roads and land, like different things"): the main routes are
	# now proper ROADS — a grey stone surface with pale edge lines
	# and a dashed centre line (see _road) — and the dirt paths
	# remain as the smaller trails between them. Two road systems:
	# the CASTLE ROAD network in the east (castle lawn -> lake
	# bridge -> far-shore stone circle -> north to the new
	# fortress), and the MOUNTAIN ROAD in the west (the mountain
	# island path, with a dirt trail stub closing the last gap to
	# the west pond's shore). A single continuous road can't join
	# the two without crossing the course itself, so they stay
	# separate systems — stated plainly.
	_road(24.9, -64, 20.4, true) # Castle Road: castle lawn -> bridge
	_road(58.1, -64, 8.4, true) # Castle Road: bridge -> stone circle -> junction
	_road(64, -78.5, 29.0, false) # Fortress Road: junction -> the fortress gate
	_road(-45.05, -64, 15.1, true) # Mountain Road: island path -> pond trail
	# dirt trails (the smaller routes): the pond connector, the
	# south-meadow trail from the start plaza, and an L-trail from
	# the Castle Road down to the rooftop buildings
	_path(Vector3(-53.3, 0.0, -64), Vector3(2.0, 0.09, 2.2))
	_path(Vector3(0, -0.01, 9.5), Vector3(2.2, 0.09, 12.5))
	_path(Vector3(60, -0.005, -54.6), Vector3(2.2, 0.09, 15.2))
	_path(Vector3(54, -0.005, -47.5), Vector3(12, 0.09, 2.2))
	# the far-shore stone circle, with a hidden yellow puffle in it
	for i in range(7):
		var a := float(i) / 7.0 * TAU
		var bp := Vector3(58 + cos(a) * 1.7, 0.0, -64 + sin(a) * 1.7)
		var sb := SBRUtil.sphere(0.34, SBRUtil.outlined_mat(ROCK, 0.012), Vector3(1, 0.72, 1))
		sb.position = bp + Vector3(0, 0.10, 0)
		add_child(sb)
	_make_pickup("puffle_yellow", Vector3(58, 0.55, -64))
	# lily pads + reeds on the new water (the start pond's dressing)
	for lp in [Vector3(41, -0.52, -61.5), Vector3(47.5, -0.52, -66.5)]:
		var pad := SBRUtil.cylinder(0.36, 0.36, 0.05, SBRUtil.outlined_mat(Color(0.10, 0.55, 0.22), 0.006), 18)
		pad.position = lp
		add_child(pad)
	_flower(Vector3(41, -0.50, -61.5), Color(0.98, 0.6, 0.8))
	for lp2 in [Vector3(-58.5, -0.52, -62.5), Vector3(-56.2, -0.52, -65.8)]:
		var pad2 := SBRUtil.cylinder(0.36, 0.36, 0.05, SBRUtil.outlined_mat(Color(0.10, 0.55, 0.22), 0.006), 18)
		pad2.position = lp2
		add_child(pad2)
	for rx in [38.2, 38.55, 37.85]:
		var reed := SBRUtil.cylinder(0.028, 0.035, 1.0, SBRUtil.mat(Color(0.12, 0.55, 0.20), 0.9), 8)
		reed.position = Vector3(rx, 0.2, -58.5)
		add_child(reed)
	for rx2 in [-60.4, -60.65]:
		var reed2 := SBRUtil.cylinder(0.028, 0.035, 1.0, SBRUtil.mat(Color(0.12, 0.55, 0.20), 0.9), 8)
		reed2.position = Vector3(rx2, -0.55, -62.0)
		add_child(reed2)
	# ---- dressing on the surrounding land: trees, low terraced
	# hillocks (the _step language of the climbable mountain), boulders
	# and flower clusters, kept clear of the peaks' feet ----
	_tree(Vector3(-42, -0.05, 8))
	_tree(Vector3(-20, -0.05, 12))
	_tree(Vector3(-8, -0.05, 12.5))
	_tree(Vector3(6, -0.05, 14))
	_tree(Vector3(-46, -0.05, -20))
	_tree(Vector3(-48, -0.05, -95))
	_tree(Vector3(20, -0.05, -80))
	_tree(Vector3(20, -0.05, -59.5)) # round 6: moved off the new castle path
	_tree(Vector3(8, -0.05, -104))
	_shade_tree(Vector3(-44, -0.05, -70))
	_shade_tree(Vector3(22, -0.05, 6))
	# south-east hillock with a tree on top
	_step(17, 0.75, 12, 7, 7, -0.1)
	_step(17, 1.5, 12, 4.6, 4.6, 0.65)
	_tree(Vector3(17, 1.5, 12))
	# north-west hillock with a tree on top
	_step(-44, 0.75, -100, 7.5, 7.5, -0.1)
	_step(-44, 1.5, -100, 4.8, 4.8, 0.65)
	_tree(Vector3(-44, 1.5, -100))
	# east-meadow hillock with a tree on top
	_step(21, 0.75, -84, 6.5, 6.5, -0.1)
	_step(21, 1.45, -84, 4.2, 4.2, 0.65)
	_tree(Vector3(21, 1.45, -84))
	# boulders scattered on the meadows
	for bp in [Vector3(-40, -0.05, -58), Vector3(12, -0.05, 8), Vector3(-24, -0.05, -112), Vector3(25, -0.05, -90)]:
		var br := 0.55 + absf(bp.x) * 0.004
		var b := SBRUtil.sphere(br, SBRUtil.outlined_mat(ROCK, 0.012), Vector3(1, 0.72, 1))
		b.position = bp + Vector3(0, br * 0.55, 0)
		add_child(b)
	_bush(Vector3(-38, -0.05, -14))
	_bush(Vector3(15, -0.05, -20))
	_bush(Vector3(26, -0.05, 2))
	var flower_cols := [Color(0.98, 0.6, 0.7), Color(0.98, 0.9, 0.4), Color(0.98, 0.98, 0.98), Color(0.8, 0.6, 0.95)]
	var meadow_spots := [Vector3(10, -0.02, 12), Vector3(-24, -0.02, 6), Vector3(20, -0.02, -70), Vector3(-44, -0.02, -30)]
	for i in range(meadow_spots.size()):
		var c: Vector3 = meadow_spots[i]
		_flower(c, flower_cols[i % flower_cols.size()])
		_flower(c + Vector3(0.30, 0, 0.20), flower_cols[(i + 1) % flower_cols.size()])
		_flower(c + Vector3(-0.26, 0, 0.24), flower_cols[(i + 2) % flower_cols.size()])
	# ROUND 6 — dressing on the wider land: tree clusters east and
	# west, two more terraced hillocks with trees on top, boulders
	# and bushes — kept clear of the lake, the west pond, the paths,
	# the stone circle and the peaks' feet, so the countryside reads
	# as distinct little areas to walk through
	_tree(Vector3(60, -0.05, -40))
	_tree(Vector3(66, -0.05, -70))
	_tree(Vector3(62, -0.05, -95))
	_tree(Vector3(68, -0.05, -18))
	_tree(Vector3(59, -0.05, -112))
	_tree(Vector3(-70, -0.05, -30))
	_tree(Vector3(-74, -0.05, -82))
	_tree(Vector3(-68, -0.05, -104))
	_tree(Vector3(-73, -0.05, -8))
	_shade_tree(Vector3(64, -0.05, -50))
	_shade_tree(Vector3(-66, -0.05, -44))
	# far-east hillock with a tree on top
	_step(66, 0.75, -88, 6.5, 6.5, -0.1)
	_step(66, 1.45, -88, 4.2, 4.2, 0.65)
	_tree(Vector3(66, 1.45, -88))
	# far-west hillock with a tree on top
	_step(-72, 0.75, -56, 6.5, 6.5, -0.1)
	_step(-72, 1.45, -56, 4.2, 4.2, 0.65)
	_tree(Vector3(-72, 1.45, -56))
	_bush(Vector3(61, -0.05, -60.5))
	_bush(Vector3(-66, -0.05, -70))
	_bush(Vector3(70, -0.05, -30))
	for bp2 in [Vector3(61, -0.05, -59), Vector3(-69, -0.05, -72), Vector3(70, -0.05, -64)]:
		var br2 := 0.55 + absf(bp2.x) * 0.004
		var b2 := SBRUtil.sphere(br2, SBRUtil.outlined_mat(ROCK, 0.012), Vector3(1, 0.72, 1))
		b2.position = bp2 + Vector3(0, br2 * 0.55, 0)
		add_child(b2)
	# ---- ROUND 8: field texture on the meadows + roadside trees.
	# Varied field parcels (three greens + a warm hay tone) checker
	# the outer meadows so the mid-distance reads as worked LAND,
	# and trees line the Fortress Road like an avenue. All clear of
	# the roads, the water, the buildings, the fortress and every
	# smoke path (fields are flat deco; the bear walks over them).
	var fld_a := Color(0.13, 0.44, 0.13)
	var fld_b := Color(0.22, 0.58, 0.17)
	var fld_hay := Color(0.58, 0.58, 0.26)
	_field(34, -30, 10, 8, fld_a, 0.01) # east meadow, south of the lake
	_field(47, -18, 9, 9, fld_hay, 0.01)
	_field(36, -8, 8, 6, fld_b, 0.01)
	_field(50, 4, 7, 7, fld_a, 0.01)
	_field(58, -78, 7, 8, fld_b, 0.01) # far-east meadow
	_field(70, -72, 6, 7, fld_hay, 0.01)
	_field(57, -32, 8, 8, fld_a, 0.01)
	_field(70, -18, 7, 8, fld_b, 0.01)
	_field(59, 6, 9, 7, fld_hay, 0.01)
	_field(-30, 10, 12, 8, fld_a, 0.01) # south meadow
	_field(-13, 12, 8, 6, fld_hay, 0.01)
	_field(8, 14, 8, 5, fld_b, 0.01)
	_field(36, -84, 10, 9, fld_a, 0.01) # north-east meadow
	_field(46, -100, 9, 8, fld_hay, 0.01)
	_field(-71, -20, 10, 12, fld_b, 0.01) # far-west meadow
	_field(-71, -95, 10, 10, fld_hay, 0.01)
	# the Fortress Road avenue + a shade tree by the buildings trail
	_shade_tree(Vector3(59.5, -0.05, -78))
	_shade_tree(Vector3(68.5, -0.05, -78))
	_tree(Vector3(59.5, -0.05, -88))
	_tree(Vector3(68.5, -0.05, -88))
	_tree(Vector3(52, -0.05, -30))
	_tree(Vector3(71, -0.05, -58))
	_tree(Vector3(69, -0.05, -61))
	# ---- ROUND 8: the run-up buildings and the fortress ----
	_build_rooftops()
	_build_fortress()

## A flat dirt path strip (deco — it lies on the meadow and the bear
## walks over it). A lighter sandy dirt than the platform skirts, so
## the trail reads against the green.
func _path(pos: Vector3, size: Vector3) -> void:
	var p := SBRUtil.box(size, SBRUtil.mat(Color(0.72, 0.58, 0.36), 0.95))
	p.position = pos
	add_child(p)

## A proper ROAD (ROUND 8 — Solo: "make it where it actually has
## like roads"): a wide grey-stone surface with pale edge lines and
## a dashed centre line, laid flat on the meadow like the dirt
## paths (deco — the bear walks over it). along_x runs the road
## east-west; otherwise it runs north-south. It must READ as a road
## in the screenshots: surface, edges and dashes, 3.4 wide.
func _road(cx: float, cz: float, length: float, along_x: bool) -> void:
	var surf := SBRUtil.mat(Color(0.44, 0.42, 0.40), 1.0)
	var edge := SBRUtil.mat(Color(0.62, 0.59, 0.53), 1.0)
	var dash := SBRUtil.mat(Color(0.86, 0.80, 0.61), 1.0)
	var w := 3.4
	if along_x:
		_deco_box(Vector3(length, 0.09, w), Vector3(cx, -0.015, cz), surf)
		for s in [-1.0, 1.0]:
			_deco_box(Vector3(length, 0.05, 0.28), Vector3(cx, 0.01, cz + s * (w * 0.5 - 0.22)), edge)
		var n := int(length / 3.2)
		for i in range(n):
			var dx := cx - length * 0.5 + 1.6 + float(i) * 3.2
			_deco_box(Vector3(1.3, 0.04, 0.3), Vector3(dx, 0.015, cz), dash)
	else:
		_deco_box(Vector3(w, 0.09, length), Vector3(cx, -0.015, cz), surf)
		for s in [-1.0, 1.0]:
			_deco_box(Vector3(0.28, 0.05, length), Vector3(cx + s * (w * 0.5 - 0.22), 0.01, cz), edge)
		var n := int(length / 3.2)
		for i in range(n):
			var dz := cz - length * 0.5 + 1.6 + float(i) * 3.2
			_deco_box(Vector3(0.3, 0.04, 1.3), Vector3(cx, 0.015, dz), dash)

## One interior water body (round 6): a sandy basin sunk into the
## meadow, a water plane at the shared POOL_SURFACE, and sand shore
## terraces ringing it — the start pond's construction, reused for
## the lake and the west pond. The meadow tiles in _build_land leave
## a notch exactly this body's footprint (basin + terraces).
## step_west / step_east add the sandy entry steps inside the basin
## that swimmers climb out on (floor -> step -> shore rises).
func _build_water_body(cx: float, cz: float, sx: float, sz: float, tw: float, step_west: bool, step_east: bool) -> void:
	_platform(cx, -1.05, cz, sx, sz, SAND) # basin floor
	var wp := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(sx, sz)
	wp.mesh = pm
	wp.material_override = _water_material()
	wp.position = Vector3(cx, POOL_SURFACE, cz)
	add_child(wp)
	# shore terraces (top -0.30), overlapping the basin edges by 0.3
	# so no seam opens at the waterline; the side terraces span the
	# body's full depth, the end terraces just the basin's width
	var depth := sz + 2.0 * (tw - 0.3)
	_platform(cx - sx * 0.5 + 0.3 - tw * 0.5, -0.30, cz, tw, depth, SAND) # west
	_platform(cx + sx * 0.5 - 0.3 + tw * 0.5, -0.30, cz, tw, depth, SAND) # east
	_platform(cx, -0.30, cz - sz * 0.5 + 0.3 - tw * 0.5, sx, tw, SAND) # north
	_platform(cx, -0.30, cz + sz * 0.5 - 0.3 + tw * 0.5, sx, tw, SAND) # south
	if step_west:
		_platform(cx - sx * 0.5 + 0.7, -0.75, cz, 1.4, 3.2, SAND)
	if step_east:
		_platform(cx + sx * 0.5 - 0.7, -0.75, cz, 1.4, 3.2, SAND)

## The lake bridge (round 6): the river bridge's language at meadow
## scale — wooden deck with plank seams, side girders, two stone
## piers standing in the water, railed sides with gold-capped corner
## posts — carrying the castle path over the lake to the far shore.
## Stone entry steps at both ends (meadow -> step -> deck rises).
func _build_lake_bridge() -> void:
	var wood := SBRUtil.outlined_mat(WOOD, 0.014)
	_solid_box(Vector3(19.6, 0.3, 2.6), Vector3(44, 0.17, -64), wood) # deck, top 0.32
	# plank seams across the deck (full-height thin slabs, like the
	# river bridge's plank lines)
	for i in range(9):
		var seam := SBRUtil.box(Vector3(0.10, 0.34, 2.64), SBRUtil.mat(Color(0.5, 0.34, 0.19), 0.95))
		seam.position = Vector3(35.4 + float(i) * 2.15, 0.17, -64)
		add_child(seam)
	# side girders under the deck edges
	for gz in [-65.36, -62.64]:
		_deco_box(Vector3(19.6, 0.5, 0.16), Vector3(44, -0.05, gz), SBRUtil.outlined_mat(Color(0.42, 0.27, 0.13), 0.012))
	# stone piers: from the basin floor (-1.05) up to the deck underside
	for px in [39.5, 48.5]:
		_solid_box(Vector3(1.1, 1.15, 1.7), Vector3(px, -0.52, -64), SBRUtil.outlined_mat(ROCK, 0.012))
	# rails: a low wooden wall (collision matches) + top cap
	for rz in [-65.24, -62.76]:
		_solid_box(Vector3(19.6, 0.45, 0.09), Vector3(44, 0.545, rz), wood)
		_solid_box(Vector3(19.6, 0.09, 0.15), Vector3(44, 0.81, rz), SBRUtil.outlined_mat(Color(0.42, 0.27, 0.13), 0.010))
	# corner posts with gold caps
	for px in [34.5, 53.5]:
		for pz in [-65.24, -62.76]:
			_deco_box(Vector3(0.17, 0.85, 0.17), Vector3(px, 0.74, pz), wood)
			var cap := SBRUtil.sphere(0.11, SBRUtil.outlined_mat(GOLD, 0.006, 0.3))
			cap.position = Vector3(px, 1.24, pz)
			add_child(cap)
	# stone entry steps at both ends
	_solid_box(Vector3(1.2, 0.36, 2.6), Vector3(33.7, -0.04, -64), SBRUtil.outlined_mat(ROCK, 0.012))
	_solid_box(Vector3(1.2, 0.36, 2.6), Vector3(54.3, -0.04, -64), SBRUtil.outlined_mat(ROCK, 0.012))

## A little wooden dock on the lake's south shore (round 6): planks
## on posts reaching out over the water — solid, so the bear can
## stand at the end of it and look at the lake.
func _build_lake_dock() -> void:
	var wood := SBRUtil.outlined_mat(WOOD, 0.012)
	_solid_box(Vector3(2.2, 0.14, 3.6), Vector3(40, -0.12, -57.9), wood) # deck, top -0.05
	for px in [39.2, 40.8]:
		for pz in [-59.4, -56.6]:
			var post := SBRUtil.cylinder(0.07, 0.07, 1.0, SBRUtil.mat(Color(0.42, 0.27, 0.13), 0.95), 8)
			post.position = Vector3(px, -0.6, pz)
			add_child(post)

func _plank_lines() -> Node3D:
	var holder := Node3D.new()
	for i in range(5):
		var line := SBRUtil.box(Vector3(2.64, 0.30, 0.10), SBRUtil.mat(Color(0.5, 0.34, 0.19), 0.95))
		line.position = Vector3(0, 0.006, -3.2 + float(i) * 1.6)
		holder.add_child(line)
	return holder

## Shared water material (pool + river channel): a muted natural teal,
## gently transparent so the shallow sandy floor shows through, with only
## a whisper of emission (round 2's was electric blue and glowing).
func _water_material() -> StandardMaterial3D:
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.10, 0.46, 0.55, 0.78)
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wm.roughness = 0.08
	wm.emission_enabled = true
	wm.emission = Color(0.05, 0.28, 0.34)
	wm.emission_energy_multiplier = 0.25
	return wm

## The bridge over the river channel (round 3 — a landmark, not a plank):
## wooden deck at course height (top 2.70), plank seams, side girders,
## two stone piers standing in the water, railed sides the bear can jump
## over but not walk through, gold-capped corner posts.
func _build_bridge() -> void:
	var wood := SBRUtil.outlined_mat(WOOD, 0.014)
	var deck := _solid_box(Vector3(2.6, 0.3, 8.8), Vector3(0, 2.55, -29.5), wood)
	deck.add_child(_plank_lines())
	# side girders under the deck edges
	for gx in [-1.36, 1.36]:
		_deco_box(Vector3(0.16, 0.55, 8.8), Vector3(gx, 2.28, -29.5), SBRUtil.outlined_mat(Color(0.42, 0.27, 0.13), 0.012))
	# stone piers: from the channel floor (1.12) up to the deck underside
	for pz in [-27.3, -31.7]:
		_solid_box(Vector3(1.7, 1.35, 1.1), Vector3(0, 1.75, pz), SBRUtil.outlined_mat(ROCK, 0.012))
	# rails: a low wooden wall (collision matches the visual) + top cap
	for rx in [-1.24, 1.24]:
		_solid_box(Vector3(0.09, 0.45, 8.8), Vector3(rx, 2.925, -29.5), wood)
		_solid_box(Vector3(0.15, 0.09, 8.8), Vector3(rx, 3.19, -29.5), SBRUtil.outlined_mat(Color(0.42, 0.27, 0.13), 0.010))
	# corner posts with gold caps
	for px in [-1.24, 1.24]:
		for pz in [-25.35, -33.65]:
			_deco_box(Vector3(0.17, 0.85, 0.17), Vector3(px, 3.12, pz), wood)
			var cap := SBRUtil.sphere(0.11, SBRUtil.outlined_mat(GOLD, 0.006, 0.3))
			cap.position = Vector3(px, 3.62, pz)
			add_child(cap)

## Open half-tube (arch) mesh: upper half annulus extruded along Z.
## Local origin at the arch base centre; opening faces down.
func _arch_mesh(radius: float, length: float, thickness: float, segs: int) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var r_out := radius
	var r_in := radius - thickness
	var hz := length * 0.5
	var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
		verts.append_array([a, b, c, a, c, d])
		for k in range(6):
			normals.append(n)
	for i in range(segs):
		var t0 := float(i) / float(segs) * PI
		var t1 := float(i + 1) / float(segs) * PI
		var co0 := Vector2(cos(t0), sin(t0))
		var co1 := Vector2(cos(t1), sin(t1))
		# outer surface (normal radial out)
		var mid := (co0 + co1) * 0.5
		var n_out := Vector3(mid.x, mid.y, 0).normalized()
		quad.call(
			Vector3(co0.x * r_out, co0.y * r_out, -hz), Vector3(co1.x * r_out, co1.y * r_out, -hz),
			Vector3(co1.x * r_out, co1.y * r_out, hz), Vector3(co0.x * r_out, co0.y * r_out, hz), n_out)
		# inner surface (normal radial in, winding flipped)
		var n_in := -n_out
		quad.call(
			Vector3(co1.x * r_in, co1.y * r_in, -hz), Vector3(co0.x * r_in, co0.y * r_in, -hz),
			Vector3(co0.x * r_in, co0.y * r_in, hz), Vector3(co1.x * r_in, co1.y * r_in, hz), n_in)
		# end rings (annulus strips) at both z ends
		quad.call(
			Vector3(co0.x * r_out, co0.y * r_out, -hz), Vector3(co0.x * r_in, co0.y * r_in, -hz),
			Vector3(co1.x * r_in, co1.y * r_in, -hz), Vector3(co1.x * r_out, co1.y * r_out, -hz), Vector3(0, 0, -1))
		quad.call(
			Vector3(co0.x * r_out, co0.y * r_out, hz), Vector3(co0.x * r_in, co0.y * r_in, hz),
			Vector3(co1.x * r_in, co1.y * r_in, hz), Vector3(co1.x * r_out, co1.y * r_out, hz), Vector3(0, 0, 1))
	# bottom foot faces at theta 0 and PI (normal down)
	quad.call(
		Vector3(r_in, 0, -hz), Vector3(r_out, 0, -hz), Vector3(r_out, 0, hz), Vector3(r_in, 0, hz), Vector3(0, -1, 0))
	quad.call(
		Vector3(-r_out, 0, -hz), Vector3(-r_in, 0, -hz), Vector3(-r_in, 0, hz), Vector3(-r_out, 0, hz), Vector3(0, -1, 0))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

func _build_tunnel() -> void:
	var green := SBRUtil.outlined_mat(TUNNEL_GREEN, 0.014)
	# side walls (collision)
	_solid_box(Vector3(0.7, 2.5, 5.4), Vector3(-2.05, 3.95, -44), green)
	_solid_box(Vector3(0.7, 2.5, 5.4), Vector3(2.05, 3.95, -44), green)
	# arched roof: open half-tube mesh (a capped cylinder would seal the mouths)
	var roof := MeshInstance3D.new()
	roof.mesh = _arch_mesh(2.35, 5.4, 0.18, 16)
	var roof_mat := SBRUtil.mat(TUNNEL_GREEN, 0.9, 0.0, true)
	var o := ShaderMaterial.new()
	o.shader = SBRUtil.outline_shader()
	o.set_shader_parameter("width", 0.010)
	o.set_shader_parameter("color", Color(0.13, 0.07, 0.03, 1.0))
	roof_mat.next_pass = o
	roof.material_override = roof_mat
	roof.position = Vector3(0, 2.7, -44)
	add_child(roof)
	# lighter rim rings at both mouths
	for z in [-41.25, -46.75]:
		var rim := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 2.02
		torus.outer_radius = 2.44
		torus.rings = 28
		torus.ring_segments = 10
		rim.mesh = torus
		rim.material_override = SBRUtil.outlined_mat(TUNNEL_GREEN_LIGHT, 0.008)
		rim.position = Vector3(0, 2.7, z)
		add_child(rim)

## The walkable hill + cave (round 3 — Solo: "the ground and the hills
## are actually where you can walk on them, and go through tunnels").
## A terraced mesa on its own lawn west of the enemy flats: two rock
## blocks leave a corridor along z (x -11.7..-9.3); a cap slab and two
## grass tiers stack over it, so the tunnel passes THROUGH the hill the
## bear climbs. Climb: lawn -> step (1.02) -> block tops (2.12) ->
## tier 2 (2.91) -> summit (3.77). Inside the corridor: rock lining,
## stalactites, glowing crystals, one dim light, a coin line.
func _build_hill() -> void:
	var rock := SBRUtil.outlined_mat(ROCK, 0.012)
	var grass := SBRUtil.outlined_mat(GRASS, 0.012)
	# tier-1 blocks either side of the corridor
	for bx in [-13.35, -7.65]:
		_solid_box(Vector3(3.3, 2.0, 10.0), Vector3(bx, 1.02, -64), rock)
		_solid_box(Vector3(3.54, 0.14, 10.24), Vector3(bx, 2.09, -64), grass)
	# climb step against the west block's south face
	_solid_box(Vector3(2.4, 1.0, 1.7), Vector3(-13.35, 0.52, -58.15), rock)
	_solid_box(Vector3(2.64, 0.12, 1.94), Vector3(-13.35, 1.06, -58.15), grass)
	# cap slab sealing the corridor roof (underside at y 2.0)
	_solid_box(Vector3(3.0, 0.47, 10.4), Vector3(-10.5, 2.24, -64), rock)
	# tier 2: a wide slab spanning the whole hill, grass on top
	_solid_box(Vector3(8.2, 0.3, 8.4), Vector3(-10.5, 2.62, -64), rock)
	_solid_box(Vector3(8.44, 0.14, 8.64), Vector3(-10.5, 2.84, -64), grass)
	# tier 3: the summit block
	_solid_box(Vector3(4.4, 0.72, 5.2), Vector3(-10.5, 3.27, -64), rock)
	_solid_box(Vector3(4.64, 0.14, 5.44), Vector3(-10.5, 3.70, -64), grass)
	# ---- the cave corridor ----
	# dirt path along the floor
	_deco_box(Vector3(2.4, 0.06, 10.2), Vector3(-10.5, 0.03, -64), SBRUtil.mat(DIRT, 0.95))
	# rock lining on both walls + a dark ceiling skin.
	# ROUND 10: the skin is deliberately oversized — wider than
	# the corridor (its edges tuck into both rock blocks) and
	# longer (it runs in under both mouth lintels), and its top
	# overlaps the cap slab's underside — so no seam anywhere
	# lets sky or outside objects show through overhead: Solo's
	# ceiling rule covers the cave too.
	for wx in [-11.64, -9.36]:
		_deco_box(Vector3(0.12, 2.0, 10.6), Vector3(wx, 1.0, -64), SBRUtil.mat(ROCK_DARK, 0.98))
	_deco_box(Vector3(2.7, 0.14, 10.8), Vector3(-10.5, 1.96, -64), SBRUtil.mat(ROCK_DARK, 0.98))
	_ceilings.append({"name": "cave", "min": Vector2(-11.7, -69.0), "max": Vector2(-9.3, -59.0), "y": 1.9})
	# mouth frames: rock jambs + lintel at both ends
	for mz in [-58.85, -69.15]:
		for jx in [-11.95, -9.05]:
			_deco_box(Vector3(0.55, 2.2, 0.5), Vector3(jx, 1.1, mz), SBRUtil.outlined_mat(ROCK, 0.010))
		_deco_box(Vector3(3.45, 0.55, 0.5), Vector3(-10.5, 2.15, mz), SBRUtil.outlined_mat(ROCK, 0.010))
	# stalactites, kept to the corridor edges so they clear the bear
	var stal_mat := SBRUtil.mat(ROCK_DARK, 0.95)
	for sp in [Vector3(-11.3, 1.68, -61.0), Vector3(-9.7, 1.62, -64.0), Vector3(-11.25, 1.72, -67.0)]:
		var st := SBRUtil.cylinder(0.17, 0.02, 0.65, stal_mat, 8)
		st.position = sp
		add_child(st)
	# glowing crystals + the cave's one dim light
	var crys_mat := SBRUtil.mat(Color(0.35, 0.78, 0.90), 0.35, 0.9)
	for cp in [Vector3(-11.3, 0.30, -62.0), Vector3(-9.7, 0.30, -66.0)]:
		var cr := SBRUtil.cylinder(0.03, 0.16, 0.55, crys_mat, 6)
		cr.position = cp
		cr.rotation.z = 0.25 if cp.x < -10.5 else -0.25
		add_child(cr)
	var cave_light := OmniLight3D.new()
	cave_light.position = Vector3(-10.5, 1.35, -64)
	cave_light.light_color = Color(0.55, 0.85, 0.95)
	cave_light.light_energy = 0.85
	cave_light.omni_range = 5.5
	add_child(cave_light)
	# a coin line leads through the cave; a little arc crowns the summit
	_coin_row(Vector3(-10.5, 0.68, -59.8), Vector3(-10.5, 0.68, -68.2), 5)
	# ROUND 6: a hidden crystal puffle waits just outside the cave's
	# north mouth — the find at the end of the tunnel (bonus, not a goal)
	_make_pickup("puffle_crystal", Vector3(-10.5, 0.62, -70.3))
	_coin_arc(Vector3(-10.5, 4.42, -64), 5, 3.4, 0.4, false)
	_tree(Vector3(-12.3, 3.77, -61.9))
	_bush(Vector3(-8.9, 3.77, -66.2), 0.45)

## One terraced step/tier of the climbable mountain (round 4): a rock
## box from base_y up to just under `top`, with a 0.14 cap slab (grass,
## or snow up high) whose top surface IS `top` — the same construction
## as the walkable hill's tiers, so the two read as one family.
func _step(cx: float, top: float, cz: float, sx: float, sz: float, base_y: float, cap_color: Color = GRASS) -> void:
	var rock_h := top - 0.14 - base_y
	_solid_box(Vector3(sx, rock_h, sz), Vector3(cx, base_y + rock_h * 0.5, cz), SBRUtil.outlined_mat(ROCK, 0.012))
	_solid_box(Vector3(sx + 0.22, 0.14, sz + 0.22), Vector3(cx, top - 0.07, cz), SBRUtil.outlined_mat(cap_color, 0.012))

## The climbable mountain (ROUND 4 — Solo: "make where it has more
## mountains inside the world"). A stepped-pyramid peak on its own
## island west of the hill: four rock tiers with grass ledges, climbed
## by a winding switchback of two-step stairs — up the south face, up
## the west face, switch back up the next west face, then east along
## the north ledge to a snowy summit plateau (top 6.64) with a little
## snow peak, a coin arc and a coin ring. Every rise is 0.83, well
## inside the bear's jump. The range peaks in _build_decor ring the
## course behind it.
func _build_mountain() -> void:
	# the four tiers (walkable tops: 1.66 / 3.32 / 4.98 / 6.64)
	_step(-28, 1.66, -64, 16.4, 16.4, 0.0)
	_step(-28, 3.32, -64, 12.0, 12.0, 1.56)
	_step(-28, 4.98, -64, 8.2, 8.2, 3.22)
	_step(-28, 6.64, -64, 5.6, 5.6, 4.88, SNOW)
	# entry stair: island lawn -> tier 1, up the south face
	_step(-28, 0.83, -54.35, 2.4, 1.3, 0.0)
	_step(-28, 1.66, -55.55, 2.4, 1.1, 0.0)
	# stair 2: tier 1 -> tier 2, up the west face (climbing north)
	_step(-35.15, 2.49, -59.6, 1.85, 2.0, 1.56)
	_step(-35.15, 3.32, -61.3, 1.85, 1.6, 1.56)
	# stair 3: tier 2 -> tier 3, up the west face again (switchback:
	# this flight climbs south, back over the one below)
	_step(-33.0, 4.15, -66.6, 1.75, 2.0, 3.22)
	_step(-33.0, 4.98, -65.2, 1.75, 1.5, 3.22)
	# stair 4: tier 3 -> summit, east along the north ledge, snow-capped
	# (kept east so the ledge walk west of it stays clear of the caps)
	_step(-29.6, 5.81, -67.45, 1.9, 1.2, 4.88, SNOW)
	_step(-28.25, 6.64, -67.45, 1.7, 1.2, 4.88, SNOW)
	# the little snow peak on the summit's west corner (solid, like the
	# castle tower: the bear bumps into it, never through it)
	var peak_body := StaticBody3D.new()
	var pc := SBRUtil.cylinder(0.10, 1.25, 1.9, SBRUtil.outlined_mat(SNOW, 0.010), 14)
	peak_body.add_child(pc)
	var pshape := CollisionShape3D.new()
	var pcyl := CylinderShape3D.new()
	pcyl.radius = 1.25
	pcyl.height = 1.9
	pshape.shape = pcyl
	peak_body.add_child(pshape)
	peak_body.position = Vector3(-29.9, 6.64 + 0.95, -62.1)
	add_child(peak_body)
	# summit reward: a coin arc + a coin ring around it
	_coin_arc(Vector3(-27.6, 7.30, -63.6), 5, 3.2, 0.45, false)
	for i in range(6):
		var a := float(i) / 6.0 * TAU
		_make_pickup("coin", Vector3(-27.6 + cos(a) * 1.9, 7.28, -63.6 + sin(a) * 1.9))
	# snow patches on the high ledges (flat deco, like the mow patches)
	var patch1 := SBRUtil.box(Vector3(1.6, 0.035, 1.1), SBRUtil.mat(SNOW, 0.7))
	patch1.position = Vector3(-24.8, 4.99, -67.5)
	add_child(patch1)
	var patch2 := SBRUtil.box(Vector3(1.4, 0.035, 1.2), SBRUtil.mat(SNOW, 0.7))
	patch2.position = Vector3(-33.5, 3.33, -58.9)
	add_child(patch2)
	# trees on the ledges the path doesn't use + island lawn dressing
	_tree(Vector3(-20.9, 1.66, -64))
	_tree(Vector3(-24.5, 3.32, -58.9))
	_tree(Vector3(-19.3, 0.02, -73.3))
	_tree(Vector3(-36.2, 0.02, -54.3))
	# boulders: against the mountain's foot and up on the north ledge
	for bp in [Vector3(-36.3, 0.02, -61.0), Vector3(-25.5, 1.66, -71.2)]:
		var b := SBRUtil.sphere(0.55, SBRUtil.outlined_mat(ROCK, 0.012), Vector3(1, 0.72, 1))
		b.position = bp + Vector3(0, 0.30, 0)
		add_child(b)
	# ROUND 6: a hidden red puffle sits on tier 2's south ledge, off
	# the switchback path — a find for climbers who look around
	_make_pickup("puffle_red", Vector3(-30.5, 3.95, -58.9))

## The Bear Den Keep (round 2 — Solo: "walls as you enter a building or a
## castle"). A little original stone keep on its own lawn east of the
## enemy flats: walk in through the west doorway into a real room —
## stone walls, a roof overhead that blocks the sun, wooden floor, a red
## rug, torchlight and glowing windows, coins and a Paw Block inside,
## and the same door back out. Red bear banner + flag on top.
func _build_castle() -> void:
	var stone := SBRUtil.outlined_mat(Color(0.50, 0.51, 0.57), 0.010)
	var stone_dark := SBRUtil.outlined_mat(Color(0.38, 0.39, 0.45), 0.010)
	var stone_light := SBRUtil.outlined_mat(Color(0.63, 0.64, 0.69), 0.008)
	# walls (interior room x 7.6..13.4, z -67..-61, wall height 3.4)
	_solid_box(Vector3(0.5, 3.4, 2.35), Vector3(7.35, 1.7, -66.08), stone) # west, north of door
	_solid_box(Vector3(0.5, 3.4, 2.35), Vector3(7.35, 1.7, -61.93), stone) # west, south of door
	_solid_box(Vector3(0.5, 0.9, 1.8), Vector3(7.35, 2.95, -64.0), stone) # west lintel over the door
	_solid_box(Vector3(0.5, 3.4, 6.5), Vector3(13.65, 1.7, -64.0), stone) # east
	_solid_box(Vector3(6.8, 3.4, 0.5), Vector3(10.5, 1.7, -67.25), stone) # north
	_solid_box(Vector3(6.8, 3.4, 0.5), Vector3(10.5, 1.7, -60.75), stone) # south
	# roof slab (solid: it is what makes the inside shady) + crenellations
	_solid_box(Vector3(7.3, 0.35, 7.5), Vector3(10.5, 3.58, -64.0), stone_dark)
	# ROUND 10: a finished ceiling skin under the slab (Solo's
	# ceiling rule) — the room reads enclosed overhead, lit by
	# its torches like the rest of the room
	_ceiling(10.5, 3.34, -64.0, 6.2, 6.6, Color(0.55, 0.50, 0.44), "castle")
	for i in range(6):
		_deco_box(Vector3(0.55, 0.42, 0.4), Vector3(7.15 + float(i) * 1.34, 3.96, -67.45), stone)
		_deco_box(Vector3(0.55, 0.42, 0.4), Vector3(7.15 + float(i) * 1.34, 3.96, -60.55), stone)
	for i in range(5):
		_deco_box(Vector3(0.4, 0.42, 0.55), Vector3(13.85, 3.96, -66.6 + float(i) * 1.34), stone)
	# corner tower with a cone roof and the bear flag
	var tower := StaticBody3D.new()
	var tc := SBRUtil.cylinder(0.85, 0.95, 4.6, stone, 18)
	tower.add_child(tc)
	var tshape := CollisionShape3D.new()
	var tcyl := CylinderShape3D.new()
	tcyl.radius = 0.95
	tcyl.height = 4.6
	tshape.shape = tcyl
	tower.add_child(tshape)
	tower.position = Vector3(14.15, 2.3, -67.6)
	add_child(tower)
	var cone := SBRUtil.cylinder(0.02, 1.18, 1.15, SBRUtil.outlined_mat(Color(0.80, 0.14, 0.14), 0.010), 18)
	cone.position = Vector3(14.15, 5.18, -67.6)
	add_child(cone)
	var fpole := SBRUtil.cylinder(0.035, 0.035, 1.1, SBRUtil.mat(Color(0.23, 0.23, 0.26), 0.5), 8)
	fpole.position = Vector3(14.15, 6.25, -67.6)
	add_child(fpole)
	var fcloth := SBRUtil.box(Vector3(0.85, 0.48, 0.04), SBRUtil.outlined_mat(Color(0.85, 0.13, 0.13), 0.006))
	fcloth.position = Vector3(14.60, 6.55, -67.6)
	add_child(fcloth)
	# door trim: light stone band + gold paw medallion over the doorway
	_deco_box(Vector3(0.62, 0.34, 2.3), Vector3(7.35, 2.62, -64.0), stone_light)
	var med := SBRUtil.sphere(0.30, SBRUtil.outlined_mat(GOLD, 0.006, 0.3), Vector3(0.20, 1, 1))
	med.position = Vector3(7.0, 2.62, -64.0)
	add_child(med)
	# red banners flanking the door
	for bz in [-65.75, -62.25]:
		_deco_box(Vector3(0.07, 1.25, 0.55), Vector3(7.06, 1.95, bz), SBRUtil.outlined_mat(Color(0.78, 0.13, 0.13), 0.006))
	# dirt path from the flats to the door
	var path := SBRUtil.box(Vector3(2.6, 0.03, 2.1), SBRUtil.mat(DIRT, 0.95))
	path.position = Vector3(6.35, 0.015, -64.0)
	add_child(path)
	# ---- inside ----
	var floor := SBRUtil.box(Vector3(5.8, 0.07, 6.0), SBRUtil.mat(Color(0.42, 0.27, 0.13), 0.9))
	floor.position = Vector3(10.5, 0.035, -64.0)
	add_child(floor)
	for i in range(4):
		var seam := SBRUtil.box(Vector3(5.8, 0.075, 0.05), SBRUtil.mat(Color(0.30, 0.18, 0.08), 0.95))
		seam.position = Vector3(10.5, 0.038, -66.4 + float(i) * 1.6)
		add_child(seam)
	var rug := SBRUtil.box(Vector3(2.7, 0.045, 3.3), SBRUtil.outlined_mat(Color(0.70, 0.13, 0.13), 0.005))
	rug.position = Vector3(10.3, 0.06, -64.0)
	add_child(rug)
	var rug_in := SBRUtil.box(Vector3(1.9, 0.05, 2.5), SBRUtil.mat(Color(0.92, 0.80, 0.55), 0.9))
	rug_in.position = Vector3(10.3, 0.065, -64.0)
	add_child(rug_in)
	# glowing windows on the east + north interior walls (warm daylight)
	var win_mat := SBRUtil.mat(Color(1.0, 0.84, 0.52), 0.4, 0.9)
	var frame_mat := SBRUtil.mat(Color(0.30, 0.20, 0.10), 0.9)
	for wz in [-62.55, -65.45]:
		_deco_box(Vector3(0.06, 1.15, 0.95), Vector3(13.36, 2.05, wz), win_mat)
		_deco_box(Vector3(0.07, 1.15, 0.09), Vector3(13.35, 2.05, wz), frame_mat)
		_deco_box(Vector3(0.07, 0.09, 0.95), Vector3(13.35, 2.05, wz), frame_mat)
	_deco_box(Vector3(0.95, 1.15, 0.06), Vector3(10.5, 2.05, -66.96), win_mat)
	_deco_box(Vector3(0.09, 1.15, 0.07), Vector3(10.5, 2.05, -66.95), frame_mat)
	# torches: bracket + flame + warm light (flicker in _process)
	_castle_torch(Vector3(7.72, 2.15, -62.2), 0.0)
	_castle_torch(Vector3(13.28, 2.15, -65.8), 2.1)
	# treasure: little stacks of gold by the north wall
	for i in range(3):
		var stack := SBRUtil.cylinder(0.30 - float(i) * 0.05, 0.32 - float(i) * 0.05, 0.12, SBRUtil.outlined_mat(GOLD, 0.006, 0.3), 16)
		stack.position = Vector3(8.45, 0.13 + float(i) * 0.115, -66.15)
		add_child(stack)
	# the inside goodies: a coin arc over the rug + a Paw Block to bonk
	_coin_arc(Vector3(10.3, 0.8, -64.0), 5, 3.2, 0.35, false)
	_build_paw_block(Vector3(12.35, 2.05, -65.9))
	# ROUND 9: furnish the castle room like the houses — a little
	# table with chairs in the south-west corner, a shelf of books
	_furn_table(Vector3(9.0, 0, -62.1), 1.3)
	_furn_chair(Vector3(8.1, 0, -62.1), PI * 0.5)
	_furn_chair(Vector3(9.9, 0, -62.1), -PI * 0.5)
	_furn_shelf(Vector3(12.5, 0, -61.25), PI)

func _castle_torch(at: Vector3, phase: float) -> void:
	var bracket := SBRUtil.cylinder(0.035, 0.045, 0.5, SBRUtil.mat(Color(0.25, 0.16, 0.08), 0.9), 8)
	bracket.position = at + Vector3(0, -0.28, 0)
	add_child(bracket)
	var flame := SBRUtil.cylinder(0.02, 0.11, 0.34, SBRUtil.mat(Color(1.0, 0.62, 0.15), 0.35, 1.5), 10)
	flame.position = at + Vector3(0, 0.05, 0)
	add_child(flame)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.60, 0.24)
	light.light_energy = 1.35
	light.omni_range = 6.5
	light.position = at + Vector3(0, 0.15, 0)
	light.set_meta("phase", phase)
	add_child(light)
	_torches.append(light)

## A solid step block for the rooftop buildings (ROUND 8): a stone
## block from just under the meadow (-0.1) up to `top`.
func _bstep(cx: float, top: float, cz: float, sx: float, sz: float, material: Material) -> void:
	_solid_box(Vector3(sx, top + 0.1, sz), Vector3(cx, (top - 0.1) * 0.5, cz), material)

## One RUN-UP building (ROUND 8; ROUND 9: ENTERABLE). A village
## house with a flat rooftop the bear can climb onto and run across
## AND a real hollow interior: perimeter walls with a genuine door
## gap on `door_side`, a wooden floor, and the same roof slab with
## its coloured trim overhang + parapet lips on top (the rooftop
## route is untouched). While the bear is inside, the roof slab and
## parapets hide so the camera can see the room (see _process).
## `bname` registers the interior for interior_at().
func _building(cx: float, cz: float, sx: float, sz: float, roof_top: float,
		wall_mat: Material, trim_mat: Material, parapets: Array, door_side := "s", bname := "") -> void:
	var wall_top := roof_top - 0.18
	var wall_h := wall_top + 0.1
	var wall_cy := (wall_top - 0.1) * 0.5
	var t := 0.3 # wall thickness
	# wooden floor inside
	var floor := SBRUtil.box(Vector3(sx - 0.2, 0.07, sz - 0.2), SBRUtil.mat(Color(0.45, 0.29, 0.14), 0.9))
	floor.position = Vector3(cx, 0.0, cz)
	add_child(floor)
	# north + south walls (the south wall carries the door unless
	# door_side says otherwise)
	_house_wall(Vector3(cx, wall_cy, cz - sz * 0.5 + t * 0.5), Vector3(sx, wall_h, t), wall_mat, "s" if door_side == "n" else "")
	_house_wall(Vector3(cx, wall_cy, cz + sz * 0.5 - t * 0.5), Vector3(sx, wall_h, t), wall_mat, "s" if door_side == "s" else "")
	# east + west walls
	_house_wall(Vector3(cx + sx * 0.5 - t * 0.5, wall_cy, cz), Vector3(t, wall_h, sz), wall_mat, "w" if door_side == "e" else "")
	_house_wall(Vector3(cx - sx * 0.5 + t * 0.5, wall_cy, cz), Vector3(t, wall_h, sz), wall_mat, "w" if door_side == "w" else "")
	# the roof: slab + parapets, collected so they can hide while
	# the bear is inside (collision stays; only the meshes hide)
	var roof_bodies: Array = []
	roof_bodies.append(_solid_box(Vector3(sx + 0.5, 0.18, sz + 0.5), Vector3(cx, roof_top - 0.09, cz), trim_mat))
	if parapets.has("n"):
		roof_bodies.append(_solid_box(Vector3(sx + 0.5, 0.32, 0.18), Vector3(cx, roof_top + 0.16, cz - (sz + 0.5) * 0.5 + 0.09), trim_mat))
	if parapets.has("s"):
		roof_bodies.append(_solid_box(Vector3(sx + 0.5, 0.32, 0.18), Vector3(cx, roof_top + 0.16, cz + (sz + 0.5) * 0.5 - 0.09), trim_mat))
	if parapets.has("w"):
		roof_bodies.append(_solid_box(Vector3(0.18, 0.32, sz + 0.5), Vector3(cx - (sx + 0.5) * 0.5 + 0.09, roof_top + 0.16, cz), trim_mat))
	if parapets.has("e"):
		roof_bodies.append(_solid_box(Vector3(0.18, 0.32, sz + 0.5), Vector3(cx + (sx + 0.5) * 0.5 - 0.09, roof_top + 0.16, cz), trim_mat))
	# window deco on the two long faces
	var win_mat := SBRUtil.mat(Color(0.16, 0.20, 0.28), 0.5)
	for wx in [cx - sx * 0.28, cx + sx * 0.28]:
		_deco_box(Vector3(0.72, 0.8, 0.08), Vector3(wx, roof_top * 0.55, cz + sz * 0.5 + 0.02), win_mat)
		_deco_box(Vector3(0.72, 0.8, 0.08), Vector3(wx, roof_top * 0.55, cz - sz * 0.5 - 0.02), win_mat)
	# ROUND 10: the interior ceiling (Solo's ceiling rule) — a
	# face-down skin just under the roof slab, spanning wall to
	# wall. The roof still hides for the camera while the bear is
	# inside; the ceiling is what the bear sees overhead.
	if bname != "":
		_ceiling(cx, wall_top - 0.05, cz, sx - 0.3, sz - 0.3, Color(0.52, 0.36, 0.18), bname)
	if bname != "":
		_buildings.append({
			"name": bname,
			"min": Vector2(cx - sx * 0.5 + 0.4, cz - sz * 0.5 + 0.4),
			"max": Vector2(cx + sx * 0.5 - 0.4, cz + sz * 0.5 - 0.4),
			"roof_top": roof_top,
			"roof_bodies": roof_bodies,
		})

## One wall of a round-9 house: a single solid box, or — when
## `door_axis` is "s"/"w" — two side segments plus a lintel leaving
## a real doorway (1.15 wide, 1.7 tall) in the middle. `size` is the
## full wall box; for a door wall along X the gap is cut across X,
## for one along Z across Z.
func _house_wall(center: Vector3, size: Vector3, mat: Material, door_axis: String) -> void:
	if door_axis == "":
		_solid_box(size, center, mat)
		return
	var gap := 1.15
	var gap_top := 1.7
	var along_x := size.x > size.z
	var span := size.x if along_x else size.z
	var side_len := (span - gap) * 0.5
	var bottom_h := gap_top + 0.1 # segments run from -0.1 up to gap_top
	for sgn in [-1.0, 1.0]:
		var off: float = sgn * (gap * 0.5 + side_len * 0.5)
		var seg_size := Vector3(side_len, bottom_h, size.z) if along_x else Vector3(size.x, bottom_h, side_len)
		var seg_pos := center + (Vector3(off, 0, 0) if along_x else Vector3(0, 0, off))
		seg_pos.y = (gap_top - 0.1) * 0.5
		_solid_box(seg_size, seg_pos, mat)
	# the lintel over the doorway, up to the wall's full height
	var lintel_h := size.y - gap_top - 0.1
	var lintel_size := Vector3(gap, lintel_h, size.z) if along_x else Vector3(size.x, lintel_h, gap)
	var lintel_pos := center
	lintel_pos.y = gap_top + lintel_h * 0.5
	_solid_box(lintel_size, lintel_pos, mat)
	# a light trim band over the door so the doorway reads from outside
	var trim := SBRUtil.mat(Color(0.92, 0.85, 0.68), 0.85)
	if along_x:
		_deco_box(Vector3(gap + 0.3, 0.14, size.z + 0.1), Vector3(center.x, gap_top + 0.05, center.z), trim)
	else:
		_deco_box(Vector3(size.x + 0.1, 0.14, gap + 0.3), Vector3(center.x, gap_top + 0.05, center.z), trim)

## Which building interior (if any) a position is inside: "castle"
## for the Bear Den Keep, a house name, "keep" for the fortress
## keep's great hall, or "" outdoors. The camera and the smoke
## test ask this.
func interior_at(pos: Vector3) -> String:
	if is_inside_castle(pos):
		return "castle"
	for b in _buildings:
		var mn: Vector2 = b["min"]
		var mx: Vector2 = b["max"]
		if pos.x >= mn.x and pos.x <= mx.x and pos.z >= mn.y and pos.z <= mx.y and pos.y < float(b["roof_top"]) - 0.25:
			return String(b["name"])
	return ""

## ROUND 10 — Solo's ceiling rule: "It's supposed to have a
## ceiling. You're not supposed to see the next coin over your
## head." Every enclosed space gets one of these: a plane turned
## face-down at the top of the room. From inside it reads as a
## real ceiling lit by the room's own lights, and it blocks any
## view of the sky or of outside objects overhead. From above it
## is culled away entirely — which is what lets the follow
## camera stay over the room (and the roof-hide trick keep
## working) without the ceiling ever hiding the bear. Each one
## registers in _ceilings so the smoke suite can prove a ceiling
## is overhead while the bear stands inside.
func _ceiling(cx: float, y: float, cz: float, sx: float, sz: float, color: Color, ceil_name: String) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(sx, sz)
	mi.mesh = pm
	mi.material_override = SBRUtil.mat(color, 0.95)
	mi.rotation.x = PI # face down: visible from below, culled from above
	mi.position = Vector3(cx, y, cz)
	add_child(mi)
	_ceilings.append({
		"name": ceil_name,
		"min": Vector2(cx - sx * 0.5, cz - sz * 0.5),
		"max": Vector2(cx + sx * 0.5, cz + sz * 0.5),
		"y": y,
	})

## Which registered ceiling (if any) is over this position.
func ceiling_overhead(pos: Vector3) -> String:
	for c in _ceilings:
		var mn: Vector2 = c["min"]
		var mx: Vector2 = c["max"]
		if pos.x >= mn.x and pos.x <= mx.x and pos.z >= mn.y and pos.z <= mx.y and pos.y < float(c["y"]):
			return String(c["name"])
	return ""

## The RUN-UP BUILDINGS (ROUND 8 — Solo: "make it where you can run
## up buildings or something that makes it different"): a little
## three-house cluster on the east meadow, south of the lake, built
## to be CLIMBED — stone steps up the first house's west side,
## across its roof, a step up to the second house's roof, steps
## north up to the stone tower house (the highest roof), then an
## east step down to a low annex terrace and steps back to the
## ground. Every rise is 0.55 or less. Coins on every roof and a
## coin ring on the highest — the rooftop reward. (The hidden
## puffles stay where rounds 1–6 put them; the roofs carry coins.)
func _build_rooftops() -> void:
	var stone_step := SBRUtil.outlined_mat(ROCK, 0.012)
	var cream := SBRUtil.outlined_mat(Color(0.93, 0.82, 0.60), 0.012)
	var tan := SBRUtil.outlined_mat(Color(0.85, 0.66, 0.44), 0.012)
	var slate := SBRUtil.outlined_mat(Color(0.52, 0.54, 0.62), 0.012)
	var terra := SBRUtil.outlined_mat(Color(0.76, 0.34, 0.22), 0.012)
	_building(36, -42, 7, 6, 2.2, cream, terra, ["n", "s"], "s", "house_cream") # B1, roof 2.2
	_building(44.5, -42, 7, 6, 3.3, tan, terra, ["s", "e"], "s", "house_tan") # B2, roof 3.3
	_building(44.5, -51.5, 7, 6, 4.4, slate, terra, ["n", "w"], "w", "house_tower") # B3, roof 4.4
	# ROUND 9: the houses are ENTERABLE now — furnish the rooms
	_furnish_houses()
	# ground steps up B1's west side
	_bstep(30.3, 0.5, -42, 1.3, 2.4, stone_step)
	_bstep(31.35, 1.05, -42, 1.3, 2.4, stone_step)
	_bstep(32.4, 1.6, -42, 1.3, 2.4, stone_step)
	# a step from B1's roof up to B2's roof
	_bstep(40.25, 2.75, -42, 1.7, 2.4, stone_step)
	# steps from B2's roof up to B3's roof, climbing north (the top
	# step sits a hair under roof height so the two tops never
	# z-fight where they meet)
	_bstep(44.5, 3.85, -46.4, 2.4, 1.6, stone_step)
	_bstep(44.5, 4.38, -47.9, 2.4, 1.4, stone_step)
	# B3's east step down to the annex terrace, then steps to ground
	_bstep(49.6, 3.3, -51.5, 1.6, 2.4, stone_step)
	_solid_box(Vector3(4.5, 2.3, 4.0), Vector3(50.05, 1.05, -51.5), tan) # annex, top 2.2
	_bstep(52.9, 1.65, -51.5, 1.2, 2.4, stone_step)
	_bstep(53.9, 1.1, -51.5, 1.2, 2.4, stone_step)
	_bstep(54.9, 0.55, -51.5, 1.2, 2.4, stone_step)
	# a chimney on B2 (ROUND 9: moved over the new fireplace on the
	# north wall inside) and a bush on the annex
	_deco_box(Vector3(0.7, 1.1, 0.7), Vector3(46.8, 3.85, -44.3), stone_step)
	_bush(Vector3(51.3, 2.2, -49.9), 0.5)
	# the rooftop reward: coins on every roof, a ring on the highest
	_make_pickup("coin", Vector3(34.0, 2.84, -43.2))
	_make_pickup("coin", Vector3(34.0, 2.84, -40.8))
	_make_pickup("coin", Vector3(42.6, 3.94, -43.6))
	_make_pickup("coin", Vector3(46.4, 3.94, -40.4))
	for i in range(6):
		var a := float(i) / 6.0 * TAU
		_make_pickup("coin", Vector3(44.5 + cos(a) * 1.9, 5.04, -51.5 + sin(a) * 1.9))

## ------------------------------------------------------- furniture (ROUND 9)
## Simple original furniture from the project's own primitives, in
## the same warm style as the castle room: wood, cloth colours,
## stone. Tables and beds are solid (the bear walks around them);
## chairs, rugs and shelves hug the walls.
func _furn_rug(at: Vector3, sx: float, sz: float, col: Color) -> void:
	var rug := SBRUtil.box(Vector3(sx, 0.045, sz), SBRUtil.outlined_mat(col, 0.005))
	rug.position = at + Vector3(0, 0.055, 0)
	add_child(rug)
	var inner := SBRUtil.box(Vector3(sx * 0.68, 0.05, sz * 0.68), SBRUtil.mat(Color(0.92, 0.80, 0.55), 0.9))
	inner.position = at + Vector3(0, 0.06, 0)
	add_child(inner)

func _furn_table(at: Vector3, wide := 1.5) -> void:
	var wood := SBRUtil.outlined_mat(WOOD, 0.010)
	_solid_box(Vector3(wide, 0.09, 0.95), at + Vector3(0, 0.72, 0), wood)
	for lx in [-wide * 0.5 + 0.12, wide * 0.5 - 0.12]:
		for lz in [-0.36, 0.36]:
			_deco_box(Vector3(0.09, 0.7, 0.09), at + Vector3(lx, 0.35, lz), wood)

func _furn_chair(at: Vector3, yaw: float) -> void:
	var wood := SBRUtil.outlined_mat(Color(0.42, 0.27, 0.13), 0.010)
	var seat := SBRUtil.box(Vector3(0.44, 0.07, 0.42), wood)
	seat.position = at + Vector3(0, 0.42, 0)
	seat.rotation.y = yaw
	add_child(seat)
	var back := SBRUtil.box(Vector3(0.44, 0.55, 0.07), wood)
	back.position = at + Vector3(sin(yaw) * -0.19, 0.72, cos(yaw) * -0.19)
	back.rotation.y = yaw
	add_child(back)

func _furn_bed(at: Vector3, blanket: Color) -> void:
	var frame := SBRUtil.outlined_mat(Color(0.42, 0.27, 0.13), 0.010)
	_solid_box(Vector3(1.05, 0.28, 2.0), at + Vector3(0, 0.17, 0), frame)
	var mattress := SBRUtil.box(Vector3(0.98, 0.14, 1.92), SBRUtil.mat(Color(0.96, 0.93, 0.85), 0.9))
	mattress.position = at + Vector3(0, 0.37, 0)
	add_child(mattress)
	var blanket_box := SBRUtil.box(Vector3(1.0, 0.09, 1.25), SBRUtil.outlined_mat(blanket, 0.008))
	blanket_box.position = at + Vector3(0, 0.43, 0.30)
	add_child(blanket_box)
	var pillow := SBRUtil.box(Vector3(0.62, 0.11, 0.4), SBRUtil.mat(Color(0.99, 0.97, 0.92), 0.9))
	pillow.position = at + Vector3(0, 0.47, -0.68)
	add_child(pillow)

func _furn_shelf(at: Vector3, yaw: float) -> void:
	var wood := SBRUtil.outlined_mat(Color(0.42, 0.27, 0.13), 0.010)
	var holder := Node3D.new()
	holder.position = at
	holder.rotation.y = yaw
	add_child(holder)
	for lvl in [0.35, 0.85, 1.35]:
		var board := SBRUtil.box(Vector3(1.3, 0.06, 0.3), wood)
		board.position = Vector3(0, lvl, 0)
		holder.add_child(board)
	var book_cols := [Color(0.78, 0.2, 0.2), Color(0.2, 0.45, 0.75), Color(0.25, 0.65, 0.3), Color(0.9, 0.7, 0.2), Color(0.55, 0.35, 0.75)]
	for i in range(5):
		var book := SBRUtil.box(Vector3(0.13, 0.3, 0.2), SBRUtil.mat(book_cols[i], 0.85))
		book.position = Vector3(-0.48 + float(i) * 0.17, 0.53, 0)
		holder.add_child(book)
	for i in range(3):
		var jar := SBRUtil.cylinder(0.07, 0.08, 0.2, SBRUtil.mat(Color(0.85, 0.6, 0.3), 0.6), 10)
		jar.position = Vector3(-0.3 + float(i) * 0.3, 0.98, 0)
		holder.add_child(jar)

func _furn_lamp(at: Vector3) -> void:
	var post := SBRUtil.cylinder(0.035, 0.05, 1.15, SBRUtil.mat(Color(0.3, 0.2, 0.1), 0.9), 8)
	post.position = at + Vector3(0, 0.58, 0)
	add_child(post)
	var shade := SBRUtil.cylinder(0.10, 0.19, 0.24, SBRUtil.mat(Color(1.0, 0.82, 0.45), 0.5, 1.1), 12)
	shade.position = at + Vector3(0, 1.22, 0)
	add_child(shade)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.78, 0.42)
	light.light_energy = 0.85
	light.omni_range = 4.2
	light.position = at + Vector3(0, 1.2, 0)
	add_child(light)

func _furn_fireplace(at: Vector3) -> void:
	var stone := SBRUtil.outlined_mat(ROCK, 0.010)
	_solid_box(Vector3(1.3, 1.5, 0.45), at + Vector3(0, 0.75, 0), stone)
	var mouth := SBRUtil.box(Vector3(0.7, 0.62, 0.1), SBRUtil.mat(Color(0.08, 0.05, 0.04), 0.95))
	mouth.position = at + Vector3(0, 0.38, 0.24)
	add_child(mouth)
	var fire := SBRUtil.cylinder(0.02, 0.16, 0.4, SBRUtil.mat(Color(1.0, 0.6, 0.15), 0.35, 1.5), 10)
	fire.position = at + Vector3(0, 0.28, 0.22)
	add_child(fire)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.58, 0.22)
	light.light_energy = 1.1
	light.omni_range = 5.0
	light.position = at + Vector3(0, 0.6, 0.55)
	light.set_meta("phase", 1.3)
	add_child(light)
	_torches.append(light) # the fireplace flickers with the torches

## Dress the three round-8 houses (ROUND 9). Interiors: B1 x
## 32.9..39.1 / z -44.9..-39.1, B2 x 41.4..47.6 / z -44.9..-39.1,
## B3 x 41.4..47.6 / z -54.4..-48.6. Doors: B1 + B2 south, B3 west.
func _furnish_houses() -> void:
	# B1, the cream house: a kitchen table, chairs, a rug, a lamp
	_furn_rug(Vector3(36, 0, -41.6), 2.6, 3.0, Color(0.55, 0.25, 0.55))
	_furn_table(Vector3(37.4, 0, -43.4))
	_furn_chair(Vector3(36.5, 0, -43.4), PI * 0.5)
	_furn_chair(Vector3(38.3, 0, -43.4), -PI * 0.5)
	_furn_lamp(Vector3(33.6, 0, -44.2))
	_furn_shelf(Vector3(38.6, 0, -44.55), 0.0)
	# B2, the tan house: the fireplace (its chimney sits above the
	# south wall), a bed, shelves
	_furn_fireplace(Vector3(46.8, 0, -44.55))
	_furn_bed(Vector3(42.4, 0, -43.6), Color(0.25, 0.5, 0.8))
	_furn_shelf(Vector3(47.35, 0, -41.5), -PI * 0.5)
	_furn_rug(Vector3(44.5, 0, -41.8), 2.4, 2.6, Color(0.7, 0.3, 0.18))
	# B3, the stone tower house: a bed, a table, shelves, a lamp
	_furn_bed(Vector3(42.6, 0, -53.3), Color(0.6, 0.2, 0.25))
	_furn_table(Vector3(46.7, 0, -49.7), 1.2)
	_furn_chair(Vector3(46.7, 0, -50.6), PI)
	_furn_shelf(Vector3(47.35, 0, -52.6), -PI * 0.5)
	_furn_lamp(Vector3(42.1, 0, -49.3))
	# a few coins tucked inside, so going in pays
	_make_pickup("coin", Vector3(34.3, 0.68, -40.4))
	_make_pickup("coin", Vector3(38.0, 0.68, -40.2))
	_make_pickup("coin", Vector3(44.9, 0.68, -53.9))
	_make_pickup("coin", Vector3(42.6, 0.68, -49.9))

## The FORTRESS (ROUND 8 — Solo: "castles like in Mario" —
## inspiration only, original design): a second, LARGER fortress
## landmark on the far-east meadow, where the Fortress Road leads —
## stone curtain walls with battlements, four crenellated corner
## towers, a gate with a lintel, banners and torches, and a tall
## keep with the big red flag and a gold paw medallion. The gate
## opens into a walkable courtyard, and (ROUND 9) the keep's ground
## floor is an enterable great hall.
func _build_fortress() -> void:
	var stone := SBRUtil.outlined_mat(Color(0.50, 0.51, 0.57), 0.010)
	var stone_dark := SBRUtil.outlined_mat(Color(0.38, 0.39, 0.45), 0.010)
	var stone_light := SBRUtil.outlined_mat(Color(0.63, 0.64, 0.69), 0.008)
	# courtyard floor (solid — the bear walks on it through the gate)
	_solid_box(Vector3(16.4, 0.3, 12.4), Vector3(64, -0.12, -100), stone_light)
	# walls: the front (south) wall in two segments with a gate gap
	_solid_box(Vector3(7.3, 5.0, 0.8), Vector3(58.65, 2.4, -93), stone)
	_solid_box(Vector3(7.3, 5.0, 0.8), Vector3(69.35, 2.4, -93), stone)
	_solid_box(Vector3(3.4, 1.4, 0.8), Vector3(64, 4.3, -93), stone) # gate lintel
	_solid_box(Vector3(18.8, 5.0, 0.8), Vector3(64, 2.4, -107), stone) # north wall
	_solid_box(Vector3(0.8, 5.0, 13.2), Vector3(55, 2.4, -100), stone) # west wall
	_solid_box(Vector3(0.8, 5.0, 13.2), Vector3(73, 2.4, -100), stone) # east wall
	# battlements along the wall tops (deco)
	for bx in [56.5, 58.2, 59.9, 66.1, 67.8, 69.5, 71.2]:
		_deco_box(Vector3(0.55, 0.45, 0.5), Vector3(bx, 5.12, -93), stone)
	for bx in [56.5, 58.2, 59.9, 61.6, 63.3, 65.0, 66.7, 68.4, 70.1, 71.8]:
		_deco_box(Vector3(0.55, 0.45, 0.5), Vector3(bx, 5.12, -107), stone)
	for bz in [-104.5, -102.5, -100.5, -98.5, -96.5]:
		_deco_box(Vector3(0.5, 0.45, 0.55), Vector3(55, 5.12, bz), stone)
		_deco_box(Vector3(0.5, 0.45, 0.55), Vector3(73, 5.12, bz), stone)
	# four corner towers with crenellated tops (solid, like the
	# Bear Den Keep's tower: the bear bumps into them)
	for tp in [Vector2(55, -93), Vector2(73, -93), Vector2(55, -107), Vector2(73, -107)]:
		var tower := StaticBody3D.new()
		var tc := SBRUtil.cylinder(1.9, 2.1, 8.0, stone, 18)
		tower.add_child(tc)
		var tshape := CollisionShape3D.new()
		var tcyl := CylinderShape3D.new()
		tcyl.radius = 2.1
		tcyl.height = 8.0
		tshape.shape = tcyl
		tower.add_child(tshape)
		tower.position = Vector3(tp.x, 3.9, tp.y)
		add_child(tower)
		var cap := SBRUtil.cylinder(2.0, 2.0, 0.25, stone_dark, 18)
		cap.position = Vector3(tp.x, 8.0, tp.y)
		add_child(cap)
		for k in range(6):
			var a := float(k) / 6.0 * TAU
			_deco_box(Vector3(0.5, 0.5, 0.5), Vector3(tp.x + cos(a) * 1.6, 8.35, tp.y + sin(a) * 1.6), stone)
	# the keep: a tall tower at the courtyard's north end,
	# crenellated, with the big red flag and a gold paw medallion.
	# ROUND 9: the ground floor is a real GREAT HALL now — hollow
	# walls, a grand door in the south face, a ceiling slab, and
	# the solid upper tower above it (the ceiling + upper block
	# hide while the bear is inside, like the houses' roofs).
	var keep_roof: Array = []
	# south wall with the grand door gap (1.5 wide, 2.7 tall)
	_solid_box(Vector3(2.75, 4.7, 0.5), Vector3(61.875, 2.25, -99.0), stone_dark)
	_solid_box(Vector3(2.75, 4.7, 0.5), Vector3(66.125, 2.25, -99.0), stone_dark)
	_solid_box(Vector3(1.5, 1.9, 0.5), Vector3(64, 3.65, -99.0), stone_dark) # lintel
	_solid_box(Vector3(7, 4.7, 0.5), Vector3(64, 2.25, -106.0), stone_dark) # north
	_solid_box(Vector3(0.5, 4.7, 6.0), Vector3(60.75, 2.25, -102.5), stone_dark) # west
	_solid_box(Vector3(0.5, 4.7, 6.0), Vector3(67.25, 2.25, -102.5), stone_dark) # east
	keep_roof.append(_solid_box(Vector3(7.3, 0.35, 7.3), Vector3(64, 4.78, -102.5), stone_dark))
	keep_roof.append(_solid_box(Vector3(7, 4.95, 7), Vector3(64, 7.42, -102.5), stone_dark))
	_buildings.append({
		"name": "keep",
		"min": Vector2(61.2, -105.6), "max": Vector2(66.8, -99.4),
		"roof_top": 4.6, "roof_bodies": keep_roof,
	})
	# ROUND 10: the great hall's ceiling (Solo's ceiling rule) —
	# a timber skin just under the ceiling slab, so the hall
	# stays enclosed overhead even while the slab and the upper
	# tower hide for the camera
	_ceiling(64, 4.55, -102.5, 6.4, 7.4, Color(0.42, 0.28, 0.14), "keep")
	# ---- inside the great hall ----
	var kfloor := SBRUtil.box(Vector3(6.0, 0.07, 6.0), SBRUtil.mat(Color(0.42, 0.27, 0.13), 0.9))
	kfloor.position = Vector3(64, 0.035, -102.5)
	add_child(kfloor)
	_furn_rug(Vector3(64, 0.03, -102.5), 3.4, 4.6, Color(0.62, 0.12, 0.12))
	# the long feasting table down the middle, benches alongside
	_solid_box(Vector3(1.3, 0.09, 3.8), Vector3(64, 0.76, -102.5), SBRUtil.outlined_mat(WOOD, 0.010))
	for lz in [-104.2, -100.8]:
		_deco_box(Vector3(0.09, 0.74, 0.09), Vector3(63.5, 0.37, lz), SBRUtil.outlined_mat(WOOD, 0.010))
		_deco_box(Vector3(0.09, 0.74, 0.09), Vector3(64.5, 0.37, lz), SBRUtil.outlined_mat(WOOD, 0.010))
	for bx in [62.9, 65.1]:
		_solid_box(Vector3(0.32, 0.4, 3.4), Vector3(bx, 0.23, -102.5), SBRUtil.outlined_mat(Color(0.42, 0.27, 0.13), 0.010))
	# goblets on the table + banners on the north wall + torches
	for gz in [-103.8, -102.5, -101.2]:
		var gob := SBRUtil.cylinder(0.05, 0.035, 0.16, SBRUtil.outlined_mat(GOLD, 0.006, 0.3), 10)
		gob.position = Vector3(64, 0.89, gz)
		add_child(gob)
	for bx2 in [62.4, 65.6]:
		_deco_box(Vector3(0.75, 1.7, 0.08), Vector3(bx2, 2.9, -105.7), SBRUtil.outlined_mat(Color(0.78, 0.13, 0.13), 0.006))
	_castle_torch(Vector3(61.3, 2.2, -100.4), 0.4)
	_castle_torch(Vector3(66.7, 2.2, -104.6), 1.9)
	# the keep's treasure: gold stacks in the north-east corner
	for i in range(3):
		var kstack := SBRUtil.cylinder(0.30 - float(i) * 0.05, 0.32 - float(i) * 0.05, 0.12, SBRUtil.outlined_mat(GOLD, 0.006, 0.3), 16)
		kstack.position = Vector3(66.2, 0.13 + float(i) * 0.115, -105.2)
		add_child(kstack)
	_make_pickup("coin", Vector3(62.3, 0.68, -100.4))
	_make_pickup("coin", Vector3(65.7, 0.68, -100.4))
	for kx in [61.5, 63.2, 64.9, 66.6]:
		_deco_box(Vector3(0.55, 0.5, 0.5), Vector3(kx, 10.15, -99.2), stone)
		_deco_box(Vector3(0.55, 0.5, 0.5), Vector3(kx, 10.15, -105.8), stone)
	var fpole := SBRUtil.cylinder(0.045, 0.045, 1.9, SBRUtil.mat(Color(0.23, 0.23, 0.26), 0.5), 8)
	fpole.position = Vector3(64, 10.85, -102.5)
	add_child(fpole)
	var fcloth := SBRUtil.box(Vector3(1.5, 0.8, 0.05), SBRUtil.outlined_mat(Color(0.85, 0.13, 0.13), 0.006))
	fcloth.position = Vector3(64.8, 11.45, -102.5)
	add_child(fcloth)
	var med := SBRUtil.sphere(0.55, SBRUtil.outlined_mat(GOLD, 0.006, 0.3), Vector3(0.25, 1, 1))
	med.position = Vector3(64, 6.5, -98.9)
	add_child(med)
	# keep windows: dark slits on the south face
	for wp in [Vector3(62, 5, -98.95), Vector3(66, 5, -98.95), Vector3(64, 7.5, -98.95)]:
		_deco_box(Vector3(0.5, 0.9, 0.1), wp, SBRUtil.mat(Color(0.16, 0.17, 0.22), 0.6))
	# arrow slits on the front wall + red banners flanking the gate
	for sx in [58.0, 61.0, 67.0, 70.0]:
		_deco_box(Vector3(0.25, 0.8, 0.1), Vector3(sx, 3.0, -92.55), SBRUtil.mat(Color(0.16, 0.17, 0.22), 0.6))
	for bx2 in [61.9, 66.1]:
		_deco_box(Vector3(0.7, 1.6, 0.08), Vector3(bx2, 3.1, -92.52), SBRUtil.outlined_mat(Color(0.78, 0.13, 0.13), 0.006))
	# gate torches (the castle's torch builder: bracket, flame, light)
	_castle_torch(Vector3(62.0, 2.3, -92.3), 0.7)
	_castle_torch(Vector3(66.0, 2.3, -92.3), 2.4)
	# courtyard coins: a little welcome row inside the gate
	for cx in [61.0, 64.0, 67.0]:
		_make_pickup("coin", Vector3(cx, 0.67, -96))

## A little open mouth for a block's front (+Z) face — the blocks are
## characters (Solo's ask): the power-up comes OUT of the mouth.
func _mouth(parent: Node3D, at: Vector3, w: float = 0.30) -> void:
	var mouth := SBRUtil.sphere(0.5, SBRUtil.mat(Color(0.30, 0.06, 0.06), 0.6), Vector3(w, w * 0.62, 0.10))
	mouth.position = at
	parent.add_child(mouth)
	var lip := SBRUtil.sphere(0.5, SBRUtil.mat(Color(0.98, 0.55, 0.55), 0.6), Vector3(w * 0.55, w * 0.20, 0.06))
	lip.position = at + Vector3(0, -w * 0.16, 0.012)
	parent.add_child(lip)

func _build_paw_block(at: Vector3) -> void:
	var orange := SBRUtil.outlined_mat(Color(0.96, 0.55, 0.10), 0.012)
	var body := _solid_box(Vector3(0.95, 0.95, 0.95), at, orange)
	body.set_meta("home_y", at.y)
	body.set_meta("mouth", Vector3(0, -0.30, 0.50))
	body.set_meta("land_y", at.y - 2.05 + 0.35)
	_mouth(self, at + Vector3(0, -0.30, 0.485))
	# white paw on the +Z face
	var white := SBRUtil.mat(Color(0.98, 0.97, 0.94), 0.55)
	var pad := SBRUtil.sphere(0.5, white, Vector3(0.34, 0.25, 0.07))
	pad.position = at + Vector3(0, -0.10, 0.49)
	add_child(pad)
	for off in [Vector2(-0.21, 0.16), Vector2(-0.07, 0.23), Vector2(0.07, 0.23), Vector2(0.21, 0.16)]:
		var toe := SBRUtil.sphere(0.062, white, Vector3(1, 1, 0.45))
		toe.position = at + Vector3(off.x, off.y, 0.49)
		add_child(toe)
	# bonk detector
	var area := Area3D.new()
	area.position = at
	var shape := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(1.35, 1.3, 1.35)
	shape.shape = b
	area.add_child(shape)
	area.body_entered.connect(_on_bonk_body.bind(body))
	add_child(area)

func _on_bonk_body(body: Node3D, block: StaticBody3D) -> void:
	if not body.is_in_group("player"):
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now < _bonk_ready_at:
		return
	# Bonk = entering the zone from below. (Velocity can't be checked here:
	# body_entered is delivered after move_and_slide has already zeroed the
	# upward velocity against the block. The zone's underside sits above a
	# standing player's head, so entering it at all means a jump, and the
	# height check keeps falls past/onto the block from triggering it.)
	if body.global_position.y > block.position.y - 0.5:
		return
	_bonk_ready_at = now + 0.6
	emit_signal("paw_bonked")
	# the block TOSSES a Bear Berry out of its mouth toward the bear
	_spawn_power_item("berry", block.position + (block.get_meta("mouth") as Vector3),
		body.global_position, float(block.get_meta("land_y")))
	var tw2 := create_tween()
	tw2.tween_property(block, "scale", Vector3(1.12, 0.82, 1.12), 0.07)
	tw2.tween_property(block, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# ------------------------------------------------------- power-up blocks
## A family of distinctly shaped blocks (Solo's ask): bonk from below, a
## power-up pops out with a rise, grab it and the bear visibly transforms.
##   cube Paw Block (above) -> Bear Berry   -> bear grows
##   honey pot              -> Honey Star   -> golden glow, invincible, timed
##   tall ember crystal     -> Ember Berry  -> fire colours + flame aura
##   wrapped candy          -> Crystal Candy-> shield bubble
func _build_power_block(kind: String, at: Vector3) -> void:
	var holder := Node3D.new()
	holder.position = at
	holder.set_meta("kind", kind)
	holder.set_meta("ready_at", 0.0)
	add_child(holder)
	match kind:
		"honey":
			holder.add_child(_honey_pot_visual())
			_block_body(holder, Vector3(1.05, 0.95, 1.05))
			holder.set_meta("mouth", Vector3(0, -0.14, 0.53))
			holder.set_meta("land_y", at.y - 2.05 + 0.35)
			_mouth(holder, Vector3(0, -0.14, 0.505), 0.26)
		"ember":
			holder.add_child(_crystal_visual())
			_block_body(holder, Vector3(0.78, 1.30, 0.78), Vector3(0, 0.10, 0))
			holder.set_meta("mouth", Vector3(0, -0.10, 0.33))
			holder.set_meta("land_y", at.y - 2.30 + 0.35)
			_mouth(holder, Vector3(0, -0.10, 0.315), 0.20)
		"candy":
			holder.add_child(_candy_visual())
			_block_body(holder, Vector3(1.25, 0.9, 1.0))
			holder.set_meta("mouth", Vector3(0, -0.17, 0.43))
			holder.set_meta("land_y", at.y - 2.05 + 0.35)
			_mouth(holder, Vector3(0, -0.17, 0.415), 0.24)
	var area := Area3D.new()
	area.position = at
	var shape := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(1.35, 1.3, 1.35)
	shape.shape = b
	area.add_child(shape)
	area.body_entered.connect(_on_power_block_body.bind(holder))
	add_child(area)

func _block_body(holder: Node3D, size: Vector3, offset: Vector3 = Vector3.ZERO) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	shape.shape = b
	body.add_child(shape)
	body.position = offset
	holder.add_child(body)

func _honey_pot_visual() -> Node3D:
	var g := Node3D.new()
	var pot := SBRUtil.sphere(0.54, SBRUtil.outlined_mat(Color(0.82, 0.48, 0.08), 0.014), Vector3(1, 0.78, 1))
	pot.position = Vector3(0, -0.05, 0)
	g.add_child(pot)
	var rim := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.30
	torus.outer_radius = 0.46
	torus.rings = 22
	torus.ring_segments = 10
	rim.mesh = torus
	rim.material_override = SBRUtil.outlined_mat(Color(0.60, 0.34, 0.05), 0.010)
	rim.position = Vector3(0, 0.33, 0)
	g.add_child(rim)
	var honey := SBRUtil.sphere(0.31, SBRUtil.outlined_mat(GOLD, 0.008, 0.3), Vector3(1, 0.42, 1))
	(honey.material_override as StandardMaterial3D).emission_enabled = true
	(honey.material_override as StandardMaterial3D).emission = GOLD
	(honey.material_override as StandardMaterial3D).emission_energy_multiplier = 0.5
	honey.position = Vector3(0, 0.40, 0)
	g.add_child(honey)
	var drip := SBRUtil.sphere(0.09, SBRUtil.mat(GOLD, 0.3), Vector3(1, 1.5, 0.6))
	drip.position = Vector3(0.18, 0.16, 0.47)
	g.add_child(drip)
	var star := MeshInstance3D.new()
	star.mesh = SBRUtil.star_mesh(0.17, 0.075, 0.05)
	star.material_override = SBRUtil.mat(Color(0.98, 0.97, 0.94), 0.5)
	star.position = Vector3(0, -0.04, 0.50)
	g.add_child(star)
	return g

func _crystal_visual() -> Node3D:
	var g := Node3D.new()
	var mat := SBRUtil.outlined_mat(Color(0.96, 0.36, 0.07), 0.012)
	mat.emission_enabled = true
	mat.emission = Color(0.95, 0.30, 0.04)
	mat.emission_energy_multiplier = 0.40
	var top := SBRUtil.cylinder(0.0, 0.35, 0.90, mat, 6)
	top.position = Vector3(0, 0.22, 0)
	g.add_child(top)
	var bottom := SBRUtil.cylinder(0.35, 0.0, 0.55, mat, 6)
	bottom.position = Vector3(0, -0.50, 0)
	g.add_child(bottom)
	var gem := SBRUtil.box(Vector3(0.15, 0.15, 0.05), SBRUtil.mat(Color(0.98, 0.97, 0.94), 0.4))
	gem.rotation.z = 0.785
	gem.position = Vector3(0, 0.02, 0.335)
	g.add_child(gem)
	return g

func _candy_visual() -> Node3D:
	var g := Node3D.new()
	var core := SBRUtil.sphere(0.44, SBRUtil.outlined_mat(Color(0.32, 0.74, 0.96), 0.014))
	g.add_child(core)
	var wrap := SBRUtil.outlined_mat(Color(0.58, 0.87, 1.0), 0.010)
	for side in [-1.0, 1.0]:
		var cone := SBRUtil.cylinder(0.03, 0.20, 0.44, wrap, 12)
		cone.position = Vector3(0.52 * side, 0, 0)
		cone.rotation.z = 1.25 * side
		g.add_child(cone)
	var star := MeshInstance3D.new()
	star.mesh = SBRUtil.star_mesh(0.16, 0.07, 0.05)
	star.material_override = SBRUtil.mat(Color(0.98, 0.97, 0.94), 0.5)
	star.position = Vector3(0, 0, 0.43)
	g.add_child(star)
	return g

func _on_power_block_body(body: Node3D, holder: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now < float(holder.get_meta("ready_at")):
		return
	# same from-below rule as the Paw Block (see _on_bonk_body)
	if body.global_position.y > holder.position.y - 0.5:
		return
	holder.set_meta("ready_at", now + 0.8)
	_spawn_power_item(String(holder.get_meta("kind")), holder.position + (holder.get_meta("mouth") as Vector3),
		body.global_position, float(holder.get_meta("land_y")))
	var tw := create_tween()
	tw.tween_property(holder, "scale", Vector3(1.12, 0.82, 1.12), 0.07)
	tw.tween_property(holder, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

const TOSS_GRAVITY := 16.0

## The block spits the item out of its mouth in an arc TOWARD the bear
## (Solo's ask). The item flies, lands on the floor the block stands on,
## and sits there bobbing until the bear grabs it — it never rolls away
## and can't be lost. Catching it mid-air works too.
func _spawn_power_item(kind: String, mouth_pos: Vector3, bear_pos: Vector3, land_y: float) -> void:
	var area := Area3D.new()
	area.position = mouth_pos
	area.set_meta("kind", kind)
	area.set_meta("phase", randf() * TAU)
	var flat := Vector3(bear_pos.x - mouth_pos.x, 0, bear_pos.z - mouth_pos.z)
	var dist := flat.length()
	var flight_t := clampf(dist / 5.0, 0.42, 0.80)
	var vel := flat / flight_t
	vel.y = (land_y - mouth_pos.y + 0.5 * TOSS_GRAVITY * flight_t * flight_t) / flight_t + 1.6
	area.set_meta("vel", vel)
	area.set_meta("land_y", land_y)
	area.set_meta("state", "toss")
	area.set_meta("spawn_pos", mouth_pos)
	# the mouth is within the bonking bear's grab range, so the item only
	# becomes collectible once it has flown clear of its spawn point
	# (or landed) — otherwise the toss would never be seen
	area.monitoring = false
	area.add_to_group("power_item")
	var shape := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.85
	shape.shape = s
	area.add_child(shape)
	match kind:
		"berry":
			area.add_child(_berry_item_visual())
		"honey":
			area.add_child(_honey_item_visual())
		"ember":
			area.add_child(_ember_item_visual())
		"candy":
			area.add_child(_candy_item_visual())
	area.body_entered.connect(_on_power_item_body.bind(area))
	add_child(area)
	_power_items.append(area)

func _berry_item_visual() -> Node3D:
	var g := Node3D.new()
	var berry := SBRUtil.sphere(0.27, SBRUtil.outlined_mat(Color(0.88, 0.18, 0.20), 0.010))
	g.add_child(berry)
	var stem := SBRUtil.cylinder(0.025, 0.03, 0.12, SBRUtil.mat(Color(0.40, 0.26, 0.12), 0.9), 8)
	stem.position = Vector3(0, 0.28, 0)
	g.add_child(stem)
	var leaf := SBRUtil.box(Vector3(0.20, 0.05, 0.12), SBRUtil.outlined_mat(Color(0.15, 0.65, 0.20), 0.006))
	leaf.position = Vector3(0.05, 0.27, 0)
	leaf.rotation.z = 0.3
	g.add_child(leaf)
	return g

func _honey_item_visual() -> Node3D:
	var g := Node3D.new()
	var star := MeshInstance3D.new()
	star.mesh = SBRUtil.star_mesh(0.46, 0.21, 0.12)
	var m := SBRUtil.outlined_mat(GOLD, 0.008, 0.3)
	m.emission_enabled = true
	m.emission = GOLD
	m.emission_energy_multiplier = 0.8
	star.material_override = m
	g.add_child(star)
	return g

func _ember_item_visual() -> Node3D:
	var g := Node3D.new()
	var berry := SBRUtil.sphere(0.25, SBRUtil.outlined_mat(Color(0.97, 0.42, 0.06), 0.010))
	(berry.material_override as StandardMaterial3D).emission_enabled = true
	(berry.material_override as StandardMaterial3D).emission = Color(0.95, 0.35, 0.05)
	(berry.material_override as StandardMaterial3D).emission_energy_multiplier = 0.5
	g.add_child(berry)
	var flame := SBRUtil.cylinder(0.01, 0.10, 0.30, SBRUtil.mat(Color(1.0, 0.72, 0.12), 0.35, 1.0), 10)
	flame.position = Vector3(0, 0.32, 0)
	g.add_child(flame)
	return g

func _candy_item_visual() -> Node3D:
	var g := Node3D.new()
	var core := SBRUtil.sphere(0.23, SBRUtil.outlined_mat(Color(0.35, 0.78, 0.98), 0.010))
	g.add_child(core)
	for side in [-1.0, 1.0]:
		var cone := SBRUtil.cylinder(0.02, 0.13, 0.30, SBRUtil.mat(Color(0.60, 0.88, 1.0), 0.5), 10)
		cone.position = Vector3(0.30 * side, 0, 0)
		cone.rotation.z = 1.25 * side
		g.add_child(cone)
	return g

func _build_catalog_power_pickup(kind: String, at: Vector3) -> void:
	var area := Area3D.new()
	area.position = at
	area.set_meta("kind", kind)
	area.set_meta("state", "landed")
	area.set_meta("base_y", at.y)
	area.set_meta("phase", randf() * TAU)
	area.add_to_group("power_item")
	var shape := CollisionShape3D.new()
	var sphere_shape := SphereShape3D.new()
	sphere_shape.radius = 0.62
	shape.shape = sphere_shape
	area.add_child(shape)
	var hue := float(abs(kind.hash()) % 360) / 360.0
	var tint := Color.from_hsv(hue, 0.72, 1.0)
	var orb := SBRUtil.sphere(0.34, SBRUtil.outlined_mat(tint, 0.012, 0.55))
	var mat := orb.material_override as StandardMaterial3D
	mat.emission_enabled = true
	mat.emission = tint
	mat.emission_energy_multiplier = 0.35
	area.add_child(orb)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.38
	torus.outer_radius = 0.44
	torus.rings = 18
	torus.ring_segments = 8
	ring.mesh = torus
	ring.material_override = SBRUtil.mat(Color(1.0, 0.96, 0.82), 0.4, 0.4)
	ring.rotation.x = 0.45
	area.add_child(ring)
	var label := Label3D.new()
	label.text = kind.trim_prefix("candy_").trim_prefix("puffle_").replace("_", " ").to_upper()
	label.font_size = 30
	label.pixel_size = 0.0035
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.outline_size = 8
	label.modulate = Color(1.0, 0.98, 0.84)
	label.position = Vector3(0, 0.72, 0)
	area.add_child(label)
	area.body_entered.connect(_on_power_item_body.bind(area))
	add_child(area)
	_power_items.append(area)

func _on_power_item_body(body: Node3D, area: Area3D) -> void:
	if not body.is_in_group("player"):
		return
	if not is_instance_valid(area) or area.is_queued_for_deletion():
		return
	_power_items.erase(area)
	emit_signal("power_collected", String(area.get_meta("kind")))
	if area.has_meta("dish_name"):
		emit_signal("dish_power_collected", String(area.get_meta("dish_name")))
	area.queue_free()

func _make_enemy(pos: Vector3, patrol_range: float, speed: float, phase: float) -> void:
	var area := Area3D.new()
	area.position = pos
	area.set_meta("home_x", pos.x)
	area.set_meta("range", patrol_range)
	area.set_meta("speed", speed)
	area.set_meta("phase", phase)
	area.set_meta("base_y", pos.y)
	var shape := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.55
	shape.shape = s
	area.add_child(shape)
	var blob := SBRUtil.sphere(0.55, SBRUtil.outlined_mat(PURPLE, 0.010), Vector3(1, 0.82, 1))
	area.add_child(blob)
	var white := SBRUtil.mat(Color(0.98, 0.98, 0.98), 0.5)
	var darkm := SBRUtil.mat(Color(0.08, 0.06, 0.10), 0.5)
	for side in [-1.0, 1.0]:
		var eye := SBRUtil.sphere(0.115, white)
		eye.position = Vector3(0.17 * side, 0.13, 0.44)
		area.add_child(eye)
		var pupil := SBRUtil.sphere(0.055, darkm)
		pupil.position = Vector3(0.17 * side, 0.14, 0.53)
		area.add_child(pupil)
		var foot := SBRUtil.sphere(0.13, SBRUtil.mat(Color(0.38, 0.24, 0.55), 0.9), Vector3(1, 0.5, 1))
		foot.position = Vector3(0.24 * side, -0.42, 0.05)
		area.add_child(foot)
	area.body_entered.connect(_on_enemy_body.bind(area))
	area.add_to_group("enemy")
	add_child(area)
	_enemies.append(area)

func _on_enemy_body(body: Node3D, enemy: Area3D) -> void:
	if not body.is_in_group("player") or not body is CharacterBody3D:
		return
	var p := body as CharacterBody3D
	if bool(p.get("rolling")):
		# TUCK & ROLL HIT (Solo: "tuck and hit and roll through the level,
		# just like Sonic" — original bear implementation): a rolling bear
		# bowls the enemy away and keeps rolling, unharmed.
		_enemies.erase(enemy)
		var away := enemy.global_position - p.global_position
		away.y = 0
		if away.length() < 0.1:
			away = Vector3(0, 0, -1)
		away = away.normalized()
		var twr := create_tween()
		twr.set_parallel(true)
		twr.tween_property(enemy, "position", enemy.position + away * 3.2 + Vector3(0, 1.6, 0), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		twr.tween_property(enemy, "rotation:z", 4.5, 0.5)
		twr.chain().tween_callback(enemy.queue_free)
		emit_signal("pickup_collected", "stomp")
		return
	var stomping := p.velocity.y < -1.0 and p.global_position.y > enemy.global_position.y + 0.30
	if stomping:
		p.velocity.y = 8.5
		_enemies.erase(enemy)
		var tw := create_tween()
		tw.tween_property(enemy, "scale", Vector3(1.35, 0.15, 1.35), 0.16)
		tw.tween_callback(enemy.queue_free)
		emit_signal("pickup_collected", "stomp")
	else:
		if p.has_method("apply_knockback"):
			p.call("apply_knockback", enemy.global_position)

func _build_flag(at: Vector3) -> void:
	var pole := SBRUtil.cylinder(0.055, 0.055, 5.4, SBRUtil.mat(Color(0.23, 0.23, 0.26), 0.5), 12)
	pole.position = at + Vector3(0, 2.7, 0)
	add_child(pole)
	var ball := SBRUtil.sphere(0.15, SBRUtil.outlined_mat(GOLD, 0.006, 0.3))
	ball.position = at + Vector3(0, 5.5, 0)
	add_child(ball)
	_flag_cloth = Node3D.new()
	_flag_cloth.position = at + Vector3(0, 4.95, 0)
	var cloth := SBRUtil.box(Vector3(1.5, 0.85, 0.05), SBRUtil.outlined_mat(Color(0.88, 0.15, 0.15), 0.006))
	cloth.position = Vector3(0.79, 0, 0)
	_flag_cloth.add_child(cloth)
	var white := SBRUtil.mat(Color(0.98, 0.97, 0.94), 0.55)
	for zoff in [-0.045, 0.045]:
		var pad := SBRUtil.sphere(0.5, white, Vector3(0.30, 0.22, 0.05))
		pad.position = Vector3(0.85, -0.08, zoff)
		_flag_cloth.add_child(pad)
		for off in [Vector2(-0.17, 0.15), Vector2(0.0, 0.21), Vector2(0.17, 0.15)]:
			var toe := SBRUtil.sphere(0.05, white, Vector3(1, 1, 0.4))
			toe.position = Vector3(0.85 + off.x, off.y, zoff)
			_flag_cloth.add_child(toe)
	add_child(_flag_cloth)
	var area := Area3D.new()
	area.position = at + Vector3(0, 1.2, 0)
	var shape := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = 1.7
	shape.shape = s
	area.add_child(shape)
	area.body_entered.connect(_on_flag_body)
	add_child(area)

func _on_flag_body(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	# ROUND 9: every flag touch is timestamped — in a flag-gated
	# level, touching the flag is the key that lights the portal
	_flag_touch_at = _t
	_portal_refresh()
	if _flag_done:
		return
	_flag_done = true
	emit_signal("flag_reached")

func lower_flag() -> void:
	if _flag_cloth:
		var tw := create_tween()
		tw.tween_property(_flag_cloth, "position:y", _flag_cloth.position.y - 2.3, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

# -------------------------------------------------------------------- boss & portal (ROUND 9)
## THE BOSS (Solo: puffles battle "to get to the bosses at the end
## of each level"). This course's boss is Solo's own Boss Sprite
## Puffle from SpriteHollow (sprite-advanced family — "Huge ·
## Gentle · Takes up the doorway", whose SpriteHollow skill is
## Massive Stat Scaling), grown giant and gone grumpy at the flag
## plaza. Readable fight, three patterns: a telegraphed CHARGE, a
## HOP whose landing sends a shockwave, and SUMMONING two blob
## minions. The bear hurts it by rolling into it or pouncing on
## it; the buddy's skills hurt or stun it too. When it falls, the
## stone gate to the flag drops and the portal lights.
## STANDING LEVEL RULES (Solo): a level WITH a boss — defeat the
## boss to light the portal. A level WITHOUT a boss — touching
## the flag is the key that lights the portal. The portal is a
## per-level gate setting ("boss" here); it stands as a dark,
## unlit brick ring until its key is earned, flares as the bear
## steps through, and is gone once used.
func _build_boss() -> void:
	var body_col := Color(0.553, 0.431, 0.388) # Boss Sprite Puffle brown
	_boss = Node3D.new()
	_boss.position = _boss_home + Vector3(0, 1.45, 0)
	_boss.add_to_group("boss")
	var body := SBRUtil.sphere(1.55, SBRUtil.outlined_mat(body_col, 0.014, 0.6), Vector3(1, 0.88, 1))
	_boss.add_child(body)
	var belly := SBRUtil.sphere(0.95, SBRUtil.mat(Color(0.85, 0.72, 0.58), 0.7), Vector3(1, 0.85, 0.55))
	belly.position = Vector3(0, -0.25, 0.95)
	_boss.add_child(belly)
	# rocky spikes across the top and back
	var rock_mat := SBRUtil.outlined_mat(ROCK, 0.010)
	for sp in [Vector3(0, 1.35, -0.3), Vector3(0.6, 1.15, -0.75), Vector3(-0.6, 1.15, -0.75), Vector3(0.95, 0.75, -1.05), Vector3(-0.95, 0.75, -1.05)]:
		var spike := SBRUtil.cylinder(0.02, 0.30, 0.62, rock_mat, 7)
		spike.position = sp
		spike.rotation.x = -0.35
		_boss.add_child(spike)
	# grumpy eyes under a heavy brow
	var white := SBRUtil.mat(Color(0.98, 0.98, 0.98), 0.5)
	var darkm := SBRUtil.mat(Color(0.08, 0.06, 0.10), 0.5)
	for side in [-1.0, 1.0]:
		var eye := SBRUtil.sphere(0.21, white)
		eye.position = Vector3(0.42 * side, 0.28, 1.32)
		_boss.add_child(eye)
		var pupil := SBRUtil.sphere(0.10, darkm)
		pupil.position = Vector3(0.42 * side, 0.24, 1.50)
		_boss.add_child(pupil)
		var brow := SBRUtil.box(Vector3(0.52, 0.11, 0.10), SBRUtil.outlined_mat(ROCK_DARK, 0.008))
		brow.position = Vector3(0.42 * side, 0.56, 1.36)
		brow.rotation.z = -0.35 * side
		_boss.add_child(brow)
		var foot := SBRUtil.sphere(0.42, SBRUtil.mat(Color(0.42, 0.32, 0.27), 0.9), Vector3(1, 0.5, 1))
		foot.position = Vector3(0.62 * side, -1.28, 0.35)
		_boss.add_child(foot)
	add_child(_boss)
	# the stone gate across the plaza, between the boss and the
	# flag: it drops into the ground when the boss falls
	var stone := SBRUtil.outlined_mat(Color(0.50, 0.51, 0.57), 0.010)
	_gate = _solid_box(Vector3(11.0, 2.4, 0.6), Vector3(0, 4.8, -91.3), stone)
	# the trim rides ON the gate body, so it sinks with it
	var gtrim := SBRUtil.box(Vector3(11.0, 0.3, 0.7), SBRUtil.outlined_mat(Color(0.38, 0.39, 0.45), 0.008))
	gtrim.position = Vector3(0, 1.3, 0)
	_gate.add_child(gtrim)

func boss_hp() -> int:
	return _boss_hp

## Capture staging helper: put the boss back home at full health.
func reset_boss() -> void:
	_boss_dead = false
	_boss_hp = BOSS_MAX_HP
	_boss_state = "idle"
	_boss_t = 1.0
	_boss_stun_until = -1.0
	if _boss != null and is_instance_valid(_boss):
		_boss.position = _boss_home + Vector3(0, 1.45, 0)
		_boss.rotation = Vector3.ZERO
		_boss.scale = Vector3.ONE
	if _gate != null and is_instance_valid(_gate):
		_gate.position.y = 4.8
		_gate_down = false

func gate_open() -> bool:
	return _boss_dead

func boss_alive() -> bool:
	return not _boss_dead

func boss_last_source() -> String:
	return _boss_last_source

func boss_stun(seconds: float) -> void:
	if _boss_dead:
		return
	_boss_stun_until = maxf(_boss_stun_until, _t + seconds)
	_burst(_boss.global_position + Vector3(0, 1.6, 0), Color(0.4, 0.75, 1.0), 8)

func damage_boss(amount: int, source: String) -> void:
	if _boss_dead or _boss == null:
		return
	_boss_hp = maxi(0, _boss_hp - amount)
	_boss_last_source = source
	emit_signal("boss_health_changed", _boss_hp, BOSS_MAX_HP)
	_burst(_boss.global_position + Vector3(0, 1.4, 0), Color(1.0, 0.6, 0.2) if source == "buddy" else Color(1.0, 0.85, 0.3), 6)
	if _boss_hp <= 0:
		_boss_die()

func _boss_die() -> void:
	_boss_dead = true
	emit_signal("boss_defeated")
	_burst(_boss.global_position + Vector3(0, 1.2, 0), Color(1.0, 0.8, 0.3), 16)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_boss, "rotation:z", 1.25, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(_boss, "position:y", _boss.position.y - 0.9, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if _gate != null:
		_gate_down = true
		var gtw := create_tween()
		gtw.tween_property(_gate, "position:y", _gate.position.y - 2.35, 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_portal_refresh()

## The boss brain + contact rules, on the physics step.
func _update_boss(delta: float) -> void:
	if _boss == null or _boss_dead or not is_instance_valid(_boss):
		return
	_boss_hit_cd = maxf(0.0, _boss_hit_cd - delta)
	var bear := _player()
	if bear == null:
		return
	var bp := _boss.global_position
	var pp := bear.global_position
	var flat := Vector2(pp.x - bp.x, pp.z - bp.z)
	# ---- contact: rolling or pouncing hurts the boss; a plain
	# touch costs the bear a heart (through apply_knockback) ----
	if flat.length() < 2.1 and absf(pp.y - 3.6) < 2.6 and _boss_hit_cd <= 0.0:
		if bool(bear.get("rolling")):
			damage_boss(2, "bear")
			_boss_hit_cd = 0.7
		elif bear is CharacterBody3D and (bear as CharacterBody3D).velocity.y < -1.0 and pp.y > bp.y + 0.6:
			damage_boss(2, "bear")
			(bear as CharacterBody3D).velocity.y = 8.5
			_boss_hit_cd = 0.7
		elif _t >= _boss_stun_until:
			bear.call("apply_knockback", bp)
			_boss_hit_cd = 0.7
	if _t < _boss_stun_until:
		_boss.scale = Vector3(1.06, 0.9, 1.06)
		return
	_boss.scale = Vector3.ONE
	# ---- patterns (only once the bear reaches the plaza) ----
	if pp.z > -83.0:
		return
	_boss_t -= delta
	match _boss_state:
		"idle":
			# lumber back toward home and face the bear
			var home_flat := Vector2(_boss_home.x - bp.x, _boss_home.z - bp.z)
			if home_flat.length() > 0.4:
				_boss.position.x += home_flat.normalized().x * 1.1 * delta
				_boss.position.z += home_flat.normalized().y * 1.1 * delta
			_boss.rotation.y = lerp_angle(_boss.rotation.y, atan2(flat.x, flat.y), delta * 3.0)
			if _boss_t <= 0.0:
				_boss_pattern = (_boss_pattern + 1) % 3
				_boss_state = "telegraph" if _boss_pattern == 0 else ("hop" if _boss_pattern == 1 else "summon")
				_boss_t = 0.7 if _boss_state == "telegraph" else 0.1
				if _boss_state == "hop":
					_boss_vel = Vector3(0, 8.2, 0)
		"telegraph":
			_boss.position.x += randf_range(-0.03, 0.03)
			if _boss_t <= 0.0:
				var dir := Vector3(flat.x, 0, flat.y)
				_boss_vel = dir.normalized() * 8.5 if dir.length() > 0.1 else Vector3(0, 0, 8.5)
				_boss_state = "charge"
				_boss_t = 0.85
		"charge":
			_boss.position += _boss_vel * delta
			_boss.position.x = clampf(_boss.position.x, -4.6, 4.6)
			_boss.position.z = clampf(_boss.position.z, -94.5, -85.4)
			if _boss_t <= 0.0:
				_boss_state = "cooldown"
				_boss_t = 1.3
		"hop":
			_boss_vel.y -= 24.0 * delta
			_boss.position.y += _boss_vel.y * delta
			if _boss.position.y <= _boss_home.y + 1.45 and _boss_vel.y < 0.0:
				_boss.position.y = _boss_home.y + 1.45
				_boss_shockwave()
				_boss_state = "cooldown"
				_boss_t = 1.3
		"summon":
			var minions := 0
			for e in _enemies:
				if is_instance_valid(e) and e.has_meta("boss_minion"):
					minions += 1
			if minions < 2:
				for mx in [-3.2, 3.2]:
					_make_enemy(Vector3(mx, 4.05, -88.3), 1.2, 1.6, randf() * TAU)
					_enemies.back().set_meta("boss_minion", true)
				_burst(_boss.global_position + Vector3(0, 1.8, 0), Color(0.58, 0.36, 0.82), 10)
			_boss_state = "cooldown"
			_boss_t = 1.6
		"cooldown":
			if _boss_t <= 0.0:
				_boss_state = "idle"
				_boss_t = 1.1

func _boss_shockwave() -> void:
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.85
	tm.outer_radius = 1.0
	tm.rings = 32
	tm.ring_segments = 8
	ring.mesh = tm
	ring.material_override = SBRUtil.mat(Color(0.95, 0.85, 0.6, 0.8), 0.4)
	(ring.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.position = Vector3(_boss.position.x, 3.72, _boss.position.z)
	add_child(ring)
	var tw := create_tween()
	tw.tween_property(ring, "scale", Vector3(3.6, 1.0, 3.6), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(ring.queue_free)
	var bear := _player()
	if bear != null and bear is CharacterBody3D:
		var d := Vector2(bear.global_position.x - _boss.position.x, bear.global_position.z - _boss.position.z).length()
		if d < 3.6 and (bear as CharacterBody3D).is_on_floor() and not bool(bear.get("rolling")):
			bear.call("apply_knockback", _boss.global_position)

# -------------------------------------------------------------------- portal (ROUND 9)
## Solo's portal, exactly as described: "a brick type, round
## circle type thing — you enter it and it glows before you enter
## it, and it glows after you enter it, and disappears after you
## enter it." A ring of terracotta bricks at the flag plaza. Dark
## and inert until the level's key is earned (boss-gate here);
## then the ring glows and pulses; stepping through flares it
## bright; then it is gone — one-way, spent.
## ROUND 10 (Solo: "the portals don't look like actual portals —
## make it look like a real portal that glows, really like
## portal"): the brick ring stays — it was Solo's design — but
## the ring now holds a real energy surface: a swirling cyan
## vortex shader with a bright core and a lit rim, an additive
## halo bleeding light past the bricks, an OmniLight spilling
## cyan onto the ground and bricks, and spark motes rising off
## the rim while it waits. Locked, it sits near-dark: a faint,
## slow slate shimmer at most — nothing like the open glow.
func _build_portal() -> void:
	if _portal != null and is_instance_valid(_portal):
		_portal.queue_free()
	_portal = Node3D.new()
	_portal.position = _portal_center
	_portal_built_at = _t
	_portal_state = "locked"
	_portal_brick_mat = SBRUtil.mat(Color(0.62, 0.30, 0.20), 0.9)
	# the energy surface: one swirl shader, two materials — the
	# dormant one the ring wears while locked, the bright one
	# swapped in when the portal opens (see _portal_refresh)
	var swirl := load("res://assets/portal_swirl.gdshader") as Shader
	_portal_disc_mat = ShaderMaterial.new()
	_portal_disc_mat.shader = swirl
	_portal_disc_mat.set_shader_parameter("intensity", 1.12)
	_portal_disc_mat.set_shader_parameter("speed", 1.0)
	_portal_dormant_mat = ShaderMaterial.new()
	_portal_dormant_mat.shader = swirl
	_portal_dormant_mat.set_shader_parameter("color_deep", Color(0.05, 0.08, 0.16))
	_portal_dormant_mat.set_shader_parameter("color_bright", Color(0.16, 0.24, 0.38))
	_portal_dormant_mat.set_shader_parameter("color_core", Color(0.30, 0.38, 0.52))
	_portal_dormant_mat.set_shader_parameter("intensity", 0.5)
	_portal_dormant_mat.set_shader_parameter("speed", 0.22)
	_portal_halo_mat = ShaderMaterial.new()
	_portal_halo_mat.shader = load("res://assets/portal_halo.gdshader")
	var trim := SBRUtil.mat(Color(0.45, 0.22, 0.14), 0.95)
	for i in range(16):
		var a := float(i) / 16.0 * TAU
		var brick := SBRUtil.box(Vector3(0.62, 0.33, 0.30), _portal_brick_mat if i % 2 == 0 else trim)
		brick.position = Vector3(cos(a) * 1.52, 1.58 + sin(a) * 1.52, 0)
		brick.rotation.z = a + PI * 0.5
		_portal.add_child(brick)
	# two stone feet so the ring stands planted
	for fx in [-1.52, 1.52]:
		var foot := SBRUtil.box(Vector3(0.55, 0.35, 0.5), SBRUtil.outlined_mat(ROCK, 0.010))
		foot.position = Vector3(fx, 0.10, 0)
		_portal.add_child(foot)
	# the FX group at the ring's heart: the halo glow disc just
	# behind, the swirl surface filling the ring, and the spark
	# motes — flared together as one on entry (see _on_portal_body)
	_portal_fx = Node3D.new()
	_portal_fx.position = Vector3(0, 1.58, 0)
	_portal.add_child(_portal_fx)
	_portal_halo = MeshInstance3D.new()
	var halo_mesh := PlaneMesh.new()
	halo_mesh.size = Vector2(4.6, 4.6)
	_portal_halo.mesh = halo_mesh
	_portal_halo.material_override = _portal_halo_mat
	_portal_halo.rotation.x = PI * 0.5
	_portal_halo.position = Vector3(0, 0, -0.06)
	_portal_halo.visible = false
	_portal_fx.add_child(_portal_halo)
	_portal_disc = MeshInstance3D.new()
	var disc_mesh := PlaneMesh.new()
	disc_mesh.size = Vector2(2.68, 2.68)
	_portal_disc.mesh = disc_mesh
	_portal_disc.material_override = _portal_dormant_mat
	_portal_disc.rotation.x = PI * 0.5
	_portal_fx.add_child(_portal_disc)
	_portal_motes = _make_portal_motes()
	_portal_fx.add_child(_portal_motes)
	_portal_light = OmniLight3D.new()
	_portal_light.light_color = Color(0.45, 0.82, 1.0)
	_portal_light.light_energy = 0.0
	_portal_light.omni_range = 6.5
	_portal_light.position = Vector3(0, 1.58, 0)
	_portal.add_child(_portal_light)
	var area := Area3D.new()
	area.position = Vector3(0, 1.58, 0)
	var shape := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = 1.25
	shape.shape = s
	area.add_child(shape)
	area.body_entered.connect(_on_portal_body)
	_portal.add_child(area)
	add_child(_portal)

## The portal's rising spark motes (ROUND 10): little glowing
## orbs born on the ring's rim that drift upward and shrink
## away — they only run while the portal stands open.
func _make_portal_motes() -> GPUParticles3D:
	var motes := GPUParticles3D.new()
	motes.amount = 26
	motes.lifetime = 2.4
	motes.randomness = 0.6
	motes.emitting = false
	motes.visibility_aabb = AABB(Vector3(-2.6, -1.8, -1.2), Vector3(5.2, 5.6, 2.4))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3(0, 0, 1)
	pm.emission_ring_radius = 1.42
	pm.emission_ring_inner_radius = 1.28
	pm.emission_ring_height = 0.12
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 14.0
	pm.initial_velocity_min = 0.30
	pm.initial_velocity_max = 0.55
	pm.gravity = Vector3(0, 0.22, 0) # a gentle upward pull, like heat off a fire
	pm.scale_min = 0.7
	pm.scale_max = 1.3
	var sc := Curve.new()
	sc.add_point(Vector2(0.0, 0.0))
	sc.add_point(Vector2(0.25, 1.0))
	sc.add_point(Vector2(0.75, 1.0))
	sc.add_point(Vector2(1.0, 0.0))
	var sct := CurveTexture.new()
	sct.curve = sc
	pm.scale_curve = sct
	motes.process_material = pm
	var orb := SphereMesh.new()
	orb.radius = 0.05
	orb.height = 0.10
	orb.radial_segments = 8
	orb.rings = 4
	orb.material = SBRUtil.mat(Color(0.62, 0.92, 1.0), 0.4, 1.6)
	motes.draw_pass_1 = orb
	return motes

func portal_state() -> String:
	return _portal_state

## The per-level gate setting: "boss" (this course) or "flag".
func set_portal_gate_mode(mode: String) -> void:
	_portal_mode = mode
	_portal_refresh()

## Rebuild a fresh, locked portal in the given mode (the smoke
## suite uses this to prove the flag-gate configuration; a real
## level simply builds its portal in its own mode from the start).
func reset_portal(mode: String) -> void:
	_portal_mode = mode
	_build_portal()
	_portal_refresh()

func _portal_key_earned() -> bool:
	if _portal_mode == "flag":
		return _flag_touch_at > _portal_built_at
	return _boss_dead

func _portal_refresh() -> void:
	if _portal == null or _portal_state == "gone":
		return
	if _portal_key_earned() and _portal_state == "locked":
		_portal_state = "open"
		_portal_disc.material_override = _portal_disc_mat
		_portal_halo.visible = true
		_portal_motes.emitting = true
		_portal_brick_mat.emission_enabled = true
		_portal_brick_mat.emission = Color(0.35, 0.72, 1.0)
		_portal_brick_mat.emission_energy_multiplier = 0.5
		_portal_light.light_energy = 1.8

func _on_portal_body(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	_portal_refresh()
	if _portal_state != "open":
		return # dark and unlit: nothing happens, by Solo's rule
	_portal_state = "gone"
	# the flare: it glows AFTER you enter it, too — then it's gone
	_portal_light.light_energy = 5.5
	_portal_disc_mat.set_shader_parameter("intensity", 2.4)
	_portal_halo_mat.set_shader_parameter("intensity", 2.0)
	_burst(_portal.global_position + Vector3(0, 1.58, 0), Color(0.55, 0.9, 1.0), 16)
	var tw := create_tween()
	tw.tween_property(_portal_fx, "scale", Vector3(1.3, 1.3, 1.3), 0.35)
	tw.tween_callback(_portal.queue_free)
	_portal_disc = null
	_portal_light = null
	_portal_fx = null
	_portal_halo = null
	_portal_motes = null
	var destination := ArmyverseCosmosScript.world(_cosmos_world_id)
	var dish := ArmyverseCosmosScript.dish(int(destination.get("dish_id", 1)))
	emit_signal("portal_traveled", int(destination["galaxy_id"]), int(destination["id"]), int(dish["id"]))
	_cosmos_world_id = posmod(_cosmos_world_id, ArmyverseCosmosScript.WORLD_COUNT) + 1

## Capture staging only: light the portal without a boss kill
## (and drop the boss's gate, as its defeat would have done).
func capture_open_portal() -> void:
	_boss_dead = true
	capture_drop_gate()
	_portal_refresh()

## Capture staging only: sink the flag gate WITHOUT touching
## the boss or the portal. The locked-portal comparison shot
## uses it — the raised gate stands square in front of the ring
## from the portal camera, so the dormant ring can only be
## photographed with the gate staged down, exactly as it sits
## in the open shot.
func capture_drop_gate() -> void:
	if _gate != null and is_instance_valid(_gate) and not _gate_down:
		_gate.position.y -= 2.35
		_gate_down = true

# -------------------------------------------------------------------- decor
func _tree(at: Vector3) -> void:
	var trunk := SBRUtil.cylinder(0.14, 0.18, 0.9, SBRUtil.mat(Color(0.42, 0.27, 0.15), 0.95), 10)
	trunk.position = at + Vector3(0, 0.45, 0)
	add_child(trunk)
	var leaf_mat := SBRUtil.outlined_mat(Color(0.10, 0.50, 0.14), 0.012)
	var c1 := SBRUtil.sphere(0.85, leaf_mat)
	c1.position = at + Vector3(0, 1.45, 0)
	add_child(c1)
	var c2 := SBRUtil.sphere(0.6, leaf_mat)
	c2.position = at + Vector3(0.3, 1.95, 0.15)
	add_child(c2)

## A big shade tree: taller trunk, wide two-tone canopy. With the lowered
## sun these throw the broad pools of shadow Solo asked for — sunny
## stretches alternate with shady stretches along the course.
func _shade_tree(at: Vector3) -> void:
	var trunk := SBRUtil.cylinder(0.20, 0.27, 1.7, SBRUtil.mat(Color(0.40, 0.26, 0.14), 0.95), 12)
	trunk.position = at + Vector3(0, 0.85, 0)
	add_child(trunk)
	var dark := SBRUtil.outlined_mat(Color(0.07, 0.42, 0.12), 0.012)
	var lite := SBRUtil.outlined_mat(Color(0.13, 0.56, 0.16), 0.012)
	var c1 := SBRUtil.sphere(1.75, dark, Vector3(1, 0.78, 1))
	c1.position = at + Vector3(0, 2.45, 0)
	add_child(c1)
	var c2 := SBRUtil.sphere(1.15, lite, Vector3(1, 0.8, 1))
	c2.position = at + Vector3(0.75, 3.05, 0.35)
	add_child(c2)
	var c3 := SBRUtil.sphere(0.95, dark, Vector3(1, 0.8, 1))
	c3.position = at + Vector3(-0.85, 2.95, -0.3)
	add_child(c3)

func _bush(at: Vector3, r: float = 0.55) -> void:
	var b := SBRUtil.sphere(r, SBRUtil.outlined_mat(GRASS_DARK, 0.012), Vector3(1, 0.75, 1))
	b.position = at + Vector3(0, r * 0.4, 0)
	add_child(b)

func _flower(at: Vector3, color: Color) -> void:
	var f := SBRUtil.sphere(0.07, SBRUtil.mat(color, 0.6))
	f.position = at + Vector3(0, 0.07, 0)
	add_child(f)

## A distant island as a terraced mesa: three stepped rock tiers with
## sloped sides and a flat grass top — defined edges, no blobs.
func _mesa(at: Vector3, r: float, h: float) -> void:
	var rock := SBRUtil.mat(Color(0.36, 0.27, 0.19), 1.0)
	var rock2 := SBRUtil.mat(Color(0.43, 0.33, 0.23), 1.0)
	var grassm := SBRUtil.mat(Color(0.15, 0.45, 0.18), 1.0)
	var t1 := SBRUtil.cylinder(r * 0.76, r, h * 0.42, rock, 14)
	t1.position = at + Vector3(0, h * 0.21, 0)
	add_child(t1)
	var t2 := SBRUtil.cylinder(r * 0.54, r * 0.76, h * 0.34, rock2, 14)
	t2.position = at + Vector3(0, h * 0.59, 0)
	add_child(t2)
	var t3 := SBRUtil.cylinder(r * 0.50, r * 0.56, h * 0.24, rock, 14)
	t3.position = at + Vector3(0, h * 0.88, 0)
	add_child(t3)
	var cap := SBRUtil.cylinder(r * 0.50, r * 0.50, 0.22, grassm, 14)
	cap.position = at + Vector3(0, h + 0.08, 0)
	add_child(cap)

## A proper mountain peak (ROUND 4 — Solo: "more mountains"): four
## strongly tapered rock tiers rising to a pointed cone — a peak, not
## a mesa and not a blob — with two smaller shoulder cones on its
## flanks for a ridged silhouette, and a snow cap on the tall ones.
## Same stepped-cylinder language as the mesas, pushed much taller.
func _peak(at: Vector3, r: float, h: float, snow: bool, rot: float = 0.0) -> void:
	var rock := SBRUtil.mat(Color(0.36, 0.27, 0.19), 1.0)
	var rock2 := SBRUtil.mat(Color(0.43, 0.33, 0.23), 1.0)
	var rock_hi := SBRUtil.mat(Color(0.42, 0.38, 0.34), 1.0)
	var snowm := SBRUtil.mat(SNOW, 0.65)
	var tiers := [
		[r, r * 0.80, h * 0.30, h * 0.15, rock],
		[r * 0.80, r * 0.58, h * 0.28, h * 0.44, rock2],
		[r * 0.58, r * 0.36, h * 0.24, h * 0.70, rock],
		[r * 0.36, r * 0.03, h * 0.18, h * 0.91, rock_hi],
	]
	for i in range(tiers.size()):
		var t: Array = tiers[i]
		var c := SBRUtil.cylinder(float(t[1]), float(t[0]), float(t[2]), t[4], 12)
		c.position = at + Vector3(0, float(t[3]), 0)
		c.rotation.y = rot + float(i) * 0.13
		add_child(c)
	# shoulder cones: smaller peaks leaning on the flanks
	var shoulders := [
		[Vector2(0.62, 0.25), 0.34, 0.46],
		[Vector2(-0.55, -0.35), 0.27, 0.37],
	]
	for s in shoulders:
		var off: Vector2 = s[0]
		var sr := r * float(s[1])
		var sh := h * float(s[2])
		var base := SBRUtil.cylinder(sr * 0.55, sr, sh * 0.62, rock2, 10)
		base.position = at + Vector3(off.x * r, sh * 0.31, off.y * r)
		base.rotation.y = rot * 1.7
		add_child(base)
		var tip := SBRUtil.cylinder(0.03, sr * 0.55, sh * 0.38, rock, 10)
		tip.position = at + Vector3(off.x * r, sh * 0.81, off.y * r)
		tip.rotation.y = rot * 1.7
		add_child(tip)
	if snow:
		# snow cone over the rock tip + a snow disc on the high shoulder
		var cap := SBRUtil.cylinder(r * 0.03, r * 0.29, h * 0.14, snowm, 12)
		cap.position = at + Vector3(0, h * 0.93, 0)
		cap.rotation.y = rot + 0.39
		add_child(cap)
		var disc := SBRUtil.cylinder(r * 0.37, r * 0.37, h * 0.03, snowm, 12)
		disc.position = at + Vector3(0, h * 0.825, 0)
		add_child(disc)

## A DISTANT peak (ROUND 7; ROUND 8 colours): the _peak tiered
## language at horizon scale — bigger, same stepped cylinders and
## shoulder cones — in the near range's REAL rock colours with only
## a light touch of distance blend (0.12; round 7 used 0.36 and the
## peaks read as pale mist-ghosts). Decoration only.
func _far_peak(at: Vector3, r: float, h: float, snow: bool, rot: float = 0.0) -> void:
	var rock := SBRUtil.mat(Color(0.36, 0.27, 0.19).lerp(HAZE, 0.12), 1.0)
	var rock2 := SBRUtil.mat(Color(0.43, 0.33, 0.23).lerp(HAZE, 0.12), 1.0)
	var rock_hi := SBRUtil.mat(Color(0.42, 0.38, 0.34).lerp(HAZE, 0.12), 1.0)
	var snowm := SBRUtil.mat(SNOW.lerp(HAZE, 0.08), 0.65)
	var tiers := [
		[r, r * 0.80, h * 0.30, h * 0.15, rock],
		[r * 0.80, r * 0.58, h * 0.28, h * 0.44, rock2],
		[r * 0.58, r * 0.36, h * 0.24, h * 0.70, rock],
		[r * 0.36, r * 0.03, h * 0.18, h * 0.91, rock_hi],
	]
	for i in range(tiers.size()):
		var t: Array = tiers[i]
		var c := SBRUtil.cylinder(float(t[1]), float(t[0]), float(t[2]), t[4], 12)
		c.position = at + Vector3(0, float(t[3]), 0)
		c.rotation.y = rot + float(i) * 0.13
		add_child(c)
	var shoulders := [
		[Vector2(0.62, 0.25), 0.34, 0.46],
		[Vector2(-0.55, -0.35), 0.27, 0.37],
	]
	for s in shoulders:
		var off: Vector2 = s[0]
		var sr := r * float(s[1])
		var sh := h * float(s[2])
		var base := SBRUtil.cylinder(sr * 0.55, sr, sh * 0.62, rock2, 10)
		base.position = at + Vector3(off.x * r, sh * 0.31, off.y * r)
		base.rotation.y = rot * 1.7
		add_child(base)
		var tip := SBRUtil.cylinder(0.03, sr * 0.55, sh * 0.38, rock, 10)
		tip.position = at + Vector3(off.x * r, sh * 0.81, off.y * r)
		tip.rotation.y = rot * 1.7
		add_child(tip)
	if snow:
		var cap := SBRUtil.cylinder(r * 0.03, r * 0.29, h * 0.14, snowm, 12)
		cap.position = at + Vector3(0, h * 0.93, 0)
		cap.rotation.y = rot + 0.39
		add_child(cap)
		var disc := SBRUtil.cylinder(r * 0.37, r * 0.37, h * 0.03, snowm, 12)
		disc.position = at + Vector3(0, h * 0.825, 0)
		add_child(disc)

## A wide, low DISTANT hill (ROUND 7; ROUND 8 colours): the _mesa
## stepped tiers gone broad and flat — a rolling horizon hill with a
## grass top in a real saturated green (round 7 hazed it 0.33; now
## 0.10, so the hill reads as solid green land).
func _far_hill(at: Vector3, r: float, h: float) -> void:
	var rock := SBRUtil.mat(Color(0.36, 0.27, 0.19).lerp(HAZE, 0.12), 1.0)
	var rock2 := SBRUtil.mat(Color(0.43, 0.33, 0.23).lerp(HAZE, 0.12), 1.0)
	var grassm := SBRUtil.mat(Color(0.15, 0.45, 0.18).lerp(HAZE, 0.10), 1.0)
	var t1 := SBRUtil.cylinder(r * 0.78, r, h * 0.55, rock, 14)
	t1.position = at + Vector3(0, h * 0.275, 0)
	add_child(t1)
	var t2 := SBRUtil.cylinder(r * 0.72, r * 0.80, h * 0.45, rock2, 14)
	t2.position = at + Vector3(0, h * 0.775, 0)
	add_child(t2)
	var cap := SBRUtil.cylinder(r * 0.72, r * 0.72, h * 0.16, grassm, 14)
	cap.position = at + Vector3(0, h * 1.02, 0)
	add_child(cap)

## A DISTANT tree-line mass (ROUND 7; ROUND 8 colours): a cluster
## of squashed dark-green mounds — a far wood sitting on the ground
## between the hills, read at horizon distance as a tree line, not
## trees. Round 8: the green is barely hazed now (0.15, was 0.40),
## so the wood reads as a solid dark band of land cover.
func _far_treeline(at: Vector3, s: float) -> void:
	var m := SBRUtil.mat(Color(0.05, 0.32, 0.10).lerp(HAZE, 0.15), 1.0)
	for off in [Vector3(0, 0, 0), Vector3(0.85, -0.05, 0.15), Vector3(-0.8, -0.04, -0.1), Vector3(0.3, 0.10, -0.3), Vector3(-0.35, 0.08, 0.3)]:
		var p := SBRUtil.sphere(0.62 * s, m, Vector3(1.3, 0.62, 1.05))
		p.position = at + off * s + Vector3(0, 0.30 * s, 0)
		add_child(p)

## A clump of DISTANT WOODS (ROUND 8): bigger, richer tree cover than
## the tree-line masses — two saturated greens in a loose cluster of
## canopy mounds. Planted on the far hills' tops and feet and across
## the outer skirt, so the distance is visibly WOODED land, not bare
## shapes. Decoration only.
func _far_woods(at: Vector3, s: float) -> void:
	var dark := SBRUtil.mat(Color(0.06, 0.36, 0.11).lerp(HAZE, 0.12), 1.0)
	var lite := SBRUtil.mat(Color(0.11, 0.46, 0.13).lerp(HAZE, 0.12), 1.0)
	var offs := [Vector3(0, 0, 0), Vector3(1.0, -0.06, 0.3), Vector3(-0.95, -0.05, -0.25),
		Vector3(0.45, 0.10, -0.55), Vector3(-0.5, 0.09, 0.55), Vector3(1.55, -0.08, -0.35),
		Vector3(-1.5, -0.07, 0.4)]
	for i in range(offs.size()):
		var p := SBRUtil.sphere(0.58 * s, dark if i % 2 == 0 else lite, Vector3(1.25, 0.66, 1.05))
		p.position = at + offs[i] * s + Vector3(0, 0.32 * s, 0)
		add_child(p)

## A flat FIELD patch (ROUND 8): a thin deco quad of varied ground
## colour — a meadow field, a hay patch, a lighter pasture — laid
## over the meadows and the outer skirt so the mid-distance is
## textured, varied LAND the whole way out, never one flat green.
## top_y is the patch's top face (a hair above the ground it lies
## on). Decoration only; the bear walks over it like the dirt paths.
func _field(cx: float, cz: float, sx: float, sz: float, color: Color, top_y: float) -> void:
	var f := SBRUtil.box(Vector3(sx, 0.05, sz), SBRUtil.mat(color, 0.95))
	f.position = Vector3(cx, top_y - 0.025, cz)
	add_child(f)

## ROUND 7 (Solo, on round 6: "It still looks like it's water
## surrounding the world itself in these images"): the water bodies
## were fine — the WORLD'S EDGE was the problem. The land was a
## bright green slab ending at a hard edge, with the flat pale-blue
## sky wrapped round it at the horizon like a sea round an island.
## This pass kills the edge and lands the horizon:
##   - a cheap flat GROUND SKIRT runs from just outside the land's
##     bounding box (x -80..74, z -122..18) out to +-600 in every
##     direction — visual only, tops at -0.12 (a hair below the
##     meadow caps, so the meadow edge becomes a small step onto
##     more land), in a grass tone hazed toward the horizon colour,
##     so no "end of the world" line survives inside any frame;
##   - a RING OF DISTANT LAND stands at the horizon all the way
##     round — far peaks, wide low far hills, and tree-line masses
##     between them, all pre-hazed — with a second, nearer step of
##     rolling hills so the distance layers like real country;
##   - main.gd's gradient sky + warm fog (see _build_environment)
##     meet the ring in a warm pale haze: the eye lands on LAND at
##     the horizon, never on a bare blue band against the green.
## Everything here is decoration: no collision, and nothing stands
## on any path the smoke driver walks.
##
## ROUND 8 (Solo, on round 7: "Water around that whole level — that
## whole world still is surrounded by water. You need to fix it
## where it has more [land] there some kind of way"): the ring was
## THERE but it was ghosts — blended ~1/3 into a pale wash, too far
## away, over one flat untextured green. This pass makes the
## distance SOLID:
##   - the far ring comes CLOSER (peaks now ~130–200 units out,
##     were ~190–250) and BIGGER (r up to 48, h up to 46), in the
##     near range's real saturated rock browns and greens with the
##     haze blend cut to 0.10–0.15 (was 0.33–0.40) — a wall of
##     land, not mist. Snow only on the very tallest (h >= 36);
##   - the far hills and mid hills wear WOODS: dark green tree
##     masses on their tops and feet, and tree-line bands fill the
##     gaps, so the horizon is visibly forested country;
##   - the MID-DISTANCE is textured: field patches in three greens
##     and a warm hay tone checker the meadows and the outer skirt,
##     with woods clumps scattered across the skirt, so between
##     the course and the ring the eye crosses varied land the
##     whole way — no flat single-green expanse reaches a frame
##     edge any more;
##   - the skirt's tone is now grass dried toward a warm meadow
##     tint (a land tone, not the sky's), and main.gd's sky is a
##     richer blue whose pale horizon band sits mostly BEHIND the
##     solid ring. Decoration only, as before.
func _build_horizon() -> void:
	var skirt_mat := SBRUtil.mat(GRASS.lerp(Color(0.45, 0.55, 0.30), 0.25), 1.0)
	_deco_box(Vector3(1240, 0.1, 485), Vector3(-3, -0.17, -357.5), skirt_mat) # north
	_deco_box(Vector3(1240, 0.1, 588), Vector3(-3, -0.17, 306), skirt_mat) # south
	_deco_box(Vector3(525, 0.1, 127), Vector3(-337.5, -0.17, -51.5), skirt_mat) # west
	_deco_box(Vector3(530, 0.1, 127), Vector3(335, -0.17, -51.5), skirt_mat) # east
	# the distant ring — far peaks in every direction, CLOSER and
	# BIGGER than round 7, snow only on the very tallest
	_far_peak(Vector3(-60, -2.3, -205), 46, 46, true, 0.4)
	_far_peak(Vector3(30, -2.3, -215), 48, 42, true, 1.3)
	_far_peak(Vector3(120, -2.3, -185), 40, 36, true, 2.1)
	_far_peak(Vector3(185, -2.3, -120), 42, 34, false, 0.9)
	_far_peak(Vector3(195, -2.3, -30), 38, 30, false, 1.7)
	_far_peak(Vector3(170, -2.3, 55), 36, 28, false, 2.6)
	_far_peak(Vector3(60, -2.3, 95), 40, 30, false, 0.2)
	_far_peak(Vector3(-70, -2.3, 105), 38, 32, false, 1.0)
	_far_peak(Vector3(-185, -2.3, -20), 42, 36, true, 1.5)
	_far_peak(Vector3(-175, -2.3, -130), 44, 40, true, 0.7)
	# wide low far hills between the peaks, each wearing woods on
	# its top (hilltop y ~ at.y + h * 1.08) and at its feet
	var far_hills := [
		[Vector3(-130, -0.2, -185), 34.0, 15.0],
		[Vector3(75, -0.2, -195), 36.0, 14.0],
		[Vector3(160, -0.2, -160), 32.0, 13.0],
		[Vector3(185, -0.2, 15), 34.0, 12.0],
		[Vector3(120, -0.2, 80), 36.0, 14.0],
		[Vector3(-10, -0.2, 115), 38.0, 13.0],
		[Vector3(-140, -0.2, 60), 34.0, 14.0],
		[Vector3(-185, -0.2, -80), 32.0, 13.0],
	]
	for fh in far_hills:
		var at: Vector3 = fh[0]
		var fh_h := float(fh[2])
		_far_hill(at, float(fh[1]), fh_h)
		_far_woods(at + Vector3(0, fh_h * 1.02, 0), 5.5)
		_far_woods(at + Vector3(float(fh[1]) * 0.85, 0.0, float(fh[1]) * 0.35), 4.5)
	# mid-distance rolling hills — the ring's nearer step, wooded too
	var mid_hills := [
		[Vector3(-142, -0.2, -122), 26.0, 10.0],
		[Vector3(138, -0.2, -148), 28.0, 11.0],
		[Vector3(152, -0.2, 32), 24.0, 9.0],
		[Vector3(-152, -0.2, 34), 26.0, 10.0],
		[Vector3(-92, -0.2, 122), 26.0, 9.0],
		[Vector3(38, -0.2, 128), 24.0, 9.0],
		[Vector3(-25, -0.2, -165), 30.0, 11.0],
		[Vector3(95, -0.2, -168), 26.0, 10.0],
	]
	for mh in mid_hills:
		var at2: Vector3 = mh[0]
		var mh_h := float(mh[2])
		_far_hill(at2, float(mh[1]), mh_h)
		_far_woods(at2 + Vector3(0, mh_h * 1.02, 0), 4.5)
	# tree-line masses in the gaps
	_far_treeline(Vector3(-120, -0.1, -95), 8.0)
	_far_treeline(Vector3(130, -0.1, -110), 8.5)
	_far_treeline(Vector3(-150, -0.1, -25), 7.5)
	_far_treeline(Vector3(150, -0.1, -35), 7.0)
	_far_treeline(Vector3(-70, -0.1, 125), 8.0)
	_far_treeline(Vector3(105, -0.1, 115), 7.5)
	_far_treeline(Vector3(60, -0.1, -175), 8.0)
	_far_treeline(Vector3(-160, -0.1, -160), 8.0)
	_far_treeline(Vector3(175, -0.1, -70), 7.0)
	_far_treeline(Vector3(-100, -0.1, 150), 7.5)
	# FIELD patches across the outer skirt — the mid-distance
	# texture (skirt top is -0.12, so these sit at top -0.095):
	# three greens and a warm hay tone, in big country parcels
	var fld_a := Color(0.13, 0.44, 0.13) # deep field green
	var fld_b := Color(0.22, 0.58, 0.17) # bright pasture
	var fld_hay := Color(0.58, 0.58, 0.26) # warm hay meadow
	_field(85, -45, 18, 20, fld_a, -0.095) # east skirt, by the meadow edge
	_field(105, -30, 44, 30, fld_b, -0.095)
	_field(110, -95, 40, 26, fld_hay, -0.095)
	_field(140, 35, 48, 30, fld_a, -0.095)
	_field(100, 70, 34, 24, fld_b, -0.095)
	_field(-110, -45, 40, 30, fld_hay, -0.095) # west skirt
	_field(-105, 35, 36, 26, fld_a, -0.095)
	# woods clumps scattered on the skirt — wooded country between
	# the meadows and the ring
	_far_woods(Vector3(88, -0.12, -70), 6.0)
	_far_woods(Vector3(95, -0.12, -5), 7.0)
	_far_woods(Vector3(88, -0.12, 45), 6.0)
	_far_woods(Vector3(-92, -0.12, -60), 6.5)
	_far_woods(Vector3(-95, -0.12, 10), 6.0)
	_far_woods(Vector3(130, -0.12, -55), 7.0)
	_far_woods(Vector3(-135, -0.12, -15), 6.5)

func _cloud(at: Vector3, s: float) -> void:
	var m := SBRUtil.mat(Color(0.99, 0.99, 1.0), 1.0)
	for off in [Vector3(0, 0, 0), Vector3(0.8, -0.08, 0.1), Vector3(-0.8, -0.06, -0.1), Vector3(0.2, 0.22, 0)]:
		var p := SBRUtil.sphere(0.55 * s, m, Vector3(1.25, 0.62, 1.0))
		p.position = at + off * s
		add_child(p)

func _pennants(a: Vector3, b: Vector3, ground_y: float) -> void:
	var pole_mat := SBRUtil.mat(Color(0.45, 0.30, 0.17), 0.9)
	for p in [a, b]:
		var pole := SBRUtil.cylinder(0.05, 0.06, p.y - ground_y, pole_mat, 10)
		pole.position = Vector3(p.x, ground_y + (p.y - ground_y) * 0.5, p.z)
		add_child(pole)
	var cols := [Color(0.88, 0.16, 0.16), Color(0.98, 0.75, 0.15), Color(0.10, 0.70, 0.75), Color(0.98, 0.98, 0.98), Color(0.58, 0.36, 0.82)]
	for i in range(7):
		var t := (float(i) + 0.5) / 7.0
		var pos := a.lerp(b, t)
		pos.y -= sin(t * PI) * 0.38 + 0.24
		var flag := SBRUtil.box(Vector3(0.34, 0.40, 0.035), SBRUtil.outlined_mat(cols[i % cols.size()], 0.006))
		flag.position = pos
		flag.rotation.z = (t - 0.5) * 0.35
		add_child(flag)

func _mushroom(at: Vector3, s: float = 1.0) -> void:
	var stem := SBRUtil.cylinder(0.09 * s, 0.13 * s, 0.30 * s, SBRUtil.mat(Color(0.96, 0.90, 0.78), 0.9), 12)
	stem.position = at + Vector3(0, 0.15 * s, 0)
	add_child(stem)
	var cap := SBRUtil.sphere(0.26 * s, SBRUtil.outlined_mat(Color(0.88, 0.20, 0.16), 0.008), Vector3(1, 0.58, 1))
	cap.position = at + Vector3(0, 0.32 * s, 0)
	add_child(cap)
	for off in [Vector3(0.10, 0.44, 0.08), Vector3(-0.12, 0.42, -0.05), Vector3(0.0, 0.47, -0.12)]:
		var dot := SBRUtil.sphere(0.045 * s, SBRUtil.mat(Color(0.98, 0.98, 0.98), 0.6))
		dot.position = at + off * s
		add_child(dot)

func _build_decor() -> void:
	_tree(Vector3(-3.4, 0, -1.5))
	_tree(Vector3(3.6, 0, -10.5))
	_tree(Vector3(-4.0, 2.7, -36.5))
	_tree(Vector3(4.2, 2.7, -49.0))
	_tree(Vector3(-4.2, 3.6, -87))
	_tree(Vector3(4.4, 3.6, -94.5))
	_tree(Vector3(4.1, 0, -5.8))
	_tree(Vector3(-4.2, 0, 1.6))
	_tree(Vector3(4.9, 0, -59.3))
	_tree(Vector3(-4.9, 0, -68.7))
	_tree(Vector3(4.5, 2.7, -34.3))
	_bush(Vector3(2.8, 0, -3.5))
	_bush(Vector3(-2.6, 0, -7.5))
	_bush(Vector3(-3.6, 2.7, -46))
	_bush(Vector3(-4.6, 0, -59))
	_bush(Vector3(4.6, 0, -69))
	_bush(Vector3(-4.5, 3.6, -95))
	_bush(Vector3(3.8, 3.6, -86.5))
	_bush(Vector3(1.9, 0, -11.7))
	_bush(Vector3(-1.8, 0, 2.9))
	_bush(Vector3(5.0, 0, -63.2))
	_bush(Vector3(-5.1, 2.7, -39.6))
	_bush(Vector3(2.2, 3.6, -95.2))
	# flower patches: little clusters of three, all along the course
	var flower_cols := [Color(0.98, 0.6, 0.7), Color(0.98, 0.9, 0.4), Color(0.98, 0.98, 0.98), Color(0.8, 0.6, 0.95), Color(0.98, 0.55, 0.15), Color(0.45, 0.75, 0.98)]
	var spots := [Vector3(-1.8, 0, -2.0), Vector3(1.5, 0, -9.0), Vector3(-3.0, 0, -11.0), Vector3(3.1, 0, -5.0),
		Vector3(-4.2, 2.7, -38.0), Vector3(4.0, 2.7, -34.5), Vector3(-2.0, 0, -58.5), Vector3(2.4, 0, -69.5),
		Vector3(-4.6, 3.6, -88.0), Vector3(4.8, 3.6, -90.0), Vector3(-1.5, 3.6, -95.0), Vector3(2.0, 3.6, -86.8),
		Vector3(-3.9, 0, -0.5), Vector3(4.3, 0, -12.0), Vector3(-4.8, 0, -66.0), Vector3(4.9, 2.7, -44.0),
		Vector3(-1.2, 0, -56.5), Vector3(1.8, 2.7, -50.8), Vector3(-4.9, 3.6, -92.5), Vector3(3.3, 0, -70.5)]
	for i in range(spots.size()):
		var c: Vector3 = spots[i]
		_flower(c, flower_cols[i % flower_cols.size()])
		_flower(c + Vector3(0.30, 0, 0.20), flower_cols[(i + 2) % flower_cols.size()])
		_flower(c + Vector3(-0.26, 0, 0.24), flower_cols[(i + 4) % flower_cols.size()])
	# pennant banner strings at the start and at the flag
	_pennants(Vector3(-4.3, 3.4, -1.5), Vector3(4.3, 3.4, -1.5), 0.0)
	_pennants(Vector3(-4.7, 7.1, -86.5), Vector3(4.7, 7.1, -86.5), 3.6)
	# toadstools by the trees
	_mushroom(Vector3(3.2, 0, -2.4), 1.0)
	_mushroom(Vector3(-3.9, 0, -9.8), 1.35)
	_mushroom(Vector3(4.6, 2.7, -47.6), 1.1)
	_mushroom(Vector3(-4.8, 0, -57.5), 0.9)
	# floating sparkle motes along the course
	var spark_mat := SBRUtil.mat(Color(1.0, 0.93, 0.55), 0.4, 1.6)
	for sp in [Vector3(1.6, 1.4, -12.5), Vector3(-2.4, 4.1, -29.5), Vector3(2.8, 3.9, -44), Vector3(-3.4, 1.5, -60),
			Vector3(3.4, 1.6, -68), Vector3(0, 5.2, -90), Vector3(-4.0, 1.6, -3.0), Vector3(4.2, 4.9, -87.5),
			Vector3(7.4, 2.9, -44), Vector3(-2.0, 2.6, -19), Vector3(-7.1, 0.6, -4.0), Vector3(1.2, 1.3, -6.0)]:
		var sm := SBRUtil.sphere(0.05, spark_mat)
		sm.position = sp
		sm.set_meta("base_y", sp.y)
		sm.set_meta("phase", randf() * TAU)
		add_child(sm)
		_sparkles.append(sm)
	# big shade trees: shadow pools over the steps, the flats, the flag
	# plaza and the castle lawn (sunny/shady variety through the course)
	_shade_tree(Vector3(-2.8, 1.8, -20.5))
	_shade_tree(Vector3(4.6, 0, -57.0))
	_shade_tree(Vector3(-4.9, 3.6, -95.2))
	_shade_tree(Vector3(14.3, 0, -58.6))
	# the mountain range — ROUND 4 (Solo: "more mountains inside the
	# world"): the round-3 mesas are gone, replaced by proper peaked
	# mountains ringing the course — a western wall the course runs
	# alongside, a snow-capped ridge behind the flag plaza, and eastern
	# peaks balancing the castle side. The old mesa at (-25,-58) is
	# where the climbable mountain's island now stands.
	_peak(Vector3(-19, -2.3, -30), 8.0, 11.5, false, 0.3)
	_peak(Vector3(-34, -2.3, -40), 9.0, 12.0, false, 0.8)
	_peak(Vector3(-24, -2.3, -88), 9.5, 14.0, true, 1.1)
	_peak(Vector3(-8, -2.5, -110), 11.0, 16.0, true, 0.5)
	_peak(Vector3(14, -2.3, -100), 9.0, 12.5, true, 1.9)
	_peak(Vector3(23, -2.3, -50), 8.0, 11.0, false, 2.4)
	_peak(Vector3(26, -2.2, -22), 8.5, 10.5, false, 1.5)
	# clouds — ROUND 5: the five that used to drift BELOW the course
	# (the floating-islands look) moved up into the sky with the rest:
	# the world sits on land now, so nothing belongs under it
	_cloud(Vector3(14, 13, -22), 1.6)
	_cloud(Vector3(-16, 15, -40), 2.0)
	_cloud(Vector3(18, 12, -58), 1.5)
	_cloud(Vector3(-13, 16, -72), 1.8)
	_cloud(Vector3(11, 14, -90), 1.7)
	_cloud(Vector3(9, 15, -34), 1.3)
	_cloud(Vector3(-11, 17, -64), 1.5)
	_cloud(Vector3(16, 13, -15), 1.2)
	_cloud(Vector3(-18, 16, -48), 1.4)
	_cloud(Vector3(6, 18, -88), 1.2)
	# ROUND 6: clouds over the wider land too
	_cloud(Vector3(48, 15, -70), 1.6)
	_cloud(Vector3(-58, 16, -76), 1.7)
	_cloud(Vector3(44, 14, -16), 1.3)
	_cloud(Vector3(-52, 15, -20), 1.4)
	# ROUND 8: a fuller sky — big high clouds over the far ring in
	# every direction, so the richer blue has weather in it
	_cloud(Vector3(60, 26, -150), 3.0)
	_cloud(Vector3(-70, 28, -140), 3.2)
	_cloud(Vector3(120, 24, -60), 2.8)
	_cloud(Vector3(-120, 25, -40), 2.6)
	_cloud(Vector3(30, 27, 120), 3.0)
	_cloud(Vector3(-40, 24, 140), 2.7)
	_cloud(Vector3(150, 26, 60), 3.0)
	_cloud(Vector3(-150, 27, 80), 2.8)
	_cloud(Vector3(55, 20, -120), 2.2)
	_cloud(Vector3(-85, 21, -95), 2.3)

# -------------------------------------------------------------------- loop
## Tossed power items fly on the physics step (their Area3D has to track
## the flight so a mid-air catch registers cleanly).
func _physics_process(delta: float) -> void:
	_update_boss(delta)
	for item in _power_items:
		if not is_instance_valid(item):
			continue
		if String(item.get_meta("state")) != "toss":
			continue
		var vel := item.get_meta("vel") as Vector3
		vel.y -= TOSS_GRAVITY * delta
		item.set_meta("vel", vel)
		item.position += vel * delta
		item.rotation.y += delta * 5.0
		if not item.monitoring and item.position.distance_to(item.get_meta("spawn_pos") as Vector3) > 0.9:
			item.monitoring = true # clear of the mouth: mid-air catches count now
		if vel.y < 0.0 and item.position.y <= float(item.get_meta("land_y")):
			item.position.y = float(item.get_meta("land_y"))
			item.set_meta("state", "landed")
			item.monitoring = true

func _process(delta: float) -> void:
	_t += delta
	var bear := _player()
	var active_power := String(bear.get("power")) if bear != null else ""
	var magnet_active := active_power == "magnet"
	for power_item in _power_items:
		if is_instance_valid(power_item) and String(power_item.get_meta("state", "")) == "landed":
			power_item.position.y = float(power_item.get_meta("base_y")) + sin(_t * 2.3 + float(power_item.get_meta("phase"))) * 0.10
			power_item.rotation.y += delta * 1.8
	for area in _pickups:
		if is_instance_valid(area):
			area.rotation.y += delta * 2.4
			area.position.y = float(area.get_meta("base_y")) + sin(_t * 2.0 + float(area.get_meta("phase"))) * 0.09
			if magnet_active and String(area.get_meta("kind", "")) == "coin":
				var to_bear := bear.global_position - area.global_position
				if to_bear.length() < 7.0 and to_bear.length() > 0.2:
					area.global_position += to_bear.normalized() * minf(16.0 * delta, to_bear.length())
	for e in _enemies:
		if is_instance_valid(e):
			if active_power == "peppermint_freeze":
				continue
			if e.has_meta("stun_until") and _t < float(e.get_meta("stun_until")):
				e.scale = Vector3(1.15, 0.7, 1.15) # splashed: stunned flat
				continue
			e.scale = Vector3.ONE
			var home_x := float(e.get_meta("home_x"))
			var rng := float(e.get_meta("range"))
			var spd := float(e.get_meta("speed"))
			var ph := float(e.get_meta("phase"))
			e.position.x = home_x + sin(_t * spd + ph) * rng
			e.position.y = float(e.get_meta("base_y")) + absf(sin(_t * 5.0 + ph)) * 0.05
	# ROUND 9: items bob and spin like the power items do
	for item in _items:
		if is_instance_valid(item):
			item.position.y = float(item.get_meta("base_y")) + sin(_t * 2.2 + float(item.get_meta("phase"))) * 0.07
			item.rotation.y += delta * 2.0
	_update_wilds(delta)
	_update_companions(delta)
	_update_buddy(delta)
	# ROUND 9: the portal's glow pulse while it waits, lit.
	# ROUND 10: the pulse breathes through the light, the swirl
	# shader's intensity and the halo together (the swirl itself
	# turns inside the shader, on TIME).
	if _portal_state == "open" and _portal_light != null and is_instance_valid(_portal_light):
		_portal_light.light_energy = 1.8 + sin(_t * 3.2) * 0.55
		if _portal_disc_mat != null:
			_portal_disc_mat.set_shader_parameter("intensity", 1.12 + sin(_t * 3.2) * 0.16)
		if _portal_halo_mat != null:
			_portal_halo_mat.set_shader_parameter("intensity", 1.0 + sin(_t * 3.2) * 0.25)
	# ROUND 9: hide the roof of whichever building the bear is
	# inside, so the camera can see the room
	var bear := _player()
	var inside_now := interior_at(bear.global_position) if bear != null else ""
	if inside_now != _last_interior:
		_last_interior = inside_now
		for b in _buildings:
			var hide_roof := String(b["name"]) == inside_now
			for body in b["roof_bodies"]:
				if is_instance_valid(body):
					for child in (body as Node3D).get_children():
						if child is MeshInstance3D:
							(child as MeshInstance3D).visible = not hide_roof
	for item in _power_items:
		if is_instance_valid(item) and String(item.get_meta("state")) == "landed":
			item.position.y = float(item.get_meta("land_y")) + sin(_t * 2.4 + float(item.get_meta("phase"))) * 0.07
			item.rotation.y += delta * 2.0
	for torch in _torches:
		if is_instance_valid(torch):
			var ph := float(torch.get_meta("phase"))
			torch.light_energy = 1.30 + sin(_t * 11.0 + ph) * 0.13 + sin(_t * 23.7 + ph * 2.0) * 0.06
	for s in _sparkles:
		if is_instance_valid(s):
			s.position.y = float(s.get_meta("base_y")) + sin(_t * 1.8 + float(s.get_meta("phase"))) * 0.18
	if _flag_cloth:
		_flag_cloth.rotation.y = sin(_t * 2.6) * 0.10


## Spawn a generated Puffle from any of the one million SpriteHollow bloodlines.
func spawn_cosmos_bloodline(bloodline_id: int, at: Vector3) -> Node3D:
	var data := ArmyverseCosmosScript.bloodline(bloodline_id)
	return spawn_spritehollow_species(data, at)

## Return a stable playable stage descriptor for a galaxy/world portal.
func cosmos_world_stage(world_id: int) -> Dictionary:
	var w := ArmyverseCosmosScript.world(world_id)
	var d := ArmyverseCosmosScript.dish(int(w.get("dish_id", 1)))
	w["dish_powerup"] = d
	return w

## Spawn one of SpriteHollow's 400 edible power-ups as a collectible orb.
func spawn_cosmos_dish_powerup(dish_id: int, at: Vector3) -> void:
	var dish := ArmyverseCosmosScript.dish(dish_id)
	var effect := String(dish.get("effect", "magnet"))
	var kind := "puffle_" + effect
	if effect == "rainbow_dash":
		kind = "puffle_rainbowDash"
	elif effect == "double_rewards":
		kind = "puffle_doubleRewards"
	_build_catalog_power_pickup(kind, at)
	if not _power_items.is_empty():
		_power_items.back().set_meta("dish_id", dish_id)
		_power_items.back().set_meta("dish_name", String(dish.get("name", "Cosmic Dish")))


func set_cosmos_world_id(world_id: int) -> void:
	_cosmos_world_id = posmod(maxi(world_id, 1) - 1, ArmyverseCosmosScript.WORLD_COUNT) + 1

func get_cosmos_world_id() -> int:
	return _cosmos_world_id
