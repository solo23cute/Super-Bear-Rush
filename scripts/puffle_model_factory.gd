extends RefCounted
class_name PuffleModelFactory
## Shared 3D familiar factory. One reusable GLB archetype is selected per
## SpriteHollow family; species-specific palette and rarity effects are applied
## at runtime so 9,000 species do not require 9,000 model files.

const REGISTRY_PATH := "res://assets/puffle_model_registry.json"
const MODEL_ROOT := "res://assets/puffles/models/"
var _registry: Dictionary = {}
var _family_assignments: Array = []
var _model_cache: Dictionary = {}

func _init() -> void:
	var raw := FileAccess.get_file_as_string(REGISTRY_PATH)
	var parsed = JSON.parse_string(raw)
	if parsed is Dictionary:
		_registry = parsed
		_family_assignments = _registry.get("family_assignments", [])

func validate_model_library() -> Dictionary:
	var missing: Array[String] = []
	var model_ids: Dictionary = {}
	for family in _family_assignments:
		var model_id := String(family.get("model_id", ""))
		model_ids[model_id] = true
	for model_id in model_ids:
		var path := MODEL_ROOT + String(model_id) + ".glb"
		if not ResourceLoader.exists(path) or not (load(path) is PackedScene):
			missing.append(path)
	return {"ok": _family_assignments.size() == 300 and missing.is_empty(),
		"families": _family_assignments.size(), "models": model_ids.size(), "missing": missing}

func build_for_species(species_id: int, family_id: int = -1, rarity: String = "common") -> Node3D:
	var safe_id := clampi(species_id, 1, 1000000)
	var resolved_family := family_id if family_id > 0 else ((safe_id - 1) % 300) + 1
	if resolved_family > _family_assignments.size():
		resolved_family = ((resolved_family - 1) % 300) + 1
	var family: Dictionary = _family_assignments[resolved_family - 1]
	var model_id := String(family.get("model_id", "puffle"))
	var body_tint := Color.html(String(family.get("body_tint", "#8ab4ff")))
	var accent_tint := Color.html(String(family.get("accent_tint", "#c9a7ff")))
	var visual := _load_glb(model_id)
	if visual == null:
		visual = _make_sprite_fallback(body_tint, accent_tint)
	else:
		_apply_species_palette(visual, body_tint, accent_tint, rarity)
	visual.set_meta("species_id", safe_id)
	visual.set_meta("family_id", resolved_family)
	visual.set_meta("model_archetype", model_id)
	visual.set_meta("rarity", rarity)
	return visual

func _load_glb(model_id: String) -> Node3D:
	if _model_cache.has(model_id):
		var cached: PackedScene = _model_cache[model_id]
		return cached.instantiate() as Node3D if cached != null else null
	# GLBs are imported directly from the Candy Rush / Puffle Rush source
	# repositories and loaded as PackedScenes by Godot's resource importer.
	var path := MODEL_ROOT + model_id + ".glb"
	if ResourceLoader.exists(path):
		var packed := load(path) as PackedScene
		if packed != null:
			_model_cache[model_id] = packed
			return packed.instantiate() as Node3D
	# Backward-compatible fallback for older base64 model bundles.
	var legacy_path := "res://assets/companions/candy_rush/" + model_id + ".glb.b64"
	if FileAccess.file_exists(legacy_path):
		var file := FileAccess.open(legacy_path, FileAccess.READ)
		if file != null:
			var raw := Marshalls.base64_to_raw(file.get_as_text().strip_edges())
			if not raw.is_empty():
				var document := GLTFDocument.new()
				var state := GLTFState.new()
				if document.append_from_buffer(raw, "", state) == OK:
					var scene := document.generate_scene(state) as Node3D
					if scene != null:
						var packed_legacy := PackedScene.new()
						if packed_legacy.pack(scene) == OK:
							_model_cache[model_id] = packed_legacy
						return scene
	_model_cache[model_id] = null
	return null

func _apply_species_palette(root: Node, body: Color, accent: Color, rarity: String) -> void:
	var glow := rarity in ["mythic", "ancient", "divine", "cosmic", "celestial"]
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		for child in node.get_children():
			stack.append(child)
		if node is MeshInstance3D:
			var mesh_node := node as MeshInstance3D
			if mesh_node.mesh == null:
				continue
			for surface_index in range(mesh_node.mesh.get_surface_count()):
				var source := mesh_node.get_surface_override_material(surface_index)
				if source == null:
					source = mesh_node.get_active_material(surface_index)
				if source is StandardMaterial3D:
					var material := (source as StandardMaterial3D).duplicate() as StandardMaterial3D
					material.albedo_color = material.albedo_color.lerp(body, 0.28)
					if glow:
						material.emission_enabled = true
						material.emission = accent
						material.emission_energy_multiplier = 0.32
					mesh_node.set_surface_override_material(surface_index, material)

func _make_sprite_fallback(body_color: Color, accent_color: Color) -> Node3D:
	var root := Node3D.new()
	var body := MeshInstance3D.new()
	var body_mesh := SphereMesh.new()
	body_mesh.radius = 0.48
	body_mesh.height = 0.94
	body_mesh.radial_segments = 24
	body_mesh.rings = 16
	body.mesh = body_mesh
	var body_material := StandardMaterial3D.new()
	body_material.albedo_color = body_color
	body_material.roughness = 0.82
	body_material.subsurf_scatter_enabled = true
	body_material.subsurf_scatter_strength = 0.12
	body.material_override = body_material
	root.add_child(body)
	for eye_x in [-0.16, 0.16]:
		_add_sphere(root, Vector3(eye_x, 0.09, 0.405), Vector3(0.09, 0.105, 0.055), Color(1, 1, 1))
		_add_sphere(root, Vector3(eye_x, 0.085, 0.455), Vector3(0.043, 0.06, 0.025), Color(0.09, 0.07, 0.13))
		_add_sphere(root, Vector3(eye_x - 0.014, 0.112, 0.477), Vector3(0.016, 0.018, 0.01), Color(1, 1, 1))
	_add_sphere(root, Vector3(-0.25, -0.06, 0.34), Vector3(0.075, 0.045, 0.025), Color(1.0, 0.58, 0.68, 0.8))
	_add_sphere(root, Vector3(0.25, -0.06, 0.34), Vector3(0.075, 0.045, 0.025), Color(1.0, 0.58, 0.68, 0.8))
	_add_sphere(root, Vector3(0, -0.055, 0.46), Vector3(0.055, 0.035, 0.025), accent_color)
	_add_fur_fringe(root, body_color, accent_color)
	_add_crystal_headpiece(root, accent_color)
	return root

func _add_fur_fringe(root: Node3D, body_color: Color, accent_color: Color) -> void:
	var multi := MultiMesh.new()
	var fluff_mesh := SphereMesh.new()
	fluff_mesh.radius = 0.5
	fluff_mesh.height = 1.0
	fluff_mesh.radial_segments = 6
	fluff_mesh.rings = 4
	multi.mesh = fluff_mesh
	multi.transform_format = MultiMesh.TRANSFORM_3D
	var transforms: Array[Transform3D] = []
	for i in range(84):
		var yy := 1.0 - (float(i) / 83.0) * 2.0
		var ring := sqrt(maxf(0.0, 1.0 - yy * yy))
		var angle := float(i) * 2.399963
		var direction := Vector3(cos(angle) * ring, yy, sin(angle) * ring).normalized()
		if direction.z > 0.34 and direction.y > -0.5 and direction.y < 0.76:
			continue
		var position := direction * 0.465
		var tint := body_color.lerp(accent_color, 0.18 if i % 5 == 0 else 0.08)
		var scale_value := 0.075 if i % 4 == 0 else 0.058
		transforms.append(Transform3D(Basis().scaled(Vector3.ONE * scale_value), position))
	multi.instance_count = transforms.size()
	for i in range(transforms.size()):
		multi.set_instance_transform(i, transforms[i])
	var fringe := MultiMeshInstance3D.new()
	fringe.multimesh = multi
	var material := StandardMaterial3D.new()
	material.albedo_color = body_color.lerp(accent_color, 0.14)
	material.roughness = 0.95
	fringe.material_override = material
	root.add_child(fringe)

func _add_crystal_headpiece(root: Node3D, accent_color: Color) -> void:
	var crystal := MeshInstance3D.new()
	var gem := PrismMesh.new()
	gem.size = Vector3(0.16, 0.24, 0.12)
	crystal.mesh = gem
	crystal.position = Vector3(0, 0.49, 0.02)
	crystal.rotation.z = PI
	var material := StandardMaterial3D.new()
	material.albedo_color = accent_color
	material.metallic = 0.22
	material.roughness = 0.2
	material.emission_enabled = true
	material.emission = accent_color
	material.emission_energy_multiplier = 0.24
	crystal.material_override = material
	root.add_child(crystal)

func _add_sphere(parent: Node3D, at: Vector3, scale_value: Vector3, color: Color) -> void:
	var node := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = 12
	sphere.rings = 8
	node.mesh = sphere
	node.position = at
	node.scale = scale_value
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.36
	node.material_override = material
	parent.add_child(node)
