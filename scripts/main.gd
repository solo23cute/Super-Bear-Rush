extends Node3D
## Super Bear Rush 3D — proof main.
## Modes:
##   play (default)                WASD/arrows + space, follow camera
##   -- --smoke                    headless functional self-check
##   -- --capture --out=<dir>      staged 1280x720 screenshots

const PlayerScript := preload("res://scripts/player.gd")
const CourseScript := preload("res://scripts/course.gd")
const ClimateScript := preload("res://scripts/world_climate.gd")
const PuffleModelFactoryScript := preload("res://scripts/puffle_model_factory.gd")
const ArmyverseCosmosScript := preload("res://scripts/armyverse_cosmos.gd")
const BearStyleScript := preload("res://scripts/bear_style.gd")
const EndlessRollScript := preload("res://scripts/endless_roll.gd")

var player: CharacterBody3D
var course: Node3D
var camera: Camera3D
var _climate_director: Node
var _active_biome_key := "normal"
var coins := 0
var star_coins := 0
var eggs_collected := 0
var puffles_found := 0
var cleared := false

var _coin_label: Label
var _star_label: Label
var _puffle_label: Label
var _puffle_total := 0
var _power_label: Label
var _clear_label: Label
# ROUND 9 HUD + Beardex state
var _hearts_label: Label
var _caught_label: Label
var _xp_label: Label
var _egg_label: Label
var experience_points := 0
var player_level := 1
const PROFILE_SAVE_PATH := "user://super_bear_rush_profile.json"
var _msg_label: Label
var _msg_until := 0.0
var _boss_holder: Control
var _boss_fg: ColorRect
var _arrival_panel: PanelContainer
var _arrival_until := 0.0
var _travels := 0
## Rollo features: trails + bear variants owned/equipped (coins only,
## saved in the local profile) and the Endless Roll best distance.
var _owned_trails: Array = ["meadow"]
var _equipped_trail := "meadow"
var _owned_variants: Array = ["classic"]
var _equipped_variant := "classic"
var _endless_best := 0
var _endless: Node3D = null
var _endless_active := false
var _endless_label: Label
var _endless_end_layer: CanvasLayer
var _endless_final_label: Label
var _style_layer: CanvasLayer
var _style_box: VBoxContainer
var _cosmos_world_id := 1
var caught_count := 0
var buddy_type := ""
var _seen_ids := {}
var _caught_ids := {}
var _dex_entries: Array = []
var _dex_families: Array = []
var _dex_by_id := {}
var _dex_family_by_key := {}
var _world_names: Array = []
var _course_world := "Rainbow Meadows"
var _next_world := "Dream Realm"
var _dex_panel: PanelContainer
var _dex_family := ""
var _dex_fam_box: VBoxContainer
var _dex_entry_box: VBoxContainer
var _dex_header: Label
var _worlds_panel: PanelContainer
const PortraitScript := preload("res://scripts/puffle_portrait.gd")
const DEX_EXPECTED_ENTRIES := 591 ## verified against the source files
const DEX_EXPECTED_FAMILIES := 96
## COMPANION PUFFLES (sprite rollout): the Beardex gains its own
## Companion chapter — 20 types x 8 finishes = 160 entries, loaded
## from assets/companion_data.json on top of the base roster.
const COMPANION_EXPECTED_ENTRIES := 160
var _dex_base_entries := 0
var _dex_base_families := 0
## Extraction / raising / mastering state. Individuals matter: the
## Glitch needs TWO of the same type+finish — one young, one raised.
## Bond grows through PLAY in the Bear Den only; Puffles never follow
## the bear or participate in level combat.
const BOND_MAX := 5
const BOND_YOUNG := 1
var _companions: Array = [] ## {dex, bond, mastered}
var _mastered_ids := {} ## dex_id -> true once any individual is Mastered
var _extracted_spots := {} ## spot -> true (hidden-puffle bonus counts a spot once)
var _coin_bond_count := 0
## Where each roaming type is found in this world (Beardex text).
const ROAM_SPOTS := {
	"pb_classic_common": "the south meadow, near the start",
	"sp_water": "the lake's west shore",
	"sp_earth": "the foot of the great mountain",
	"pb_shadow_common": "the cave mouth in the walkable hill",
	"pb_crystal_common": "the stone circle past the lake",
	"mp_forestguardian_dryad": "the east woods",
	"sp_fire": "the Fortress Road, by the fortress",
	"comp_dripple_classic": "inside the Den Tunnel tube",
	"comp_emburr_frozen": "under the river bridge",
	"comp_booberry_infinite": "the highest rooftop secret",
	"comp_paige_classic": "behind the lake waterfall",
}
## What each roaming type's SpriteHollow skill DOES in a battle —
## the effect is assigned from the skill's own nature.
const SKILL_EFFECTS := {
	"cheer": "the bear runs faster for a while",
	"splash": "a splash that stuns foes",
	"treasure": "digs up coins",
	"veil": "a shadow veil keeps the bear safe",
	"shield": "wraps the bear in a shield bubble",
	"pollen": "healing pollen mends a heart",
	"fire": "spits fire that hurts foes",
}
var _respawn := Vector3(0, 0.2, 3.2)
var _capture_mode := false
var _smoke_mode := false
var _out_dir := ""
var _hud_layer: CanvasLayer
var _start_layer: CanvasLayer
var _loading_layer: CanvasLayer
var _menu_active := false
var _paused := false
var _pause_layer: CanvasLayer
var _minigame_layer: CanvasLayer
var _daily_lucky_day := ""

# checkpoint z thresholds -> respawn point (checked in order)
var _checkpoints := [
	[-84.0, Vector3(0, 3.8, -86.5)],
	[-56.5, Vector3(0, 0.2, -58.0)],
	[-34.0, Vector3(0, 2.9, -35.0)],
	[-22.0, Vector3(0, 2.9, -24.0)],
]

func _ready() -> void:
	# The main controller remains active to receive Resume while the scene tree is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a == "--capture":
			_capture_mode = true
		elif a == "--smoke":
			_smoke_mode = true
		elif a.begins_with("--out="):
			_out_dir = a.trim_prefix("--out=")
	_build_environment()
	_climate_director = ClimateScript.new()
	_climate_director.name = "ArmyverseClimateDirector"
	add_child(_climate_director)
	_climate_director.call("set_biome", "normal")
	_load_beardex()
	_load_profile()
	for cosmos_id in _caught_ids.keys() + _seen_ids.keys():
		var cosmos_key := String(cosmos_id)
		if cosmos_key.begins_with("spritehollow_"):
			_register_cosmos_bloodline(int(cosmos_key.trim_prefix("spritehollow_")))
	course = CourseScript.new()
	course.call("set_cosmos_world_id", _cosmos_world_id)
	add_child(course)
	course.process_mode = Node.PROCESS_MODE_PAUSABLE
	_puffle_total = int(course.call("puffle_total"))
	course.connect("pickup_collected", _on_pickup)
	course.connect("power_collected", _on_power_collected)
	course.connect("flag_reached", _on_flag)
	course.connect("item_collected", _on_item_collected)
	course.connect("puffle_caught", _on_puffle_caught)
	course.connect("companion_extracted", _on_companion_extracted)
	course.connect("companion_spooked", _on_companion_spooked)
	course.connect("boss_health_changed", _on_boss_health)
	course.connect("boss_defeated", _on_boss_defeated)
	course.connect("portal_traveled", _on_portal_traveled)
	course.connect("dish_power_collected", _on_dish_power_collected)
	player = PlayerScript.new()
	player.add_to_group("player")
	player.position = Vector3(0, 0.2, 3.2)
	add_child(player)
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	player.connect("power_changed", _on_power_changed)
	player.connect("health_changed", _on_health_changed)
	player.connect("health_depleted", _on_health_depleted)
	_endless = EndlessRollScript.new()
	add_child(_endless)
	_endless.connect("coin_collected", _on_endless_coin)
	_endless.connect("run_ended", _on_endless_ended)
	_apply_bear_style()
	camera = Camera3D.new()
	camera.fov = 55.0
	add_child(camera)
	camera.process_mode = Node.PROCESS_MODE_PAUSABLE
	camera.current = true
	_build_hud()
	if _smoke_mode:
		_run_smoke()
	elif _capture_mode:
		_run_capture()
	else:
		_snap_camera(1.0)
		if get_tree().root.has_meta("start_directly") and bool(get_tree().root.get_meta("start_directly")):
			get_tree().root.remove_meta("start_directly")
			_hud_layer.visible = true
			player.set_physics_process(true)
		else:
			player.set_physics_process(false)
			_show_start_screen()

## The Beardex data: EVERY SpriteHollow puffle family, carried
## over from Solo's own collections as ported into Puffle Rush
## (spritehollow-puffles.js + spritehollow-wilds.js — the Puffle
## Book, the Animal Puffle Encyclopedia, the Mythical Sprite
## Puffles and the Sprite bestiary, minus the third-party parody
## species that were never ported). Names, facts and colours are
## SpriteHollow's own; each family also carries its DOMAIN — one
## of SpriteHollow's real worlds (the WORLDS list in SpriteHollow's
## hollowdex). Verified counts: 591 entries in 96 families.
func _load_beardex() -> void:
	var text := FileAccess.get_file_as_string("res://assets/beardex_data.json")
	if text == "":
		return
	var data = JSON.parse_string(text)
	if not data is Dictionary:
		return
	_dex_entries = data["entries"]
	_dex_families = data["families"]
	_world_names = data["worlds"]
	_course_world = String(data["course_world"])
	_next_world = String(data["next_world"])
	_dex_base_entries = _dex_entries.size()
	_dex_base_families = _dex_families.size()
	for e in _dex_entries:
		_dex_by_id[String(e["id"])] = e
	for f in _dex_families:
		_dex_family_by_key[String(f["key"])] = f
	_load_companions()

## The Companion Puffles chapter: its own family in the Beardex,
## data-driven like the other families (assets/companion_data.json,
## generated by tools/gen_companion_data.py from DESIGN.md §2/§3).
func _load_companions() -> void:
	var text := FileAccess.get_file_as_string("res://assets/companion_data.json")
	if text == "":
		return
	var data = JSON.parse_string(text)
	if not data is Dictionary:
		return
	var fam: Dictionary = data["family"]
	_dex_families.append(fam)
	_dex_family_by_key[String(fam["key"])] = fam
	for e in data["entries"]:
		_dex_entries.append(e)
		_dex_by_id[String(e["id"])] = e

func companion_entries() -> Array:
	var out: Array = []
	for e in _dex_entries:
		if bool(e.get("companion", false)):
			out.append(e)
	return out

func is_companion(type_id: String) -> bool:
	var e := dex_entry(type_id)
	return not e.is_empty() and bool(e.get("companion", false))

func dex_entry(type_id: String) -> Dictionary:
	return _dex_by_id.get(type_id, {})

func dex_domain_of(type_id: String) -> String:
	var e := dex_entry(type_id)
	if e.is_empty():
		return ""
	var fam: Dictionary = _dex_family_by_key.get(String(e["family"]), {})
	return String(fam.get("domain", ""))

func dex_status(type_id: String) -> String:
	if _caught_ids.has(type_id):
		return "caught"
	if _seen_ids.has(type_id):
		return "seen"
	return ""

## The habitat line the Beardex shows: roaming types are found
## HERE, in this world; everyone else names their domain world.
func dex_habitat_line(type_id: String) -> String:
	if is_companion(type_id) and not ROAM_SPOTS.has(type_id):
		return "Companion chapter — wild ones hide in this level's secret spots"
	if ROAM_SPOTS.has(type_id):
		return "Roams here — %s: %s" % [_course_world, String(ROAM_SPOTS[type_id])]
	return "Domain: %s" % dex_domain_of(type_id)

func set_buddy(_type_id: String) -> void:
	## Puffles are collected and kept in the Den; they never follow or fight in levels.
	buddy_type = ""
	if course != null and is_instance_valid(course):
		course.call("set_buddy", "")
	_show_msg("PUFFLES ARE COLLECTION KEEPSAKES — NO LEVEL FOLLOWER")
func _show_msg(text: String) -> void:
	_msg_label.text = text
	_msg_label.visible = true
	_msg_until = Time.get_ticks_msec() / 1000.0 + 3.2

func _update_seen() -> void:
	for node in get_tree().get_nodes_in_group("wild_puffle"):
		var id := String(node.get_meta("type_id"))
		if _seen_ids.has(id) or _caught_ids.has(id):
			continue
		if is_companion(id) and companion_individuals(id).size() > 0:
			continue
		if (node as Node3D).global_position.distance_to(player.global_position) < 7.5:
			_seen_ids[id] = true
			_grant_xp(10, "new Puffle discovered")
			_save_profile()
			_show_msg("BEARDEX: A NEW PUFFLE SEEN!")
			if _dex_panel != null and _dex_panel.visible:
				_refresh_dex()

## Called by future planet/region portals when the player enters a new habitat.
func set_overworld_biome(biome_key: String) -> void:
	if biome_key == _active_biome_key:
		return
	_active_biome_key = biome_key
	if _climate_director != null and is_instance_valid(_climate_director):
		_climate_director.call("set_biome", biome_key)

## The current proof overworld has several distinct physical habitats.
## These transitions are deliberately data-driven by the climate director;
## future planet scenes can call set_overworld_biome() from their own regions.
func _sync_course_habitat() -> void:
	if course == null or player == null:
		return
	var pos := player.global_position
	var key := "normal"
	if course.has_method("is_inside_cave") and bool(course.call("is_inside_cave", pos)):
		key = "ghost"
	elif course.has_method("swim_surface_at") and float(course.call("swim_surface_at", pos)) > -900.0:
		key = "water"
	elif course.has_method("is_inside_castle") and bool(course.call("is_inside_castle", pos)):
		key = "fighting"
	elif pos.x < -18.0 and pos.z < -52.0 and pos.z > -76.0:
		key = "rock"
	set_overworld_biome(key)

## Habitat encounter API used by overworld region triggers and portal worlds.
func roll_habitat_encounter(biome_key: String) -> Dictionary:
	if _climate_director == null or not is_instance_valid(_climate_director):
		return {}
	_climate_director.call("set_biome", biome_key)
	return _climate_director.call("roll_habitat_encounter")

func _build_environment() -> void:
	# ROUND 2 light & shadow pass (Solo: "too greeny, too lighty — no dark
	# and shadows in different places"). The round-1 look washed out because
	# ambient fill was 0.50 warm white and the sun sat high: everything got
	# the same flat light. Now: ambient fill drops to 0.30 and goes slightly
	# cool so shadowed sides read blue-dark; the sun drops lower (longer,
	# readable shadows from trees/tunnel/castle) at a touch less energy so
	# highlights stop blowing out; contrast up, saturation slightly down so
	# the deep greens stay rich instead of neon.
	# ROUND 3 (Solo: "the world is too blue"): round 2's cool-blue ambient,
	# deep-blue sky and 1.16 saturation stacked into an overall blue cast.
	# Now the sky is a softer, warmer azure, the ambient fill is warm
	# neutral daylight (shadows read warm-grey, not blue), and saturation
	# eases back — the deep greens and readable shadows stay.
	# ROUND 7 (Solo, on round 6: "It still looks like it's water
	# surrounding the world itself in these images"): the flat
	# BG_COLOR sky wrapped a pale-blue band around the land at the
	# horizon, and blue-on-green at eye level reads as a sea around
	# an island. Now the sky is a real gradient: the same warm azure
	# up high, but the horizon band is a warm pale HAZE (light warm
	# grey-green/tan), and a gentle warm fog hazes distance toward
	# that same tone — so the eye meets course.gd's distant land
	# ring through haze, never a bare blue edge. fog_sky_affect is
	# 0: the sky material owns the horizon colour; the fog only
	# softens the geometry toward it.
	# ROUND 8 (Solo, on round 7: "that whole world still is
	# surrounded by water"): the haze itself became the problem —
	# the far ring was blended ~1/3 toward it, so the peaks read as
	# pale mist-ghosts and the flat washed sky filled the frame.
	# The fix is SOLIDITY, not more haze: the sky is now a richer,
	# deeper blue gradient (deep blue up top, lighter only in a
	# thin band at the horizon, most of which the now-solid land
	# ring hides), the ground side of the sky wears land greens,
	# and the fog is thinner and a light steel blue — a whisper of
	# aerial perspective, not a wash. course.gd's distant land
	# keeps its real colours with only a light pre-blend (0.10–
	# 0.15, down from round 7's 0.33–0.40).
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.20, 0.50, 0.95)
	sky_mat.sky_horizon_color = Color(0.55, 0.74, 0.95)
	sky_mat.sky_curve = 0.15
	sky_mat.ground_bottom_color = Color(0.30, 0.40, 0.26)
	sky_mat.ground_horizon_color = Color(0.42, 0.54, 0.35)
	sky_mat.ground_curve = 0.05
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.fog_enabled = true
	env.fog_light_color = Color(0.70, 0.79, 0.89)
	env.fog_light_energy = 1.0
	env.fog_sun_scatter = 0.0
	env.fog_density = 0.0009
	env.fog_sky_affect = 0.0
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.96, 0.88)
	env.ambient_light_energy = 0.30
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.adjustment_enabled = true
	env.adjustment_brightness = 0.99
	env.adjustment_contrast = 1.13
	env.adjustment_saturation = 1.08
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-56, -38, 0)
	sun.light_color = Color(1.0, 0.93, 0.78)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.shadow_opacity = 1.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 160.0
	add_child(sun)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	_hud_layer = layer
	add_child(layer)
	var style := LabelSettings.new()
	style.font_size = 34
	style.font_color = Color(1, 1, 1)
	style.outline_size = 10
	style.outline_color = Color(0.16, 0.08, 0.03)
	_coin_label = Label.new()
	_coin_label.text = "COINS  0"
	_coin_label.label_settings = style
	_coin_label.position = Vector2(26, 16)
	layer.add_child(_coin_label)
	_star_label = Label.new()
	_star_label.text = "STAR COINS  0/3"
	_star_label.label_settings = style
	_star_label.position = Vector2(26, 62)
	layer.add_child(_star_label)
	_puffle_label = Label.new()
	_puffle_label.text = "PUFFLES  0/%d" % _puffle_total
	_puffle_label.label_settings = style
	_puffle_label.position = Vector2(26, 108)
	layer.add_child(_puffle_label)
	_endless_label = Label.new()
	_endless_label.text = ""
	var endless_style := LabelSettings.new()
	endless_style.font_size = 26
	endless_style.font_color = Color(1, 1, 1)
	endless_style.outline_size = 8
	endless_style.outline_color = Color(0.16, 0.08, 0.03)
	_endless_label.label_settings = endless_style
	_endless_label.position = Vector2(330, 60)
	_endless_label.visible = false
	layer.add_child(_endless_label)
	var title := Label.new()
	title.text = "SUPER BEAR RUSH 3D — PROOF COURSE"
	var ts := LabelSettings.new()
	ts.font_size = 20
	ts.font_color = Color(1, 1, 1, 0.85)
	ts.outline_size = 6
	ts.outline_color = Color(0.16, 0.08, 0.03, 0.85)
	title.label_settings = ts
	title.position = Vector2(26, 680)
	layer.add_child(title)
	var hint := Label.new()
	hint.text = "WASD / Arrows — move    Space — jump    Shift / K — tuck & roll    F — fireball (fire power)"
	hint.label_settings = ts
	hint.position = Vector2(790, 680)
	layer.add_child(hint)
	_power_label = Label.new()
	_power_label.text = ""
	var ps := LabelSettings.new()
	ps.font_size = 30
	ps.font_color = Color(1.0, 0.85, 0.25)
	ps.outline_size = 9
	ps.outline_color = Color(0.16, 0.08, 0.03)
	_power_label.label_settings = ps
	_power_label.position = Vector2(480, 16)
	_power_label.visible = false
	layer.add_child(_power_label)
	# ROUND 9: health, caught counter, current world, boss bar,
	# item message — same plain HUD style as the counters above
	_hearts_label = Label.new()
	_hearts_label.text = "HEALTH  3/3"
	var hs := LabelSettings.new()
	hs.font_size = 34
	hs.font_color = Color(1.0, 0.5, 0.45)
	hs.outline_size = 10
	hs.outline_color = Color(0.16, 0.08, 0.03)
	_hearts_label.label_settings = hs
	_hearts_label.position = Vector2(26, 154)
	layer.add_child(_hearts_label)
	_caught_label = Label.new()
	_caught_label.text = "CAUGHT  0"
	var cts := LabelSettings.new()
	cts.font_size = 34
	cts.font_color = Color(1.0, 0.72, 0.25)
	cts.outline_size = 10
	cts.outline_color = Color(0.16, 0.08, 0.03)
	_caught_label.label_settings = cts
	_caught_label.position = Vector2(26, 200)
	layer.add_child(_caught_label)
	_egg_label = Label.new()
	_egg_label.text = "EGGS  %d" % eggs_collected
	_egg_label.label_settings = cts
	_egg_label.position = Vector2(26, 246)
	layer.add_child(_egg_label)
	var world_label := Label.new()
	world_label.text = "WORLD: %s" % _course_world.to_upper()
	var ws := LabelSettings.new()
	ws.font_size = 30
	ws.font_color = Color(1, 1, 1)
	ws.outline_size = 9
	ws.outline_color = Color(0.16, 0.08, 0.03)
	world_label.label_settings = ws
	world_label.position = Vector2(830, 16)
	layer.add_child(world_label)
	_xp_label = Label.new()
	_xp_label.text = "LEVEL %d  ·  XP %d/%d" % [player_level, experience_points, xp_to_next_level()]
	_xp_label.add_theme_font_size_override("font_size", 23)
	_xp_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48))
	_xp_label.add_theme_color_override("font_outline_color", Color(0.16, 0.08, 0.03))
	_xp_label.add_theme_constant_override("outline_size", 7)
	_xp_label.position = Vector2(830, 58)
	layer.add_child(_xp_label)
	var pause_button := _make_menu_button("Ⅱ  PAUSE")
	pause_button.custom_minimum_size = Vector2(170, 52)
	pause_button.add_theme_font_size_override("font_size", 20)
	pause_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pause_button.position = Vector2(-196, 18)
	pause_button.pressed.connect(_pause_game)
	layer.add_child(pause_button)
	hint.text = "WASD / Arrows — move    Space — jump    Shift / K — tuck & roll    F — fireball    E — Honey Orb    B — Beardex    M — Worlds"
	_msg_label = Label.new()
	var ms := LabelSettings.new()
	ms.font_size = 32
	ms.font_color = Color(1.0, 0.85, 0.3)
	ms.outline_size = 10
	ms.outline_color = Color(0.16, 0.08, 0.03)
	_msg_label.label_settings = ms
	_msg_label.position = Vector2(430, 108)
	_msg_label.visible = false
	layer.add_child(_msg_label)
	_boss_holder = Control.new()
	_boss_holder.visible = false
	layer.add_child(_boss_holder)
	var boss_name := Label.new()
	boss_name.text = "BOSS SPRITE PUFFLE"
	var bs := LabelSettings.new()
	bs.font_size = 26
	bs.font_color = Color(1, 1, 1)
	bs.outline_size = 8
	bs.outline_color = Color(0.16, 0.08, 0.03)
	boss_name.label_settings = bs
	boss_name.position = Vector2(440, 14)
	_boss_holder.add_child(boss_name)
	var boss_bg := ColorRect.new()
	boss_bg.position = Vector2(440, 48)
	boss_bg.size = Vector2(400, 22)
	boss_bg.color = Color(0.16, 0.10, 0.10, 0.85)
	_boss_holder.add_child(boss_bg)
	_boss_fg = ColorRect.new()
	_boss_fg.position = Vector2(442, 50)
	_boss_fg.size = Vector2(396, 18)
	_boss_fg.color = Color(0.95, 0.35, 0.25)
	_boss_holder.add_child(_boss_fg)
	_build_dex_panel(layer)
	_build_worlds_panel(layer)
	_build_arrival_panel(layer)
	_on_health_changed(int(player.get("health")), int(player.get("max_health")))
	_clear_label = Label.new()
	_clear_label.text = "COURSE CLEAR!"
	var cs := LabelSettings.new()
	cs.font_size = 72
	cs.font_color = Color(1.0, 0.85, 0.25)
	cs.outline_size = 16
	cs.outline_color = Color(0.16, 0.08, 0.03)
	_clear_label.label_settings = cs
	_clear_label.position = Vector2(400, 250)
	_clear_label.visible = false
	layer.add_child(_clear_label)
	_update_hud()


## Opening flow: a bright, candy-colour title treatment built from
## Super Bear Rush's own world and bear. The title screen is an overlay
## on the live 3D start plaza; the gameplay HUD stays hidden until Start.
func _make_menu_button(label_text: String) -> Button:
	var button := Button.new()
	button.text = label_text
	button.custom_minimum_size = Vector2(300, 62)
	button.add_theme_font_size_override("font_size", 25)
	button.add_theme_color_override("font_color", Color(0.20, 0.10, 0.04))
	button.add_theme_color_override("font_hover_color", Color(0.12, 0.07, 0.03))
	button.add_theme_color_override("font_pressed_color", Color(0.12, 0.07, 0.03))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(1.0, 0.78, 0.20)
	normal.border_color = Color(0.48, 0.22, 0.06)
	normal.set_border_width_all(3)
	normal.set_corner_radius_all(22)
	normal.shadow_color = Color(0.08, 0.04, 0.02, 0.55)
	normal.shadow_size = 7
	normal.content_margin_left = 18
	normal.content_margin_right = 18
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(1.0, 0.88, 0.38)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.94, 0.58, 0.13)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", hover)
	return button

func _show_start_screen() -> void:
	_menu_active = true
	_hud_layer.visible = false
	_start_layer = CanvasLayer.new()
	_start_layer.layer = 10
	add_child(_start_layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_start_layer.add_child(root)

	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.035, 0.055, 0.10, 0.58)
	root.add_child(shade)

	# Soft glowing colour accents frame the logo without hiding the 3D
	# meadow, mountains, or the bear standing in the start plaza.
	var glow := ColorRect.new()
	glow.position = Vector2(0, 0)
	glow.size = Vector2(1280, 12)
	glow.color = Color(1.0, 0.48, 0.18, 0.95)
	root.add_child(glow)
	var glow2 := ColorRect.new()
	glow2.position = Vector2(0, 12)
	glow2.size = Vector2(1280, 5)
	glow2.color = Color(1.0, 0.83, 0.25, 0.9)
	root.add_child(glow2)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-365, -285)
	panel.size = Vector2(730, 570)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.10, 0.15, 0.20, 0.92)
	panel_style.border_color = Color(1.0, 0.72, 0.22, 0.98)
	panel_style.set_border_width_all(5)
	panel_style.set_corner_radius_all(34)
	panel_style.shadow_color = Color(0.02, 0.02, 0.04, 0.65)
	panel_style.shadow_size = 18
	panel_style.content_margin_left = 38
	panel_style.content_margin_right = 38
	panel_style.content_margin_top = 28
	panel_style.content_margin_bottom = 28
	panel.add_theme_stylebox_override("panel", panel_style)
	root.add_child(panel)

	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 13)
	panel.add_child(stack)

	var eyebrow := Label.new()
	eyebrow.text = "WELCOME TO THE BEAR DEN"
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	eyebrow.add_theme_font_size_override("font_size", 20)
	eyebrow.add_theme_color_override("font_color", Color(0.74, 0.91, 1.0))
	stack.add_child(eyebrow)

	var title := Label.new()
	title.text = "SUPER BEAR RUSH"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 58)
	title.add_theme_color_override("font_color", Color(1.0, 0.82, 0.24))
	title.add_theme_color_override("font_shadow_color", Color(0.28, 0.08, 0.02, 0.95))
	title.add_theme_constant_override("shadow_offset_x", 3)
	title.add_theme_constant_override("shadow_offset_y", 5)
	title.add_theme_constant_override("outline_size", 8)
	title.add_theme_color_override("font_outline_color", Color(0.24, 0.10, 0.04))
	stack.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "EXPLORE • DISCOVER • ROLL INTO ADVENTURE"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 18)
	subtitle.add_theme_color_override("font_color", Color(1.0, 0.91, 0.77))
	stack.add_child(subtitle)

	var divider := ColorRect.new()
	divider.custom_minimum_size = Vector2(520, 3)
	divider.color = Color(1.0, 0.68, 0.20, 0.9)
	stack.add_child(divider)

	var start := _make_menu_button("START ADVENTURE")
	start.custom_minimum_size = Vector2(330, 72)
	start.pressed.connect(_start_adventure)
	stack.add_child(start)

	var controls := _make_menu_button("HOW TO PLAY")
	controls.custom_minimum_size = Vector2(270, 54)
	controls.add_theme_font_size_override("font_size", 21)
	controls.pressed.connect(_show_controls_card)
	stack.add_child(controls)

	var endless_btn := _make_menu_button("ENDLESS ROLL")
	endless_btn.custom_minimum_size = Vector2(270, 54)
	endless_btn.add_theme_font_size_override("font_size", 21)
	endless_btn.pressed.connect(_start_endless)
	stack.add_child(endless_btn)

	var style_btn := _make_menu_button("BEAR STYLE")
	style_btn.custom_minimum_size = Vector2(270, 54)
	style_btn.add_theme_font_size_override("font_size", 21)
	style_btn.pressed.connect(_show_style_panel)
	stack.add_child(style_btn)

	var quit := _make_menu_button("QUIT GAME")
	quit.custom_minimum_size = Vector2(220, 48)
	quit.add_theme_font_size_override("font_size", 19)
	quit.pressed.connect(_show_quit_confirmation)
	stack.add_child(quit)

	var footer := Label.new()
	footer.text = "A BIG WORLD. A LITTLE BEAR. A HUGE ADVENTURE."
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_font_size_override("font_size", 15)
	footer.add_theme_color_override("font_color", Color(0.82, 0.87, 0.91))
	stack.add_child(footer)

	var controls_card := PanelContainer.new()
	controls_card.name = "ControlsCard"
	controls_card.set_anchors_preset(Control.PRESET_CENTER)
	controls_card.position = Vector2(-245, 125)
	controls_card.size = Vector2(490, 190)
	controls_card.visible = false
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color(0.07, 0.10, 0.15, 0.97)
	card_style.border_color = Color(0.42, 0.78, 0.94)
	card_style.set_border_width_all(3)
	card_style.set_corner_radius_all(18)
	card_style.set_content_margin_all(18)
	controls_card.add_theme_stylebox_override("panel", card_style)
	var controls_stack := VBoxContainer.new()
	controls_stack.alignment = BoxContainer.ALIGNMENT_CENTER
	controls_stack.add_theme_constant_override("separation", 12)
	controls_card.add_child(controls_stack)
	var controls_text := Label.new()
	controls_text.text = "MOVE  —  WASD / ARROW KEYS\\nJUMP  —  SPACE\\nTUCK & ROLL  —  SHIFT / K\\nINTERACT  —  G NEAR THE GLITCH NEST"
	controls_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	controls_text.add_theme_font_size_override("font_size", 18)
	controls_text.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86))
	controls_stack.add_child(controls_text)
	var close_controls := _make_menu_button("BACK")
	close_controls.custom_minimum_size = Vector2(150, 42)
	close_controls.add_theme_font_size_override("font_size", 17)
	close_controls.pressed.connect(func(): controls_card.visible = false)
	controls_stack.add_child(close_controls)
	root.add_child(controls_card)

func _show_controls_card() -> void:
	if _start_layer == null:
		return
	var card := _start_layer.find_child("ControlsCard", true, false) as Control
	if card != null:
		card.visible = true

func _start_adventure() -> void:
	if not _menu_active:
		return
	_menu_active = false
	_start_layer.visible = false
	_loading_layer = CanvasLayer.new()
	_loading_layer.layer = 20
	add_child(_loading_layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_loading_layer.add_child(root)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.035, 0.055, 0.10, 0.88)
	root.add_child(shade)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-280, -115)
	panel.size = Vector2(560, 230)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.10, 0.15, 0.20, 0.98)
	style.border_color = Color(1.0, 0.72, 0.22)
	style.set_border_width_all(4)
	style.set_corner_radius_all(28)
	style.set_content_margin_all(28)
	panel.add_theme_stylebox_override("panel", style)
	root.add_child(panel)
	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 20)
	panel.add_child(stack)
	var heading := Label.new()
	heading.text = "GETTING THE DEN READY..."
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 29)
	heading.add_theme_color_override("font_color", Color(1.0, 0.82, 0.24))
	stack.add_child(heading)
	var progress := ProgressBar.new()
	progress.custom_minimum_size = Vector2(470, 28)
	progress.min_value = 0
	progress.max_value = 100
	progress.value = 8
	stack.add_child(progress)
	var tip := Label.new()
	tip.text = "TIP: ROLLING CAN HELP YOU BREAK THROUGH ENEMIES."
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.add_theme_font_size_override("font_size", 15)
	tip.add_theme_color_override("font_color", Color(0.90, 0.94, 1.0))
	stack.add_child(tip)
	for step in range(1, 6):
		await get_tree().create_timer(0.12).timeout
		if is_instance_valid(progress):
			progress.value = step * 20
	_hud_layer.visible = true
	player.set_physics_process(true)
	if is_instance_valid(_loading_layer):
		_loading_layer.queue_free()
	if is_instance_valid(_start_layer):
		_start_layer.queue_free()
	_start_layer = null
	_loading_layer = null

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if _menu_active:
		if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			_start_adventure()
		return
	if event.keycode == KEY_ESCAPE or event.keycode == KEY_P:
		if _paused:
			_resume_game()
		else:
			_pause_game()


# ---------------------------------------------------------------- PAUSE MENU
# The pause UI is deliberately distinct from Candy Rush: warm wood, forest
# green, scarf-red accents, paw-shaped details and a quiet view of the bear's
# current world behind it.
func _pause_game() -> void:
	if _paused or _menu_active or _capture_mode or _smoke_mode or cleared:
		return
	_paused = true
	get_tree().paused = true
	_pause_layer = CanvasLayer.new()
	_pause_layer.layer = 30
	_pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_pause_layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.process_mode = Node.PROCESS_MODE_ALWAYS
	_pause_layer.add_child(root)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.025, 0.045, 0.035, 0.76)
	root.add_child(shade)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-300, -370)
	panel.size = Vector2(600, 740)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.12, 0.17, 0.12, 0.98)
	panel_style.border_color = Color(0.88, 0.67, 0.34)
	panel_style.set_border_width_all(5)
	panel_style.set_corner_radius_all(30)
	panel_style.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	panel_style.shadow_size = 20
	panel_style.set_content_margin_all(32)
	panel.add_theme_stylebox_override("panel", panel_style)
	root.add_child(panel)
	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 10)
	panel.add_child(stack)
	var eyebrow := Label.new()
	eyebrow.text = "TAKE A BREATHER, LITTLE BEAR"
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	eyebrow.add_theme_font_size_override("font_size", 18)
	eyebrow.add_theme_color_override("font_color", Color(0.88, 0.80, 0.62))
	stack.add_child(eyebrow)
	var title := Label.new()
	title.text = "ADVENTURE PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", Color(1.0, 0.78, 0.42))
	title.add_theme_color_override("font_outline_color", Color(0.18, 0.08, 0.04))
	title.add_theme_constant_override("outline_size", 7)
	stack.add_child(title)
	var stats := Label.new()
	stats.text = "COINS  %d     ★  %d/3     PUFFLES  %d/%d" % [coins, star_coins, puffles_found, _puffle_total]
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats.add_theme_font_size_override("font_size", 19)
	stats.add_theme_color_override("font_color", Color(0.96, 0.92, 0.82))
	stack.add_child(stats)
	var divider := ColorRect.new()
	divider.custom_minimum_size = Vector2(450, 3)
	divider.color = Color(0.70, 0.40, 0.20)
	stack.add_child(divider)
	var resume := _make_menu_button("RESUME ADVENTURE")
	resume.custom_minimum_size = Vector2(350, 64)
	resume.pressed.connect(_resume_game)
	stack.add_child(resume)
	var collection_row := HBoxContainer.new()
	collection_row.alignment = BoxContainer.ALIGNMENT_CENTER
	collection_row.add_theme_constant_override("separation", 10)
	stack.add_child(collection_row)
	var dex := _make_menu_button("BEARDEX & COLLECTION")
	dex.custom_minimum_size = Vector2(245, 50)
	dex.add_theme_font_size_override("font_size", 17)
	dex.pressed.connect(func():
		_resume_game()
		_toggle_dex())
	collection_row.add_child(dex)
	var worlds := _make_menu_button("WORLD MAP")
	worlds.custom_minimum_size = Vector2(245, 50)
	worlds.add_theme_font_size_override("font_size", 17)
	worlds.pressed.connect(func():
		_resume_game()
		_toggle_worlds())
	collection_row.add_child(worlds)

	var arcade_row := HBoxContainer.new()
	arcade_row.alignment = BoxContainer.ALIGNMENT_CENTER
	arcade_row.add_theme_constant_override("separation", 10)
	stack.add_child(arcade_row)
	var plinko := _make_menu_button("PLINKO ARCADE")
	plinko.custom_minimum_size = Vector2(245, 48)
	plinko.add_theme_font_size_override("font_size", 17)
	plinko.pressed.connect(_open_plinko)
	arcade_row.add_child(plinko)
	var lucky := _make_menu_button("DAILY LUCKY DROP")
	lucky.custom_minimum_size = Vector2(245, 48)
	lucky.add_theme_font_size_override("font_size", 17)
	lucky.pressed.connect(_open_lucky_drop)
	arcade_row.add_child(lucky)

	var den_row := HBoxContainer.new()
	den_row.alignment = BoxContainer.ALIGNMENT_CENTER
	den_row.add_theme_constant_override("separation", 10)
	stack.add_child(den_row)
	var hatchery := _make_menu_button("PUFFLE EGG HATCHERY")
	hatchery.custom_minimum_size = Vector2(245, 48)
	hatchery.add_theme_font_size_override("font_size", 16)
	hatchery.pressed.connect(_open_hatchery)
	den_row.add_child(hatchery)
	var settings := _make_menu_button("GAME SETTINGS")
	settings.custom_minimum_size = Vector2(245, 48)
	settings.add_theme_font_size_override("font_size", 17)
	settings.pressed.connect(_open_settings)
	den_row.add_child(settings)

	var care_row := HBoxContainer.new()
	care_row.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_child(care_row)
	var care := _make_menu_button("DEN & FAMILY CARE")
	care.custom_minimum_size = Vector2(350, 46)
	care.add_theme_font_size_override("font_size", 17)
	care.pressed.connect(_open_den_care)
	care_row.add_child(care)

	var actions_row := HBoxContainer.new()
	actions_row.alignment = BoxContainer.ALIGNMENT_CENTER
	actions_row.add_theme_constant_override("separation", 10)
	stack.add_child(actions_row)
	var restart := _make_menu_button("RESTART")
	restart.custom_minimum_size = Vector2(245, 48)
	restart.add_theme_font_size_override("font_size", 17)
	restart.pressed.connect(_restart_adventure)
	actions_row.add_child(restart)
	var title_button := _make_menu_button("SAVE & TITLE")
	title_button.custom_minimum_size = Vector2(155, 48)
	title_button.add_theme_font_size_override("font_size", 15)
	title_button.pressed.connect(_return_to_title)
	actions_row.add_child(title_button)
	var quit := _make_menu_button("QUIT GAME")
	quit.custom_minimum_size = Vector2(155, 48)
	quit.add_theme_font_size_override("font_size", 15)
	quit.pressed.connect(_show_quit_confirmation)
	actions_row.add_child(quit)
	var footer := Label.new()
	footer.text = "ESC / P  •  BACK TO THE ADVENTURE"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_font_size_override("font_size", 15)
	footer.add_theme_color_override("font_color", Color(0.82, 0.86, 0.76))
	stack.add_child(footer)


# ---------------------------------------------------------- MINI-GAME ARCADE
# These are native Godot activities, not embedded web/Android runtimes.
func _make_minigame_shell(title_text: String) -> VBoxContainer:
	if is_instance_valid(_minigame_layer):
		_minigame_layer.queue_free()
	_minigame_layer = CanvasLayer.new()
	_minigame_layer.layer = 40
	_minigame_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_minigame_layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.process_mode = Node.PROCESS_MODE_ALWAYS
	_minigame_layer.add_child(root)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.015, 0.025, 0.02, 0.88)
	root.add_child(shade)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-310, -300)
	panel.size = Vector2(620, 600)
	panel.add_theme_stylebox_override("panel", _panel_style())
	root.add_child(panel)
	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 12)
	panel.add_child(stack)
	var title := Label.new()
	title.text = title_text
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color(1.0, 0.82, 0.38))
	stack.add_child(title)
	return stack

func _close_minigame() -> void:
	if is_instance_valid(_minigame_layer):
		_minigame_layer.queue_free()
	_minigame_layer = null



func _open_hatchery() -> void:
	var stack := _make_minigame_shell("THE PUFFLE HATCHERY")
	var count := Label.new()
	count.text = "EGGS WAITING TO HATCH: %d" % eggs_collected
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count.add_theme_font_size_override("font_size", 22)
	count.add_theme_color_override("font_color", Color(0.96, 0.91, 0.78))
	stack.add_child(count)
	var egg := Label.new()
	egg.text = "🥚"
	egg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	egg.add_theme_font_size_override("font_size", 76)
	stack.add_child(egg)
	var result := Label.new()
	result.text = "Find mystery eggs in houses, caves and hidden corners. Bring them here to hatch a new companion."
	result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result.add_theme_font_size_override("font_size", 18)
	result.add_theme_color_override("font_color", Color(0.90, 0.94, 0.84))
	stack.add_child(result)
	var hatch := _make_menu_button("HATCH ONE EGG")
	hatch.custom_minimum_size = Vector2(280, 54)
	hatch.disabled = eggs_collected <= 0
	hatch.pressed.connect(func(): _hatch_puffle_egg(count, egg, result, hatch))
	stack.add_child(hatch)
	var close := _make_menu_button("BACK TO PAUSE MENU")
	close.custom_minimum_size = Vector2(270, 48)
	close.pressed.connect(_close_minigame)
	stack.add_child(close)

func _hatch_puffle_egg(count: Label, egg: Label, result: Label, hatch: Button) -> void:
	if eggs_collected <= 0 or hatch.disabled:
		return
	var candidates: Array = []
	for entry in companion_entries():
		if not _caught_ids.has(String(entry["id"])):
			var tier := String(entry.get("tier", ""))
			var weight := 1
			match tier:
				"Everyday friend": weight = 12
				"Sweet & silly": weight = 10
				"Treasure": weight = 7
				"Precious": weight = 4
				"Cosmic": weight = 3
				"Shiny card energy": weight = 2
				"Seasonal (winter events)": weight = 2
				"Ultra-rare showpiece": weight = 1
			for n in range(weight):
				candidates.append(entry)
	if candidates.is_empty():
		for entry in companion_entries():
			candidates.append(entry)
	if candidates.is_empty():
		result.text = "THE HATCHERY HAS NO COMPANION DATA TO HATCH YET."
		return
	eggs_collected -= 1
	hatch.disabled = true
	count.text = "EGGS WAITING TO HATCH: %d" % eggs_collected
	result.text = "A LITTLE COMPANION IS WAKING UP..."
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in range(8):
		egg.rotation = deg_to_rad(12.0 if i % 2 == 0 else -12.0)
		egg.scale = Vector2.ONE * (1.0 + (0.08 if i % 2 == 0 else 0.0))
		await get_tree().create_timer(0.14, true).timeout
	egg.rotation = 0.0
	egg.scale = Vector2.ONE
	var entry: Dictionary = candidates[rng.randi_range(0, candidates.size() - 1)]
	var dex_id := String(entry["id"])
	var duplicate := _caught_ids.has(dex_id)
	_companions.append({"dex": dex_id, "bond": 0, "mastered": false})
	_caught_ids[dex_id] = true
	_seen_ids[dex_id] = true
	caught_count = _caught_ids.size()
	_grant_xp(60, "Puffle egg hatched")
	_update_hud()
	_save_profile()
	result.text = "IT'S %s!\n%s finish · %s\n%s" % [
		String(entry.get("name", "A NEW PUFFLE")).to_upper(),
		String(entry.get("finish", "Classic")),
		String(entry.get("skill", "A new companion skill")),
		"A new individual joined your collection!" if duplicate else "A new Beardex discovery was recorded!"]
	_show_msg("A NEW COMPANION HATCHED!")
	if _dex_panel != null and _dex_panel.visible:
		_refresh_dex()
	hatch.disabled = eggs_collected <= 0



func _ensure_companion_care(individual: Dictionary) -> void:
	# Older saves are migrated lazily when the Den is opened.
	if not individual.has("care"):
		individual["care"] = {
			"hunger": 75,
			"energy": 75,
			"cleanliness": 75,
			"mood": 70,
			"growth": 0,
			"sick": false
		}

func _open_den_care() -> void:
	var stack := _make_minigame_shell("THE BEAR DEN — FAMILY CARE")
	var intro := Label.new()
	intro.text = "Look after each collected family member. Care is free; your saved companions keep their individual progress."
	intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.add_theme_color_override("font_color", Color(0.92, 0.95, 0.84))
	stack.add_child(intro)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(520, 390)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)
	if _companions.is_empty():
		var empty := Label.new()
		empty.text = "YOUR DEN IS QUIET FOR NOW. Find a hidden Puffle or hatch an egg to welcome your first family member!"
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		list.add_child(empty)
	else:
		for index in range(_companions.size()):
			var individual: Dictionary = _companions[index]
			_ensure_companion_care(individual)
			var entry := dex_entry(String(individual.get("dex", "")))
			var care_data: Dictionary = individual["care"]
			var card := PanelContainer.new()
			card.add_theme_stylebox_override("panel", _panel_style())
			list.add_child(card)
			var body := VBoxContainer.new()
			body.add_theme_constant_override("separation", 5)
			card.add_child(body)
			var name := Label.new()
			name.text = "%s  ·  %s" % [String(entry.get("name", "MYSTERY PUFFLE")), String(entry.get("family", "Family"))]
			name.add_theme_font_size_override("font_size", 19)
			name.add_theme_color_override("font_color", Color(1.0, 0.83, 0.42))
			body.add_child(name)
			var stats := Label.new()
			stats.name = "CareStats"
			stats.text = _companion_care_summary(care_data, int(individual.get("bond", 0)))
			stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			stats.add_theme_font_size_override("font_size", 14)
			body.add_child(stats)
			var actions := HBoxContainer.new()
			actions.add_theme_constant_override("separation", 6)
			body.add_child(actions)
			var feed := _make_menu_button("FEED")
			feed.custom_minimum_size = Vector2(82, 38)
			feed.add_theme_font_size_override("font_size", 12)
			feed.pressed.connect(func(): _care_for_companion(index, "feed", stats))
			actions.add_child(feed)
			var rest := _make_menu_button("REST")
			rest.custom_minimum_size = Vector2(82, 38)
			rest.add_theme_font_size_override("font_size", 12)
			rest.pressed.connect(func(): _care_for_companion(index, "rest", stats))
			actions.add_child(rest)
			var play := _make_menu_button("PLAY")
			play.custom_minimum_size = Vector2(82, 38)
			play.add_theme_font_size_override("font_size", 12)
			play.pressed.connect(func(): _care_for_companion(index, "play", stats))
			actions.add_child(play)
			var clean := _make_menu_button("CLEAN")
			clean.custom_minimum_size = Vector2(82, 38)
			clean.add_theme_font_size_override("font_size", 12)
			clean.pressed.connect(func(): _care_for_companion(index, "clean", stats))
			actions.add_child(clean)
			var treat := _make_menu_button("TREAT")
			treat.custom_minimum_size = Vector2(82, 38)
			treat.add_theme_font_size_override("font_size", 13)
			treat.pressed.connect(func(): _care_for_companion(index, "treat", stats))
			actions.add_child(treat)
	var close := _make_menu_button("BACK TO PAUSE MENU")
	close.custom_minimum_size = Vector2(270, 46)
	close.pressed.connect(_close_minigame)
	stack.add_child(close)

func _companion_care_summary(care_data: Dictionary, bond: int) -> String:
	var growth := int(care_data.get("growth", 0))
	var stage := "BABY" if growth < 25 else ("YOUNG" if growth < 60 else ("ADULT" if growth < 90 else "ELDER"))
	var health := "SICK — needs care" if bool(care_data.get("sick", false)) else "HEALTHY"
	return "%s  ·  %s\nHunger %d%%   Energy %d%%   Clean %d%%   Mood %d%%   Growth %d%%   Bond %d/%d" % [
		health, stage, int(care_data.get("hunger", 75)), int(care_data.get("energy", 75)),
		int(care_data.get("cleanliness", 75)), int(care_data.get("mood", 70)), growth, bond, BOND_MAX]

func _care_for_companion(index: int, action: String, stats: Label) -> void:
	if index < 0 or index >= _companions.size():
		return
	var individual: Dictionary = _companions[index]
	_ensure_companion_care(individual)
	var care_data: Dictionary = individual["care"]
	match action:
		"feed":
			care_data["hunger"] = mini(100, int(care_data.get("hunger", 75)) + 25)
			care_data["mood"] = mini(100, int(care_data.get("mood", 70)) + 5)
		"rest":
			care_data["energy"] = mini(100, int(care_data.get("energy", 75)) + 30)
		"play":
			care_data["hunger"] = maxi(0, int(care_data.get("hunger", 75)) - 10)
			care_data["energy"] = maxi(0, int(care_data.get("energy", 75)) - 12)
			care_data["mood"] = mini(100, int(care_data.get("mood", 70)) + 20)
			care_data["growth"] = mini(100, int(care_data.get("growth", 0)) + 3)
			individual["bond"] = mini(BOND_MAX, int(individual.get("bond", 0)) + 1)
		"clean":
			care_data["cleanliness"] = 100
			care_data["mood"] = mini(100, int(care_data.get("mood", 70)) + 5)
		"treat":
			care_data["sick"] = false
			care_data["hunger"] = mini(100, int(care_data.get("hunger", 75)) + 10)
			care_data["cleanliness"] = mini(100, int(care_data.get("cleanliness", 75)) + 10)
	if int(care_data.get("hunger", 75)) <= 5 or int(care_data.get("cleanliness", 75)) <= 5:
		care_data["sick"] = true
	_companions[index] = individual
	stats.text = _companion_care_summary(care_data, int(individual.get("bond", 0)))
	_save_profile()


func _open_settings() -> void:
	var stack := _make_minigame_shell("BEAR DEN SETTINGS")
	var heading := Label.new()
	heading.text = "MASTER AUDIO"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 22)
	heading.add_theme_color_override("font_color", Color(0.96, 0.91, 0.78))
	stack.add_child(heading)
	var bus := AudioServer.get_bus_index("Master")
	var volume := HSlider.new()
	volume.custom_minimum_size = Vector2(440, 42)
	volume.min_value = 0
	volume.max_value = 100
	volume.step = 1
	volume.value = db_to_linear(AudioServer.get_bus_volume_db(bus)) * 100.0 if bus >= 0 else 100.0
	volume.value_changed.connect(_set_master_volume)
	stack.add_child(volume)
	var hint := Label.new()
	hint.text = "Adjust the game's master sound level. Music and sound effects will follow this control as they are added."
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_color_override("font_color", Color(0.86, 0.88, 0.78))
	stack.add_child(hint)
	var close := _make_menu_button("BACK TO PAUSE MENU")
	close.custom_minimum_size = Vector2(270, 48)
	close.pressed.connect(_close_minigame)
	stack.add_child(close)

func _set_master_volume(value: float) -> void:
	var bus := AudioServer.get_bus_index("Master")
	if bus < 0:
		return
	AudioServer.set_bus_mute(bus, value <= 0.0)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(value / 100.0, 0.0001)))


func _open_plinko() -> void:
	var stack := _make_minigame_shell("BEAR DEN PLINKO")
	var instructions := Label.new()
	instructions.text = "DROP A PAW-COIN THROUGH THE PEGS. WHERE IT LANDS SETS YOUR PRIZE!"
	instructions.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	instructions.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	instructions.add_theme_color_override("font_color", Color(0.96, 0.91, 0.78))
	stack.add_child(instructions)
	var board := Control.new()
	board.custom_minimum_size = Vector2(440, 240)
	board.size = Vector2(440, 240)
	var board_style := Panel.new()
	board_style.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var board_bg := StyleBoxFlat.new()
	board_bg.bg_color = Color(0.08, 0.13, 0.10)
	board_bg.border_color = Color(0.76, 0.57, 0.31)
	board_bg.set_border_width_all(3)
	board_bg.set_corner_radius_all(12)
	board.add_theme_stylebox_override("panel", board_bg)
	board.add_child(board_style)
	for row in range(7):
		for col in range(5):
			var peg := Label.new()
			peg.text = "◆"
			peg.add_theme_font_size_override("font_size", 16)
			peg.add_theme_color_override("font_color", Color(0.93, 0.75, 0.43))
			peg.position = Vector2(42 + col * 76 + (row % 2) * 18, 8 + row * 35)
			board.add_child(peg)
	var ball := ColorRect.new()
	ball.color = Color(1.0, 0.35, 0.26)
	ball.size = Vector2(18, 18)
	ball.position = Vector2(211, 0)
	ball.visible = false
	board.add_child(ball)
	stack.add_child(board)
	var bins := Label.new()
	bins.text = "10 COINS     20 COINS     50 COINS     20 COINS     10 COINS"
	bins.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bins.add_theme_font_size_override("font_size", 16)
	bins.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
	stack.add_child(bins)
	var payout := Label.new()
	payout.text = "YOUR PRIZE WILL APPEAR HERE"
	payout.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	payout.add_theme_font_size_override("font_size", 18)
	payout.add_theme_color_override("font_color", Color(0.92, 0.96, 0.84))
	stack.add_child(payout)
	var drop := _make_menu_button("DROP PAW-COIN")
	drop.custom_minimum_size = Vector2(270, 50)
	drop.pressed.connect(func(): _drop_plinko_ball(ball, payout, drop))
	stack.add_child(drop)
	var close := _make_menu_button("BACK TO PAUSE MENU")
	close.custom_minimum_size = Vector2(270, 44)
	close.add_theme_font_size_override("font_size", 17)
	close.pressed.connect(_close_minigame)
	stack.add_child(close)

func _drop_plinko_ball(ball: ColorRect, payout: Label, drop: Button) -> void:
	if drop.disabled:
		return
	drop.disabled = true
	ball.visible = true
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var x := 211.0
	for row in range(7):
		x = clampf(x + rng.randf_range(-31.0, 31.0), 12.0, 410.0)
		ball.position = Vector2(x, 10.0 + row * 35.0)
		await get_tree().create_timer(0.09, true).timeout
	var bin := clampi(int(x / 88.0), 0, 4)
	var rewards := [10, 20, 50, 20, 10]
	var reward: int = rewards[bin]
	coins += reward
	_grant_xp(15, "Plinko played")
	_update_hud()
	_save_profile()
	payout.text = "PAW-COIN LANDED IN BIN %d — +%d COINS AND +15 XP!" % [bin + 1, reward]
	ball.visible = false
	drop.disabled = false

func _open_lucky_drop() -> void:
	var stack := _make_minigame_shell("DAILY LUCKY DROP")
	var today := Time.get_date_string_from_system()
	var status := Label.new()
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.add_theme_font_size_override("font_size", 19)
	status.add_theme_color_override("font_color", Color(0.96, 0.91, 0.78))
	if _daily_lucky_day == today:
		status.text = "YOU ALREADY OPENED TODAY'S DROP. COME BACK TOMORROW!"
	else:
		status.text = "PICK ONE OF THREE MYSTERY CAPSULES. ONE FREE PICK EACH DAY!"
	stack.add_child(status)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	stack.add_child(row)
	var choices: Array[Button] = []
	for i in range(3):
		var capsule := _make_menu_button(["SUN CAPSULE", "STAR CAPSULE", "MOON CAPSULE"][i])
		capsule.custom_minimum_size = Vector2(170, 110)
		capsule.add_theme_font_size_override("font_size", 18)
		capsule.disabled = _daily_lucky_day == today
		capsule.pressed.connect(_claim_lucky_drop.bind(i, status, choices))
		row.add_child(capsule)
		choices.append(capsule)
	var close := _make_menu_button("BACK TO PAUSE MENU")
	close.custom_minimum_size = Vector2(270, 48)
	close.pressed.connect(_close_minigame)
	stack.add_child(close)

func _claim_lucky_drop(choice: int, status: Label, choices: Array[Button]) -> void:
	var today := Time.get_date_string_from_system()
	if _daily_lucky_day == today:
		status.text = "TODAY'S DROP HAS ALREADY BEEN CLAIMED."
		return
	_daily_lucky_day = today
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var reward: int = [30, 45, 60, 90][rng.randi_range(0, 3)]
	coins += reward
	_grant_xp(40, "Daily Lucky Drop")
	_update_hud()
	_save_profile()
	for capsule in choices:
		capsule.disabled = true
	status.text = "CAPSULE %d CONTAINED %d COINS AND 40 XP! SEE YOU TOMORROW." % [choice + 1, reward]


func _resume_game() -> void:
	if not _paused:
		return
	_paused = false
	get_tree().paused = false
	if is_instance_valid(_pause_layer):
		_pause_layer.queue_free()
	_pause_layer = null

func _restart_adventure() -> void:
	_save_profile()
	get_tree().root.set_meta("start_directly", true)
	get_tree().paused = false
	_paused = false
	get_tree().reload_current_scene()

func _return_to_title() -> void:
	_save_profile()
	get_tree().root.remove_meta("start_directly")
	get_tree().paused = false
	_paused = false
	get_tree().reload_current_scene()

# ------------------------------------------------- Rollo features: trails,
# bear variants and Endless Roll. Everything is earned with coins found
# in play — no real money, no shop outside the game, no server.

func _apply_bear_style() -> void:
	if player == null:
		return
	player.call("apply_variant", BearStyleScript.variant_by_id(_equipped_variant))
	player.call("set_trail", BearStyleScript.trail_by_id(_equipped_trail))

func _start_endless() -> void:
	if not _menu_active:
		return
	_menu_active = false
	_start_layer.visible = false
	_hud_layer.visible = true
	_begin_endless_run()

func _begin_endless_run() -> void:
	_endless_active = true
	if _endless_end_layer != null:
		_endless_end_layer.visible = false
	_endless.call("begin", player)
	player.set_physics_process(true)
	player.set("input_enabled", true)
	player.set("auto_forward", true)
	player.set("endless_steer", true)
	player.set("roll_speed_scale", 1.0)
	player.call("set_rolling", true)
	_endless_label.visible = true
	_update_endless_label()

func _update_endless_label() -> void:
	if _endless_label != null and _endless != null:
		_endless_label.text = "ENDLESS  %d m    BEST  %d m    %s" % [int(float(_endless.get("distance"))), _endless_best, String(_endless.get("band_name"))]

func _on_endless_coin() -> void:
	coins += 1
	_update_hud()

func _on_endless_ended(distance: float) -> void:
	_endless_active = false
	player.set("auto_forward", false)
	player.set("endless_steer", false)
	player.set("roll_speed_scale", 1.0)
	player.call("set_rolling", false)
	player.velocity = Vector3.ZERO
	player.global_position = EndlessRollScript.SPAWN + Vector3(0, 0.2, 0)
	player.set_physics_process(false)
	_endless_label.visible = false
	if int(distance) > _endless_best:
		_endless_best = int(distance)
	_save_profile()
	_update_hud()
	_show_endless_end(distance)

func _show_endless_end(distance: float) -> void:
	if _endless_end_layer == null:
		_endless_end_layer = CanvasLayer.new()
		_endless_end_layer.layer = 30
		add_child(_endless_end_layer)
		var shade := ColorRect.new()
		shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		shade.color = Color(0.035, 0.055, 0.10, 0.72)
		_endless_end_layer.add_child(shade)
		var center := CenterContainer.new()
		center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_endless_end_layer.add_child(center)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 16)
		center.add_child(box)
		_endless_final_label = Label.new()
		_endless_final_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_endless_final_label.add_theme_font_size_override("font_size", 34)
		_endless_final_label.add_theme_color_override("font_color", Color(1, 1, 1))
		box.add_child(_endless_final_label)
		var again := _make_menu_button("ROLL AGAIN")
		again.custom_minimum_size = Vector2(270, 54)
		again.pressed.connect(_begin_endless_run)
		box.add_child(again)
		var title_btn := _make_menu_button("BACK TO TITLE")
		title_btn.custom_minimum_size = Vector2(270, 54)
		title_btn.pressed.connect(_return_to_title)
		box.add_child(title_btn)
	_endless_final_label.text = "ENDLESS ROLL\nYOU ROLLED %d m\nBEST  %d m" % [int(distance), _endless_best]
	_endless_end_layer.visible = true

func _show_style_panel() -> void:
	if _style_layer == null:
		_style_layer = CanvasLayer.new()
		_style_layer.layer = 30
		add_child(_style_layer)
		var shade := ColorRect.new()
		shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		shade.color = Color(0.035, 0.055, 0.10, 0.85)
		_style_layer.add_child(shade)
		var center := CenterContainer.new()
		center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_style_layer.add_child(center)
		var panel := PanelContainer.new()
		center.add_child(panel)
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(680, 560)
		panel.add_child(scroll)
		_style_box = VBoxContainer.new()
		_style_box.add_theme_constant_override("separation", 8)
		_style_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(_style_box)
	_refresh_style_panel()
	_style_layer.visible = true

func _style_header(text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 22)
	l.add_theme_color_override("font_color", Color(1.0, 0.80, 0.30))
	_style_box.add_child(l)

func _style_row(name_text: String, price: int, owned: bool, equipped: bool, action: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var l := Label.new()
	l.text = name_text
	l.custom_minimum_size = Vector2(430, 0)
	l.add_theme_font_size_override("font_size", 19)
	row.add_child(l)
	var b := Button.new()
	b.custom_minimum_size = Vector2(190, 40)
	b.add_theme_font_size_override("font_size", 17)
	if equipped:
		b.text = "ON"
		b.disabled = true
	elif owned:
		b.text = "EQUIP"
		b.pressed.connect(action)
	elif coins >= price:
		b.text = "BUY  %d COINS" % price
		b.pressed.connect(action)
	else:
		b.text = "NEED %d COINS" % price
		b.disabled = true
	row.add_child(b)
	_style_box.add_child(row)

func _refresh_style_panel() -> void:
	for c in _style_box.get_children():
		c.queue_free()
	var coins_label := Label.new()
	coins_label.text = "YOUR COINS: %d   —   everything here is earned by playing. Nothing costs real money." % coins
	coins_label.add_theme_font_size_override("font_size", 17)
	_style_box.add_child(coins_label)
	_style_header("GROUND TRAILS")
	for t in BearStyleScript.trails():
		var id := String(t["id"])
		_style_row(String(t["name"]), int(t["price"]), _owned_trails.has(id), _equipped_trail == id, _buy_or_equip_trail.bind(id))
	_style_header("BEAR LOOKS")
	for v in BearStyleScript.variants():
		var id := String(v["id"])
		_style_row(String(v["name"]), int(v["price"]), _owned_variants.has(id), _equipped_variant == id, _buy_or_equip_variant.bind(id))
	var close_btn := Button.new()
	close_btn.text = "CLOSE"
	close_btn.custom_minimum_size = Vector2(190, 44)
	close_btn.pressed.connect(func() -> void: _style_layer.visible = false)
	_style_box.add_child(close_btn)

func _buy_or_equip_trail(id: String) -> void:
	var def := BearStyleScript.trail_by_id(id)
	if not _owned_trails.has(id):
		var price := int(def["price"])
		if coins < price:
			return
		coins -= price
		_owned_trails.append(id)
	_equipped_trail = id
	_save_profile()
	_update_hud()
	_apply_bear_style()
	_refresh_style_panel()

func _buy_or_equip_variant(id: String) -> void:
	var def := BearStyleScript.variant_by_id(id)
	if not _owned_variants.has(id):
		var price := int(def["price"])
		if coins < price:
			return
		coins -= price
		_owned_variants.append(id)
	_equipped_variant = id
	_save_profile()
	_update_hud()
	_apply_bear_style()
	_refresh_style_panel()

func _show_quit_confirmation() -> void:
	var dialog := ConfirmationDialog.new()
	dialog.title = "LEAVE THE BEAR DEN?"
	dialog.dialog_text = "Your adventure progress will be saved before Super Bear Rush closes."
	dialog.ok_button_text = "SAVE & QUIT"
	dialog.cancel_button_text = "KEEP PLAYING"
	dialog.process_mode = Node.PROCESS_MODE_ALWAYS
	dialog.confirmed.connect(_quit_game)
	add_child(dialog)
	dialog.popup_centered(Vector2i(520, 220))
	dialog.close_requested.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	dialog.confirmed.connect(dialog.queue_free)

func _quit_game() -> void:
	_save_profile()
	get_tree().paused = false
	get_tree().quit()


func _on_pickup(kind: String) -> void:
	if kind == "coin" or kind == "stomp":
		var active_power := String(player.get("power"))
		var coin_multiplier := 3 if active_power == "berry_bonus" else (2 if active_power in ["double_coins", "double_score"] else 1)
		coins += coin_multiplier
		var xp_multiplier := 3 if active_power == "triple_sprinkle" else (2 if active_power == "double_score" else 1)
		_grant_xp(5 * xp_multiplier, "coin collected")
		_save_profile()
	elif kind.begins_with("star"):
		star_coins += 1
		_grant_xp(50, "star found")
		_save_profile()
	elif kind.begins_with("puffle"):
		puffles_found += 1
		_grant_xp(35, "hidden Puffle found")
		var power: String = {"puffle_red": "fire", "puffle_yellow": "honey", "puffle_crystal": "crystal"}.get(kind, "")
		if power != "":
			player.call("apply_power", power)
		_save_profile()
	_update_hud()
func _on_power_collected(item_kind: String) -> void:
	var imported := {
		"candy_magnet":"magnet", "candy_shield":"crystal", "candy_double_score":"double_score",
		"candy_double_coins":"double_coins", "candy_super_jump":"super_jump", "candy_sugar_rush":"sugar_rush",
		"candy_candy_rain":"candy_rain", "candy_peppermint_freeze":"peppermint_freeze",
		"candy_jawbreaker":"jawbreaker", "candy_caramel_glide":"caramel_glide",
		"candy_triple_sprinkle":"triple_sprinkle", "candy_cane_combo_lock":"cane_combo_lock",
		"candy_turbo_taffy":"turbo_taffy", "candy_candy_comet":"candy_comet",
		"candy_sugar_wings":"sugar_wings", "candy_berry_bonus":"berry_bonus",
		"candy_star_stomp":"star_stomp", "candy_marshmallow_float":"marshmallow_float",
		"candy_caramel_time":"caramel_time",
		"puffle_magnet":"magnet", "puffle_shield":"crystal", "puffle_boost":"boost",
		"puffle_glide":"glide", "puffle_spring":"spring", "puffle_berry":"berry",
		"puffle_freeze":"freeze", "puffle_dash":"dash", "puffle_radio":"radio",
		"puffle_collector":"collector", "puffle_rainbowDash":"rainbowDash",
		"puffle_crystalBooster":"crystalBooster", "puffle_giant":"giant",
		"puffle_doubleRewards":"doubleRewards", "puffle_tripleXp":"tripleXp",
		"puffle_rocket":"rocket", "puffle_warp":"warp", "puffle_luckyStar":"luckyStar",
		"puffle_infiniteJump":"infiniteJump", "puffle_invisible":"invisible", "puffle_megaCoin":"megaCoin",
		"berry":"big", "honey":"honey", "ember":"fire", "candy":"crystal"
	}
	var power := String(imported.get(item_kind, ""))
	if power != "":
		player.call("apply_power", power)

func _on_power_changed(text: String) -> void:
	_power_label.text = text
	_power_label.visible = text != ""

func _update_hud() -> void:
	_coin_label.text = "COINS  %d" % coins
	_star_label.text = "STAR COINS  %d/3" % star_coins
	_puffle_label.text = "PUFFLES  %d/%d" % [puffles_found, _puffle_total]
	if _caught_label != null:
		_caught_label.text = "CAUGHT  %d" % _caught_ids.size()
	if _egg_label != null:
		_egg_label.text = "EGGS  %d" % eggs_collected
	if _xp_label != null:
		_xp_label.text = "LEVEL %d  ·  XP %d/%d" % [player_level, experience_points, xp_to_next_level()]

func _on_flag() -> void:
	cleared = true
	_clear_label.visible = true
	_grant_xp(150, "stage cleared")
	_save_profile()
func companion_individuals(dex_id: String) -> Array:
	var out: Array = []
	for ind in _companions:
		if String(ind["dex"]) == dex_id:
			out.append(ind)
	return out

func _on_companion_extracted(dex_id: String, spot: String) -> void:
	_companions.append({"dex": dex_id, "bond": 0, "mastered": false})
	_caught_ids[dex_id] = true
	_seen_ids[dex_id] = true
	caught_count = _caught_ids.size()
	_caught_label.text = "CAUGHT  %d" % caught_count
	# hidden-puffle BONUS accounting: companions count toward the
	# same found/total, once per hiding spot — never required
	if not _extracted_spots.has(spot):
		_extracted_spots[spot] = true
		puffles_found += 1
		_update_hud()
	_grant_xp(40, "companion extracted")
	_save_profile()
	var e := dex_entry(dex_id)
	_show_msg("EXTRACTED %s (%s)! BEARDEX STAMPED" % [String(e.get("name", "COMPANION")).to_upper(), String(e.get("finish", "")).to_upper()])
	if _dex_panel != null and _dex_panel.visible:
		_refresh_dex()

func _on_companion_spooked(dex_id: String, spot: String) -> void:
	_show_msg("IT DOVE BACK INTO HIDING... (that spot is lost for this attempt)")

## Legacy in-level bond hook. Den keepsakes gain bond only when
## the player chooses PLAY in the Bear Den care menu.
func _grant_buddy_bond(_points: int) -> void:
	# Compatibility no-op: companion bond grows only through Den care.
	return
## THE PUFFLE GLITCH (§4): at the Glitch Nest, with a young + a
## fully-raised companion of the same type+finish, play the Static
## Duet — BOTH come out Mastered. Never takes a puffle away, never
## costs anything, each puffle Masters only once.
func play_static_duet() -> bool:
	if player.global_position.distance_to(course.call("nest_position")) > 3.6:
		_show_msg("THE GLITCH NEST IS IN A HIDDEN PLACE...")
		return false
	var by_dex := {}
	for ind in _companions:
		if not bool(ind["mastered"]):
			var dk := String(ind["dex"])
			if not by_dex.has(dk):
				by_dex[dk] = []
			(by_dex[dk] as Array).append(ind)
	for dex_id in by_dex:
		var young: Dictionary = {}
		var raised: Dictionary = {}
		for ind in by_dex[dex_id]:
			if int(ind["bond"]) >= BOND_MAX and raised.is_empty():
				raised = ind
			elif int(ind["bond"]) <= BOND_YOUNG and young.is_empty():
				young = ind
		if not young.is_empty() and not raised.is_empty():
			young["mastered"] = true
			raised["mastered"] = true
			_mastered_ids[dex_id] = true
			course.call("duet_fx")
			_show_msg("STATIC DUET! BOTH %s ARE MASTERED IN THE DEN!" % String(dex_entry(dex_id).get("name", "COMPANIONS")).to_upper())
			if _dex_panel != null and _dex_panel.visible:
				_refresh_dex()
			return true
	# nobody ready: the Nest's friendly hint, never an error
	for dex_id in by_dex:
		_show_msg("%s IS HUMMING... A YOUNG %s AND A RAISED %s CAN DUET HERE" % [
			String(dex_entry(dex_id).get("name", "A PUFFLE")).to_upper(),
			String(dex_entry(dex_id).get("name", "ONE")).to_upper(),
			String(dex_entry(dex_id).get("name", "ONE")).to_upper()])
		return false
	_show_msg("THE NEST IS QUIET — EXTRACT A WILD COMPANION FIRST")
	return false


# ------------------------------------------------------------ PROFILE / XP
func xp_to_next_level() -> int:
	return 100 + maxi(0, player_level - 1) * 50

func _grant_xp(amount: int, reason: String) -> void:
	if amount <= 0:
		return
	experience_points += amount
	var levels_gained := 0
	while experience_points >= xp_to_next_level():
		experience_points -= xp_to_next_level()
		player_level += 1
		coins += 25 # level-up celebration bonus
		levels_gained += 1
	_update_hud()
	if levels_gained > 0:
		_show_msg("LEVEL UP!  LEVEL %d  ·  %s" % [player_level, reason.to_upper()])
	_save_profile()

func _load_profile() -> void:
	if not FileAccess.file_exists(PROFILE_SAVE_PATH):
		return
	var file := FileAccess.open(PROFILE_SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary or int(parsed.get("schema_version", 0)) > 1:
		return
	var data: Dictionary = parsed
	experience_points = maxi(0, int(data.get("experience_points", 0)))
	player_level = maxi(1, int(data.get("player_level", 1)))
	_travels = maxi(0, int(data.get("portal_travels", 0)))
	_cosmos_world_id = posmod(int(data.get("cosmos_world_id", 1)) - 1, ArmyverseCosmosScript.WORLD_COUNT) + 1
	coins = maxi(0, int(data.get("coins", 0)))
	star_coins = maxi(0, int(data.get("star_coins", 0)))
	eggs_collected = maxi(0, int(data.get("eggs_collected", 0)))
	puffles_found = maxi(0, int(data.get("puffles_found", 0)))
	for id in data.get("seen_ids", []):
		_seen_ids[String(id)] = true
	for id in data.get("caught_ids", []):
		_caught_ids[String(id)] = true
	for id in data.get("mastered_ids", []):
		_mastered_ids[String(id)] = true
	for spot in data.get("extracted_spots", []):
		_extracted_spots[String(spot)] = true
	_daily_lucky_day = String(data.get("daily_lucky_day", ""))
	var saved_companions = data.get("companions", [])
	if saved_companions is Array:
		_companions = saved_companions.duplicate(true)
	for id in data.get("owned_trails", []):
		if not _owned_trails.has(String(id)):
			_owned_trails.append(String(id))
	_equipped_trail = String(data.get("equipped_trail", _equipped_trail))
	if not _owned_trails.has(_equipped_trail):
		_equipped_trail = "meadow"
	for id in data.get("owned_variants", []):
		if not _owned_variants.has(String(id)):
			_owned_variants.append(String(id))
	_equipped_variant = String(data.get("equipped_variant", _equipped_variant))
	if not _owned_variants.has(_equipped_variant):
		_equipped_variant = "classic"
	_endless_best = maxi(0, int(data.get("endless_best", 0)))
	caught_count = _caught_ids.size()

func _save_profile() -> void:
	var data := {
		"schema_version": 1,
		"player_level": player_level,
		"experience_points": experience_points,
		"coins": coins,
		"star_coins": star_coins,
		"eggs_collected": eggs_collected,
		"puffles_found": puffles_found,
		"seen_ids": _seen_ids.keys(),
		"caught_ids": _caught_ids.keys(),
		"companions": _companions,
		"mastered_ids": _mastered_ids.keys(),
		"extracted_spots": _extracted_spots.keys(),
		"daily_lucky_day": _daily_lucky_day,
		"portal_travels": _travels,
		"cosmos_world_id": _cosmos_world_id,
		"owned_trails": _owned_trails,
		"equipped_trail": _equipped_trail,
		"owned_variants": _owned_variants,
		"equipped_variant": _equipped_variant,
		"endless_best": _endless_best
	}
	var file := FileAccess.open(PROFILE_SAVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(data))
		file.close()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save_profile()


# ------------------------------------------------------------------ ROUND 9 handlers
func _on_health_changed(h: int, m: int) -> void:
	if _hearts_label != null:
		_hearts_label.text = "HEALTH  %d/%d" % [h, m]

func _on_health_depleted() -> void:
	# no fail state in the proof: the bear pops back to the last
	# checkpoint with full hearts
	player.global_position = _respawn
	player.velocity = Vector3.ZERO
	player.call("reset_health")
	_show_msg("OUCH! BACK TO THE CHECKPOINT")

func _on_item_collected(kind: String) -> void:
	match kind:
		"honey_pot":
			player.call("heal", 2)
			_show_msg("HONEY POT!  +2 HEARTS")
		"berry_bunch":
			player.call("heal", 1)
			_show_msg("BERRY BUNCH!  +1 HEART")
		"heart_jar":
			player.call("apply_heart_jar")
			_show_msg("HEART JAR!  MAX HEALTH UP")
		"honey_treat":
			player.call("apply_speed_boost", 6.0)
			_show_msg("HONEY STAR TREAT!  SPEED UP")
		"crystal_candy":
			player.call("apply_power", "crystal")
			_show_msg("CRYSTAL CANDY!  SHIELD RESTORED")
		"puffle_egg":
			eggs_collected += 1
			_grant_xp(20, "mystery Puffle egg found")
			_show_msg("MYSTERY PUFFLE EGG FOUND! VISIT THE HATCHERY")

func _on_puffle_caught(type_id: String) -> void:
	if _caught_ids.has(type_id):
		return
	_caught_ids[type_id] = true
	_seen_ids[type_id] = true
	caught_count = _caught_ids.size()
	_caught_label.text = "CAUGHT  %d" % caught_count
	_grant_xp(35, "Puffle caught")
	_save_profile()
	_show_msg("CAUGHT %s!" % String(dex_entry(type_id).get("name", "A PUFFLE")).to_upper())
	if _dex_panel != null and _dex_panel.visible:
		_refresh_dex()

func _on_boss_health(hp: int, max_hp: int) -> void:
	_boss_holder.visible = true
	_boss_fg.size.x = 396.0 * float(hp) / float(maxi(1, max_hp))

func _on_boss_defeated() -> void:
	_boss_holder.visible = false
	_grant_xp(100, "boss defeated")
	_show_msg("BOSS DOWN! THE WAY TO THE FLAG IS OPEN — AND THE PORTAL GLOWS")

func _cosmos_bloodline_id_for_world(world_id: int) -> int:
	# Each generated world owns a block of 100 bloodlines. Select the
	# first stable species in that block so the registry's world_id and
	# galaxy_id always match the portal destination.
	var normalized_world := posmod(maxi(world_id, 1) - 1, ArmyverseCosmosScript.WORLD_COUNT) + 1
	return (normalized_world - 1) * 100 + 1

func _register_cosmos_bloodline(bloodline_id: int) -> void:
	var bloodline := ArmyverseCosmosScript.bloodline(bloodline_id)
	var galaxy := ArmyverseCosmosScript.galaxy(int(bloodline["galaxy_id"]))
	var family_key := "cosmos_%07d" % int(bloodline["family_id"])
	if not _dex_family_by_key.has(family_key):
		var cosmos_family := {"key": family_key, "name": "Cosmos Family %07d" % int(bloodline["family_id"]), "domain": String(galaxy["name"]), "element": String(bloodline["element"])}
		_dex_families.append(cosmos_family)
		_dex_family_by_key[family_key] = cosmos_family
	var dex_id := "spritehollow_%04d" % bloodline_id
	if not _dex_by_id.has(dex_id):
		var entry := {"id": dex_id, "name": String(bloodline["name"]), "family": family_key, "rarity": String(bloodline["rarity"]), "domain": String(galaxy["name"]), "model": String(bloodline["model_id"]), "element": String(bloodline["element"]), "bloodline_id": bloodline_id, "companion": true}
		_dex_entries.append(entry)
		_dex_by_id[dex_id] = entry

func _on_dish_power_collected(dish_name: String) -> void:
	_show_msg("DISH POWER-UP: " + dish_name.to_upper())

func _on_portal_traveled(galaxy_id: int, world_id: int, dish_id: int) -> void:
	_travels += 1
	# The course emits the destination before advancing its own ID.
	# Persist the NEXT destination so a restart continues after this portal.
	_cosmos_world_id = posmod(world_id, ArmyverseCosmosScript.WORLD_COUNT) + 1
	var galaxy := ArmyverseCosmosScript.galaxy(galaxy_id)
	var world := ArmyverseCosmosScript.world(world_id)
	var dish := ArmyverseCosmosScript.dish(dish_id)
	var climate_key := "normal"
	match String(world["element"]):
		"star": climate_key = "fairy"
		"moon": climate_key = "dark"
		"crystal": climate_key = "rock"
		"void": climate_key = "ghost"
		"frost": climate_key = "ice"
		"ember": climate_key = "fire"
		"tide": climate_key = "water"
		"grove": climate_key = "grass"
		"storm": climate_key = "electric"
		"prism": climate_key = "psychic"
	set_overworld_biome(climate_key)
	var bloodline_id := _cosmos_bloodline_id_for_world(world_id)
	_register_cosmos_bloodline(bloodline_id)
	if course != null and course.has_method("spawn_cosmos_bloodline"):
		course.call("spawn_cosmos_bloodline", bloodline_id, Vector3(4.5, 0.35, -18.0))
	if course != null and course.has_method("spawn_cosmos_dish_powerup"):
		course.call("spawn_cosmos_dish_powerup", dish_id, Vector3(-4.0, 1.0, -18.0))
	# The proof's stand-in for the full world hop: a named arrival
	# moment for the NEXT SpriteHollow world, then the bear is
	# returned to the course start.
	var label := _arrival_panel.get_meta("label") as Label
	var fams: Array = []
	for f in _dex_families:
		if String(f["domain"]) == _next_world:
			fams.append(String(f["name"]))
	label.text = "ARMYVERSE PORTAL ARRIVAL\n\n%s · %s\nWorld %d of 10,000 · Galaxy %d of 100\n\nDish power-up discovered: %s\n\nA new Puffle bloodline is roaming nearby: #%07d." % [String(galaxy["name"]), String(world["name"]), world_id, galaxy_id, String(dish["name"]), bloodline_id]
	_arrival_panel.visible = true
	_arrival_until = Time.get_ticks_msec() / 1000.0 + 6.0
	player.global_position = Vector3(0, 0.2, 3.2)
	player.velocity = Vector3.ZERO
	_save_profile()

# ------------------------------------------------------------------ ROUND 9 panels
func _panel_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.13, 0.09, 0.06, 0.94)
	sb.border_color = Color(1.0, 0.72, 0.25)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(14)
	return sb

func _build_arrival_panel(layer: CanvasLayer) -> void:
	_arrival_panel = PanelContainer.new()
	_arrival_panel.position = Vector2(340, 180)
	_arrival_panel.custom_minimum_size = Vector2(600, 0)
	_arrival_panel.add_theme_stylebox_override("panel", _panel_style())
	_arrival_panel.visible = false
	var label := Label.new()
	label.add_theme_font_size_override("font_size", 24)
	label.add_theme_color_override("font_color", Color(1, 0.95, 0.85))
	_arrival_panel.add_child(label)
	_arrival_panel.set_meta("label", label)
	layer.add_child(_arrival_panel)

func _build_worlds_panel(layer: CanvasLayer) -> void:
	_worlds_panel = PanelContainer.new()
	_worlds_panel.position = Vector2(390, 90)
	_worlds_panel.custom_minimum_size = Vector2(500, 0)
	_worlds_panel.add_theme_stylebox_override("panel", _panel_style())
	_worlds_panel.visible = false
	var v := VBoxContainer.new()
	_worlds_panel.add_child(v)
	var title := Label.new()
	title.text = "THE WORLDS OF SPRITEHOLLOW"
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	v.add_child(title)
	var lines: Array = []
	for galaxy_id in range(1, ArmyverseCosmosScript.GALAXY_COUNT + 1):
		var galaxy := ArmyverseCosmosScript.galaxy(galaxy_id)
		lines.append("• %s — Worlds %d–%d · 100 playable stages" % [String(galaxy["name"]), int(galaxy["world_start"]), int(galaxy["world_end"])])
	for w in _world_names:
		var wn := String(w)
		if wn == _course_world:
			lines.append("• %s — YOU ARE HERE" % wn)
		elif wn == _next_world:
			lines.append("• %s — through the portal" % wn)
		else:
			lines.append("• %s — coming in the full game" % wn)
	var body := Label.new()
	body.text = "\n".join(lines)
	body.add_theme_font_size_override("font_size", 20)
	body.add_theme_color_override("font_color", Color(1, 0.95, 0.85))
	v.add_child(body)
	layer.add_child(_worlds_panel)

func _build_dex_panel(layer: CanvasLayer) -> void:
	_dex_panel = PanelContainer.new()
	_dex_panel.position = Vector2(70, 55)
	_dex_panel.size = Vector2(1140, 610)
	_dex_panel.add_theme_stylebox_override("panel", _panel_style())
	_dex_panel.visible = false
	var v := VBoxContainer.new()
	_dex_panel.add_child(v)
	_dex_header = Label.new()
	_dex_header.add_theme_font_size_override("font_size", 30)
	_dex_header.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	v.add_child(_dex_header)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)
	var fam_scroll := ScrollContainer.new()
	fam_scroll.custom_minimum_size = Vector2(300, 520)
	_dex_fam_box = VBoxContainer.new()
	_dex_fam_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fam_scroll.add_child(_dex_fam_box)
	h.add_child(fam_scroll)
	var entry_scroll := ScrollContainer.new()
	entry_scroll.custom_minimum_size = Vector2(790, 520)
	entry_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dex_entry_box = VBoxContainer.new()
	_dex_entry_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	entry_scroll.add_child(_dex_entry_box)
	h.add_child(entry_scroll)
	layer.add_child(_dex_panel)

func _toggle_dex() -> void:
	_dex_panel.visible = not _dex_panel.visible
	if _dex_panel.visible:
		_worlds_panel.visible = false
		_refresh_dex()

func _toggle_worlds() -> void:
	_worlds_panel.visible = not _worlds_panel.visible
	if _worlds_panel.visible:
		_dex_panel.visible = false

func _refresh_dex() -> void:
	_dex_header.text = "BEARDEX — Caught %d of %d · Seen %d · Roaming in %s: %d" % [
		_caught_ids.size(), _dex_entries.size(), _seen_ids.size(), _course_world,
		int(course.call("roaming_types").size()) if course != null else 0]
	for c in _dex_fam_box.get_children():
		c.queue_free()
	for f in _dex_families:
		var b := Button.new()
		b.text = "%s  (%s)" % [String(f["name"]), String(f["domain"])]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 19)
		var key := String(f["key"])
		b.pressed.connect(func() -> void:
			_dex_family = key
			_refresh_dex())
		_dex_fam_box.add_child(b)
	if _dex_family == "" and not _dex_families.is_empty():
		_dex_family = String(_dex_families[0]["key"])
	for c in _dex_entry_box.get_children():
		c.queue_free()
	for e in _dex_entries:
		if String(e["family"]) != _dex_family:
			continue
		_dex_entry_box.add_child(_dex_entry_row(e))

func _dex_entry_row(e: Dictionary) -> Control:
	var id := String(e["id"])
	var status := dex_status(id)
	var box := VBoxContainer.new()
	var top := HBoxContainer.new()
	box.add_child(top)
	var portrait := PortraitScript.new()
	portrait.custom_minimum_size = Vector2(64, 64)
	var body_col := Color.html(String(e["body"])) if String(e["body"]) != "" else Color(0.6, 0.6, 0.6)
	var tuft_col := Color.html(String(e["accent"])) if String(e["accent"]) != "" else body_col
	portrait.call("set_portrait", body_col, tuft_col, status != "")
	top.add_child(portrait)
	var names := VBoxContainer.new()
	top.add_child(names)
	var name_label := Label.new()
	name_label.text = String(e["name"]) if status != "" else "???"
	name_label.add_theme_font_size_override("font_size", 24)
	name_label.add_theme_color_override("font_color", Color(1, 0.95, 0.85))
	names.add_child(name_label)
	var status_label := Label.new()
	var fam: Dictionary = _dex_family_by_key.get(String(e["family"]), {})
	if is_companion(id):
		if _mastered_ids.has(id):
			status_label.text = "MASTERED ★ — Beardex collection milestone"
		elif status == "caught":
			var bonds: Array = []
			for ind in companion_individuals(id):
				bonds.append("Mastered" if bool(ind["mastered"]) else ("raised" if int(ind["bond"]) >= BOND_MAX else ("young, bond %d/%d" % [int(ind["bond"]), BOND_MAX])))
			status_label.text = "EXTRACTED — Beardex stamped (%s) · %s" % [String(e.get("finish", "")), ", ".join(bonds)]
		elif status == "seen":
			status_label.text = "SEEN — coax it gently to extract it"
		else:
			status_label.text = "NOT SEEN YET"
	else:
		status_label.text = "CAUGHT — a pet in the Den" if status == "caught" else ("SEEN" if status == "seen" else "NOT SEEN YET")
	status_label.add_theme_font_size_override("font_size", 19)
	status_label.add_theme_color_override("font_color", Color(1.0, 0.72, 0.25))
	names.add_child(status_label)
	var tier_label := Label.new()
	tier_label.text = "%s · %s" % [String(fam.get("name", "")), String(e["tier"])]
	tier_label.add_theme_font_size_override("font_size", 17)
	tier_label.add_theme_color_override("font_color", Color(0.85, 0.8, 0.7))
	names.add_child(tier_label)
	var fact := Label.new()
	fact.text = String(e["blurb"]) if status != "" else "Not seen yet. Get close to one in its world to fill in this page."
	fact.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fact.add_theme_font_size_override("font_size", 18)
	fact.add_theme_color_override("font_color", Color(0.95, 0.92, 0.85))
	box.add_child(fact)
	var hab := Label.new()
	hab.text = dex_habitat_line(id)
	hab.add_theme_font_size_override("font_size", 18)
	hab.add_theme_color_override("font_color", Color(0.6, 0.85, 1.0))
	box.add_child(hab)
	var roaming := ROAM_SPOTS.has(id)
	var skill_label := Label.new()
	if is_companion(id):
		skill_label.text = "Collection affinity: %s" % String(e["skill"])
	elif roaming:
		var key := ""
		for r in course.call("roaming_types"):
			if String(r["id"]) == id:
				key = String(r["skill"])
		skill_label.text = "Skill (from its SpriteHollow nature): %s — %s" % [String(e["skill"]), String(SKILL_EFFECTS.get(key, ""))]
	else:
		skill_label.text = "Skill (from its SpriteHollow nature): %s" % String(e["skill"])
	skill_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	skill_label.add_theme_font_size_override("font_size", 18)
	skill_label.add_theme_color_override("font_color", Color(0.95, 0.75, 0.45))
	box.add_child(skill_label)
	if status == "caught" and (roaming or is_companion(id)):
		var keepsake_note := Label.new()
		keepsake_note.text = "COLLECTED — BEAR DEN KEEPSAKE (NO LEVEL FOLLOWER)"
		keepsake_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(keepsake_note)
	var sep := HSeparator.new()
	box.add_child(sep)
	return box
	player.set("celebrating", true)
	course.call("lower_flag")

func _physics_process(_delta: float) -> void:
	if _paused or _capture_mode or _smoke_mode:
		return
	# checkpoints
	for cp in _checkpoints:
		if player.global_position.z < float(cp[0]):
			_respawn = cp[1]
	# fell off the course?
	if player.global_position.y < -6.0:
		player.global_position = _respawn
		player.velocity = Vector3.ZERO

func _process(delta: float) -> void:
	if _paused or _capture_mode or _smoke_mode:
		return
	if Input.is_action_just_pressed("beardex"):
		_toggle_dex()
	if Input.is_action_just_pressed("worldmap"):
		_toggle_worlds()
	if Input.is_action_just_pressed("interact") and course != null and player.global_position.distance_to(course.call("nest_position")) <= 3.6:
		play_static_duet()
	_update_seen()
	_sync_course_habitat()
	if _endless_active and _endless != null:
		player.set("roll_speed_scale", EndlessRollScript.speed_scale_for_distance(float(_endless.get("distance"))))
		_update_endless_label()
	var now := Time.get_ticks_msec() / 1000.0
	if _msg_label.visible and now > _msg_until:
		_msg_label.visible = false
	if _arrival_panel.visible and now > _arrival_until:
		_arrival_panel.visible = false
	_snap_camera(delta)

func _snap_camera(delta: float) -> void:
	var p := player.global_position
	# Inside the castle keep the camera close and low so the roof stays out
	# of the shot and the walls don't clip through the view.
	# ROUND 9: interior_at() covers every enterable interior now
	# (houses, fortress keep, castle); those buildings' roofs hide
	# while the bear is inside (the course handles that)
	var inside := course != null and course.has_method("interior_at") and String(course.call("interior_at", p)) != ""
	var in_cave := course != null and course.has_method("is_inside_cave") and bool(course.call("is_inside_cave", p))
	var target: Vector3
	var look: Vector3
	if inside:
		target = Vector3(p.x - 1.6, p.y + 2.6, p.z + 5.4)
		look = p + Vector3(0.4, 0.9, -1.8)
	elif in_cave:
		# in the hill tunnel: stay in the corridor, close behind the bear,
		# so the hill never swallows the view
		target = Vector3(p.x, p.y + 1.55, p.z + 4.4)
		look = p + Vector3(0, 0.75, -2.6)
	else:
		target = Vector3(p.x * 0.72, p.y + 5.6, p.z + 9.6)
		look = p + Vector3(0, 1.0, -3.2)
	if delta >= 1.0:
		camera.global_position = target
	else:
		camera.global_position = camera.global_position.lerp(target, 1.0 - pow(0.0015, delta))
	camera.look_at(look, Vector3.UP)

# --------------------------------------------------------------------- smoke
func _run_smoke() -> void:
	await get_tree().create_timer(0.6).timeout
	var cosmos_mapping_ok := true
	for sample_world_id in [1, 2, 10, 100, 101, 1000, ArmyverseCosmosScript.WORLD_COUNT]:
		var sample_bloodline_id := _cosmos_bloodline_id_for_world(sample_world_id)
		var sample_bloodline := ArmyverseCosmosScript.bloodline(sample_bloodline_id)
		if int(sample_bloodline["world_id"]) != sample_world_id:
			cosmos_mapping_ok = false
	print("SMOKE cosmos_bloodline_world_mapping=", cosmos_mapping_ok)
	assert(cosmos_mapping_ok, "Portal bloodline must belong to the destination world")
	var start_z := player.global_position.z
	print("SMOKE pickups=", get_tree().get_nodes_in_group("pickup").size(),
		" enemies=", get_tree().get_nodes_in_group("enemy").size(),
		" on_floor=", player.is_on_floor(), " pos=", player.global_position)
	player.set("auto_forward", true)
	for i in range(200):
		await get_tree().physics_frame
	player.set("auto_forward", false)
	print("SMOKE ran from z=", start_z, " to z=", player.global_position.z,
		" pos=", player.global_position, " on_floor=", player.is_on_floor())
	# Every SpriteHollow habitat must resolve to a roster-backed Puffle.
	var habitat_registry_ok := true
	for habitat_key in ["normal", "fire", "water", "electric", "grass", "ice", "fighting", "poison", "ground", "flying", "psychic", "bug", "rock", "ghost", "dragon", "dark", "steel", "fairy"]:
		var habitat_pick: Dictionary = roll_habitat_encounter(habitat_key)
		if habitat_pick.is_empty():
			habitat_registry_ok = false
		print("SMOKE habitat_", habitat_key, "_encounter=", habitat_pick.get("id", "MISSING"))
	print("SMOKE habitat_registry_all_biomes=", habitat_registry_ok)
	# Validate the unified 300-family Candy Rush / Puffle Rush model registry.
	var model_factory = PuffleModelFactoryScript.new()
	var model_report: Dictionary = model_factory.validate_model_library()
	print("SMOKE puffle_model_library_ok=", model_report.get("ok", false),
		" families=", model_report.get("families", 0),
		" unique_models=", model_report.get("models", 0),
		" missing=", model_report.get("missing", []))
	var model_samples_ok := true
	for sample_id in [1, 30, 301, 4500, 9000]:
		var sample_model: Node3D = model_factory.build_for_species(sample_id, -1, "legendary")
		if sample_model == null:
			model_samples_ok = false
		else:
			sample_model.free()
	print("SMOKE puffle_species_model_samples=", model_samples_ok)
	# jump check
	var y0 := player.global_position.y
	player.velocity.y = 9.8
	var rose := false
	for i in range(40):
		await get_tree().physics_frame
		if player.global_position.y > y0 + 1.0:
			rose = true
	print("SMOKE jump_rose=", rose)
	# power blocks: bonk each one; the block TOSSES the item out of its
	# mouth toward the bear — chase it down and confirm the state change
	await _smoke_power("berry", Vector3(2.6, 0.05, -8), "big")
	await _smoke_power("honey", Vector3(-3.4, 0.05, -62), "honey")
	await _smoke_power("ember", Vector3(3.6, 0.05, -66.5), "fire")
	await _smoke_power("candy", Vector3(-3.4, 3.65, -88), "crystal")
	# Imported source-game power IDs must all resolve to a non-empty bear power.
	var imported_ids := [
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
	var imported_power_mapping_ok := true
	for imported_id in imported_ids:
		_on_power_collected(imported_id)
		if String(player.get("power")) == "" or String(player.call("power_display")) == "":
			imported_power_mapping_ok = false
	print("SMOKE imported_power_mapping=", imported_power_mapping_ok,
		" source_power_ids=", imported_ids.size(),
		" course_power_pickups=", get_tree().get_nodes_in_group("power_item").size())
	player.call("clear_power")
	# castle check: stand outside, then inside, then back out
	player.global_position = Vector3(4.0, 0.25, -64)
	player.velocity = Vector3.ZERO
	for i in range(20):
		await get_tree().physics_frame
	var castle_out: bool = course.call("is_inside_castle", player.global_position)
	player.global_position = Vector3(10.5, 0.25, -64)
	player.velocity = Vector3.ZERO
	for i in range(20):
		await get_tree().physics_frame
	print("SMOKE castle_outside=", castle_out, " inside=", course.call("is_inside_castle", player.global_position),
		" on_floor_inside=", player.is_on_floor())
	player.global_position = Vector3(4.0, 0.25, -64)
	player.velocity = Vector3.ZERO
	for i in range(20):
		await get_tree().physics_frame
	print("SMOKE castle_back_outside=", course.call("is_inside_castle", player.global_position))
	# roll check: curl up, roll forward, bowl an enemy, stay unharmed, uncurl
	var foes := get_tree().get_nodes_in_group("enemy")
	var foe := foes[0] as Node3D
	player.global_position = Vector3(foe.global_position.x, 0.25, foe.global_position.z + 3.2)
	player.velocity = Vector3.ZERO
	for i in range(15):
		await get_tree().physics_frame
	var foes_before := get_tree().get_nodes_in_group("enemy").size()
	var coins_pre_roll := coins
	player.call("set_rolling", true)
	player.set("auto_forward", true)
	for i in range(110):
		await get_tree().physics_frame
		if is_instance_valid(foe):
			# keep the bear in the patrolling enemy's lane so contact is certain
			player.global_position.x = foe.global_position.x
		if get_tree().get_nodes_in_group("enemy").size() < foes_before:
			break
	player.set("auto_forward", false)
	print("SMOKE roll_enemy_hit=", get_tree().get_nodes_in_group("enemy").size() < foes_before,
		" coins_gained=", coins - coins_pre_roll,
		" bear_knockback=", (player.get("knockback") as Vector3).length(),
		" bear_power=", String(player.get("power")))
	player.call("set_rolling", false)
	for i in range(10):
		await get_tree().physics_frame
	print("SMOKE roll_uncurled=", not bool(player.get("rolling")))
	# swim check: into the pool -> swimming, back on the plaza -> not
	player.global_position = Vector3(-7.0, -0.7, -4.0)
	player.velocity = Vector3.ZERO
	for i in range(45):
		await get_tree().physics_frame
	print("SMOKE swim_in_pool=", player.get("swimming"))
	player.global_position = Vector3(0, 0.3, 0)
	player.velocity = Vector3.ZERO
	for i in range(25):
		await get_tree().physics_frame
	print("SMOKE swim_out_of_pool=", player.get("swimming"))
	# lake swim check (round 6): the east meadow's lake is a registered
	# swim zone too — dropped in mid-lake (under its bridge), paddling
	player.global_position = Vector3(44, -0.7, -64)
	player.velocity = Vector3.ZERO
	for i in range(45):
		await get_tree().physics_frame
	print("SMOKE swim_in_lake=", player.get("swimming"))
	# hill climb: step -> tier-1 top -> tier-2 slab -> summit, standing
	# on each (the hill west of the enemy flats is real walkable terrain)
	var hill_ok := true
	for spot in [Vector3(-13.35, 1.35, -58.15), Vector3(-13.35, 2.45, -62.0),
			Vector3(-12.5, 3.25, -64.0), Vector3(-10.5, 4.1, -64.0)]:
		player.global_position = spot
		player.velocity = Vector3.ZERO
		for i in range(20):
			await get_tree().physics_frame
		if not player.is_on_floor():
			hill_ok = false
	print("SMOKE hill_climb=", hill_ok, " summit_y=", player.global_position.y)
	# cave walk: in the south mouth of the hill tunnel, out the north
	player.global_position = Vector3(-10.5, 0.3, -57.4)
	player.velocity = Vector3.ZERO
	for i in range(15):
		await get_tree().physics_frame
	player.set("auto_forward", true)
	var cave_mid := false
	var cave_frames := 0
	while cave_frames < 300 and player.global_position.z > -68.6:
		await get_tree().physics_frame
		cave_frames += 1
		if bool(course.call("is_inside_cave", player.global_position)):
			cave_mid = true
	player.set("auto_forward", false)
	print("SMOKE cave_through=", cave_mid and player.global_position.z <= -68.6,
		" entered_cave=", cave_mid, " end_z=", player.global_position.z,
		" on_floor=", player.is_on_floor(), " frames=", cave_frames)
	# mountain climb (ROUND 4): genuinely walk + jump the whole winding
	# path up the climbable mountain — island lawn, entry stair, tier
	# ledges and switchback stairs — to the snowy summit, then back down
	# the same path. Each hop is retried once from the last good spot.
	var mtn_spots := [
		[Vector3(-26.5, 0.02, -54.3), 0.02],
		[Vector3(-28, 0.83, -54.35), 0.83],
		[Vector3(-28, 1.66, -55.55), 1.66],
		[Vector3(-31.5, 1.66, -56.9), 1.66],
		[Vector3(-35.6, 1.66, -56.9), 1.66],
		[Vector3(-35.15, 2.49, -59.6), 2.49],
		[Vector3(-35.15, 3.32, -61.3), 3.32],
		[Vector3(-34.5, 3.32, -60.9), 3.32],
		[Vector3(-33.0, 3.32, -63.8), 3.32],
		[Vector3(-33.0, 4.15, -66.6), 4.15],
		[Vector3(-33.0, 4.98, -65.2), 4.98],
		[Vector3(-31.0, 4.98, -65.2), 4.98],
		[Vector3(-31.2, 4.98, -67.45), 4.98],
		[Vector3(-29.6, 5.81, -67.45), 5.81],
		[Vector3(-28.25, 6.64, -67.45), 6.64],
		[Vector3(-27.6, 6.64, -63.8), 6.64],
	]
	player.global_position = Vector3(-25.0, 0.4, -54.3)
	player.velocity = Vector3.ZERO
	for i in range(20):
		await get_tree().physics_frame
	var mtn_ok := true
	var last_good := player.global_position
	for s in mtn_spots:
		var spot: Vector3 = s[0]
		if not await _smoke_hop_to(spot, float(s[1])):
			player.global_position = last_good
			player.velocity = Vector3.ZERO
			for i in range(15):
				await get_tree().physics_frame
			if not await _smoke_hop_to(spot, float(s[1])):
				mtn_ok = false
				print("SMOKE mountain_stuck_at=", spot)
				break
		last_good = player.global_position
	print("SMOKE mountain_climb=", mtn_ok, " summit_y=", player.global_position.y)
	# back down the same path, in reverse
	var mtn_down := false
	if mtn_ok:
		mtn_down = true
		last_good = player.global_position
		for k in range(mtn_spots.size() - 1, -1, -1):
			var spot2: Vector3 = mtn_spots[k][0]
			if not await _smoke_hop_to(spot2, float(mtn_spots[k][1])):
				player.global_position = last_good
				player.velocity = Vector3.ZERO
				for i in range(15):
					await get_tree().physics_frame
				if not await _smoke_hop_to(spot2, float(mtn_spots[k][1])):
					mtn_down = false
					print("SMOKE mountain_descent_stuck_at=", spot2)
					break
			last_good = player.global_position
	print("SMOKE mountain_descent=", mtn_down, " end_y=", player.global_position.y)
	# lake bridge (round 6): walk the castle path's bridge for real —
	# west step, deck, east step, far-shore meadow
	player.global_position = Vector3(32.4, 0.3, -64)
	player.velocity = Vector3.ZERO
	for i in range(15):
		await get_tree().physics_frame
	var bridge_ok := true
	for spot in [Vector3(36.5, 0.32, -64), Vector3(44, 0.32, -64), Vector3(55.5, -0.05, -64)]:
		if not await _smoke_hop_to(spot, spot.y):
			bridge_ok = false
	print("SMOKE lake_bridge=", bridge_ok, " end=", player.global_position)
	# hidden puffles (round 6): the crystal at the cave's north mouth,
	# the red on the climbable mountain's tier-2 ledge, the yellow in
	# the lake's far-shore stone circle — each grants its colour power
	# on pickup. One already grabbed on the way (e.g. leaving the cave)
	# counts as found; the rest are collected here on the spot.
	var puffle_checks := [
		[Vector3(-10.5, 0.3, -70.3), "puffle_crystal", "crystal"],
		[Vector3(-30.5, 3.6, -58.9), "puffle_red", "fire"],
		[Vector3(58, 0.3, -64), "puffle_yellow", "honey"],
	]
	var puffles_ok := true
	for check in puffle_checks:
		var still_hidden := false
		for node in get_tree().get_nodes_in_group("pickup"):
			if String(node.get_meta("kind")) == String(check[1]):
				still_hidden = true
		if not still_hidden:
			continue
		player.call("clear_power")
		player.global_position = check[0]
		player.velocity = Vector3.ZERO
		var found_before := puffles_found
		for i in range(40):
			await get_tree().physics_frame
			if puffles_found > found_before:
				break
		if puffles_found <= found_before or String(player.get("power")) != String(check[2]):
			puffles_ok = false
		player.call("clear_power")
	print("SMOKE hidden_puffles=", puffles_ok, " found=", puffles_found, "/", _puffle_total)
	# rooftops (ROUND 8): genuinely walk the run-up buildings —
	# ground steps up B1, across its roof, a step up to B2's roof,
	# steps north to B3's roof (the highest), then down the east
	# step to the annex and the steps back to the ground. Each hop
	# is retried once from the last good spot, like the mountain.
	var roof_spots := [
		[Vector3(29.0, -0.04, -42.0), -0.04],
		[Vector3(30.3, 0.5, -42.0), 0.5],
		[Vector3(31.35, 1.05, -42.0), 1.05],
		[Vector3(32.4, 1.6, -42.0), 1.6],
		[Vector3(34.5, 2.2, -42.0), 2.2],
		[Vector3(40.25, 2.75, -42.0), 2.75],
		[Vector3(44.5, 3.3, -42.0), 3.3],
		[Vector3(44.5, 3.85, -46.4), 3.85],
		[Vector3(44.5, 4.38, -47.9), 4.38],
		[Vector3(44.5, 4.4, -51.5), 4.4],
		[Vector3(49.6, 3.3, -51.5), 3.3],
		[Vector3(51.3, 2.2, -51.5), 2.2],
		[Vector3(52.9, 1.65, -51.5), 1.65],
		[Vector3(53.9, 1.1, -51.5), 1.1],
		[Vector3(54.9, 0.55, -51.5), 0.55],
		[Vector3(57.0, -0.05, -51.5), -0.05],
	]
	player.global_position = Vector3(27.5, 0.4, -42.0)
	player.velocity = Vector3.ZERO
	for i in range(20):
		await get_tree().physics_frame
	var roof_ok := true
	var roof_last := player.global_position
	var roof_top_y := 0.0
	for s in roof_spots:
		var rspot: Vector3 = s[0]
		if not await _smoke_hop_to(rspot, float(s[1])):
			player.global_position = roof_last
			player.velocity = Vector3.ZERO
			for i in range(15):
				await get_tree().physics_frame
			if not await _smoke_hop_to(rspot, float(s[1])):
				roof_ok = false
				print("SMOKE rooftop_stuck_at=", rspot)
				break
		roof_last = player.global_position
		roof_top_y = maxf(roof_top_y, player.global_position.y)
	print("SMOKE rooftop_traverse=", roof_ok and roof_top_y > 4.2,
		" highest_y=", roof_top_y, " end_y=", player.global_position.y)
	# ================= ROUND 9 =================
	# damage -> heal -> heart jar -> boost -> shield restore
	player.call("clear_power")
	player.set("invuln_until", -1.0)
	player.call("reset_health")
	var hp_max0 := int(player.get("max_health"))
	var foes_left := get_tree().get_nodes_in_group("enemy")
	var dmg_taken := false
	if foes_left.is_empty():
		# Earlier steps can roll through every enemy on a lucky run;
		# indexing [0] here crashed the smoke run and left the game
		# hanging instead of reporting. Guard it and say so honestly.
		print("SMOKE damage_taken=false no_enemy_left=true")
	else:
		var foe9 := foes_left[0] as Node3D
		player.global_position = Vector3(foe9.global_position.x, 0.3, foe9.global_position.z)
		player.velocity = Vector3.ZERO
		for i in range(90):
			await get_tree().physics_frame
			if int(player.get("health")) < hp_max0:
				dmg_taken = true
				break
	print("SMOKE damage_taken=", dmg_taken, " health=", player.get("health"), "/", hp_max0)
	# the Berry Bunch inside house B1 mends the heart back
	player.global_position = Vector3(34.2, 0.4, -43.6)
	player.velocity = Vector3.ZERO
	for i in range(60):
		await get_tree().physics_frame
		if int(player.get("health")) >= hp_max0:
			break
	print("SMOKE heal_item=", int(player.get("health")) >= hp_max0, " health=", player.get("health"))
	# the Heart Jar in the castle raises max health
	player.global_position = Vector3(9.6, 0.4, -66.4)
	player.velocity = Vector3.ZERO
	for i in range(60):
		await get_tree().physics_frame
		if int(player.get("max_health")) > hp_max0:
			break
	print("SMOKE heart_jar=", int(player.get("max_health")) == hp_max0 + 1, " max_health=", player.get("max_health"))
	# the Honey Star treat on the dock gives the speed boost
	player.global_position = Vector3(40.0, 0.35, -57.9)
	player.velocity = Vector3.ZERO
	for i in range(60):
		await get_tree().physics_frame
		if bool(player.call("is_boosted")):
			break
	print("SMOKE boost_item=", bool(player.call("is_boosted")))
	# the Crystal Candy inside house B3 restores the shield power
	player.call("clear_power")
	player.global_position = Vector3(46.9, 0.4, -53.9)
	player.velocity = Vector3.ZERO
	for i in range(60):
		await get_tree().physics_frame
		if String(player.get("power")) == "crystal":
			break
	print("SMOKE shield_restore=", String(player.get("power")) == "crystal")
	player.call("clear_power")
	# enter + exit a house through its door (B1, south door)
	player.global_position = Vector3(36, 0.3, -36.4)
	player.velocity = Vector3.ZERO
	for i in range(15):
		await get_tree().physics_frame
	var house_in := await _smoke_hop_to(Vector3(36, 0.0, -42.5), 0.0) \
		and String(course.call("interior_at", player.global_position)) == "house_cream"
	var house_out := await _smoke_hop_to(Vector3(36, 0.0, -36.4), 0.0) \
		and String(course.call("interior_at", player.global_position)) == ""
	print("SMOKE enter_house=", house_in and house_out, " inside=", house_in, " back_out=", house_out)
	# enter + exit the fortress keep through its grand door
	# (a plain steered walk is used here, not the hop helper: the
	# great hall's long table stands right behind the door, and
	# the hop helper's jump-in-place habit bonks the door lintel)
	player.global_position = Vector3(64, 0.3, -95.6)
	player.velocity = Vector3.ZERO
	for i in range(15):
		await get_tree().physics_frame
	var keep_in := false
	for i in range(240):
		await get_tree().physics_frame
		player.velocity.x = 0.0
		player.velocity.z = -5.0
		if String(course.call("interior_at", player.global_position)) == "keep":
			keep_in = true
			break
	var keep_out := false
	for i in range(240):
		await get_tree().physics_frame
		player.velocity.x = 0.0
		player.velocity.z = 5.0
		if player.global_position.z > -97.0 and String(course.call("interior_at", player.global_position)) == "":
			keep_out = true
			break
	player.velocity = Vector3.ZERO
	print("SMOKE enter_keep=", keep_in and keep_out, " inside=", keep_in, " back_out=", keep_out)
	# ROUND 10: Solo's ceiling rule — a real ceiling overhead in
	# every enclosed space while the bear stands inside it (a
	# house, the keep's great hall, the castle room, the cave)
	var ceil_spots := [
		[Vector3(36, 0.3, -42.5), "house_cream"],
		[Vector3(62.3, 0.3, -100.6), "keep"],
		[Vector3(10.3, 0.3, -64.0), "castle"],
		[Vector3(-10.5, 0.3, -64.0), "cave"],
	]
	var ceil_ok := true
	var ceil_seen := []
	for spot in ceil_spots:
		player.global_position = spot[0]
		player.velocity = Vector3.ZERO
		for i in range(10):
			await get_tree().physics_frame
		var got := String(course.call("ceiling_overhead", player.global_position))
		ceil_seen.append(got)
		if got != String(spot[1]):
			ceil_ok = false
	print("SMOKE ceilings_present=", ceil_ok, " seen=", ceil_seen)
	# ================= COMPANION PUFFLES (sprite rollout) =================
	# the chapter is in and an unmet companion reads unseen
	var comp_unseen := dex_status("comp_dripple_classic") == "" and companion_entries().size() == COMPANION_EXPECTED_ENTRIES
	# EXTRACTION 1: Dripple Classic in the Den Tunnel tube — the
	# bear approaches slowly and coaxes (treat + hop-along)
	var tube_home: Vector3 = course.call("companion_home", "tube")
	var ext1 := await _smoke_coax(tube_home, "comp_dripple_classic")
	print("SMOKE companion_chapter=", comp_unseen, " entries=", companion_entries().size())
	print("SMOKE companion_extraction=", ext1 and dex_status("comp_dripple_classic") == "caught",
		" individuals=", companion_individuals("comp_dripple_classic").size(),
		" bonus_found=", puffles_found, "/", _puffle_total)
	# SPOOKED: roll at the Emburr Frozen under the river bridge —
	# it dives back into hiding and the spot is lost for the attempt
	var bridge_home: Vector3 = course.call("companion_home", "bridge")
	# (from the sandy step above the waterline — a swimming bear
	# cannot roll, and a paddling approach is a gentle one)
	player.global_position = Vector3(bridge_home.x, bridge_home.y + 0.75, bridge_home.z + 2.6)
	player.velocity = Vector3.ZERO
	for i in range(10):
		await get_tree().physics_frame
	player.call("set_rolling", true)
	for i in range(90):
		await get_tree().physics_frame
		if String(course.call("companion_state", "bridge")) == "gone":
			break
	player.call("set_rolling", false)
	print("SMOKE companion_spooked=", String(course.call("companion_state", "bridge")) == "gone"
		and companion_individuals("comp_emburr_frozen").is_empty(),
		" state=", course.call("companion_state", "bridge"))
	# a NEW young Dripple wanders back once the bear leaves the area
	player.global_position = Vector3(0, 0.3, 3.2)
	player.velocity = Vector3.ZERO
	await get_tree().create_timer(0.6).timeout
	var respawned := String(course.call("companion_state", "tube")) == "wild"
	var ext2 := await _smoke_coax(tube_home, "comp_dripple_classic")
	print("SMOKE companion_respawn_young=", respawned and ext2,
		" individuals=", companion_individuals("comp_dripple_classic").size())
	# Puffles are keepsakes, not level followers or automatic combat helpers.
	set_buddy("comp_dripple_classic")
	for i in range(10):
		await get_tree().physics_frame
	var no_follower := String(course.call("buddy_type")) == "" and not bool(course.call("buddy_mastered"))
	print("SMOKE puffle_keepsake_no_follower=", no_follower, " buddy=", course.call("buddy_type"))
	# Den play raises one individual; the second remains young. The pair
	# can master at the secret Glitch Nest without any in-level follower.
	var raised_index := -1
	for i in range(_companions.size()):
		if String(_companions[i].get("dex", "")) == "comp_dripple_classic":
			raised_index = i
			break
	var den_stats := Label.new()
	if raised_index >= 0 and companion_individuals("comp_dripple_classic").size() >= 2:
		for i in range(BOND_MAX):
			_care_for_companion(raised_index, "play", den_stats)
	player.global_position = (course.call("nest_position") as Vector3) + Vector3(0, 0.25, 1.1)
	player.velocity = Vector3.ZERO
	for i in range(10):
		await get_tree().physics_frame
	var duet_ok := play_static_duet()
	var mastered_pair := true
	var dripple_individuals := companion_individuals("comp_dripple_classic")
	for individual in dripple_individuals:
		if not bool(individual.get("mastered", false)):
			mastered_pair = false
	var den_mastery_ok := duet_ok and mastered_pair and no_follower
	print("SMOKE den_care_mastery_no_follower=", den_mastery_ok,
		" individuals=", dripple_individuals.size(), " buddy=", course.call("buddy_type"))
	assert(den_mastery_ok, "Den care must master a matching pair without spawning a follower")
	player.global_position = Vector3(0, 0.3, 3.2)
	player.velocity = Vector3.ZERO
	# bonus accounting: total includes the 4 companion spots; the
	# flag (checked below) never asks for any of them
	print("SMOKE companion_bonus_total=", _puffle_total == 7, " total=", _puffle_total)
	# catch a wild puffle with a tossed Honey Orb (Bobble, calm),
	# then the Beardex must show it Caught
	var bobble_seen := false
	var catch_ok := await _smoke_catch("pb_classic_common")
	bobble_seen = _seen_ids.has("pb_classic_common")
	print("SMOKE catch_puffle=", catch_ok, " caught=", caught_count)
	print("SMOKE beardex_caught=", catch_ok and bobble_seen and dex_status("pb_classic_common") == "caught")
	# the Beardex holds EVERY SpriteHollow family — count vs source
	print("SMOKE beardex_roster=", _dex_base_entries == DEX_EXPECTED_ENTRIES and _dex_base_families == DEX_EXPECTED_FAMILIES,
		" entries=", _dex_base_entries, " families=", _dex_base_families)
	print("SMOKE beardex_companions=", companion_entries().size() == COMPANION_EXPECTED_ENTRIES and _dex_family_by_key.has("companions"),
		" companion_entries=", companion_entries().size(), " total_entries=", _dex_entries.size(), " total_families=", _dex_families.size())
	# habitat lines carry real SpriteHollow world names
	var dom_air := dex_domain_of("sp_air")
	print("SMOKE beardex_worlds=", _world_names.has(dom_air) and dom_air != "" and dex_habitat_line("sp_air").contains(dom_air),
		" sp_air_domain=", dom_air, " course_world=", _course_world)
	# catch the Fire Sprite Puffle too (it only bolts from a RUNNING
	# bear — a still bear's orb lands), then verify it remains a keepsake
	var fire_ok := await _smoke_catch("sp_fire")
	set_buddy("sp_fire")
	print("SMOKE puffle_collection_no_follower=", fire_ok and String(course.call("buddy_type")) == "")
	# the portal is DARK and useless before the boss falls (Solo's rule)
	player.global_position = Vector3(3.6, 3.9, -90.4)
	player.velocity = Vector3.ZERO
	for i in range(15):
		await get_tree().physics_frame
	var trav_before := _travels
	for i in range(70):
		await get_tree().physics_frame
		var to_ring := Vector3(3.6, 3.6, -93.0) - player.global_position
		to_ring.y = 0
		if to_ring.length() > 0.4:
			player.velocity.x = to_ring.normalized().x * 5.0
			player.velocity.z = to_ring.normalized().z * 5.0
	print("SMOKE portal_locked_before_boss=", String(course.call("portal_state")) == "locked" and _travels == trav_before,
		" state=", course.call("portal_state"))
	# the boss encounter is bear-only. Legacy buddy damage is disabled;
	# the player must defeat the boss through their own roll/pounce actions.
	player.global_position = Vector3(0, 3.8, -85.9)
	player.velocity = Vector3.ZERO
	for i in range(20):
		await get_tree().physics_frame
	var hp_prev := int(course.call("boss_hp"))
	var bear_hit := false
	var buddy_hit := false
	var fight_frames := 0
	# Legacy companion phase intentionally disabled: no Puffle
	# follower or companion damage is permitted in single-player combat.
	while false and fight_frames < 3600 and not buddy_hit and bool(course.call("boss_alive")):
		fight_frames += 1
		await get_tree().physics_frame
		var hp_now0 := int(course.call("boss_hp"))
		if hp_now0 < hp_prev:
			if String(course.call("boss_last_source")) == "buddy":
				buddy_hit = true
			elif String(course.call("boss_last_source")) == "bear":
				bear_hit = true
			hp_prev = hp_now0
		if fight_frames % 240 == 0 and (player.global_position.z > -84.5 or player.global_position.y < 3.3):
			player.global_position = Vector3(0, 3.8, -85.9)
			player.velocity = Vector3.ZERO
	# phase 1: roll straight into the boss, re-aimed every REAL
	# physics frame, hopping any step the way a player would
	player.call("set_rolling", true)
	var prev_pos := player.global_position
	var stuck := 0
	while fight_frames < 14000 and bool(course.call("boss_alive")):
		fight_frames += 1
		await get_tree().physics_frame
		var hp_now1 := int(course.call("boss_hp"))
		if hp_now1 < hp_prev:
			if String(course.call("boss_last_source")) == "buddy":
				buddy_hit = true
			elif String(course.call("boss_last_source")) == "bear":
				bear_hit = true
			hp_prev = hp_now1
		var boss_nodes := get_tree().get_nodes_in_group("boss")
		if boss_nodes.is_empty():
			break
		var bp1 := (boss_nodes[0] as Node3D).global_position
		var to_b := bp1 - player.global_position
		to_b.y = 0
		if to_b.length() > 0.6:
			player.velocity.x = to_b.normalized().x * 9.0
			player.velocity.z = to_b.normalized().z * 9.0
		var moved := Vector2(player.global_position.x - prev_pos.x, player.global_position.z - prev_pos.z).length()
		prev_pos = player.global_position
		if player.is_on_floor() and moved < 0.02 and to_b.length() > 1.2:
			stuck += 1
			if stuck > 12:
				player.velocity.y = 8.2
				stuck = 0
		else:
			stuck = 0
	player.call("set_rolling", false)
	print("SMOKE boss_fight=", not bool(course.call("boss_alive")) and bear_hit and not buddy_hit and bool(course.call("gate_open")),
		" bear_hit=", bear_hit, " no_buddy_damage=", not buddy_hit, " gate_open=", course.call("gate_open"),
		" frames=", fight_frames)
	# with the boss down, the portal stands OPEN by the flag
	print("SMOKE portal_open_after_boss=", String(course.call("portal_state")) == "open")
	# walk the flag (the level still clears the classic way)
	await _smoke_hop_to(Vector3(0, 3.6, -93.8), 3.6)
	# step through the portal: travel happens, the ring is gone
	player.global_position = Vector3(3.6, 3.9, -90.4)
	player.velocity = Vector3.ZERO
	for i in range(15):
		await get_tree().physics_frame
	trav_before = _travels
	for i in range(220):
		await get_tree().physics_frame
		if _travels > trav_before:
			break
		var to_ring2 := Vector3(3.6, 3.6, -93.0) - player.global_position
		to_ring2.y = 0
		if to_ring2.length() > 0.4:
			player.velocity.x = to_ring2.normalized().x * 5.0
			player.velocity.z = to_ring2.normalized().z * 5.0
	print("SMOKE portal_travel=", _travels > trav_before and String(course.call("portal_state")) == "gone",
		" travels=", _travels, " state=", course.call("portal_state"))
	var expected_world_id := int(course.call("get_cosmos_world_id"))
	var expected_travels := _travels
	_cosmos_world_id = 1
	_travels = 0
	_load_profile()
	var portal_progress_restored := _cosmos_world_id == expected_world_id and _travels == expected_travels
	print("SMOKE portal_progress_restore=", portal_progress_restored,
		" world=", _cosmos_world_id, " expected_world=", expected_world_id,
		" travels=", _travels, " expected_travels=", expected_travels)
	# flag-gated configuration: rebuild the portal in "flag" mode —
	# dark until the flag is touched, then it lights and works.
	# (The boss is finished off first if it somehow survived: its
	# gate wall belongs to the boss encounter, not to this test.)
	if bool(course.call("boss_alive")):
		course.call("damage_boss", 99, "bear")
		for i in range(30):
			await get_tree().physics_frame
	course.call("reset_portal", "flag")
	player.global_position = Vector3(3.6, 3.9, -90.4)
	player.velocity = Vector3.ZERO
	for i in range(15):
		await get_tree().physics_frame
	trav_before = _travels
	for i in range(60):
		await get_tree().physics_frame
		var to_ring3 := Vector3(3.6, 3.6, -93.0) - player.global_position
		to_ring3.y = 0
		if to_ring3.length() > 0.4:
			player.velocity.x = to_ring3.normalized().x * 5.0
			player.velocity.z = to_ring3.normalized().z * 5.0
	var flag_locked := String(course.call("portal_state")) == "locked" and _travels == trav_before
	player.global_position = Vector3(0, 3.9, -93.8)
	player.velocity = Vector3.ZERO
	for i in range(25):
		await get_tree().physics_frame
	var flag_opened := String(course.call("portal_state")) == "open"
	player.global_position = Vector3(3.6, 3.9, -90.4)
	player.velocity = Vector3.ZERO
	for i in range(15):
		await get_tree().physics_frame
	for i in range(220):
		await get_tree().physics_frame
		if _travels > trav_before:
			break
		var to_ring4 := Vector3(3.6, 3.6, -93.0) - player.global_position
		to_ring4.y = 0
		if to_ring4.length() > 0.4:
			player.velocity.x = to_ring4.normalized().x * 5.0
			player.velocity.z = to_ring4.normalized().z * 5.0
	print("SMOKE portal_flag_gate=", flag_locked and flag_opened and _travels > trav_before and String(course.call("portal_state")) == "gone",
		" locked_first=", flag_locked, " opened_by_flag=", flag_opened)
	# flag check: teleport next to the flag
	player.global_position = Vector3(0, 3.9, -92.6)
	player.velocity = Vector3.ZERO
	for i in range(50):
		await get_tree().physics_frame
	print("SMOKE flag_cleared=", cleared, " coins=", coins, " stars=", star_coins)
	# Rollo features: trail paints behind a rolling bear, variants and
	# trails are in the catalog, and Endless Roll streams its segments,
	# recycles them and racks up distance with no finish line.
	print("SMOKE rollo_trails=", BearStyleScript.trails().size(), " rollo_variants=", BearStyleScript.variants().size())
	player.call("apply_variant", BearStyleScript.variant_by_id("frost"))
	player.call("set_trail", BearStyleScript.trail_by_id("ember"))
	player.global_position = Vector3(0, 0.3, 3.2)
	player.velocity = Vector3.ZERO
	player.set("auto_forward", true)
	player.call("set_rolling", true)
	for i in range(40):
		await get_tree().physics_frame
	var trail_pts := int(player.call("trail_point_count"))
	print("SMOKE rollo_trail_points=", trail_pts, " trail_ok=", trail_pts > 5)
	player.call("set_rolling", false)
	player.set("auto_forward", false)
	_endless.call("begin", player)
	player.global_position = Vector3(600, 0.4, -280)
	player.velocity = Vector3.ZERO
	player.set("auto_forward", true)
	player.set("endless_steer", true)
	player.call("set_rolling", true)
	for i in range(240):
		await get_tree().physics_frame
		player.set("roll_speed_scale", EndlessRollScript.speed_scale_for_distance(float(_endless.get("distance"))))
	var endless_dist := float(_endless.get("distance"))
	var endless_segs := int(_endless.call("segment_count"))
	print("SMOKE rollo_endless_segments=", endless_segs, " rollo_endless_distance=", endless_dist, " endless_ok=", endless_dist > 300.0 and endless_segs == 6)
	player.set("auto_forward", false)
	player.set("endless_steer", false)
	player.set("roll_speed_scale", 1.0)
	player.call("set_rolling", false)
	_endless.call("stop")
	player.global_position = Vector3(0, 0.2, 3.2)
	player.velocity = Vector3.ZERO
	print("SMOKE_DONE")
	get_tree().quit()

## COMPANIONS: stand the bear still near a wild companion's home
## and let the coax build trust (course._update_companions does the
## work — treat toss, hop-along, extraction). True on extraction.
func _smoke_coax(home: Vector3, dex_id: String) -> bool:
	var before := companion_individuals(dex_id).size()
	player.global_position = Vector3(home.x, home.y + 0.2, home.z + 1.4)
	player.velocity = Vector3.ZERO
	var waited := 0.0
	while waited < 6.0:
		await get_tree().create_timer(0.25).timeout
		waited += 0.25
		if companion_individuals(dex_id).size() > before:
			return true
		if player.global_position.distance_to(home) > 2.1:
			player.global_position = Vector3(home.x, home.y + 0.2, home.z + 1.4)
			player.velocity = Vector3.ZERO
	return companion_individuals(dex_id).size() > before

## ROUND 9: stand the bear still, south of a wild puffle, and toss
## a Honey Orb at it. A still bear scares nobody — even the
## skittish types only bolt from a bear who RUNS at them.
func _smoke_catch(type_id: String) -> bool:
	var node: Node3D = null
	for n in get_tree().get_nodes_in_group("wild_puffle"):
		if String(n.get_meta("type_id")) == type_id:
			node = n
	if node == null:
		return _caught_ids.has(type_id) # already caught earlier
	var p := node.global_position
	player.global_position = Vector3(p.x, p.y + 0.35, p.z + 2.7)
	player.velocity = Vector3.ZERO
	for i in range(8):
		await get_tree().physics_frame
	_update_seen()
	# re-aim on the puffle's fresh position (it wanders), then toss
	if is_instance_valid(node):
		p = node.global_position
		player.global_position = Vector3(p.x, p.y + 0.35, p.z + 2.4)
		player.velocity = Vector3.ZERO
		for i in range(5):
			await get_tree().physics_frame
	player.call("face_direction", PI)
	var before := caught_count
	player.call("toss_honey_orb")
	for i in range(160):
		await get_tree().physics_frame
		if caught_count > before:
			return true
	return false

func _smoke_power(item_kind: String, ground_pos: Vector3, expect: String) -> void:
	player.call("clear_power")
	player.global_position = ground_pos
	player.velocity = Vector3(0, 9.6, 0)
	for i in range(260):
		await get_tree().physics_frame
		if String(player.get("power")) == expect:
			break
		if i >= 30 and i % 12 == 0:
			# the item was tossed toward the bear and landed bobbing —
			# step onto wherever it is now (mid-air catch works too)
			var items := get_tree().get_nodes_in_group("power_item")
			if items.size() > 0:
				var ip := (items[0] as Node3D).global_position
				player.global_position = Vector3(ip.x, ip.y - 0.3, ip.z)
				player.velocity = Vector3.ZERO
	print("SMOKE power_", item_kind, "=", String(player.get("power")), " (expected ", expect, ")")

## Steer the bear to a spot for real: run toward it every physics frame.
## Jumps happen when the target surface is higher, or when the bear
## stops making progress (rammed against a step on the way down) — a
## full-speed jump as the default would sail clean over a narrow step
## on the way DOWN, where descending should mean walking off the edge
## and dropping. Horizontal speed is killed while airborne above the
## spot so the bear drops onto it instead of overshooting. Used by the
## mountain climb check — the bear genuinely walks and jumps the whole
## path, no teleporting mid-climb.
func _smoke_hop_to(target: Vector3, top_y: float) -> bool:
	var frames := 0
	var best_flat := 1e9
	var stall := 0
	while frames < 170:
		await get_tree().physics_frame
		frames += 1
		var p := player.global_position
		var flat := Vector2(target.x - p.x, target.z - p.z)
		if player.is_on_floor() and absf(p.y - top_y) < 0.42 and flat.length() < 0.95:
			return true
		# always keep steering until arrived: a "close enough" dead zone
		# deadlocks when the bear is perched on a step edge at the wrong
		# height (right spot, wrong surface) — steering pushes it off
		if flat.length() > 0.02:
			var dir := flat.normalized()
			var spd := 6.4
			if not player.is_on_floor() and p.y > top_y + 0.15 and flat.length() < 0.9:
				spd = 0.0 # above the spot: drop onto it, don't sail over
			player.velocity.x = dir.x * spd
			player.velocity.z = dir.y * spd
		# progress tracking: if the distance stops shrinking, the bear is
		# rammed against something (e.g. on the way down, the next step
		# up blocks the straight line) — a jump unsticks it, like a
		# player would. While distance keeps shrinking, no jumping:
		# descending is walking off edges and dropping.
		if flat.length() < best_flat - 0.05:
			best_flat = flat.length()
			stall = 0
		else:
			stall += 1
		if player.is_on_floor() and (top_y > p.y + 0.15 or stall > 40):
			player.velocity.y = 9.8
			stall = -30
			best_flat = flat.length()
	return false

# ------------------------------------------------------------------- capture
func _run_capture() -> void:
	player.set("input_enabled", false)
	get_window().size = Vector2i(1280, 720)
	await get_tree().create_timer(0.8).timeout
	var out := _out_dir
	if out == "":
		out = "/tmp"
	# 1 — bear close-up at the start, facing the camera
	await _stage(Vector3(1.3, 0.15, -0.5), 0.0)
	await _take(Vector3(2.6, 1.5, 3.0), Vector3(1.25, 0.8, -0.5), out + "/3d-proof-bear.png")
	# 2 — mid-course: the long course stretching ahead (ROUND 8:
	# camera lowered and pushed in a touch, so LAND fills the
	# frame the way it does in gameplay — fields and woods in the
	# mid-distance, the solid ring on the horizon)
	await _stage(Vector3(1.3, 1.95, -19.5), PI)
	await _take(Vector3(6.4, 5.0, -6.5), Vector3(-0.5, 1.2, -46), out + "/3d-proof-course.png")
	# 3 — at the flag
	await _stage(Vector3(1.5, 3.75, -92.2), 0.5)
	await _take(Vector3(5.4, 6.6, -87.4), Vector3(0.1, 5.2, -93.7), out + "/3d-proof-flag.png")
	# 4 — the secret ledge, revealed
	await _stage(Vector3(8.3, 1.3, -46.3), 2.2)
	await _take(Vector3(11.8, 3.4, -38.2), Vector3(6.9, 1.65, -44.5), out + "/3d-proof-secret.png")
	# 5 — the swim dip: bear paddling in the side pool
	await _stage(Vector3(-6.8, -0.7, -3.4), 0.85)
	for i in range(25):
		await get_tree().physics_frame
	await _take(Vector3(-5.4, 1.7, 2.8), Vector3(-7.0, -1.0, -4.2), out + "/3d-proof-swim.png")
	# 6 — power-ups: fire bear on the enemy flats, honey pot + crystal behind
	await _stage(Vector3(0.2, 0.15, -64), 1.9)
	player.call("apply_power", "fire")
	player.call("toss_fireball")
	await get_tree().create_timer(0.12).timeout
	player.call("toss_fireball")
	await get_tree().create_timer(0.12).timeout
	player.call("toss_fireball")
	await get_tree().create_timer(0.16).timeout
	await _take(Vector3(0.7, 2.5, -56.6), Vector3(0.0, 1.4, -64.5), out + "/3d-proof-powerups.png")
	# 7 — the Bear Den Keep from the enemy flats
	player.call("clear_power")
	await _take(Vector3(1.2, 2.6, -60.5), Vector3(10.8, 1.5, -64.2), out + "/3d-proof-castle.png")
	# 8 — inside the keep: bear on the rug in the torchlight
	await _stage(Vector3(10.1, 0.15, -62.8), 2.7)
	await _take(Vector3(8.1, 1.8, -61.5), Vector3(11.9, 0.75, -65.3), out + "/3d-proof-inside.png")
	# 9 — the toss: bonk the Paw Block and photograph the berry mid-arc
	# out of its mouth, arcing toward the bear (items only become
	# collectible once they have flown clear of the mouth, so the arc
	# is still in the air at this moment)
	await _stage(Vector3(2.6, 0.05, -8), 0.0)
	player.velocity = Vector3(0, 9.6, 0)
	for i in range(90):
		await get_tree().physics_frame
		if get_tree().get_nodes_in_group("power_item").size() > 0:
			break
	await get_tree().create_timer(0.12).timeout
	await _take(Vector3(0.7, 1.45, -4.3), Vector3(2.62, 1.70, -7.7), out + "/3d-proof-toss.png")
	player.call("clear_power")
	# 10 — mid-roll on the enemy flats, tucked into a ball (auto_forward
	# only drives the bear while input is enabled, so enable it briefly)
	await _stage(Vector3(0.4, 0.15, -57.4), PI)
	player.set("input_enabled", true)
	player.call("set_rolling", true)
	player.set("auto_forward", true)
	for i in range(15):
		await get_tree().physics_frame
	player.call("clear_power")
	await _take(Vector3(-4.4, 2.0, -53.5), Vector3(0.2, 0.5, -59.3), out + "/3d-proof-roll.png")
	player.set("auto_forward", false)
	player.call("set_rolling", false)
	player.set("input_enabled", false)
	# 11 — the bridge: a real bridge over the river channel (round 3)
	await _stage(Vector3(0, 2.85, -29.5), PI)
	await _take(Vector3(6.8, 4.6, -21.5), Vector3(0, 1.8, -29.8), out + "/3d-proof-bridge.png")
	# 12 — close on the water: surface, sandy shallows, stone pier
	await _take(Vector3(5.8, 3.2, -23.8), Vector3(-1.0, 1.1, -30.8), out + "/3d-proof-water.png")
	# 13 — the cave: bear inside the hill tunnel, shot from the south
	# mouth, offset so the coin line doesn't block the bear
	await _stage(Vector3(-10.5, 0.15, -62.6), 0.0)
	await _take(Vector3(-9.85, 1.35, -58.4), Vector3(-10.6, 0.7, -63.0), out + "/3d-proof-cave.png")
	# 14 — the walkable hill: bear on the summit, tunnel mouth below
	await _stage(Vector3(-10.5, 3.95, -64.0), 0.6)
	await _take(Vector3(-3.0, 5.4, -52.0), Vector3(-10.6, 2.0, -63.5), out + "/3d-proof-hill.png")
	# 15 — the mountains (round 4): bear on the climbable mountain's
	# summit, the whole terraced peak below him and the snow-capped
	# range behind
	await _stage(Vector3(-27.6, 6.82, -63.8), 0.9)
	await _take(Vector3(-16.0, 11.0, -46.0), Vector3(-28.0, 5.0, -64.5), out + "/3d-proof-mountains.png")
	# 16 — the land (round 6; ROUND 8 reframe): the wide green
	# country from the south-east, closer and lower than round 7 —
	# the lake with its bridge in the middle distance, the castle
	# and course behind it, the rooftop buildings in the left
	# foreground, the fortress at the end of its road on the right,
	# and the solid ring on the horizon. Water only in its places:
	# the lake, the river, the ponds. The bear stands on the lake
	# bridge.
	await _stage(Vector3(44, 0.5, -64), 0.7)
	await _take(Vector3(66.0, 7.5, -28.0), Vector3(34.0, 0.5, -66.0), out + "/3d-proof-land.png")
	# 17 — the rooftops (ROUND 8): the bear on the tower house's
	# roof — the highest of the run-up buildings — with the whole
	# cluster below him, the roads running past, and the fortress
	# standing at the end of its road in the background
	await _stage(Vector3(44.5, 4.55, -51.5), 0.7)
	await _take(Vector3(28.0, 6.5, -28.0), Vector3(45.0, 3.0, -50.0), out + "/3d-proof-rooftops.png")
	# ---- ROUND 9 shots ----
	# 18: inside house B1 — rug, table, chairs, lamp, shelf, coins
	await _stage(Vector3(35.0, 0.15, -43.2), 2.6)
	await _take(Vector3(38.4, 1.65, -39.7), Vector3(34.2, 0.6, -43.6), out + "/3d-proof-interior-house.png")
	# 19: inside the fortress keep — the great hall, framed a
	# touch higher than round 9 so the new timber ceiling
	# (ROUND 10) shows across the top of the shot
	_msg_label.visible = false
	await _stage(Vector3(62.9, 0.15, -100.9), 2.8)
	await _take(Vector3(66.4, 1.6, -100.2), Vector3(62.4, 2.0, -103.8), out + "/3d-proof-interior-keep.png")
	# 20: an item find — the bear by the Honey Pot inside house B2,
	# hearts showing 2 of 3 so the heal matters (camera inside B2)
	_msg_label.visible = false
	player.set("health", 2)
	_on_health_changed(2, int(player.get("max_health")))
	await _stage(Vector3(42.2, 0.15, -41.6), 2.2)
	await _take(Vector3(46.9, 1.6, -44.3), Vector3(42.8, 0.5, -41.0), out + "/3d-proof-item-find.png")
	player.call("reset_health")
	# 21: the catch — the bear tosses a Honey Orb at Bobble in the
	# south meadow (shot taken a breath after the toss)
	var bobble: Node3D = null
	for n in get_tree().get_nodes_in_group("wild_puffle"):
		if String(n.get_meta("type_id")) == "pb_classic_common":
			bobble = n
	if bobble != null:
		var bp := bobble.global_position
		await _stage(Vector3(bp.x + 0.4, bp.y + 0.15, bp.z + 2.9), PI)
		player.call("toss_honey_orb")
		await get_tree().create_timer(0.16).timeout
		await _take(Vector3(bp.x + 3.4, bp.y + 1.5, bp.z + 3.4), Vector3(bp.x, bp.y + 0.3, bp.z), out + "/3d-proof-catch.png")
	# 22: the Beardex, open on the Classic family with Bobble caught
	_on_puffle_caught("pb_classic_common")
	_dex_family = "classic"
	_dex_panel.visible = true
	_refresh_dex()
	await _take(Vector3(6, 3.2, 7), Vector3(0, 0.8, -2), out + "/3d-proof-beardex.png")
	# 23: the Beardex on the Sprite family — the Fire Sprite
	# Puffle's page shows its skill line
	_on_puffle_caught("sp_fire")
	_dex_family = "sprite-core"
	_refresh_dex()
	await _take(Vector3(6, 3.2, 7), Vector3(0, 0.8, -2), out + "/3d-proof-beardex-skill.png")
	_dex_panel.visible = false
	# 24: bear-only boss encounter; Puffles remain collection keepsakes.
	course.call("reset_boss")
	set_buddy("sp_fire")
	await _stage(Vector3(1.9, 3.75, -85.7), PI)
	course.call("damage_boss", 3, "bear")
	await _take(Vector3(7.6, 6.8, -80.0), Vector3(-0.5, 4.2, -89.5), out + "/3d-proof-boss.png")
	_boss_holder.visible = false
	# 25: the portal LOCKED (ROUND 10) — Solo's round brick ring
	# near-dark and dormant, the swirl asleep: the comparison
	# shot for the open portal below, same camera, same bear
	_msg_label.visible = false
	course.call("reset_portal", "boss")
	course.call("capture_drop_gate") # the raised gate hides the ring from this camera; stage it down, portal stays locked
	await _stage(Vector3(3.6, 3.75, -90.2), PI)
	await _take(Vector3(7.6, 5.9, -88.6), Vector3(3.4, 4.7, -93.2), out + "/3d-proof-portal-locked.png")
	# 26: the portal OPEN — the swirling energy surface lit, the
	# halo glowing, motes rising, the bear about to step through
	course.call("capture_open_portal")
	await _stage(Vector3(3.6, 3.75, -90.2), PI)
	await get_tree().create_timer(1.4).timeout # let the spark motes get flowing
	await _take(Vector3(7.6, 5.9, -88.6), Vector3(3.4, 4.7, -93.2), out + "/3d-proof-portal.png")
	# 27: inside the hill cave (ROUND 10) — rock all around and
	# overhead: the ceiling skin closes the corridor, stalactites
	# and crystals below it, no sky from inside
	await _stage(Vector3(-10.5, 0.15, -61.5), PI)
	await _take(Vector3(-9.6, 1.5, -59.8), Vector3(-10.6, 1.35, -65.5), out + "/3d-proof-cave-ceiling.png")
	# ---- COMPANION PUFFLES shots (sprite rollout) ----
	# 28: the wild Dripple in the Den Tunnel tube — the real GLB
	_dex_panel.visible = false
	await _stage(Vector3(1.25, 2.85, -42.6), PI)
	await _take(Vector3(0.6, 3.7, -39.4), Vector3(0, 2.95, -44.3), out + "/3d-proof-companion-tunnel.png")
	# 29: the Glitch Nest is staged as a Puffle keepsake collection area.
	var capture_companion_start := _companions.size()
	_on_companion_extracted("comp_dripple_classic", "tube")
	_on_companion_extracted("comp_dripple_classic", "tube")
	var capture_raised_index := capture_companion_start
	var capture_stats := Label.new()
	for i in range(BOND_MAX):
		_care_for_companion(capture_raised_index, "play", capture_stats)
	await _stage((course.call("nest_position") as Vector3) + Vector3(0, 0.25, 1.1), 2.4)
	play_static_duet()
	await get_tree().create_timer(0.5).timeout
	await _take(Vector3(11.6, 3.6, -38.6), Vector3(7.0, 1.7, -44.2), out + "/3d-proof-glitch-nest.png")
	# 30: the Beardex open on the Companion Puffles chapter
	_dex_family = "companions"
	_dex_panel.visible = true
	_refresh_dex()
	await _take(Vector3(6, 3.2, 7), Vector3(0, 0.8, -2), out + "/3d-proof-beardex-companions.png")
	_dex_panel.visible = false
	print("CAPTURE_DONE")
	get_tree().quit()

func _stage(pos: Vector3, yaw: float) -> void:
	coins = 0
	star_coins = 0
	_update_hud()
	player.global_position = pos
	player.velocity = Vector3.ZERO
	player.call("face_direction", yaw)
	for i in range(30):
		await get_tree().physics_frame

func _take(cam_pos: Vector3, look: Vector3, path: String) -> void:
	camera.global_position = cam_pos
	camera.look_at(look, Vector3.UP)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(path)
	print("SHOT ", path, " err=", err, " size=", img.get_size())
