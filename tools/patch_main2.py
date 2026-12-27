p = '/home/hatch/workspace/sbr-sprite-puffles/scripts/main.gd'
s = open(p).read()
def rep(old, new, n=1):
    global s
    assert s.count(old) >= 1, old[:70]
    s = s.replace(old, new, n)

rep("""	# catch a wild puffle with a tossed Honey Orb (Bobble, calm),
""", """	# ================= COMPANION PUFFLES (sprite rollout) =================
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
	player.global_position = Vector3(bridge_home.x - 2.2, bridge_home.y + 0.3, bridge_home.z)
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
	# RAISE one (adventuring bond — the same grant the coin/flag
	# hooks use), then the GLITCH DUET at the Nest masters BOTH
	set_buddy("comp_dripple_classic")
	_grant_buddy_bond(BOND_MAX)
	var pair_ready := false
	var bonds_seen: Array = []
	for ind in companion_individuals("comp_dripple_classic"):
		bonds_seen.append(int(ind["bond"]))
		if int(ind["bond"]) >= BOND_MAX:
			pair_ready = true
	pair_ready = pair_ready and bonds_seen.has(0)
	player.global_position = (course.call("nest_position") as Vector3) + Vector3(0, 0.3, 1.0)
	player.velocity = Vector3.ZERO
	for i in range(15):
		await get_tree().physics_frame
	var duet_ok := play_static_duet()
	var all_mastered := duet_ok and _mastered_ids.has("comp_dripple_classic")
	for ind in companion_individuals("comp_dripple_classic"):
		all_mastered = all_mastered and bool(ind["mastered"])
	print("SMOKE glitch_duet=", all_mastered, " pair_ready=", pair_ready, " bonds=", bonds_seen)
	# the Mastered companion as battle buddy, Sparkle and all
	set_buddy("comp_dripple_classic")
	for i in range(10):
		await get_tree().physics_frame
	print("SMOKE mastered_buddy=", String(course.call("buddy_type")) == "comp_dripple_classic" and bool(course.call("buddy_mastered")),
		" buddy=", course.call("buddy_type"), " mastered=", course.call("buddy_mastered"))
	# bonus accounting: total includes the 4 companion spots; the
	# flag (checked below) never asks for any of them
	print("SMOKE companion_bonus_total=", _puffle_total == 7, " total=", _puffle_total)
	# catch a wild puffle with a tossed Honey Orb (Bobble, calm),
""")

rep("""## ROUND 9: stand the bear still, south of a wild puffle, and toss
""", """## COMPANIONS: stand the bear still near a wild companion's home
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
""")

rep("""	print("CAPTURE_DONE")
""", """	# ---- COMPANION PUFFLES shots (sprite rollout) ----
	# 28: the wild Dripple in the Den Tunnel tube — the real GLB
	_dex_panel.visible = false
	await _stage(Vector3(0, 2.85, -41.4), PI)
	await _take(Vector3(2.1, 4.1, -41.8), Vector3(0, 3.1, -44.2), out + "/3d-proof-companion-tunnel.png")
	# 29: the Glitch Nest on the secret ledge — stage a young + a
	# raised Dripple, play the duet, and shoot the Mastered buddy
	# (crown of light + sparkle) beside the bear at the Nest
	_on_companion_extracted("comp_dripple_classic", "tube")
	_on_companion_extracted("comp_dripple_classic", "tube")
	set_buddy("comp_dripple_classic")
	_grant_buddy_bond(BOND_MAX)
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
""")
open(p, 'w').write(s)
print("main patched part 2 ok")
