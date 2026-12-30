class_name BearTrail
extends Node3D
## The bear's painted ground trail: a ribbon mesh laid on the ground
## behind the bear while it runs or rolls, in the style of the equipped
## trail (see BearStyle). Points are fed from the player's physics step;
## the ribbon is rebuilt each visual frame with a taper and fade toward
## the tail. Fire trails flicker, lightning trails zig-zag, the rainbow
## trail cycles its hue along its length.

const MAX_POINTS := 110
const POINT_SPACING := 0.35

var _points: Array[Vector3] = []
var _style: Dictionary = {}
var _mi: MeshInstance3D
var _time := 0.0
var _fed_recently := false

func _init() -> void:
	top_level = true # the ribbon lives in world space, not bear space

func _ready() -> void:
	_mi = MeshInstance3D.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mi.material_override = m
	add_child(_mi)

## Equip a trail definition from BearStyle (empty dict = no trail).
func set_style(def: Dictionary) -> void:
	_style = def
	_points.clear()
	_rebuild()

func clear() -> void:
	_points.clear()
	_rebuild()

func point_count() -> int:
	return _points.size()

## Called from the player's physics step. `active` is true while the
## bear is on the ground and moving (running or tucked and rolling).
func feed(pos: Vector3, active: bool) -> void:
	_fed_recently = active
	if _style.is_empty():
		return
	if active:
		var p := pos + Vector3(0, 0.07, 0)
		if _points.is_empty() or p.distance_to(_points[_points.size() - 1]) >= POINT_SPACING:
			_points.append(p)
			while _points.size() > MAX_POINTS:
				_points.pop_front()

func _process(delta: float) -> void:
	_time += delta
	if not _fed_recently and not _points.is_empty():
		# the bear stopped: the paint dries up from the tail
		_points.pop_front()
		if not _points.is_empty():
			_points.pop_front()
	_rebuild()

func _rebuild() -> void:
	if _mi == null:
		return
	var n := _points.size()
	if n < 2 or _style.is_empty():
		_mi.mesh = null
		return
	var colors: Array = _style.get("colors", [Color.WHITE])
	var base_width := float(_style.get("width", 0.55))
	var kind := String(_style.get("style", "ribbon"))
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for i in range(n):
		var t := float(i) / float(n - 1) # 0 at the tail, 1 at the bear
		var p := _points[i]
		var p_prev := _points[maxi(0, i - 1)]
		var p_next := _points[mini(n - 1, i + 1)]
		var dir := p_next - p_prev
		dir.y = 0.0
		if dir.length() < 0.001:
			dir = Vector3(0, 0, 1)
		dir = dir.normalized()
		var perp := Vector3(-dir.z, 0, dir.x)
		var w := base_width * (0.30 + 0.70 * t)
		var alpha := pow(t, 1.4) * 0.85
		var col: Color = colors[i % colors.size()]
		var zig := Vector3.ZERO
		if kind == "fire":
			w *= 0.85 + 0.30 * sin(float(i) * 1.9 + _time * 19.0)
			alpha *= 0.85 + 0.15 * sin(_time * 23.0 + float(i) * 2.1)
		elif kind == "lightning":
			zig = perp * (0.15 if i % 2 == 0 else -0.15) * t
		elif kind == "rainbow":
			col = Color.from_hsv(fmod(float(i) * 0.045 + _time * 0.25, 1.0), 0.75, 1.0)
		col.a = alpha
		verts.append(p + zig + perp * (w * 0.5))
		verts.append(p + zig - perp * (w * 0.5))
		cols.append(col)
		cols.append(col)
		if i > 0:
			var a := (i - 1) * 2
			idx.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_mi.mesh = mesh
