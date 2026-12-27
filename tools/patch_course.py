import re
p = '/home/hatch/workspace/sbr-sprite-puffles/scripts/course.gd'
s = open(p).read()
def rep(old, new, n=1):
    global s
    assert s.count(old) >= 1, old[:70]
    s = s.replace(old, new, n)

rep("signal portal_traveled\n", """signal portal_traveled
# COMPANION PUFFLES (sprite rollout): extraction + glitch nest
signal companion_extracted(dex_id: String, spot: String)
signal companion_spooked(dex_id: String, spot: String)
""")
rep("var _ceilings: Array = []\n", """var _ceilings: Array = []
## COMPANION PUFFLES state: wild companions in secret spots, the
## Glitch Nest, and the companion battle buddy's mastered flag.
var _companions: Array = [] ## {node, spot, id, home, ground_y, trust, state, generation, respawn_pending, treated}
var _buddy_mastered := false
var _sparkle_cd := 5.0
var _trail_cd := 0.0
var _nest_pos := Vector3(7.4, 1.15, -44)
""")
rep("""func puffle_total() -> int:
\tvar n := 0
\tfor area in _pickups:
\t\tif is_instance_valid(area) and String(area.get_meta("kind")).begins_with("puffle"):
\t\t\tn += 1
\treturn n
""", """func puffle_total() -> int:
\tvar n := 0
\tfor area in _pickups:
\t\tif is_instance_valid(area) and String(area.get_meta("kind")).begins_with("puffle"):
\t\t\tn += 1
\t# COMPANIONS: the hidden wild companions count toward the same
\t# hidden-puffle BONUS total (finding them is a bonus, never a
\t# requirement — the flag never checks this number).
\tn += COMPANION_SPOTS.size()
\treturn n
""")
rep("\t_build_boss()\n\t_build_portal()\n", "\t_build_boss()\n\t_build_portal()\n\t_build_companions()\n")

COMPANIONS = '''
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
\t{"spot": "tube", "id": "comp_dripple_classic", "model": "dripple_classic", "home": Vector3(0, 2.7, -44), "body": Color(0.31, 0.66, 0.88), "tuft": Color(0.75, 0.89, 0.97), "where": "inside the Den Tunnel tube"},
\t{"spot": "bridge", "id": "comp_emburr_frozen", "model": "emburr_frozen", "home": Vector3(2.9, 1.12, -29.5), "body": Color(0.75, 0.89, 0.95), "tuft": Color(0.85, 0.93, 0.97), "where": "under the river bridge"},
\t{"spot": "rooftop", "id": "comp_booberry_infinite", "model": "booberry_infinite", "home": Vector3(44.5, 4.42, -51.5), "body": Color(0.55, 0.40, 0.85), "tuft": Color(0.85, 0.75, 1.0), "where": "the highest rooftop"},
\t{"spot": "waterfall", "id": "comp_paige_classic", "model": "paige_classic", "home": Vector3(35.2, -0.04, -64), "body": Color(0.31, 0.63, 0.55), "tuft": Color(1.0, 0.91, 0.66), "where": "behind the lake waterfall"},
]
## The source Puffle body's bounding box (measured from the GLB):
## the approved models share it exactly, so one fit serves all.
const BODY_MIN := Vector3(-1.622, -0.040, -1.503)
const BODY_MAX := Vector3(1.624, 2.961, 1.268)

func companion_spots() -> Array:
\tvar out: Array = []
\tfor c in COMPANION_SPOTS:
\t\tout.append(String(c["spot"]))
\treturn out

func companion_state(spot: String) -> String:
\tfor c in _companions:
\t\tif String(c["spot"]) == spot:
\t\t\treturn String(c["state"])
\treturn ""

func companion_home(spot: String) -> Vector3:
\tfor c in COMPANION_SPOTS:
\t\tif String(c["spot"]) == spot:
\t\t\treturn c["home"]
\treturn Vector3.ZERO

func nest_position() -> Vector3:
\treturn _nest_pos

## Load an approved companion GLB at runtime and fit it to puffle
## size — feet on the ground, body proportions untouched. The models
## ship as .glb.b64 text (base64) because the GitHub push path is
## UTF-8-only — the same convention as the Armyverse work: the file
## is decoded here and imported with GLTFDocument. Each .glb.b64
## decodes byte-identical to the original .glb (recover it with
## `base64 -d <stem>.glb.b64 > <stem>.glb`).
func _load_companion_model(stem: String) -> Node3D:
\tvar path := "res://assets/companions/" + stem + ".glb.b64"
\tif stem == "" or not FileAccess.file_exists(path):
\t\treturn null
\tvar f := FileAccess.open(path, FileAccess.READ)
\tif f == null:
\t\treturn null
\tvar raw := Marshalls.base64_to_raw(f.get_as_text().strip_edges())
\tif raw.size() == 0:
\t\treturn null
\tvar doc := GLTFDocument.new()
\tvar state := GLTFState.new()
\tif doc.append_from_buffer(raw, "", state) != OK:
\t\treturn null
\tvar scene := doc.generate_scene(state)
\tif scene == null:
\t\treturn null
\tvar sc := 0.66 / (BODY_MAX.y - BODY_MIN.y)
\tvar centre := (BODY_MIN + BODY_MAX) * 0.5
\tscene.scale = Vector3(sc, sc, sc)
\tscene.position = Vector3(-centre.x * sc, -BODY_MIN.y * sc, -centre.z * sc)
\tvar wrap := Node3D.new()
\twrap.add_child(scene)
\treturn wrap

## The Mastered crown of light: an EFFECT layer floating over the
## puffle (a glowing gold ring + a soft light) — never part of the
## model's skin or body.
func _crown_of_light() -> Node3D:
\tvar root := Node3D.new()
\tvar ring := MeshInstance3D.new()
\tvar torus := TorusMesh.new()
\ttorus.inner_radius = 0.13
\ttorus.outer_radius = 0.20
\ttorus.rings = 20
\ttorus.ring_segments = 8
\tring.mesh = torus
\tvar m := StandardMaterial3D.new()
\tm.albedo_color = Color(1.0, 0.80, 0.25)
\tm.emission_enabled = true
\tm.emission = Color(1.0, 0.78, 0.22)
\tm.emission_energy_multiplier = 1.6
\tring.material_override = m
\tring.rotation.x = PI / 2.0
\troot.add_child(ring)
\tvar light := OmniLight3D.new()
\tlight.light_color = Color(1.0, 0.85, 0.4)
\tlight.light_energy = 0.55
\tlight.omni_range = 1.8
\troot.add_child(light)
\troot.position.y = 0.78
\treturn root

func _companion_visual(c: Dictionary, mastered: bool) -> Node3D:
\tvar stem := String(c.get("mastered_model", "")) if mastered else String(c["model"])
\tif mastered and stem == "":
\t\tstem = String(c["model"])
\tvar vis := _load_companion_model(stem)
\tif vis == null:
\t\tvis = _make_puffle_visual(c["body"], c["tuft"])
\t\tvis.position.y = 0.34
\tif mastered:
\t\tvis.add_child(_crown_of_light())
\treturn vis

func _spawn_companion(c: Dictionary, generation: int) -> void:
\tvar node := Node3D.new()
\tnode.position = c["home"]
\tnode.add_child(_companion_visual(c, false))
\tnode.add_to_group("wild_puffle")
\tnode.add_to_group("companion_wild")
\tnode.set_meta("type_id", String(c["id"]))
\tadd_child(node)
\t_companions.append({
\t\t"node": node, "spot": String(c["spot"]), "id": String(c["id"]),
\t\t"home": c["home"], "ground_y": float((c["home"] as Vector3).y),
\t\t"trust": 0.0, "state": "wild", "generation": generation,
\t\t"respawn_pending": false, "treated": false, "data": c,
\t})

func _build_companions() -> void:
\tfor c in COMPANION_SPOTS:
\t\t_spawn_companion(c, 0)
\t_build_waterfall()
\t_build_glitch_nest()

## A small waterfall on the lake's west shore — rocks, a falling
## sheet, foam at the base. Paige hides behind it.
func _build_waterfall() -> void:
\tvar rock := SBRUtil.outlined_mat(ROCK, 0.012)
\t_solid_box(Vector3(1.1, 1.9, 1.2), Vector3(36.2, 0.55, -61.9), rock)
\t_solid_box(Vector3(1.1, 1.9, 1.2), Vector3(36.2, 0.55, -66.1), rock)
\t_solid_box(Vector3(1.1, 0.7, 5.4), Vector3(36.2, 1.75, -64), rock)
\tvar fall_mat := StandardMaterial3D.new()
\tfall_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
\tfall_mat.albedo_color = Color(0.62, 0.84, 0.96, 0.55)
\tfall_mat.roughness = 0.25
\tvar fall := SBRUtil.box(Vector3(0.22, 1.9, 3.4), fall_mat)
\tfall.position = Vector3(36.45, 0.62, -64)
\tadd_child(fall)
\tfor i in range(5):
\t\tvar foam := SBRUtil.sphere(0.14, SBRUtil.mat(Color(0.97, 0.99, 1.0), 0.5))
\t\tfoam.position = Vector3(36.8, -0.02, -65.3 + float(i) * 0.65)
\t\tadd_child(foam)

## The Glitch Nest: a fizzy ring of friendly static on the secret
## ledge beneath the Den Tunnel tube.
func _build_glitch_nest() -> void:
\tvar nest := Node3D.new()
\tnest.position = _nest_pos
\tadd_child(nest)
\tvar ring := MeshInstance3D.new()
\tvar torus := TorusMesh.new()
\ttorus.inner_radius = 0.72
\ttorus.outer_radius = 0.92
\ttorus.rings = 28
\ttorus.ring_segments = 10
\tring.mesh = torus
\tvar m := StandardMaterial3D.new()
\tm.albedo_color = Color(0.62, 0.45, 0.95)
\tm.emission_enabled = true
\tm.emission = Color(0.55, 0.35, 1.0)
\tm.emission_energy_multiplier = 1.1
\tring.material_override = m
\tring.rotation.x = PI / 2.0
\tring.position.y = 0.10
\tnest.add_child(ring)
\tvar light := OmniLight3D.new()
\tlight.light_color = Color(0.66, 0.5, 1.0)
\tlight.light_energy = 0.9
\tlight.omni_range = 4.5
\tlight.position.y = 0.7
\tnest.add_child(light)
\tfor i in range(9):
\t\tvar a := float(i) / 9.0 * TAU
\t\tvar mote := SBRUtil.sphere(0.055, SBRUtil.mat(Color(0.75, 0.62, 1.0), 0.35, 1.3))
\t\tmote.position = _nest_pos + Vector3(cos(a) * 0.85, 0.35 + float(i % 3) * 0.22, sin(a) * 0.85)
\t\tmote.set_meta("base_y", mote.position.y)
\t\tmote.set_meta("phase", randf() * TAU)
\t\tadd_child(mote)
\t\t_sparkles.append(mote)

## The Static Duet's little celebration (main.gd decides the rules).
func duet_fx() -> void:
\t_burst(_nest_pos + Vector3(0, 0.6, 0), Color(0.72, 0.55, 1.0), 14)
\t_burst(_nest_pos + Vector3(0, 0.9, 0), Color(1.0, 0.85, 0.3), 10)

## Extraction step (§5): coax, don't grab. Called from _process.
func _update_companions(delta: float) -> void:
\tvar bear := _player()
\tfor c in _companions:
\t\tvar node := c["node"] as Node3D
\t\tif String(c["state"]) == "done" and bool(c["respawn_pending"]):
\t\t\t# a NEW young wild one of the same type+finish wanders
\t\t\t# back to the spot once the bear has left the area —
\t\t\t# the young half a future duet pair needs (§4)
\t\t\tif bear != null and bear.global_position.distance_to(c["home"]) > 16.0:
\t\t\t\tc["respawn_pending"] = false
\t\t\t\tc["state"] = "wild"
\t\t\t\tc["trust"] = 0.0
\t\t\t\tc["treated"] = false
\t\t\t\tvar fresh := Node3D.new()
\t\t\t\tfresh.position = c["home"]
\t\t\t\tfresh.add_child(_companion_visual(c["data"], false))
\t\t\t\tfresh.add_to_group("wild_puffle")
\t\t\t\tfresh.add_to_group("companion_wild")
\t\t\t\tfresh.set_meta("type_id", String(c["id"]))
\t\t\t\tadd_child(fresh)
\t\t\t\tc["node"] = fresh
\t\t\tcontinue
\t\tif String(c["state"]) != "wild" or not is_instance_valid(node):
\t\t\tcontinue
\t\tif bear == null:
\t\t\tcontinue
\t\tvar dist := node.global_position.distance_to(bear.global_position)
\t\tvar bear_speed := 0.0
\t\tvar rushing := false
\t\tif bear is CharacterBody3D:
\t\t\tvar bv := (bear as CharacterBody3D).velocity
\t\t\tbear_speed = Vector2(bv.x, bv.z).length()
\t\trushing = bool(bear.get("rolling")) if bear.get("rolling") != null else false
\t\tif dist < 3.2 and (rushing or bear_speed > 3.4):
\t\t\t# SPOOKED: dives back into hiding — lost for this attempt
\t\t\tc["state"] = "gone"
\t\t\temit_signal("companion_spooked", String(c["id"]), String(c["spot"]))
\t\t\t_burst(node.global_position + Vector3(0, 0.3, 0), Color(0.8, 0.8, 0.85), 5)
\t\t\tvar tw := create_tween()
\t\t\ttw.set_parallel(true)
\t\t\ttw.tween_property(node, "scale", Vector3(0.01, 0.01, 0.01), 0.25)
\t\t\ttw.tween_property(node, "position:y", float(c["ground_y"]) - 0.5, 0.25)
\t\t\ttw.chain().tween_callback(node.queue_free)
\t\t\tcontinue
\t\tif dist < 2.3:
\t\t\tif not bool(c["treated"]):
\t\t\t\tc["treated"] = true # the treat toss that starts the coax
\t\t\t\t_burst(node.global_position + Vector3(0, 0.45, 0), Color(1.0, 0.72, 0.15), 4)
\t\t\tc["trust"] = float(c["trust"]) + delta
\t\t\t# the hop-along: as trust builds the puffle hops in
\t\t\t# toward the bear, bound for the carrier
\t\t\tif float(c["trust"]) > 0.35:
\t\t\t\tvar to_bear := bear.global_position - node.global_position
\t\t\t\tto_bear.y = 0
\t\t\t\tif to_bear.length() > 0.55:
\t\t\t\t\tnode.global_position += to_bear.normalized() * delta * 1.1
\t\t\t\tnode.position.y = float(c["ground_y"]) + absf(sin(_t * 9.0)) * 0.10
\t\t\tif float(c["trust"]) >= 1.1:
\t\t\t\t# EXTRACTED: safely in the carrier, Beardex-stamped
\t\t\t\tc["state"] = "done"
\t\t\t\tc["respawn_pending"] = int(c["generation"]) == 0
\t\t\t\tif int(c["generation"]) == 0:
\t\t\t\t\tc["generation"] = 1
\t\t\t\temit_signal("companion_extracted", String(c["id"]), String(c["spot"]))
\t\t\t\t_burst(node.global_position + Vector3(0, 0.45, 0), Color(1.0, 0.85, 0.3), 10)
\t\t\t\tvar tw2 := create_tween()
\t\t\t\ttw2.tween_property(node, "position:y", node.position.y + 0.5, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
\t\t\t\ttw2.tween_property(node, "scale", Vector3(0.01, 0.01, 0.01), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
\t\t\t\ttw2.tween_callback(node.queue_free)
\t\telse:
\t\t\tc["trust"] = maxf(0.0, float(c["trust"]) - delta * 0.5)
\t\t\tnode.position.y = float(c["ground_y"]) + sin(_t * 2.0) * 0.02

'''
rep("# ------------------------------------------------------------------ battle buddy (ROUND 9)", COMPANIONS + "# ------------------------------------------------------------------ battle buddy (ROUND 9)")

# buddy refactor: shared clear + companion buddy + mastered sparkle
rep("""func set_buddy(type_id: String) -> void:
\tif _buddy != null and is_instance_valid(_buddy):
\t\t_buddy.queue_free()
\t_buddy = null
\t_buddy_type = ""
\t_buddy_skill = ""
""", """func _clear_buddy() -> void:
\tif _buddy != null and is_instance_valid(_buddy):
\t\t_buddy.queue_free()
\t_buddy = null
\t_buddy_type = ""
\t_buddy_skill = ""
\t_buddy_mastered = false

func set_buddy(type_id: String) -> void:
\t_clear_buddy()
""")
rep("""func buddy_type() -> String:
\treturn _buddy_type
""", """func buddy_type() -> String:
\treturn _buddy_type

func buddy_mastered() -> bool:
\treturn _buddy != null and is_instance_valid(_buddy) and _buddy_mastered

## A Companion Puffle as the battle buddy (DESIGN §6): the chosen
## companion follows with its own type skill; a MASTERED companion
## also carries the Mastered Sparkle (bonus coins + glow bursts,
## an effect layer) and wears its crown of light.
func set_companion_buddy(dex_id: String, data: Dictionary, mastered: bool) -> void:
\t_clear_buddy()
\t_buddy = Node3D.new()
\tvar vis := _companion_visual(data, mastered)
\t_buddy.add_child(vis)
\t_buddy.scale = Vector3(0.92, 0.92, 0.92)
\tvar bear := _player()
\t_buddy.position = (bear.global_position + Vector3(1.2, 0, 0.8)) if bear != null else Vector3.ZERO
\tadd_child(_buddy)
\t_buddy_type = dex_id
\t_buddy_skill = String(data.get("skill_key", "cheer"))
\t_buddy_mastered = mastered
\t_buddy_cd = 2.5
\t_sparkle_cd = 6.0
""")
rep("""\t_buddy.rotation.y = lerp_angle(_buddy.rotation.y, yaw, delta * 8.0)
\t# ---- the skill, auto-used on its cooldown ----
""", """\t_buddy.rotation.y = lerp_angle(_buddy.rotation.y, yaw, delta * 8.0)
\t# ---- Mastered Sparkle (companions): a glow-trail shimmer and,
\t# every little while, a bonus treat coin found along the way ----
\tif _buddy_mastered:
\t\t_trail_cd -= delta
\t\tif _trail_cd <= 0.0:
\t\t\t_trail_cd = 0.55
\t\t\t_burst(_buddy.global_position + Vector3(0, 0.35, 0), Color(1.0, 0.85, 0.3), 1)
\t\t_sparkle_cd -= delta
\t\tif _sparkle_cd <= 0.0:
\t\t\t_sparkle_cd = 8.0
\t\t\t_make_pickup("coin", _buddy.global_position + Vector3(0, 0.75, 0))
\t\t\t_burst(_buddy.global_position + Vector3(0, 0.5, 0), Color(1.0, 0.85, 0.3), 7)
\t# ---- the skill, auto-used on its cooldown ----
""")
rep("\t_update_wilds(delta)\n\t_update_buddy(delta)\n", "\t_update_wilds(delta)\n\t_update_companions(delta)\n\t_update_buddy(delta)\n")
open(p, 'w').write(s)
print("course patched ok")
