class_name SBRUtil
extends RefCounted
## Shared material / mesh helpers for the Super Bear Run 3D proof.

static var _outline_shader: Shader = null

static func outline_shader() -> Shader:
	if _outline_shader == null:
		_outline_shader = load("res://assets/outline.gdshader")
	return _outline_shader

static func mat(color: Color, roughness: float = 0.85, emission: float = 0.0, cull_disabled: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	if cull_disabled:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

static func outlined_mat(color: Color, width: float = 0.012, roughness: float = 0.85) -> StandardMaterial3D:
	var m := mat(color, roughness)
	var o := ShaderMaterial.new()
	o.shader = outline_shader()
	o.set_shader_parameter("width", width)
	o.set_shader_parameter("color", Color(0.13, 0.07, 0.03, 1.0))
	m.next_pass = o
	return m

static func box(size: Vector3, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = material
	return mi

static func sphere(radius: float, material: Material, scale: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	s.radial_segments = 24
	s.rings = 16
	mi.mesh = s
	mi.material_override = material
	mi.scale = scale
	return mi

static func cylinder(r_top: float, r_bottom: float, height: float, material: Material, segments: int = 24) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r_top
	c.bottom_radius = r_bottom
	c.height = height
	c.radial_segments = segments
	mi.mesh = c
	mi.material_override = material
	return mi

## Flat 5-point star prism in the XY plane, extruded along Z. Point at top.
static func star_mesh(r_out: float, r_in: float, depth: float) -> ArrayMesh:
	var pts: Array[Vector2] = []
	for i in range(10):
		var ang := PI / 2.0 + float(i) * PI / 5.0
		var r := r_out if i % 2 == 0 else r_in
		pts.append(Vector2(cos(ang), sin(ang)) * r)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var hd := depth * 0.5
	for i in range(10):
		var a := pts[i]
		var b := pts[(i + 1) % 10]
		verts.append_array([Vector3(0, 0, hd), Vector3(a.x, a.y, hd), Vector3(b.x, b.y, hd)])
		normals.append_array([Vector3(0, 0, 1), Vector3(0, 0, 1), Vector3(0, 0, 1)])
	for i in range(10):
		var a := pts[i]
		var b := pts[(i + 1) % 10]
		verts.append_array([Vector3(0, 0, -hd), Vector3(b.x, b.y, -hd), Vector3(a.x, a.y, -hd)])
		normals.append_array([Vector3(0, 0, -1), Vector3(0, 0, -1), Vector3(0, 0, -1)])
	for i in range(10):
		var a := pts[i]
		var b := pts[(i + 1) % 10]
		var edge := b - a
		var n := Vector3(edge.y, -edge.x, 0).normalized()
		var af := Vector3(a.x, a.y, hd)
		var bf := Vector3(b.x, b.y, hd)
		var ab := Vector3(a.x, a.y, -hd)
		var bb := Vector3(b.x, b.y, -hd)
		verts.append_array([af, bf, bb, af, bb, ab])
		for k in range(6):
			normals.append(n)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
