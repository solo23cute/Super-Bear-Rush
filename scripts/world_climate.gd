extends Node
## Runtime climate director for the explorable Armyverse overworld.
## Reads the SpriteHollow climate catalog; local clock controls season/day
## phase and weather rotates on the source guide's three-hour cadence.

const CATALOG_PATH := "res://assets/world_climate_catalog.json"
const HABITAT_PATH := "res://assets/beast_habitat_catalog.json"
const UPDATE_INTERVAL := 30.0
var _catalog: Dictionary = {}
var _biomes: Dictionary = {}
var _profiles: Dictionary = {}
var _habitat_catalog: Dictionary = {}
var _creatures_by_id: Dictionary = {}
var _encounter_rng := RandomNumberGenerator.new()
var _world_environment: WorldEnvironment
var _sun: DirectionalLight3D
var _status_label: Label
var _weather_particles: GPUParticles3D
var _weather_particle_material: ParticleProcessMaterial
var _weather_particle_mesh: QuadMesh
var _weather_particle_surface: StandardMaterial3D
var _player_node: Node3D
var _biome_key := "normal"
var _weather := "clear"
var _season := "spring"
var _day_phase := "day"
var _last_update := -100.0

func _ready() -> void:
	_encounter_rng.randomize()
	var habitat_raw := FileAccess.get_file_as_string(HABITAT_PATH)
	var habitat_data = JSON.parse_string(habitat_raw)
	if habitat_data is Dictionary:
		_habitat_catalog = habitat_data
		for creature in _habitat_catalog.get("creatures", []):
			if creature is Dictionary:
				_creatures_by_id[String(creature.get("id", ""))] = creature
	var raw := FileAccess.get_file_as_string(CATALOG_PATH)
	var parsed = JSON.parse_string(raw)
	if parsed is Dictionary:
		_catalog = parsed
		_profiles = _catalog.get("climate_profiles", {})
		for biome in _catalog.get("spritehollow_type_biomes", []):
			if biome is Dictionary:
				_biomes[String(biome.get("key", ""))] = biome
	for child in get_parent().get_children():
		if child is WorldEnvironment:
			_world_environment = child
		elif child is DirectionalLight3D:
			_sun = child
	_build_status()
	_build_weather_particles()
	_update_clock_and_weather(true)

func _process(_delta: float) -> void:
	if _player_node == null or not is_instance_valid(_player_node):
		_player_node = get_tree().get_first_node_in_group("player") as Node3D
	if _player_node != null and _weather_particles != null:
		_weather_particles.global_position = _player_node.global_position + Vector3(0, 7.0, 0)
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_update >= UPDATE_INTERVAL:
		_update_clock_and_weather(false)

func _build_weather_particles() -> void:
	_weather_particles = GPUParticles3D.new()
	_weather_particles.name = "LocalWeatherParticles"
	_weather_particles.amount = 360
	_weather_particles.lifetime = 1.8
	_weather_particles.emitting = false
	_weather_particles.visibility_aabb = AABB(Vector3(-22, -10, -22), Vector3(44, 24, 44))
	_weather_particle_material = ParticleProcessMaterial.new()
	_weather_particle_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	_weather_particle_material.emission_box_extents = Vector3(18, 8, 18)
	_weather_particle_material.direction = Vector3(0, -1, 0)
	_weather_particle_material.spread = 7.0
	_weather_particle_material.gravity = Vector3(0, -9.8, 0)
	_weather_particle_material.initial_velocity_min = 7.0
	_weather_particle_material.initial_velocity_max = 10.0
	_weather_particle_material.scale_min = 0.75
	_weather_particle_material.scale_max = 1.25
	_weather_particles.process_material = _weather_particle_material
	_weather_particle_mesh = QuadMesh.new()
	_weather_particle_mesh.size = Vector2(0.035, 0.42)
	_weather_particle_surface = StandardMaterial3D.new()
	_weather_particle_surface.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_weather_particle_surface.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_weather_particle_surface.albedo_color = Color(0.72, 0.84, 1.0, 0.72)
	_weather_particle_mesh.material = _weather_particle_surface
	_weather_particles.draw_pass_1 = _weather_particle_mesh
	add_child(_weather_particles)

func set_biome(key: String) -> void:
	if not _biomes.has(key):
		push_warning("Unknown Armyverse biome key: " + key)
		return
	_biome_key = key
	_update_clock_and_weather(true)

## Select a habitat-valid Puffle using its source tier. The world/portal
## encounter director can call this when it creates a wild encounter.
func roll_habitat_encounter() -> Dictionary:
	var ids: Array = _habitat_catalog.get("habitats", {}).get(_biome_key, [])
	if ids.is_empty():
		return {}
	var weights := PackedFloat32Array()
	var total := 0.0
	for id in ids:
		var creature: Dictionary = _creatures_by_id.get(String(id), {})
		var tier := String(creature.get("tier", "common")).to_lower()
		var weight := 1.0
		if tier in ["common", "everyday friend"]:
			weight = 12.0
		elif tier in ["uncommon", "treasure", "sweet & silly", "precious"]:
			weight = 8.0
		elif tier in ["rare", "cosmic", "shiny card energy"]:
			weight = 5.0
		elif tier in ["superrare", "epic", "seasonal (winter events)"]:
			weight = 3.0
		elif tier in ["legendary", "ultra-rare showpiece"]:
			weight = 1.8
		elif tier in ["mythical", "celestial", "divine", "secret", "ultimate", "transcendent"]:
			weight = 0.8
		weights.append(weight)
		total += weight
	var pick := _encounter_rng.randf_range(0.0, total)
	for i in range(ids.size()):
		pick -= weights[i]
		if pick <= 0.0:
			return _creatures_by_id.get(String(ids[i]), {}).duplicate(true)
	return _creatures_by_id.get(String(ids.back()), {}).duplicate(true)

func habitat_creature_count() -> int:
	return _habitat_catalog.get("habitats", {}).get(_biome_key, []).size()

func current_conditions() -> Dictionary:
	return {"biome": _biome_key, "weather": _weather, "season": _season, "day_phase": _day_phase}

func _build_status() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 4
	add_child(layer)
	_status_label = Label.new()
	_status_label.position = Vector2(830, 104)
	_status_label.add_theme_font_size_override("font_size", 17)
	_status_label.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
	_status_label.add_theme_color_override("font_outline_color", Color(0.08, 0.10, 0.12))
	_status_label.add_theme_constant_override("outline_size", 5)
	layer.add_child(_status_label)

func _update_clock_and_weather(force: bool) -> void:
	var dt := Time.get_datetime_dict_from_system()
	var month := int(dt.get("month", 1))
	var hour := int(dt.get("hour", 12))
	_season = _season_for_month(month)
	_day_phase = "dawn" if hour >= 5 and hour < 8 else ("day" if hour >= 8 and hour < 17 else ("dusk" if hour >= 17 and hour < 20 else "night"))
	var biome: Dictionary = _biomes.get(_biome_key, _biomes.get("normal", {}))
	var climate := String(biome.get("climate", "temperate"))
	var profile: Dictionary = _profiles.get(climate, _profiles.get("temperate", {}))
	var seasons: Dictionary = profile.get("seasons", {})
	var pool: Array = seasons.get(_season, biome.get("weather_pool", ["clear"]))
	if pool.is_empty():
		pool = ["clear"]
	var three_hour_slot := int(floor(Time.get_unix_time_from_system() / 10800.0))
	var day_number := int(dt.get("day_of_year", 1))
	var selector := "%s:%s:%s:%s" % [_biome_key, _season, day_number, three_hour_slot]
	var next_weather := String(pool[abs(selector.hash()) % pool.size()])
	if force or next_weather != _weather or _last_update < 0.0:
		_weather = next_weather
		_apply_visual_weather()
	_last_update = Time.get_ticks_msec() / 1000.0
	if _status_label != null:
		_status_label.text = "%s  |  %s  |  %s  |  %s  |  %d PUFFLES" % [String(biome.get("name", "Wildmeadow")).to_upper(), _season.to_upper(), _day_phase.to_upper(), _weather.replace("_", " ").to_upper(), habitat_creature_count()]

func _season_for_month(month: int) -> String:
	if month in [3, 4, 5]:
		return "spring"
	if month in [6, 7, 8]:
		return "summer"
	if month in [9, 10, 11]:
		return "autumn"
	return "winter"

func _apply_visual_weather() -> void:
	if _world_environment == null or _world_environment.environment == null:
		return
	var env := _world_environment.environment
	var fog := 0.0009
	var ambient := Color(1.0, 0.96, 0.88)
	var sky_top := Color(0.20, 0.50, 0.95)
	var sky_horizon := Color(0.55, 0.74, 0.95)
	var sun_color := Color(1.0, 0.93, 0.78)
	var sun_energy := 1.25
	match _weather:
		"rain", "drizzle", "downpour", "monsoon_rain", "cold_rain", "warm_rain", "afternoon_storm", "thunderstorm", "lightning":
			fog = 0.0018 if _weather in ["rain", "drizzle"] else 0.0025
			ambient = Color(0.63, 0.69, 0.76)
			sky_top = Color(0.20, 0.27, 0.38)
			sky_horizon = Color(0.43, 0.49, 0.56)
			sun_energy = 0.62
		"fog", "mist", "humid_mist", "ice_fog", "shadow_mist", "spore_haze":
			fog = 0.0045
			ambient = Color(0.72, 0.75, 0.73)
			sky_top = Color(0.38, 0.47, 0.52)
			sky_horizon = Color(0.58, 0.64, 0.62)
			sun_energy = 0.82
		"snowfall", "blizzard", "sleet", "hail", "frost", "frost_night", "polar_night":
			fog = 0.0022 if _weather != "blizzard" else 0.0035
			ambient = Color(0.76, 0.82, 0.91)
			sky_top = Color(0.35, 0.48, 0.67)
			sky_horizon = Color(0.67, 0.75, 0.85)
			sun_color = Color(0.78, 0.86, 1.0)
			sun_energy = 0.72
		"heatwave", "duststorm", "ashfall", "wind", "high_wind", "cold_wind":
			fog = 0.0017 if _weather == "duststorm" or _weather == "ashfall" else 0.0009
			ambient = Color(0.91, 0.78, 0.60)
			sky_top = Color(0.66, 0.48, 0.31)
			sky_horizon = Color(0.84, 0.69, 0.48)
			sun_color = Color(1.0, 0.78, 0.52)
			sun_energy = 1.38 if _weather == "heatwave" else 0.95
		"aurora", "starfall":
			fog = 0.0012
			ambient = Color(0.42, 0.55, 0.75)
			sky_top = Color(0.035, 0.055, 0.16)
			sky_horizon = Color(0.12, 0.28, 0.38)
			sun_energy = 0.18
		"petal_rain", "leaf_fall", "clear", "cloudy", "rare_rain", "cool_night", "meltwater_mist", "updraft", "flash_flood":
			pass
	if _day_phase == "night":
		sun_energy *= 0.22
		ambient = ambient.darkened(0.35)
		sky_top = sky_top.darkened(0.62)
		sky_horizon = sky_horizon.darkened(0.45)
	elif _day_phase == "dawn" or _day_phase == "dusk":
		sun_color = sun_color.lerp(Color(1.0, 0.48, 0.28), 0.38)
		sun_energy *= 0.78
	if env.sky != null and env.sky.sky_material is ProceduralSkyMaterial:
		var sky_mat := env.sky.sky_material as ProceduralSkyMaterial
		sky_mat.sky_top_color = sky_top
		sky_mat.sky_horizon_color = sky_horizon
	env.fog_enabled = true
	env.fog_density = fog
	env.ambient_light_color = ambient
 	if _sun != null:
		_sun.light_color = sun_color
		_sun.light_energy = sun_energy
	_configure_weather_particles()

func _configure_weather_particles() -> void:
	if _weather_particles == null:
		return
	var is_rain := _weather in ["drizzle", "rain", "downpour", "monsoon_rain", "cold_rain", "warm_rain", "afternoon_storm", "thunderstorm", "lightning", "flash_flood"]
	var is_snow := _weather in ["snowfall", "blizzard", "sleet", "hail"]
	var is_ash := _weather in ["ashfall", "duststorm", "spore_haze", "leaf_fall", "petal_rain"]
	_weather_particles.emitting = is_rain or is_snow or is_ash
	_weather_particles.amount = 520 if _weather in ["downpour", "monsoon_rain", "blizzard", "duststorm"] else 260
	if is_snow:
		_weather_particle_mesh.size = Vector2(0.12, 0.12)
		_weather_particle_surface.albedo_color = Color(0.91, 0.96, 1.0, 0.9)
		_weather_particle_material.gravity = Vector3(0, -1.8, 0)
		_weather_particle_material.initial_velocity_min = 0.8
		_weather_particle_material.initial_velocity_max = 2.0
		_weather_particle_material.spread = 28.0
	elif is_ash:
		_weather_particle_mesh.size = Vector2(0.09, 0.09)
		_weather_particle_surface.albedo_color = Color(0.82, 0.65, 0.48, 0.72)
		_weather_particle_material.gravity = Vector3(0, -2.5, 0)
		_weather_particle_material.initial_velocity_min = 0.6
		_weather_particle_material.initial_velocity_max = 2.2
		_weather_particle_material.spread = 24.0
	else:
		_weather_particle_mesh.size = Vector2(0.035, 0.42)
		_weather_particle_surface.albedo_color = Color(0.72, 0.84, 1.0, 0.72)
		_weather_particle_material.gravity = Vector3(0, -9.8, 0)
		_weather_particle_material.initial_velocity_min = 7.0
		_weather_particle_material.initial_velocity_max = 10.0
		_weather_particle_material.spread = 7.0
