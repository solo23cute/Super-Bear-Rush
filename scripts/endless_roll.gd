class_name EndlessRoll
extends Node3D
## Endless Roll: Super Bear Rush's true endless rolling mode.
##
## The bear stays tucked and rolls down a track that streams forever:
## six ground segments recycle from back to front as the bear advances,
## the biome band changes every 350 m (the game's own 18 catalog
## biomes), and the roll speed scale creeps up the farther the bear
## gets. The run ends when the bear falls off the track or touches a
## bramble hazard. Score is distance; the best distance is kept in the
## local profile by main.gd. No finish line, no server, no cost.
##
## The track is built far from the adventure course (x = 600) so the
## two never collide.

signal coin_collected
signal run_ended(distance: float)

const TRACK_X := 600.0
const SPAWN := Vector3(TRACK_X, 0.4, 4.0)
const SEG_LEN := 60.0
const SEG_COUNT := 6
const TRACK_HALF := 7.0
const BAND_LEN := 350.0

## Ground / decor paint per biome key, in the game's own style.
const BAND_PAINT := {
	"normal": [Color(0.45, 0.72, 0.35), Color(0.30, 0.55, 0.25)],
	"fire": [Color(0.45, 0.22, 0.16), Color(1.0, 0.45, 0.10)],
	"water": [Color(0.85, 0.75, 0.50), Color(0.25, 0.60, 0.85)],
	"electric": [Color(0.30, 0.30, 0.38), Color(1.0, 0.85, 0.25)],
	"grass": [Color(0.30, 0.62, 0.30), Color(0.55, 0.85, 0.40)],
	"ice": [Color(0.82, 0.90, 0.97), Color(0.55, 0.75, 0.95)],
	"fighting": [Color(0.62, 0.45, 0.32), Color(0.85, 0.35, 0.20)],
	"poison": [Color(0.38, 0.30, 0.45), Color(0.60, 0.35, 0.75)],
	"ground": [Color(0.76, 0.60, 0.38), Color(0.90, 0.70, 0.40)],
	"flying": [Color(0.70, 0.82, 0.95), Color(1.0, 1.0, 1.0)],
	"psychic": [Color(0.55, 0.40, 0.65), Color(0.95, 0.60, 0.90)],
	"bug": [Color(0.50, 0.65, 0.30), Color(0.75, 0.85, 0.35)],
	"rock": [Color(0.55, 0.52, 0.50), Color(0.75, 0.70, 0.62)],
	"ghost": [Color(0.30, 0.30, 0.42), Color(0.60, 0.65, 0.85)],
	"dragon": [Color(0.35, 0.45, 0.55), Color(0.95, 0.60, 0.25)],
	"dark": [Color(0.22, 0.22, 0.28), Color(0.50, 0.45, 0.70)],
	"steel": [Color(0.55, 0.58, 0.62), Color(0.80, 0.85, 0.90)],
	"fairy": [Color(0.95, 0.75, 0.85), Color(1.0, 0.55, 0.75)],
}

var active := false
var distance := 0.0
var band_name := ""

var _player: Node3D = null
var _segments: Array = [] # each: {root, center_z, ground_mi, decor: [], items: []}
var _biomes: Array = [] # [{key, name}] from the world climate catalog
var _rng := RandomNumberGenerator.new()
var _coin_mat: Material
var _hazard_mat: Material
var _edge_mat: Material

func _init() -> void:
	_rng.randomize()
	_coin_mat = SBRUtil.mat(Color(1.0, 0.80, 0.20), 0.3, 1.1)
	_hazard_mat = SBRUtil.mat(Color(0.35, 0.16, 0.22), 0.6, 0.25)
	_edge_mat = SBRUtil.mat(Color(0.96, 0.90, 0.74), 0.7)
	_load_biomes()

func _load_biomes() -> void:
	_biomes.clear()
	var path := "res://assets/world_climate_catalog.json"
	if FileAccess.file_exists(path):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary:
			for entry in parsed.get("spritehollow_type_biomes", []):
				if entry is Dictionary and entry.has("key") and entry.has("name"):
					_biomes.append({"key": String(entry["key"]), "name": String(entry["name"])})
	if _biomes.is_empty():
		_biomes.append({"key": "normal", "name": "Wildmeadow"})

func biome_for_distance(d: float) -> Dictionary:
	var band := int(maxf(0.0, d) / BAND_LEN)
	return _biomes[band % _biomes.size()]

## The roll speed scale at a distance: 1.0 at the start, creeping up
## to 1.9x deep into a run. main.gd applies it to the player.
static func speed_scale_for_distance(d: float) -> float:
	return 1.0 + minf(0.9, maxf(0.0, d) / 2500.0)

func begin(player: Node3D) -> void:
	stop()
	_player = player
	distance = 0.0
	active = true
	for i in range(SEG_COUNT):
		var center_z := 6.0 - SEG_LEN * (float(i) + 0.5)
		_segments.append(_make_segment(center_z))
	band_name = String(biome_for_distance(0.0)["name"])
	if player != null:
		player.global_position = SPAWN
		player.velocity = Vector3.ZERO

func stop() -> void:
	active = false
	for seg in _segments:
		(seg["root"] as Node).queue_free()
	_segments.clear()
	_player = null

func segment_count() -> int:
	return _segments.size()

func _physics_process(_delta: float) -> void:
	if not active or _player == null or not is_instance_valid(_player):
		return
	var pz := _player.global_position.z
	distance = maxf(distance, SPAWN.z - pz)
	band_name = String(biome_for_distance(distance)["name"])
	# recycle: once the bear passes the front segment's centre, move the
	# rearmost segment to the front and re-dress it for its new band
	var front_center := 1e9
	var back_seg: Dictionary = {}
	var back_center := -1e9
	for seg in _segments:
		var cz := float(seg["center_z"])
		front_center = minf(front_center, cz)
		if cz > back_center:
			back_center = cz
			back_seg = seg
	if pz < front_center + SEG_LEN * 0.5 and not back_seg.is_empty():
		var new_center := front_center - SEG_LEN
		back_seg["center_z"] = new_center
		(back_seg["root"] as Node3D).position = Vector3(TRACK_X, 0, new_center)
		_dress_segment(back_seg, new_center)
	# falling off the world ends the run
	if _player.global_position.y < -3.0:
		_end_run()

func _end_run() -> void:
	if not active:
		return
	active = false
	run_ended.emit(distance)

func _make_segment(center_z: float) -> Dictionary:
	var root := Node3D.new()
	root.position = Vector3(TRACK_X, 0, center_z)
	add_child(root)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(TRACK_HALF * 2.0 + 0.6, 0.5, SEG_LEN)
	shape.shape = box
	shape.position = Vector3(0, -0.25, 0)
	body.add_child(shape)
	root.add_child(body)
	var ground := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(TRACK_HALF * 2.0 + 0.6, 0.5, SEG_LEN)
	ground.mesh = gm
	ground.position = Vector3(0, -0.25, 0)
	root.add_child(ground)
	for side in [-1.0, 1.0]:
		var edge := MeshInstance3D.new()
		var em := BoxMesh.new()
		em.size = Vector3(0.35, 0.07, SEG_LEN)
		edge.mesh = em
		edge.material_override = _edge_mat
		edge.position = Vector3(side * (TRACK_HALF - 0.1), 0.035, 0)
		root.add_child(edge)
	var seg := {"root": root, "center_z": center_z, "ground": ground, "items": [] as Array}
	_dress_segment(seg, center_z)
	return seg

## Paint a segment for the biome band at its front edge and scatter its
## coins, hazards and side decor. Called on build and on every recycle.
func _dress_segment(seg: Dictionary, center_z: float) -> void:
	var front_z := center_z - SEG_LEN * 0.5
	var biome := biome_for_distance(SPAWN.z - front_z)
	var paint: Array = BAND_PAINT.get(String(biome["key"]), BAND_PAINT["normal"])
	var ground := seg["ground"] as MeshInstance3D
	ground.material_override = SBRUtil.mat(paint[0], 0.9)
	var root := seg["root"] as Node3D
	for item in seg["items"]:
		if is_instance_valid(item):
			(item as Node).queue_free()
	var items: Array = []
	seg["items"] = items
	# side decor: simple trees/rocks in the band's accent colour
	for i in range(3):
		var side := -1.0 if i % 2 == 0 else 1.0
		var decor := MeshInstance3D.new()
		if i == 1:
			var sm := SphereMesh.new()
			sm.radius = 0.9
			sm.height = 1.8
			decor.mesh = sm
			decor.position = Vector3(side * (TRACK_HALF + 2.6), 0.8, _rng.randf_range(-SEG_LEN * 0.4, SEG_LEN * 0.4))
		else:
			var cm := CylinderMesh.new()
			cm.top_radius = 0.05
			cm.bottom_radius = 0.85
			cm.height = 2.4
			decor.mesh = cm
			decor.position = Vector3(side * (TRACK_HALF + 2.2), 1.2, _rng.randf_range(-SEG_LEN * 0.4, SEG_LEN * 0.4))
		decor.material_override = SBRUtil.mat(paint[1], 0.8)
		root.add_child(decor)
		items.append(decor)
	# coins: a short run of coins in one lane
	if _rng.randf() < 0.85:
		var lane_x := _rng.randf_range(-TRACK_HALF + 1.5, TRACK_HALF - 1.5)
		var start_z := _rng.randf_range(-SEG_LEN * 0.35, SEG_LEN * 0.1)
		for i in range(4):
			var coin := _make_area(Vector3(lane_x, 0.85, start_z - float(i) * 2.2), true)
			root.add_child(coin)
			items.append(coin)
	# hazards: bramble spikes to dodge (never in the opening stretch)
	if center_z < -SEG_LEN:
		var count := 1 if _rng.randf() < 0.6 else 2
		for i in range(count):
			var hz := _make_area(Vector3(_rng.randf_range(-TRACK_HALF + 1.2, TRACK_HALF - 1.2), 0.0, _rng.randf_range(-SEG_LEN * 0.42, SEG_LEN * 0.42)), false)
			root.add_child(hz)
			items.append(hz)

func _make_area(at: Vector3, is_coin: bool) -> Area3D:
	var area := Area3D.new()
	area.position = at
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.75 if is_coin else 0.85
	shape.shape = sphere
	shape.position = Vector3(0, 0.5, 0) if not is_coin else Vector3.ZERO
	area.add_child(shape)
	if is_coin:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.32
		sm.height = 0.64
		mi.mesh = sm
		mi.material_override = _coin_mat
		area.add_child(mi)
		area.body_entered.connect(_on_coin_body.bind(area))
	else:
		for i in range(3):
			var cone := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.02
			cm.bottom_radius = 0.30
			cm.height = 1.0
			cone.mesh = cm
			cone.material_override = _hazard_mat
			cone.position = Vector3(float(i - 1) * 0.38, 0.5, 0)
			area.add_child(cone)
		area.body_entered.connect(_on_hazard_body)
	return area

func _on_coin_body(body: Node3D, area: Area3D) -> void:
	if not active or body == null or not body.is_in_group("player"):
		return
	area.queue_free()
	coin_collected.emit()

func _on_hazard_body(body: Node3D) -> void:
	if not active or body == null or not body.is_in_group("player"):
		return
	_end_run()
