extends RefCounted
class_name PuffleModelFactory
## Shared 3D familiar factory. One reusable GLB archetype is selected per
## SpriteHollow family; species-specific palette and rarity effects are applied
## at runtime so 9,000 species do not require 9,000 model files.

const REGISTRY_PATH := "res://assets/puffle_model_registry.json"
const MODEL_ROOT := "res://assets/companions/candy_rush/"
var _registry: Dictionary = {}
var _family_assignments: Array = []
var _model_cache: Dictionary = {}

func _init() -> void:
	var raw := FileAccess.get_file_as_string(REGISTRY_PATH)
	var parsed = JSON.parse_string(raw)
	if parsed is Dictionary:
		_registry = parsed
		_family_assignments = _registry.get("family_assignments", [])

func build_for_species(species_id: int, family_id: int = -1, rarity: String = "common") -> Node3D:
	var safe_id := clampi(species_id, 1, 9000)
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
	var path := MODEL_ROOT + model_id + ".glb.b64"
	if not FileAccess.file_exists(path):
		_model_cache[model_id] = null
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var raw := Marshalls.base64_to_raw(file.get_as_text().strip_edges())
	if raw.is_empty():
		return null
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	if document.append_from_buffer(raw, "", state) != OK:
		push_warning("Could not import Puffle model archetype: " + model_id)
		return null
	var scene := document.generate_scene(state) as Node3D
	if scene == null:
		return null
	var packed := PackedScene.new()
	if packed.pack(scene) == OK:
		_model_cache[model_id] = packed
	return scene

func _apply_species_palette(root: Node, body: Color, accent: Color, rarity: String) -> void:
	var glow := rarity in ["mythic", "ancient", "divine", "cosmic", "celestial"]
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node := stack.pop_back()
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
	_add_sphere(root, Vector3(0, -0.055, 0.46), Vector3(0.055, 0.035, 0.025), accent_color)
	_add_sphere(root, Vector3(0, 0.48, 0), Vector3(0.09, 0.19, 0.09), accent_color)
	return root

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
