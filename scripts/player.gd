extends CharacterBody3D
## Super Bear Run 3D proof — player controller + bear character.
##
## HONEST NOTE: the bear visual is BUILT FROM GODOT PRIMITIVES (spheres,
## capsules, a torus) art-directed to Solo's approved 2D design: brown bear,
## cream belly, red scarf, red shoes, red inner ears. It is NOT a sculpted
## character model and it has NO rig — all motion is procedural (bob, sway,
## arm/leg swing, squash & stretch) done in this script.
## The vendored Armyverse bear GLB was rejected as the player: it is a
## realistic quadruped wild bear (see report), not this upright character.

const BearTrailScript := preload("res://scripts/bear_trail.gd")

const SPEED := 6.4
const ROLL_SPEED := 9.6 ## tucked roll is faster than running (Puffle-style)
const ACCEL_GROUND := 42.0
const ACCEL_AIR := 16.0
const GRAVITY := 24.0
const JUMP_VEL := 9.8

var input_enabled := true
var auto_forward := false ## smoke-test hook
var celebrating := false
## Rollo features: Endless Roll multiplies the tucked roll speed with
## roll_speed_scale, and endless_steer keeps the bear tucked while the
## player steers with the normal left/right input.
var roll_speed_scale := 1.0
var endless_steer := false
var knockback := Vector3.ZERO
var invuln_until := -1.0
var rolling := false ## tucked into a ball: faster, and rolling HITS enemies
var _roll_idle := 0.0
var _ball: Node3D
var _ball_spin: Node3D

var _visual: Node3D
var _body_group: Node3D
var _head_group: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _facing := 0.0 ## yaw; bear model faces +Z at yaw 0
var _anim_t := 0.0
var _coyote := 0.0
var _jump_buffer := 0.0
var _air_jumps_left := 0
var _was_on_floor := true
var _squash := 0.0 ## seconds left of landing squash

signal power_changed(text: String)
signal health_changed(health: int, max_health: int)
signal health_depleted

var power := "" ## "" | "big" | "fire" | "honey" | "crystal"
var power_left := 0.0 ## seconds left for timed powers (honey)

# ROUND 9 — health: enemy/boss hits that actually land cost a heart.
# A held power still absorbs the hit instead (the old rule); rolling
# still takes no damage at all. Items (course.gd) heal it back.
var max_health := 3
var health := 3
var boost_left := 0.0 ## Honey Star treat / buddy cheer: brief speed-up
var _orbs: Array = []
var _orb_mat: Material
var swimming := false

var _power_scale := 1.0
var _power_scale_target := 1.0
var _ss_current := Vector3.ONE
var _red_mat: Material
var _fur_mat: Material
var _fur_dark_mat: Material
var _belly_mat: Material
var _trail: Node3D
var _fire_mat: Material
var _scarf_parts: Array[MeshInstance3D] = []
var _shoe_parts: Array[MeshInstance3D] = []
var _flame_group: Node3D
var _glow_shell: MeshInstance3D
var _shield_shell: MeshInstance3D
var _honey_light: OmniLight3D
var _sparkles: CPUParticles3D
var _ripple: MeshInstance3D
var _course: Node = null
var _fireballs: Array = []
var _droplets: Array = []
var _splash_mat: Material
var _fireball_mat: Material

func _ready() -> void:
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = 1.30
	shape.shape = cap
	shape.position = Vector3(0, 0.68, 0)
	add_child(shape)
	floor_snap_length = 0.35
	_build_bear()
	_trail = BearTrailScript.new()
	add_child(_trail)

func _build_bear() -> void:
	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	var brown := SBRUtil.outlined_mat(Color(0.42, 0.25, 0.13), 0.016)
	var brown_dark := SBRUtil.outlined_mat(Color(0.33, 0.19, 0.10), 0.016)
	var cream := SBRUtil.outlined_mat(Color(0.96, 0.87, 0.72), 0.012)
	_fur_mat = brown
	_fur_dark_mat = brown_dark
	_belly_mat = cream
	var red := SBRUtil.outlined_mat(Color(0.85, 0.16, 0.16), 0.016)
	var salmon := SBRUtil.outlined_mat(Color(0.92, 0.38, 0.36), 0.008)
	var dark := SBRUtil.outlined_mat(Color(0.10, 0.07, 0.05), 0.006)
	var white := SBRUtil.mat(Color(0.98, 0.98, 0.98), 0.6)
	_red_mat = red
	_fire_mat = SBRUtil.outlined_mat(Color(0.95, 0.30, 0.03), 0.016)
	(_fire_mat as StandardMaterial3D).emission_enabled = true
	(_fire_mat as StandardMaterial3D).emission = Color(0.90, 0.25, 0.02)
	(_fire_mat as StandardMaterial3D).emission_energy_multiplier = 0.35
	_splash_mat = SBRUtil.mat(Color(0.78, 0.93, 1.0), 0.25)
	_fireball_mat = SBRUtil.mat(Color(0.98, 0.45, 0.05), 0.3, 1.3)

	_body_group = Node3D.new()
	_visual.add_child(_body_group)

	# legs on hip pivots (for the run swing)
	_leg_l = _make_leg(Vector3(-0.15, 0.30, 0), brown_dark, red, white)
	_leg_r = _make_leg(Vector3(0.15, 0.30, 0), brown_dark, red, white)
	_body_group.add_child(_leg_l)
	_body_group.add_child(_leg_r)

	# body + belly
	var body := SBRUtil.sphere(0.5, brown, Vector3(0.80, 0.92, 0.66))
	body.position = Vector3(0, 0.62, 0)
	_body_group.add_child(body)
	var belly := SBRUtil.sphere(0.5, cream, Vector3(0.52, 0.64, 0.26))
	belly.position = Vector3(0, 0.56, 0.20)
	_body_group.add_child(belly)

	# arms on shoulder pivots — set OUT from the body in a relaxed A-pose
	# (Solo: arms were hugging the torso; tilts now angle them away, and the
	# wider shoulder offset keeps the swing clear of the belly)
	_arm_l = _make_arm(Vector3(-0.46, 0.84, 0), -0.42, brown)
	_arm_r = _make_arm(Vector3(0.46, 0.84, 0), 0.42, brown)
	_body_group.add_child(_arm_l)
	_body_group.add_child(_arm_r)

	# scarf: chunky ring sitting ON the neck + knot + tail draped on the chest.
	# (Solo: the old slim torus sank into the neck and the tail poked into the
	# belly. The ring is now oversized vs the neck with clearance all round,
	# lightly tilted like cloth, and the tail hangs from the knot down the
	# chest front, floating just off the surface — checked from all angles.)
	var scarf_ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.35
	torus.outer_radius = 0.545
	torus.rings = 28
	torus.ring_segments = 12
	scarf_ring.mesh = torus
	scarf_ring.material_override = red
	scarf_ring.position = Vector3(0, 1.03, 0)
	scarf_ring.rotation = Vector3(0.12, 0, 0.04)
	scarf_ring.scale = Vector3(1, 0.85, 0.85)
	_body_group.add_child(scarf_ring)
	_scarf_parts.append(scarf_ring)
	var knot := SBRUtil.sphere(0.085, red)
	knot.position = Vector3(0.19, 0.99, 0.345)
	_body_group.add_child(knot)
	_scarf_parts.append(knot)
	var tail := SBRUtil.box(Vector3(0.15, 0.34, 0.05), red)
	tail.position = Vector3(0.19, 0.79, 0.38)
	tail.rotation = Vector3(-0.125, 0, -0.07)
	_body_group.add_child(tail)
	_scarf_parts.append(tail)

	# head group
	_head_group = Node3D.new()
	_head_group.position = Vector3(0, 1.16, 0)
	_body_group.add_child(_head_group)
	var head := SBRUtil.sphere(0.335, brown, Vector3(1.0, 0.94, 0.92))
	head.position = Vector3(0, 0.05, 0)
	_head_group.add_child(head)
	for side in [-1.0, 1.0]:
		var ear := SBRUtil.sphere(0.125, brown, Vector3(1, 1, 0.75))
		ear.position = Vector3(0.21 * side, 0.30, -0.02)
		_head_group.add_child(ear)
		var inner := SBRUtil.sphere(0.068, salmon, Vector3(1, 1, 0.45))
		inner.position = Vector3(0.21 * side, 0.30, 0.075)
		_head_group.add_child(inner)
	var muzzle := SBRUtil.sphere(0.5, cream, Vector3(0.37, 0.27, 0.27))
	muzzle.position = Vector3(0, -0.05, 0.24)
	_head_group.add_child(muzzle)
	var nose := SBRUtil.sphere(0.5, dark, Vector3(0.17, 0.115, 0.10))
	nose.position = Vector3(0, 0.03, 0.375)
	_head_group.add_child(nose)
	for side in [-1.0, 1.0]:
		var eye := SBRUtil.sphere(0.042, dark)
		eye.position = Vector3(0.125 * side, 0.13, 0.285)
		_head_group.add_child(eye)
		var glint := SBRUtil.sphere(0.014, white)
		glint.position = Vector3(0.125 * side + 0.014, 0.148, 0.318)
		_head_group.add_child(glint)

	# ---- power-up aura nodes (hidden until a power is active) ----
	_flame_group = Node3D.new()
	_flame_group.position = Vector3(0, 0.55, 0)
	var flame_mat := SBRUtil.mat(Color(0.98, 0.45, 0.05), 0.35, 1.1)
	var flame_mat2 := SBRUtil.mat(Color(1.0, 0.75, 0.15), 0.35, 1.2)
	for i in range(3):
		var ang := float(i) / 3.0 * TAU
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.02
		cm.bottom_radius = 0.13
		cm.height = 0.44
		cm.radial_segments = 10
		cone.mesh = cm
		cone.material_override = flame_mat if i % 2 == 0 else flame_mat2
		cone.position = Vector3(cos(ang) * 0.56, 0.08, sin(ang) * 0.56)
		_flame_group.add_child(cone)
	_flame_group.visible = false
	_body_group.add_child(_flame_group)
	_glow_shell = _make_shell(Color(0.98, 0.75, 0.15, 0.20), 0.80)
	_body_group.add_child(_glow_shell)
	_shield_shell = _make_shell(Color(0.45, 0.85, 1.0, 0.26), 0.90)
	_body_group.add_child(_shield_shell)
	_honey_light = OmniLight3D.new()
	_honey_light.light_color = Color(1.0, 0.80, 0.30)
	_honey_light.light_energy = 0.9
	_honey_light.omni_range = 2.6
	_honey_light.position = Vector3(0, 0.95, 0)
	_honey_light.visible = false
	_body_group.add_child(_honey_light)
	_sparkles = CPUParticles3D.new()
	_sparkles.amount = 22
	_sparkles.lifetime = 0.8
	_sparkles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_sparkles.emission_sphere_radius = 0.55
	_sparkles.direction = Vector3(0, 1, 0)
	_sparkles.spread = 180.0
	_sparkles.gravity = Vector3(0, 0.7, 0)
	_sparkles.initial_velocity_min = 0.3
	_sparkles.initial_velocity_max = 0.8
	_sparkles.scale_amount_min = 0.5
	_sparkles.scale_amount_max = 1.0
	var spark_mesh := SphereMesh.new()
	spark_mesh.radius = 0.035
	spark_mesh.height = 0.07
	spark_mesh.radial_segments = 8
	spark_mesh.rings = 6
	spark_mesh.material = SBRUtil.mat(Color(1.0, 0.85, 0.30), 0.4, 1.4)
	_sparkles.mesh = spark_mesh
	_sparkles.position = Vector3(0, 0.8, 0)
	_sparkles.emitting = false
	_body_group.add_child(_sparkles)
	# ---- tuck & roll form: a curled ball version of the bear (Solo's ask,
	# Puffle-style). It is a BALL FORM, not the standing bear re-posed: a
	# round brown ball with the cream belly patch tucked underneath, both
	# ears poking out of the top, and the red scarf wrapped around the
	# ball. Hidden until the bear tucks; the spin pivot sits at ball
	# centre so the whole ball visibly rolls as it moves. ----
	_ball = Node3D.new()
	_ball.name = "BallForm"
	_visual.add_child(_ball)
	_ball_spin = Node3D.new()
	_ball_spin.position = Vector3(0, 0.52, 0)
	_ball.add_child(_ball_spin)
	var ball_body := SBRUtil.sphere(0.52, brown, Vector3(1, 0.94, 1))
	_ball_spin.add_child(ball_body)
	var ball_belly := SBRUtil.sphere(0.5, cream, Vector3(0.55, 0.5, 0.30))
	ball_belly.position = Vector3(0, -0.16, 0.20)
	_ball_spin.add_child(ball_belly)
	for side in [-1.0, 1.0]:
		var ear := SBRUtil.sphere(0.13, brown, Vector3(1, 1, 0.75))
		ear.position = Vector3(0.24 * side, 0.42, -0.05)
		_ball_spin.add_child(ear)
		var inner := SBRUtil.sphere(0.068, salmon, Vector3(1, 1, 0.45))
		inner.position = Vector3(0.24 * side, 0.43, 0.03)
		_ball_spin.add_child(inner)
	var wrap := MeshInstance3D.new()
	var wt := TorusMesh.new()
	wt.inner_radius = 0.40
	wt.outer_radius = 0.565
	wt.rings = 28
	wt.ring_segments = 12
	wrap.mesh = wt
	wrap.material_override = red
	wrap.rotation = Vector3(PI * 0.41, 0.3, 0.15)
	_ball_spin.add_child(wrap)
	_scarf_parts.append(wrap) # fire power recolors the wrap too
	_ball.visible = false

	# swim ripple ring (child of the player root so it can sit at water level)
	_ripple = MeshInstance3D.new()
	var rt := TorusMesh.new()
	rt.inner_radius = 0.34
	rt.outer_radius = 0.58
	rt.rings = 24
	rt.ring_segments = 8
	_ripple.mesh = rt
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(0.9, 0.98, 1.0, 0.55)
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ripple.material_override = rm
	_ripple.visible = false
	add_child(_ripple)

func _make_shell(color: Color, radius: float) -> MeshInstance3D:
	var mi := SBRUtil.sphere(radius, SBRUtil.mat(color, 0.4), Vector3(1, 1.12, 1))
	var m := mi.material_override as StandardMaterial3D
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.emission_enabled = true
	m.emission = Color(color.r, color.g, color.b)
	m.emission_energy_multiplier = 0.55
	mi.position = Vector3(0, 0.72, 0)
	mi.visible = false
	return mi

func _make_leg(at: Vector3, leg_mat: Material, shoe_mat: Material, sole_mat: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = at
	var leg := SBRUtil.cylinder(0.075, 0.085, 0.24, leg_mat, 14)
	leg.position = Vector3(0, -0.11, 0)
	pivot.add_child(leg)
	var shoe := SBRUtil.sphere(0.5, shoe_mat, Vector3(0.27, 0.16, 0.42))
	shoe.position = Vector3(0, -0.235, 0.045)
	pivot.add_child(shoe)
	_shoe_parts.append(shoe)
	var sole := SBRUtil.box(Vector3(0.155, 0.032, 0.27), sole_mat)
	sole.position = Vector3(0, -0.272, 0.05)
	pivot.add_child(sole)
	return pivot

func _make_arm(at: Vector3, base_tilt: float, arm_mat: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = at
	pivot.rotation.z = base_tilt
	var arm := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.085
	cap.height = 0.36
	cap.radial_segments = 14
	arm.mesh = cap
	arm.material_override = arm_mat
	arm.position = Vector3(0, -0.16, 0)
	pivot.add_child(arm)
	return pivot

func _physics_process(delta: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	# input direction (camera is fixed-angle, so world axes are fine)
	var dir := Vector3.ZERO
	if input_enabled and not celebrating:
		var ix := 0.0
		var iz := 0.0
		if not auto_forward:
			ix = Input.get_axis("move_left", "move_right")
			iz = Input.get_axis("move_forward", "move_back")
		else:
			iz = -1.0
			if endless_steer:
				# Endless Roll: stay tucked and auto-roll, but steer
				ix = Input.get_axis("move_left", "move_right")
		dir = Vector3(ix, 0, iz)
		if dir.length() > 1.0:
			dir = dir.normalized()
	# swimming? (the course owns the pool zone and its surface height)
	if _course == null:
		_course = get_tree().get_first_node_in_group("course")
	var surface := -9999.0
	if _course != null and _course.has_method("swim_surface_at"):
		surface = float(_course.call("swim_surface_at", global_position))
	var was_swimming := swimming
	swimming = surface > -9000.0 and global_position.y < surface - 0.28
	if swimming and not was_swimming:
		_make_splash(surface)
	# tuck & roll toggle (Shift / K / gamepad X); water and celebrating cancel it
	if input_enabled and not celebrating and not endless_steer and Input.is_action_just_pressed("roll"):
		set_rolling(not rolling)
	if swimming and rolling:
		set_rolling(false)
	_ripple.visible = swimming
	if swimming:
		_ripple.position = Vector3(0, surface - global_position.y + 0.03, 0)
	# gravity (or swim buoyancy: float with the chest at the surface)
	if swimming:
		var target_y := surface - 1.02
		velocity.y = move_toward(velocity.y, clampf((target_y - global_position.y) * 5.0, -2.4, 2.4), 26.0 * delta)
		_coyote = 0.10
	elif not is_on_floor():
		var gravity_scale := 0.42 if power == "bee" else 1.0
		if power in ["wing", "cloud", "squirrel", "glide", "caramel_glide", "marshmallow_float", "sugar_wings"] and Input.is_action_pressed("jump") and velocity.y < 0.0:
			gravity_scale = 0.30 # hold jump to glide / slow the fall
		velocity.y -= GRAVITY * gravity_scale * delta
		_coyote -= delta
	else:
		_coyote = 0.10
	# jumping (in water the jump button is a paddle stroke to hop out);
	# while tucked, the jump button UNCURLS instead of jumping
	if input_enabled and not celebrating:
		if Input.is_action_just_pressed("jump"):
			if rolling and not endless_steer:
				# Rock-form roll hop preserves momentum on uncurl.
				set_rolling(false)
				if power == "rock":
					velocity.y = JUMP_VEL * 1.18
					velocity.x *= 1.12
					velocity.z *= 1.12
				_jump_buffer = 0.0
			else:
				_jump_buffer = 0.10
		else:
			_jump_buffer -= delta
		if _jump_buffer > 0.0 and _coyote > 0.0:
			var jump_scale := 1.35 if power in ["super_jump", "spring", "sugar_wings", "star_stomp"] else 1.0
			velocity.y = (7.5 if swimming else JUMP_VEL) * jump_scale
			_jump_buffer = 0.0
			_coyote = 0.0
			_air_jumps_left = 99 if power == "infinite_jump" else (1 if power in ["wing", "cloud", "bee", "squirrel", "glide", "caramel_glide", "marshmallow_float", "sugar_wings"] else 0)
		elif _jump_buffer > 0.0 and _air_jumps_left > 0 and not swimming:
			velocity.y = JUMP_VEL * (1.0 if _air_jumps_left == 99 else 0.82)
			if _air_jumps_left < 99:
				_air_jumps_left -= 1
			_jump_buffer = 0.0
		if power == "fire" and Input.is_action_just_pressed("toss"):
			toss_fireball()
		if Input.is_action_just_pressed("capture"):
			toss_honey_orb()
	else:
		_jump_buffer -= delta
	# horizontal movement
	if rolling:
		if dir.length() > 0.1:
			_roll_idle = 0.0
			var roll_power := 1.35 if power == "rock" else 1.0
			var rt := dir * (ROLL_SPEED * roll_speed_scale * roll_power * (1.25 if boost_left > 0.0 else 1.0))
			velocity.x = move_toward(velocity.x, rt.x, 30.0 * delta)
			velocity.z = move_toward(velocity.z, rt.z, 30.0 * delta)
		else:
			# no steering input: keep the momentum, friction bleeds it off,
			# and a ball that has basically stopped pops back open
			var h := Vector2(velocity.x, velocity.z).move_toward(Vector2.ZERO, 2.4 * delta)
			velocity.x = h.x
			velocity.z = h.y
			_roll_idle += delta
			if _roll_idle > 0.35 and is_on_floor() and h.length() < 0.6:
				set_rolling(false)
	else:
		var accel := ACCEL_GROUND if is_on_floor() else ACCEL_AIR
		var target := dir * SPEED
		if boost_left > 0.0:
			target *= 1.45
		if power in ["ice", "boost", "sugar_rush", "dash", "turbo_taffy", "candy_comet", "rainbowDash"]:
			target *= 1.28
		if power == "caramel_time":
			target *= 0.82
		if swimming:
			target *= 0.55
		if celebrating:
			target = Vector3.ZERO
		velocity.x = move_toward(velocity.x, target.x, accel * delta)
		velocity.z = move_toward(velocity.z, target.z, accel * delta)
	# knockback decay
	if knockback.length() > 0.05:
		velocity.x += knockback.x
		velocity.z += knockback.z
		if knockback.y != 0.0:
			velocity.y = knockback.y
		knockback = knockback.lerp(Vector3.ZERO, 0.25)
	else:
		knockback = Vector3.ZERO
	# landing squash
	if is_on_floor() and not _was_on_floor and velocity.y <= 0.0:
		_squash = 0.14
	_was_on_floor = is_on_floor()
	move_and_slide()
	# the equipped trail paints while the bear moves on the ground
	if _trail != null:
		_trail.call("feed", global_position, is_on_floor() and (rolling or Vector2(velocity.x, velocity.z).length() > 1.2))
	_animate(delta, dir, now)
	# timed power countdown + loose projectiles / splash droplets
	if power_left > 0.0:
		power_left -= delta
		if power_left <= 0.0:
			clear_power()
	if boost_left > 0.0:
		boost_left -= delta
		_glow_shell.visible = power == "honey" or boost_left > 0.0
	_update_projectiles(delta)

## --- Rollo features: ground trails + bear variants -------------------
## Equip a trail definition from BearStyle (empty dict = no trail).
func set_trail(def: Dictionary) -> void:
	if _trail != null:
		_trail.call("set_style", def)

func trail_point_count() -> int:
	if _trail == null:
		return 0
	return int(_trail.call("point_count"))

## Recolour the bear for a variant from BearStyle. The body, ball form,
## legs and ears share the same material instances, so one pass here
## recolours every form the bear takes.
func apply_variant(v: Dictionary) -> void:
	if _fur_mat is StandardMaterial3D:
		(_fur_mat as StandardMaterial3D).albedo_color = v.get("fur", Color(0.42, 0.25, 0.13))
	if _fur_dark_mat is StandardMaterial3D:
		(_fur_dark_mat as StandardMaterial3D).albedo_color = v.get("fur_dark", Color(0.33, 0.19, 0.10))
	if _belly_mat is StandardMaterial3D:
		(_belly_mat as StandardMaterial3D).albedo_color = v.get("belly", Color(0.96, 0.87, 0.72))
	if _red_mat is StandardMaterial3D:
		(_red_mat as StandardMaterial3D).albedo_color = v.get("accent", Color(0.85, 0.16, 0.16))

func set_rolling(on: bool) -> void:
	if on == rolling:
		return
	if on and (swimming or celebrating):
		return
	rolling = on
	_roll_idle = 0.0
	_body_group.visible = not on
	_ball.visible = on
	if not on:
		_visual.position = Vector3.ZERO

func _animate(delta: float, dir: Vector3, now: float) -> void:
	if rolling:
		# the whole ball form spins around the axis across its travel
		# direction, at true rolling speed (surface speed / ball radius)
		_visual.position = Vector3.ZERO
		var h := Vector2(velocity.x, velocity.z)
		if h.length() > 0.2:
			var d3 := Vector3(h.x, 0, h.y).normalized()
			var axis := Vector3.UP.cross(d3)
			if axis.length() > 0.01:
				_ball_spin.rotate(axis.normalized(), h.length() * delta / 0.52)
			_facing = lerp_angle(_facing, atan2(d3.x, d3.z), delta * 10.0)
		return
	var h_speed := Vector2(velocity.x, velocity.z).length()
	var running := h_speed > 0.6 and is_on_floor()
	_anim_t += delta * (2.2 + h_speed * 1.55)
	var bob := 0.0
	var pitch := 0.0
	var roll := 0.0
	var swing := 0.0
	if celebrating:
		# happy hops, facing the camera (+Z)
		bob = absf(sin(now * 6.0)) * 0.09
		_facing = lerp_angle(_facing, 0.0, delta * 6.0)
		swing = sin(now * 6.0) * 0.5
	elif running:
		bob = absf(sin(_anim_t)) * 0.055
		pitch = 0.10
		roll = sin(_anim_t) * 0.045
		swing = sin(_anim_t) * 0.62
		var want := atan2(dir.x, dir.z) if dir.length() > 0.1 else _facing
		_facing = lerp_angle(_facing, want, delta * 12.0)
	elif swimming:
		# doggy-paddle pose: leaned forward, gentle bob
		bob = sin(now * 3.0) * 0.045
		pitch = 0.36
		var want2 := atan2(dir.x, dir.z) if dir.length() > 0.1 else _facing
		_facing = lerp_angle(_facing, want2, delta * 10.0)
	elif not is_on_floor():
		pitch = -0.06
		swing = 0.35
	else:
		# idle breathing
		bob = sin(now * 1.8) * 0.008
		var breathe := 1.0 + sin(now * 1.8) * 0.012
		_body_group.scale = Vector3(breathe, 1.0, breathe)
	if running or celebrating or swimming or not is_on_floor():
		_body_group.scale = Vector3.ONE
	_visual.position = Vector3(0, bob, 0)
	# yaw on Y, lean/roll in the bear's own frame (Godot euler order YXZ)
	_body_group.rotation = Vector3(pitch, _facing, roll)
	# squash & stretch, multiplied by the power-up scale (Bear Berry growth)
	var ss := Vector3.ONE
	if _squash > 0.0:
		_squash -= delta
		ss = Vector3(1.10, 0.88, 1.10)
	elif not is_on_floor() and velocity.y > 2.0:
		ss = Vector3(0.94, 1.07, 0.94)
	_ss_current = _ss_current.lerp(ss, clampf(delta * 11.0, 0.0, 1.0))
	_power_scale = move_toward(_power_scale, _power_scale_target, delta * 1.7)
	_visual.scale = _ss_current * _power_scale
	# limbs
	_arm_l.rotation.x = swing
	_arm_r.rotation.x = -swing
	_leg_l.rotation.x = -swing * 0.9
	_leg_r.rotation.x = swing * 0.9
	_head_group.rotation.x = -pitch * 0.6
	if swimming:
		var paddle := sin(_anim_t * 1.7) * 0.85
		_arm_l.rotation.x = paddle
		_arm_r.rotation.x = paddle
		_leg_l.rotation.x = sin(_anim_t * 1.7) * 0.35
		_leg_r.rotation.x = -sin(_anim_t * 1.7) * 0.35
	if _flame_group.visible:
		_flame_group.rotation.y += delta * 2.8
		_flame_group.scale = Vector3(1, 1.0 + sin(now * 11.0) * 0.15, 1)

func face_camera() -> void:
	_facing = 0.0

func face_direction(yaw: float) -> void:
	_facing = yaw

func apply_knockback(from_pos: Vector3) -> void:
	if rolling:
		return # a rolling bear is the one doing the hitting — no damage
	var now := Time.get_ticks_msec() / 1000.0
	if now < invuln_until:
		return
	if power in ["honey", "invisible", "crystal", "cane_combo_lock"]:
		return # timed protection / shield absorbs the hit
	if power != "":
		# a hit spends the current power instead of knocking the bear back
		clear_power()
		invuln_until = now + 1.2
		return
	invuln_until = now + 1.0
	var away := global_position - from_pos
	away.y = 0
	away = away.normalized() * 5.0
	knockback = Vector3(away.x, 4.2, away.z)
	# ROUND 9: a hit that lands costs a heart (main respawns the bear
	# at the last checkpoint when the hearts run out)
	health -= 1
	emit_signal("health_changed", health, max_health)
	if health <= 0:
		emit_signal("health_depleted")

# ------------------------------------------------------------------ health & items (ROUND 9)
func heal(amount: int) -> void:
	health = mini(max_health, health + amount)
	emit_signal("health_changed", health, max_health)

func reset_health() -> void:
	health = max_health
	emit_signal("health_changed", health, max_health)

## A Heart Jar: +1 max heart (cap 5) and it mends one heart too.
func apply_heart_jar() -> void:
	max_health = mini(5, max_health + 1)
	heal(1)

## Honey Star treat (or a buddy's cheer): run faster for a few seconds.
func apply_speed_boost(seconds: float) -> void:
	boost_left = maxf(boost_left, seconds)

func is_boosted() -> bool:
	return boost_left > 0.0

## Umbra's Nightfall, worn by the bear: nothing can hurt him briefly.
func apply_shadow_veil(seconds: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	invuln_until = maxf(invuln_until, now + seconds)

func facing_yaw() -> float:
	return _facing

# ------------------------------------------------------------------ honey orbs (ROUND 9)
## Toss a Honey Orb — the game's own capture item: a golden honey
## globe. Infinite stock in the proof. The orb flies in the bear's
## facing direction; the COURSE decides the catch (a puffle that is
## bolting can dodge it; a calm one is caught).
func toss_honey_orb() -> void:
	if rolling or swimming or celebrating:
		return
	var parent := get_parent()
	if parent == null:
		return
	if _orb_mat == null:
		_orb_mat = SBRUtil.mat(Color(1.0, 0.72, 0.15), 0.25, 1.2)
	var orb := SBRUtil.sphere(0.21, _orb_mat)
	parent.add_child(orb)
	var dir3 := Vector3(sin(_facing), 0, cos(_facing))
	orb.global_position = global_position + Vector3(0, 1.05, 0) + dir3 * 0.55
	# a drip of honey sparkle under the rim so the orb reads as honey
	var drip := SBRUtil.sphere(0.10, SBRUtil.mat(Color(1.0, 0.85, 0.35), 0.3, 1.0))
	drip.position = Vector3(0, -0.13, 0)
	orb.add_child(drip)
	_orbs.append({"n": orb, "v": dir3 * 9.0 + Vector3(0, 2.0, 0), "life": 1.4})

# ------------------------------------------------------------------- powers
func power_display() -> String:
	if power == "":
		return ""
	var labels := {
		"big":"BIG BEAR", "fire":"FIRE BEAR", "honey":"HONEY GLOW", "crystal":"CRYSTAL SHIELD",
		"wing":"SKY WINGS", "cloud":"CLOUD HOPPER", "ice":"FROST DASH", "rock":"BOULDER ROLL",
		"magnet":"MAGNET PAWS", "double_score":"DOUBLE SCORE", "double_coins":"DOUBLE COINS",
		"super_jump":"GUMMY BOUNCE", "sugar_rush":"SUGAR RUSH", "peppermint_freeze":"MINT CHILL",
		"caramel_glide":"CARAMEL GLIDE", "sugar_wings":"SUGAR WINGS", "star_stomp":"STAR STOMP",
		"boost":"GALAXY BOOST", "spring":"JUMP PLUM", "freeze":"FREEZE TIME", "rocket":"ROCKET LAUNCH",
		"warp":"GALAXY WARP", "infinite_jump":"INFINITE JUMP", "invisible":"GHOST BLOOM"
	}
	return "POWER: " + String(labels.get(power, power.replace("_", " ").to_upper()))

func apply_power(kind: String) -> void:
	var supported := ["big", "fire", "honey", "crystal", "wing", "cloud", "ice", "rock", "bubble", "boomerang", "cat", "propeller", "drill", "leaf", "bee", "squirrel", "magnet", "double_score", "double_coins", "super_jump", "sugar_rush", "candy_rain", "peppermint_freeze", "jawbreaker", "caramel_glide", "triple_sprinkle", "cane_combo_lock", "turbo_taffy", "candy_comet", "sugar_wings", "berry_bonus", "star_stomp", "marshmallow_float", "caramel_time", "boost", "glide", "spring", "berry", "freeze", "dash", "radio", "collector", "rainbowDash", "crystalBooster", "giant", "doubleRewards", "tripleXp", "rocket", "warp", "luckyStar", "infiniteJump", "invisible", "megaCoin"]
	if not supported.has(kind):
		return
	var aliases := {"shield":"crystal", "giant":"big", "infiniteJump":"infinite_jump", "doubleRewards":"double_coins", "megaCoin":"double_coins", "rainbowDash":"sugar_rush", "crystalBooster":"double_score", "tripleXp":"triple_sprinkle", "collector":"magnet", "radio":"candy_rain", "berry":"rock", "rocket":"propeller", "dash":"ice", "freeze":"peppermint_freeze", "glide":"caramel_glide", "spring":"super_jump", "boost":"sugar_rush"}
	power = String(aliases.get(kind, kind))
	var durations := {"honey":12.0, "magnet":9.5, "double_score":10.0, "double_coins":10.0, "super_jump":10.0, "sugar_rush":6.5, "candy_rain":7.0, "peppermint_freeze":8.0, "jawbreaker":7.5, "caramel_glide":8.0, "triple_sprinkle":8.0, "cane_combo_lock":9.0, "turbo_taffy":6.0, "candy_comet":5.0, "sugar_wings":4.0, "berry_bonus":10.0, "star_stomp":7.0, "marshmallow_float":9.0, "caramel_time":7.5, "rock":12.0, "wing":12.0, "cloud":12.0, "ice":8.0, "propeller":6.0, "infinite_jump":9.0, "invisible":8.0, "warp":8.0, "luckyStar":10.0}
	power_left = float(durations.get(power, 10.0))
	_air_jumps_left = 0
	if power == "invisible":
		apply_shadow_veil(power_left)
	_refresh_power_visuals()
	emit_signal("power_changed", power_display())

func clear_power() -> void:
	if power == "":
		return
	power = ""
	power_left = 0.0
	_refresh_power_visuals()
	emit_signal("power_changed", "")

func _refresh_power_visuals() -> void:
	var gear_mat: Material = _fire_mat if power == "fire" else _red_mat
	for p in _scarf_parts:
		p.material_override = gear_mat
	for s in _shoe_parts:
		s.material_override = gear_mat
	_flame_group.visible = power == "fire"
	_glow_shell.visible = power == "honey"
	_shield_shell.visible = power in ["crystal", "cane_combo_lock"]
	_honey_light.visible = power == "honey"
	_sparkles.emitting = power == "honey"
	_power_scale_target = 1.45 if power == "big" else 1.0

func toss_fireball() -> void:
	if power != "fire":
		return
	var parent := get_parent()
	if parent == null:
		return
	var fb := SBRUtil.sphere(0.16, _fireball_mat)
	parent.add_child(fb)
	var dir3 := Vector3(sin(_facing), 0, cos(_facing))
	fb.global_position = global_position + Vector3(0, 1.05, 0) + dir3 * 0.55
	_fireballs.append({"n": fb, "v": dir3 * 8.5 + Vector3(0, 1.2, 0), "life": 1.3})

func _make_splash(surface: float) -> void:
	var parent := get_parent()
	if parent == null:
		return
	for i in range(9):
		var d := SBRUtil.sphere(0.05, _splash_mat)
		parent.add_child(d)
		var ang := randf() * TAU
		var vel := Vector3(cos(ang) * randf_range(0.6, 1.6), randf_range(2.2, 3.6), sin(ang) * randf_range(0.6, 1.6))
		d.global_position = Vector3(global_position.x, surface + 0.05, global_position.z)
		_droplets.append({"n": d, "v": vel, "life": 0.5})

func _update_projectiles(delta: float) -> void:
	# honey orbs: fly, fall, and ask the course about any wild puffle
	# they reach (the course owns the catch rules)
	for i in range(_orbs.size() - 1, -1, -1):
		var o: Dictionary = _orbs[i]
		var on := o["n"] as Node3D
		o["life"] = float(o["life"]) - delta
		var dead := float(o["life"]) <= 0.0 or not is_instance_valid(on)
		if not dead:
			var ov := o["v"] as Vector3
			ov.y -= 7.0 * delta
			o["v"] = ov
			on.global_position += ov * delta
			on.rotation.y += delta * 6.0
			if _course == null:
				_course = get_tree().get_first_node_in_group("course")
			if _course != null and _course.has_method("attempt_catch_at"):
				dead = bool(_course.call("attempt_catch_at", on.global_position))
		if dead:
			if is_instance_valid(on):
				on.queue_free()
			_orbs.remove_at(i)
	for i in range(_fireballs.size() - 1, -1, -1):
		var f: Dictionary = _fireballs[i]
		var n := f["n"] as Node3D
		f["life"] = float(f["life"]) - delta
		if float(f["life"]) <= 0.0 or not is_instance_valid(n):
			if is_instance_valid(n):
				n.queue_free()
			_fireballs.remove_at(i)
			continue
		var v := f["v"] as Vector3
		v.y -= 7.0 * delta
		f["v"] = v
		n.global_position += v * delta
	for i in range(_droplets.size() - 1, -1, -1):
		var dr: Dictionary = _droplets[i]
		var dn := dr["n"] as Node3D
		dr["life"] = float(dr["life"]) - delta
		if float(dr["life"]) <= 0.0 or not is_instance_valid(dn):
			if is_instance_valid(dn):
				dn.queue_free()
			_droplets.remove_at(i)
			continue
		var dv := dr["v"] as Vector3
		dv.y -= 9.8 * delta
		dr["v"] = dv
		dn.global_position += dv * delta
