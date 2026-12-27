extends RefCounted
## Shared, cached Puffle model library for SpriteHollow's 300 families / 9,000 species.
## Base GLBs are imported from Candy Rush and Puffle Rush. Species are instantiated
## on demand; the entire bestiary is never loaded into memory at startup.

const CATALOG_PATH := "res://assets/puffles/puffle_model_library.json"
static var _loaded := false
static var _catalog: Dictionary = {}
static var _families: Dictionary = {}
static var _scenes: Dictionary = {}

static func _ensure_catalog() -> bool:
	if _loaded:
		return not _families.is_empty()
	if not FileAccess.file_exists(CATALOG_PATH):
		push_warning("Puffle model catalog is missing: " + CATALOG_PATH)
		_loaded = true
		return false
	var file := FileAccess.open(CATALOG_PATH, FileAccess.READ)
	if file == null:
		_loaded = true
		return false
	var parsed = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		_catalog = parsed
		for row in _catalog.get("family_model_assignments", []):
			if row is Dictionary:
				_families[int(row.get("id", 0))] = row
	_loaded = true
	return not _families.is_empty()

static func validate_library() -> Dictionary:
	if not _ensure_catalog():
		return {"ok": false, "families": 0, "models": 0, "missing": ["catalog"]}
	var paths: Dictionary = {}
	var missing: Array[String] = []
	for family_id in _families:
		var family: Dictionary = _families[family_id]
		var path := "res://assets/puffles/models/" + String(family.get("model", ""))
		paths[path] = true
		if not ResourceLoader.exists(path):
			missing.append(path)
			continue
		if not _scenes.has(path):
			var packed := load(path) as PackedScene
			if packed == null:
				missing.append(path + " (not a PackedScene)")
			else:
				_scenes[path] = packed
	return {"ok": missing.is_empty() and _families.size() == 300, "families": _families.size(), "models": paths.size(), "missing": missing}

static func instantiate_species(species_id: int, rarity_key: String = "common", partner_family_id: int = 0, third_family_id: int = 0) -> Node3D:
	if species_id < 1 or species_id > 9000 or not _ensure_catalog():
		return null
	var family_id := ((species_id - 1) % 300) + 1
	var family: Dictionary = _families.get(family_id, {})
	if family.is_empty():
		return null
	var model_path := "res://assets/puffles/models/" + String(family.get("model", "puffle_new.glb"))
	var packed: PackedScene = _scenes.get(model_path)
	if packed == null:
		if not ResourceLoader.exists(model_path):
			return null
		packed = load(model_path) as PackedScene
		if packed == null:
			return null
		_scenes[model_path] = packed
	var instance := packed.instantiate() as Node3D
	if instance == null:
		return null
	instance.name = "SpritePuffle_%04d_%s" % [species_id, String(family.get("key", "family"))]
	var accent := Color.from_string(String(family.get("accent", "#8fe4f0")), Color.WHITE)
	var accent2 := Color.from_string(String(family.get("accent2", "#c9a7ff")), Color.WHITE)
	if partner_family_id > 0 and _families.has(partner_family_id):
		var partner: Dictionary = _families[partner_family_id]
		var partner_color := Color.from_string(String(partner.get("accent", "#ffffff")), Color.WHITE)
		accent = accent.lerp(partner_color, 0.38)
	if third_family_id > 0 and _families.has(third_family_id):
		var third: Dictionary = _families[third_family_id]
		accent = accent.lerp(Color.from_string(String(third.get("accent", "#ffffff")), Color.WHITE), 0.25)
	var tint := accent
	if rarity_key in ["rare", "epic", "legendary"]:
		tint = accent.lerp(accent2, 0.32)
	elif rarity_key in ["mythic", "ancient", "divine", "cosmic", "celestial"]:
		tint = accent.lerp(Color(1.0, 0.88, 1.0), 0.48)
	_apply_tint(instance, tint)
	var variation := float((species_id * 37) % 13) / 100.0
	instance.scale = Vector3.ONE * (0.94 + variation)
	instance.set_meta("spritehollow_species_id", species_id)
	instance.set_meta("spritehollow_family_id", family_id)
	instance.set_meta("spritehollow_family", String(family.get("name", "")))
	instance.set_meta("spritehollow_element", String(family.get("element", "normal")))
	instance.set_meta("spritehollow_rarity", rarity_key)
	return instance

static func family_record(family_id: int) -> Dictionary:
	if not _ensure_catalog():
		return {}
	return (_families.get(family_id, {}) as Dictionary).duplicate(true)

static func _apply_tint(root: Node, tint: Color) -> void:
	if root is MeshInstance3D:
		var mesh_instance := root as MeshInstance3D
		if mesh_instance.mesh != null:
			for surface in range(mesh_instance.mesh.get_surface_count()):
				var source := mesh_instance.get_active_material(surface)
				if source is StandardMaterial3D:
					var material := (source as StandardMaterial3D).duplicate() as StandardMaterial3D
					material.albedo_color = material.albedo_color.lerp(tint, 0.28)
					mesh_instance.set_surface_override_material(surface, material)
	for child in root.get_children():
		_apply_tint(child, tint)
