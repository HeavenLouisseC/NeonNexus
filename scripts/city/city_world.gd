class_name CityWorld
extends Node3D

## Stylized low-poly 3D Neon Nexus city environment, interactive 48-plot grid,
## animated neon traffic, dynamic day/night lighting, and holographic placement preview.

@export var demo_city_mode: bool = false

signal placement_preview_changed(plot_id: String, business_id: String, check: Dictionary)

var camera_rig: CityCamera

var _env_node: WorldEnvironment
var _sun_light: DirectionalLight3D
var _central_crystal: Node3D
var _plots_root: Node3D
var _buildings_root: Node3D
var _fx_root: Node3D
var _ghost_root: Node3D
var living_sim: LivingCitySim

var _plot_visuals: Dictionary = {} # plot_id -> {pad, frame, label, body}
var _building_nodes: Dictionary = {} # plot_id -> BuildingInstance
var _lamp_mats: Array[StandardMaterial3D] = []
var _skyline_glow_mats: Array[StandardMaterial3D] = []

var _hovered_plot_id: String = ""
var _pending_placement_plot_id: String = ""
var _ghost_node: Node3D = null
var _ghost_business_id: String = ""
var _last_ghost_valid: bool = false
var _touch_tap_index: int = -1
var _touch_tap_start_pos: Vector2 = Vector2.ZERO
var _touch_tap_moved: bool = false
var _active_touch_indices: Dictionary = {}
var _last_placement_tx_msec: int = -10000
var _pulse_time: float = 0.0
var _env_unit_box: BoxMesh = null
var _plot_pad_mesh: BoxMesh = null
var _plot_frame_mesh: ArrayMesh = null
var _env_mat_cache: Dictionary = {}
var _prepared_prop_cache: Dictionary = {}
var _skyline_mms: Array[Dictionary] = [] # [{mm: MultiMesh, max_count: int}]
var _detail_prop_nodes: Array[GeometryInstance3D] = []
var _last_lit_hour: float = -999.0
var _last_lit_enabled: bool = true
var custom_props_loaded: int = 0
var custom_skyline_batches: int = 0


func _ready() -> void:
	_setup_lighting_and_sky()
	_build_city_environment()

	_plots_root = Node3D.new()
	_plots_root.name = "Plots"
	add_child(_plots_root)

	_buildings_root = Node3D.new()
	_buildings_root.name = "Buildings"
	add_child(_buildings_root)

	_fx_root = Node3D.new()
	_fx_root.name = "WorldFx"
	add_child(_fx_root)

	_ghost_root = Node3D.new()
	_ghost_root.name = "PlacementGhostRoot"
	add_child(_ghost_root)

	living_sim = LivingCitySim.new()
	living_sim.name = "LivingCitySim"
	add_child(living_sim)

	camera_rig = get_node_or_null("CityCamera") as CityCamera
	if camera_rig == null:
		camera_rig = CityCamera.new()
		camera_rig.name = "CityCamera"
		camera_rig.menu_orbit_mode = demo_city_mode
		add_child(camera_rig)

	if demo_city_mode:
		_populate_demo_skyline()
		living_sim.setup(true)
		_apply_quality_preset()
		_update_day_night_lighting(20.5, true) # Iconic synthwave neon dusk for Main Menu!
		return

	_create_interactive_plots()
	_sync_all_buildings_from_state(false)
	_refresh_all_plot_visuals()
	living_sim.setup(false)
	_connect_signals()
	_apply_quality_preset()
	_update_day_night_lighting(GameState.hour, true)


func _connect_signals() -> void:
	GameState.plot_purchased.connect(_on_plot_purchased)
	GameState.district_unlocked.connect(_on_district_unlocked)
	GameState.building_constructed.connect(_on_building_constructed)
	GameState.building_upgraded.connect(_on_building_upgraded)
	GameState.building_demolished.connect(_on_building_demolished)
	GameState.selection_changed.connect(func(_pid: String): _refresh_all_plot_visuals())
	GameState.placement_mode_changed.connect(_on_placement_mode_changed)
	GameState.floating_cash_requested.connect(_on_floating_cash_requested)
	GameState.economy_updated.connect(_on_economy_updated)
	GameState.time_updated.connect(func(_d: int, h: float): _update_day_night_lighting(h, false))
	GameState.game_loaded.connect(_on_state_rebuilt)
	GameState.game_reset.connect(_on_state_rebuilt)
	AudioManager.settings_changed.connect(func():
		_apply_quality_preset()
		_update_day_night_lighting(GameState.hour, true)
		if living_sim != null:
			living_sim.refresh_from_city_state()
	)
	if PlatformManager != null:
		PlatformManager.platform_profile_changed.connect(func():
			_apply_quality_preset()
			if living_sim != null:
				living_sim.refresh_from_city_state()
		)


func _on_state_rebuilt() -> void:
	_sync_all_buildings_from_state(false)
	_refresh_all_plot_visuals()
	_clear_ghost()
	if living_sim != null:
		living_sim.refresh_from_city_state()
	_apply_quality_preset()
	_update_day_night_lighting(GameState.hour, true)


func _setup_lighting_and_sky() -> void:
	_env_node = WorldEnvironment.new()
	_env_node.name = "WorldEnvironment"
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.07, 0.14, 0.28)
	sky_mat.sky_horizon_color = Color(0.24, 0.38, 0.58)
	sky_mat.ground_bottom_color = Color(0.03, 0.06, 0.12)
	sky_mat.ground_horizon_color = Color(0.10, 0.18, 0.30)
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.56, 0.72)
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.28
	env.glow_bloom = 0.08
	env.fog_enabled = true
	env.fog_light_color = Color(0.10, 0.18, 0.32)
	env.fog_density = 0.0022
	_env_node.environment = env
	add_child(_env_node)

	_sun_light = DirectionalLight3D.new()
	_sun_light.name = "SunLight"
	_sun_light.shadow_enabled = true
	_sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun_light.directional_shadow_max_distance = 135.0
	_sun_light.light_energy = 1.15
	_sun_light.light_color = Color(1.0, 0.95, 0.88)
	_sun_light.rotation_degrees = Vector3(-48.0, -34.0, 0.0)
	add_child(_sun_light)


func _apply_quality_preset() -> void:
	var density: int = AudioManager.env_density if AudioManager != null else 1
	var mobile_profile: bool = PlatformManager != null and PlatformManager.is_mobile()
	if _sun_light != null:
		if mobile_profile:
			_sun_light.shadow_enabled = (density >= 1)
			_sun_light.directional_shadow_max_distance = 0.0 if density == 0 else (72.0 if density == 1 else 104.0)
		else:
			_sun_light.shadow_enabled = true
			_sun_light.directional_shadow_max_distance = 76.0 if density == 0 else (112.0 if density == 1 else 135.0)
	if _env_node != null and _env_node.environment != null:
		var env: Environment = _env_node.environment
		if mobile_profile:
			env.glow_enabled = (density >= 2)
			env.glow_intensity = 0.22
			env.fog_enabled = (density >= 1)
		else:
			env.glow_enabled = (density >= 1)
			env.glow_intensity = 0.24 if density == 1 else 0.28
			env.fog_enabled = true
	var sky_frac: float
	var detail_dist: float
	var tag_dist: float
	if mobile_profile:
		sky_frac = 0.42 if density == 0 else (0.68 if density == 1 else 0.88)
		detail_dist = 56.0 if density == 0 else (82.0 if density == 1 else 112.0)
		tag_dist = 58.0 if density == 0 else (76.0 if density == 1 else 96.0)
	else:
		sky_frac = 0.60 if density == 0 else (0.85 if density == 1 else 1.0)
		detail_dist = 74.0 if density == 0 else (105.0 if density == 1 else 145.0)
		tag_dist = 74.0 if density == 0 else (92.0 if density == 1 else 120.0)
	for entry in _skyline_mms:
		var mm: MultiMesh = entry["mm"] as MultiMesh
		if mm != null:
			var max_c: int = int(entry["max_count"])
			mm.visible_instance_count = clampi(int(round(float(max_c) * sky_frac)), 4, max_c)
	for node in _detail_prop_nodes:
		if is_instance_valid(node):
			node.visibility_range_end = detail_dist
	for pid in _plot_visuals:
		var lbl: Label3D = _plot_visuals[pid].get("label", null) as Label3D
		if is_instance_valid(lbl):
			lbl.visibility_range_end = tag_dist


func _update_day_night_lighting(hour: float, force: bool = false) -> void:
	if _sun_light == null or _env_node == null:
		return
	var dn_enabled: bool = demo_city_mode or (AudioManager != null and AudioManager.day_night_enabled)
	var eff_hour: float = hour if dn_enabled else 14.0
	if not force and dn_enabled == _last_lit_enabled and absf(eff_hour - _last_lit_hour) < 0.16:
		return
	_last_lit_hour = eff_hour
	_last_lit_enabled = dn_enabled

	var env: Environment = _env_node.environment
	var sky_mat := env.sky.sky_material as ProceduralSkyMaterial

	# Smooth daylight factor: 0 at midnight, 1 at midday, vibrant synthwave dusk around 18-20h
	var day_curve: float = clampf(sin(((eff_hour - 6.0) / 24.0) * TAU) * 0.5 + 0.5, 0.0, 1.0)
	var dusk_factor: float = clampf(1.0 - absf(eff_hour - 18.5) / 2.8, 0.0, 1.0) + clampf(1.0 - absf(eff_hour - 6.5) / 2.2, 0.0, 1.0)
	dusk_factor = clampf(dusk_factor, 0.0, 1.0)

	var night_top := Color(0.03, 0.05, 0.13)
	var day_top := Color(0.24, 0.54, 0.86)
	var dusk_top := Color(0.18, 0.12, 0.36)

	var night_hor := Color(0.08, 0.14, 0.28)
	var day_hor := Color(0.68, 0.84, 0.96)
	var dusk_hor := Color(0.88, 0.38, 0.54)

	if sky_mat != null:
		sky_mat.sky_top_color = night_top.lerp(day_top, day_curve).lerp(dusk_top, dusk_factor * 0.65)
		sky_mat.sky_horizon_color = night_hor.lerp(day_hor, day_curve).lerp(dusk_hor, dusk_factor * 0.75)
		sky_mat.ground_horizon_color = sky_mat.sky_horizon_color.darkened(0.45)

	env.ambient_light_color = Color(0.32, 0.42, 0.66).lerp(Color(0.76, 0.84, 0.92), day_curve).lerp(Color(0.68, 0.44, 0.62), dusk_factor * 0.45)
	env.ambient_light_energy = lerpf(0.62, 0.96, day_curve)
	env.fog_light_color = sky_mat.sky_horizon_color.darkened(0.20) if sky_mat != null else Color(0.1, 0.16, 0.28)

	var sun_col: Color = Color(0.52, 0.68, 0.98).lerp(Color(1.0, 0.98, 0.92), day_curve).lerp(Color(1.0, 0.60, 0.44), dusk_factor * 0.7)
	_sun_light.light_color = sun_col
	_sun_light.light_energy = lerpf(0.58, 1.52, day_curve)
	var sun_pitch: float = lerpf(-32.0, -56.0, day_curve)
	var sun_yaw: float = lerpf(-80.0, 35.0, clampf((eff_hour - 6.0) / 14.0, 0.0, 1.0))
	_sun_light.rotation_degrees = Vector3(sun_pitch, sun_yaw, 0.0)

	# Dynamic dusk/night illumination for building windows, neon signs, streetlamps & vehicle headlights!
	var night_factor: float = clampf(1.0 - day_curve + dusk_factor * 0.35, 0.0, 1.0)
	BuildingMeshBuilder.set_night_factor(night_factor, force)
	if living_sim != null:
		living_sim.set_night_factor(night_factor)
	var lamp_energy: float = lerpf(0.45, 2.75, night_factor)
	for lm in _lamp_mats:
		if is_instance_valid(lm):
			lm.emission_energy_multiplier = lamp_energy
	var sky_energy: float = lerpf(0.28, 1.45, night_factor)
	for sm in _skyline_glow_mats:
		if is_instance_valid(sm):
			sm.emission_energy_multiplier = sky_energy


func _cached_env_mat(color: Color, roughness: float = 0.75, metallic: float = 0.08, emit: Color = Color.BLACK, emit_energy: float = 0.0) -> StandardMaterial3D:
	var mkey: String = "%s|%.2f|%.2f|%s|%.2f" % [color.to_html(true), roughness, metallic, emit.to_html(false), emit_energy]
	if _env_mat_cache.has(mkey):
		return _env_mat_cache[mkey]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	if emit_energy > 0.01:
		mat.emission_enabled = true
		mat.emission = emit
		mat.emission_energy_multiplier = emit_energy
	_env_mat_cache[mkey] = mat
	return mat


func _prepare_prop_mesh(src: Mesh, overrides: Dictionary) -> Mesh:
	var key_parts: PackedStringArray = PackedStringArray([str(src.get_instance_id())])
	var prefixes: Array = overrides.keys()
	prefixes.sort()
	for p in prefixes:
		var om: Material = overrides[p] as Material
		key_parts.append("%s=%d" % [str(p), om.get_instance_id() if om != null else 0])
	var ckey: String = "|".join(key_parts)
	if _prepared_prop_cache.has(ckey):
		return _prepared_prop_cache[ckey] as Mesh

	var dup: Mesh = src.duplicate() as Mesh
	for s in range(dup.get_surface_count()):
		var sm: Material = dup.surface_get_material(s)
		if sm == null:
			continue
		var mname: String = sm.resource_name
		for prefix in overrides:
			if mname == prefix or mname.begins_with(prefix + "."):
				dup.surface_set_material(s, overrides[prefix])
				break
	_prepared_prop_cache[ckey] = dup
	return dup


func _spawn_custom_prop(parent: Node3D, prop_id: String, pos: Vector3, rot_y_deg: float, overrides: Dictionary) -> bool:
	var src_mesh: Mesh = AssetRegistry.get_prop_mesh(prop_id)
	if src_mesh == null:
		return false
	var mi := MeshInstance3D.new()
	mi.name = "Prop_" + prop_id
	mi.mesh = _prepare_prop_mesh(src_mesh, overrides)
	mi.position = pos
	mi.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	custom_props_loaded += 1
	return true


func _spawn_batched_prop_mm(parent: Node3D, node_name: String, prop_id: String, transforms: Array[Transform3D], overrides: Dictionary, instance_colors: Array[Color] = [], is_detail_lod: bool = false) -> bool:
	var src_mesh: Mesh = AssetRegistry.get_prop_mesh(prop_id)
	if src_mesh == null or transforms.is_empty():
		return false
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var use_col: bool = (instance_colors.size() == transforms.size())
	mm.use_colors = use_col
	mm.instance_count = transforms.size()
	mm.mesh = _prepare_prop_mesh(src_mesh, overrides)
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
		if use_col:
			mm.set_instance_color(i, instance_colors[i])
	mmi.multimesh = mm
	parent.add_child(mmi)
	if is_detail_lod:
		_detail_prop_nodes.append(mmi)
	custom_props_loaded += 1
	return true


func _make_box_mm(parent: Node3D, node_name: String, transforms: Array[Transform3D], mat: Material) -> MultiMeshInstance3D:
	if _env_unit_box == null:
		_env_unit_box = BoxMesh.new()
		_env_unit_box.size = Vector3.ONE
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.material_override = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = transforms.size()
	mm.mesh = _env_unit_box
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
	mmi.multimesh = mm
	parent.add_child(mmi)
	return mmi


func _make_box_mesh(parent: Node3D, size: Vector3, pos: Vector3, color: Color, roughness: float = 0.75, metallic: float = 0.08, emit: Color = Color.BLACK, emit_energy: float = 0.0, shadows: bool = false) -> MeshInstance3D:
	if _env_unit_box == null:
		_env_unit_box = BoxMesh.new()
		_env_unit_box.size = Vector3.ONE
	var mi := MeshInstance3D.new()
	mi.mesh = _env_unit_box
	mi.scale = size
	mi.material_override = _cached_env_mat(color, roughness, metallic, emit, emit_energy)
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _build_city_environment() -> void:
	var env_root := Node3D.new()
	env_root.name = "CityGeometry"
	add_child(env_root)

	# 1. Surrounding Deep Neon Bay Water
	_make_box_mesh(env_root, Vector3(320.0, 0.5, 320.0), Vector3(0.0, -1.65, 0.0), Color(0.03, 0.09, 0.18), 0.16, 0.55)

	# 2. Raised City Island Foundation Deck
	_make_box_mesh(env_root, Vector3(96.0, 1.6, 80.0), Vector3(0.0, -0.82, 0.0), Color(0.10, 0.13, 0.20), 0.82, 0.12)
	# Glowing Seawall Perimeter Trim (MultiMesh-batched: 4 edges -> 1 draw call)
	var seawall_mat := _cached_env_mat(Color(0.0, 0.85, 0.95), 0.2, 0.1, Color(0.0, 0.85, 0.95), 1.4)
	var seawall_xforms: Array[Transform3D] = [
		Transform3D(Basis.from_scale(Vector3(96.5, 0.16, 0.35)), Vector3(0.0, -0.05, 40.0)),
		Transform3D(Basis.from_scale(Vector3(96.5, 0.16, 0.35)), Vector3(0.0, -0.05, -40.0)),
		Transform3D(Basis.from_scale(Vector3(0.35, 0.16, 80.5)), Vector3(48.0, -0.05, 0.0)),
		Transform3D(Basis.from_scale(Vector3(0.35, 0.16, 80.5)), Vector3(-48.0, -0.05, 0.0)),
	]
	_make_box_mm(env_root, "SeawallTrimMM", seawall_xforms, seawall_mat)

	# 3. Subtle District Base Tinting Pads (Quadrants)
	_make_box_mesh(env_root, Vector3(41.0, 0.06, 33.5), Vector3(-24.5, -0.01, 20.75), Color(0.11, 0.16, 0.23), 0.85) # Neon Quarter
	_make_box_mesh(env_root, Vector3(41.0, 0.06, 33.5), Vector3(-24.5, -0.01, -20.75), Color(0.14, 0.14, 0.19), 0.85) # Harbor Industrial
	_make_box_mesh(env_root, Vector3(41.0, 0.06, 33.5), Vector3(24.5, -0.01, 20.75), Color(0.14, 0.12, 0.22), 0.85) # Midtown Plaza
	_make_box_mesh(env_root, Vector3(41.0, 0.06, 33.5), Vector3(24.5, -0.01, -20.75), Color(0.10, 0.14, 0.24), 0.85) # Apex Tech Spire

	# 4. Grand Asphalt Boulevards (X=0, Z=0) & Secondary District Streets (Batched: 6 roads -> 1 draw call)
	var road_mat := _cached_env_mat(Color(0.06, 0.07, 0.10), 0.90)
	var road_xforms: Array[Transform3D] = [
		Transform3D(Basis.from_scale(Vector3(7.6, 0.08, 78.0)), Vector3(0.0, 0.0, 0.0)),
		Transform3D(Basis.from_scale(Vector3(94.0, 0.08, 7.6)), Vector3(0.0, 0.0, 0.0)),
		Transform3D(Basis.from_scale(Vector3(3.8, 0.07, 75.0)), Vector3(-23.25, 0.0, 0.0)),
		Transform3D(Basis.from_scale(Vector3(3.8, 0.07, 75.0)), Vector3(23.25, 0.0, 0.0)),
		Transform3D(Basis.from_scale(Vector3(90.0, 0.07, 3.8)), Vector3(0.0, 0.0, -23.25)),
		Transform3D(Basis.from_scale(Vector3(90.0, 0.07, 3.8)), Vector3(0.0, 0.0, 23.25)),
	]
	_make_box_mm(env_root, "AsphaltRoadsMM", road_xforms, road_mat)

	# Glowing Lane Center Strips along Main Boulevards (Batched: 32 strips -> 2 draw calls)
	var cyan_strip_xforms: Array[Transform3D] = []
	var mag_strip_xforms: Array[Transform3D] = []
	for i in range(-9, 10):
		if abs(i) <= 1:
			continue
		cyan_strip_xforms.append(Transform3D(Basis.from_scale(Vector3(0.16, 0.09, 2.2)), Vector3(0.0, 0.01, float(i) * 4.0)))
		mag_strip_xforms.append(Transform3D(Basis.from_scale(Vector3(2.2, 0.09, 0.16)), Vector3(float(i) * 4.6, 0.01, 0.0)))
	_make_box_mm(env_root, "RoadStripsCyanMM", cyan_strip_xforms, _cached_env_mat(Color(0.0, 0.88, 1.0), 0.2, 0.0, Color(0.0, 0.88, 1.0), 1.6))
	_make_box_mm(env_root, "RoadStripsMagentaMM", mag_strip_xforms, _cached_env_mat(Color(0.95, 0.35, 0.88), 0.2, 0.0, Color(0.95, 0.35, 0.88), 1.6))

	# 5. Central Neon Nexus Plaza Monument at (0, 0, 0)
	var plaza := Node3D.new()
	plaza.name = "CentralPlaza"
	env_root.add_child(plaza)
	var monument_scene: PackedScene = AssetRegistry.get_prop_scene("nexus_monument")
	if monument_scene != null:
		var m_inst := monument_scene.instantiate() as Node3D
		if m_inst != null:
			var m_overrides: Dictionary = {
				"Mat_PropDark": _cached_env_mat(Color(0.11, 0.14, 0.22), 0.45, 0.32),
				"Mat_PropBase": _cached_env_mat(Color(0.16, 0.22, 0.32), 0.38, 0.38),
				"Mat_PropAccent": _cached_env_mat(Color(0.24, 0.44, 0.58), 0.30, 0.48),
				"Mat_PropNeon": _cached_env_mat(Color(0.0, 0.94, 1.0), 0.14, 0.15, Color(0.0, 0.92, 1.0), 2.3),
			}
			for child in m_inst.get_children():
				if child is MeshInstance3D:
					var cmi := child as MeshInstance3D
					cmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					if cmi.mesh != null:
						cmi.mesh = _prepare_prop_mesh(cmi.mesh, m_overrides)
			plaza.add_child(m_inst)
			_central_crystal = m_inst.find_child("NexusCrystal*", true, false) as Node3D
			custom_props_loaded += 1
	if _central_crystal == null:
		var ped := MeshInstance3D.new()
		var ped_mesh := CylinderMesh.new()
		ped_mesh.top_radius = 3.2
		ped_mesh.bottom_radius = 3.6
		ped_mesh.height = 0.45
		ped_mesh.radial_segments = 16
		ped.mesh = ped_mesh
		var ped_mat := StandardMaterial3D.new()
		ped_mat.albedo_color = Color(0.12, 0.16, 0.24)
		ped_mat.metallic = 0.3
		ped_mat.roughness = 0.4
		ped.material_override = ped_mat
		ped.position = Vector3(0.0, 0.22, 0.0)
		plaza.add_child(ped)

		var ring := MeshInstance3D.new()
		var r_mesh := TorusMesh.new()
		r_mesh.inner_radius = 2.75
		r_mesh.outer_radius = 3.0
		ring.mesh = r_mesh
		var r_mat := StandardMaterial3D.new()
		r_mat.albedo_color = Color(0.0, 0.92, 1.0)
		r_mat.emission_enabled = true
		r_mat.emission = Color(0.0, 0.92, 1.0)
		r_mat.emission_energy_multiplier = 2.4
		ring.material_override = r_mat
		ring.position = Vector3(0.0, 0.48, 0.0)
		plaza.add_child(ring)

		_central_crystal = Node3D.new()
		_central_crystal.name = "NexusCrystal"
		_central_crystal.position = Vector3(0.0, 2.7, 0.0)
		plaza.add_child(_central_crystal)
		var cry := _make_box_mesh(_central_crystal, Vector3(1.15, 2.1, 1.15), Vector3.ZERO, Color(0.0, 0.95, 1.0), 0.15, 0.3, Color(0.1, 0.85, 1.0), 2.2)
		cry.rotation_degrees = Vector3(18.0, 45.0, 18.0)

	# 6. Stylized Streetlamps & Modern Trees along the Grand Boulevards (MultiMesh-batched when custom GLBs exist!)
	var cyan_lamp_xforms: Array[Transform3D] = []
	var mag_lamp_xforms: Array[Transform3D] = []
	for offset in [-34.0, -13.0, 13.0, 34.0]:
		# Face luminaire boom arm inward toward the asphalt boulevard!
		cyan_lamp_xforms.append(Transform3D(Basis(Vector3.UP, deg_to_rad(-90.0)), Vector3(4.3, 0.0, offset)))
		cyan_lamp_xforms.append(Transform3D(Basis(Vector3.UP, deg_to_rad(90.0)), Vector3(-4.3, 0.0, offset)))
		mag_lamp_xforms.append(Transform3D(Basis(Vector3.UP, deg_to_rad(180.0)), Vector3(offset, 0.0, 4.3)))
		mag_lamp_xforms.append(Transform3D(Basis(Vector3.UP, 0.0), Vector3(offset, 0.0, -4.3)))

	var lamp_base_mat := _cached_env_mat(Color(0.18, 0.22, 0.30), 0.48, 0.42)
	var lamp_dark_mat := _cached_env_mat(Color(0.10, 0.13, 0.19), 0.62, 0.30)
	var lamp_acc_mat := _cached_env_mat(Color(0.28, 0.35, 0.46), 0.38, 0.48)
	var cyan_bulb := _cached_env_mat(Color(0.0, 0.9, 1.0), 0.2, 0.0, Color(0.0, 0.9, 1.0), 2.2)
	var mag_bulb := _cached_env_mat(Color(0.96, 0.35, 0.85), 0.2, 0.0, Color(0.96, 0.35, 0.85), 2.2)

	var ok_cl := _spawn_batched_prop_mm(env_root, "StreetlampsCyanMM", "streetlamp", cyan_lamp_xforms, {
		"Mat_PropBase": lamp_base_mat, "Mat_PropDark": lamp_dark_mat, "Mat_PropAccent": lamp_acc_mat, "Mat_PropNeon": cyan_bulb
	})
	var ok_ml := _spawn_batched_prop_mm(env_root, "StreetlampsMagentaMM", "streetlamp", mag_lamp_xforms, {
		"Mat_PropBase": lamp_base_mat, "Mat_PropDark": lamp_dark_mat, "Mat_PropAccent": lamp_acc_mat, "Mat_PropNeon": mag_bulb
	})
	if ok_cl and ok_ml:
		if not _lamp_mats.has(cyan_bulb):
			_lamp_mats.append(cyan_bulb)
		if not _lamp_mats.has(mag_bulb):
			_lamp_mats.append(mag_bulb)
	else:
		for offset in [-34.0, -13.0, 13.0, 34.0]:
			_spawn_streetlamp(env_root, Vector3(4.3, 0.0, offset), Color(0.0, 0.9, 1.0))
			_spawn_streetlamp(env_root, Vector3(-4.3, 0.0, offset), Color(0.0, 0.9, 1.0))
			_spawn_streetlamp(env_root, Vector3(offset, 0.0, 4.3), Color(0.96, 0.35, 0.85))
			_spawn_streetlamp(env_root, Vector3(offset, 0.0, -4.3), Color(0.96, 0.35, 0.85))

	var tree_xforms: Array[Transform3D] = []
	var tree_idx: int = 0
	for tx in [-43.5, 43.5]:
		for tz in [-30.0, -14.0, 14.0, 30.0]:
			tree_xforms.append(Transform3D(Basis(Vector3.UP, float(tree_idx) * 0.9), Vector3(tx, 0.0, tz)))
			tree_idx += 1
	for tx in [-33.0, -13.0, 13.0, 33.0]:
		tree_xforms.append(Transform3D(Basis(Vector3.UP, float(tree_idx) * 1.1), Vector3(tx, 0.0, 36.2)))
		tree_idx += 1
		tree_xforms.append(Transform3D(Basis(Vector3.UP, float(tree_idx) * 1.3), Vector3(tx, 0.0, -36.2)))
		tree_idx += 1

	var ok_trees := _spawn_batched_prop_mm(env_root, "TreePlantersMM", "tree_planter", tree_xforms, {
		"Mat_PropBase": _cached_env_mat(Color(0.16, 0.21, 0.28), 0.68, 0.14),
		"Mat_PropDark": _cached_env_mat(Color(0.10, 0.13, 0.18), 0.85, 0.05),
		"Mat_PropNeon": _cached_env_mat(Color(0.12, 0.85, 0.72), 0.2, 0.0, Color(0.12, 0.85, 0.72), 1.0),
		"Mat_PropTrunk": _cached_env_mat(Color(0.32, 0.22, 0.16), 0.88, 0.04),
		"Mat_PropFoliage": BuildingMeshBuilder._mat(Color(0.14, 0.56, 0.44), 0.05, 0.75),
	})
	if not ok_trees:
		for xf in tree_xforms:
			_spawn_stylized_tree(env_root, xf.origin)

	# Illuminated Crosswalk Zebra Strips around Central Plaza (Batched: 16 strips -> 2 draw calls)
	var cw_cyan_xforms: Array[Transform3D] = []
	var cw_mag_xforms: Array[Transform3D] = []
	for cw in [-1.8, -0.6, 0.6, 1.8]:
		cw_cyan_xforms.append(Transform3D(Basis.from_scale(Vector3(0.45, 0.09, 1.3)), Vector3(cw, 0.01, 5.2)))
		cw_cyan_xforms.append(Transform3D(Basis.from_scale(Vector3(0.45, 0.09, 1.3)), Vector3(cw, 0.01, -5.2)))
		cw_mag_xforms.append(Transform3D(Basis.from_scale(Vector3(1.3, 0.09, 0.45)), Vector3(5.2, 0.01, cw)))
		cw_mag_xforms.append(Transform3D(Basis.from_scale(Vector3(1.3, 0.09, 0.45)), Vector3(-5.2, 0.01, cw)))
	_make_box_mm(env_root, "CrosswalksCyanMM", cw_cyan_xforms, _cached_env_mat(Color(0.75, 0.88, 0.98), 0.4, 0.0, Color(0.45, 0.85, 1.0), 0.55))
	_make_box_mm(env_root, "CrosswalksMagentaMM", cw_mag_xforms, _cached_env_mat(Color(0.75, 0.88, 0.98), 0.4, 0.0, Color(0.95, 0.45, 0.88), 0.55))

	# Harbor Industrial Waterfront Freight Piers, Ship-to-Shore Cranes, Reach-Stackers & Stacked Shipping Containers (MultiMesh-batched!)
	var container_cols: Array[Color] = [Color(0.92, 0.45, 0.16), Color(0.14, 0.56, 0.64), Color(0.88, 0.72, 0.18)]
	var cont_dark := _cached_env_mat(Color(0.14, 0.16, 0.20), 0.65, 0.35)
	var cont_vcol := StandardMaterial3D.new()
	cont_vcol.vertex_color_use_as_albedo = true
	cont_vcol.roughness = 0.56
	cont_vcol.metallic = 0.22

	var crane_beacon := _cached_env_mat(Color(1.0, 0.75, 0.18), 0.2, 0.0, Color(1.0, 0.75, 0.18), 2.1)
	var crane_mats: Dictionary = {
		"Mat_PropDark": _cached_env_mat(Color(0.14, 0.17, 0.23), 0.65, 0.32),
		"Mat_PropBase": _cached_env_mat(Color(0.24, 0.27, 0.34), 0.50, 0.36),
		"Mat_PropAccent": _cached_env_mat(Color(0.92, 0.68, 0.16), 0.42, 0.36),
		"Mat_PropGlass": _cached_env_mat(Color(0.14, 0.34, 0.52), 0.16, 0.55, Color(0.14, 0.42, 0.62), 0.40),
		"Mat_PropNeon": crane_beacon,
	}
	var pier_xforms: Array[Transform3D] = [
		Transform3D(Basis.from_scale(Vector3(5.6, 0.65, 8.2)), Vector3(-34.0, -0.5, -43.5)),
		Transform3D(Basis.from_scale(Vector3(5.6, 0.65, 8.2)), Vector3(-18.0, -0.5, -43.5)),
	]
	_make_box_mm(env_root, "HarborPiersMM", pier_xforms, _cached_env_mat(Color(0.14, 0.17, 0.24), 0.8))

	var crane_xforms: Array[Transform3D] = [
		Transform3D(Basis.IDENTITY, Vector3(-35.15, -0.18, -43.2)),
		Transform3D(Basis.IDENTITY, Vector3(-19.15, -0.18, -43.2)),
	]
	var cranes_ok := _spawn_batched_prop_mm(env_root, "HarborCranesMM", "harbor_crane", crane_xforms, crane_mats)
	if cranes_ok:
		if not _lamp_mats.has(crane_beacon):
			_lamp_mats.append(crane_beacon)
	else:
		for pier_x in [-34.0, -18.0]:
			_make_box_mesh(env_root, Vector3(0.55, 5.4, 0.55), Vector3(pier_x - 1.5, 2.3, -44.2), Color(0.85, 0.62, 0.16), 0.45, 0.35)
			_make_box_mesh(env_root, Vector3(5.6, 0.45, 0.55), Vector3(pier_x + 0.5, 4.9, -44.2), Color(0.95, 0.72, 0.18), 0.4, 0.35)
			_make_box_mesh(env_root, Vector3(0.35, 0.35, 0.35), Vector3(pier_x - 1.5, 5.25, -44.2), Color(1.0, 0.75, 0.18), 0.2, 0.0, Color(1.0, 0.75, 0.18), 1.8)

	# All 7 Harbor cargo containers (4 pier + 3 apron) batched into 1 vertex-colored MultiMesh (14 -> 2 draw calls)
	var cont_xforms: Array[Transform3D] = [
		Transform3D(Basis.IDENTITY, Vector3(-32.6, -0.18, -42.6)),
		Transform3D(Basis(Vector3.UP, deg_to_rad(6.0)), Vector3(-32.6, 0.96, -42.8)),
		Transform3D(Basis.IDENTITY, Vector3(-16.6, -0.18, -42.6)),
		Transform3D(Basis(Vector3.UP, deg_to_rad(6.0)), Vector3(-16.6, 0.96, -42.8)),
		Transform3D(Basis(Vector3.UP, deg_to_rad(90.0)), Vector3(-39.6, 0.0, -38.1)),
		Transform3D(Basis(Vector3.UP, deg_to_rad(86.0)), Vector3(-39.6, 1.14, -38.1)),
		Transform3D(Basis(Vector3.UP, deg_to_rad(90.0)), Vector3(-16.4, 0.0, -38.2)),
	]
	var cont_colors: Array[Color] = [
		container_cols[0], container_cols[1], container_cols[1], container_cols[2],
		container_cols[1], container_cols[0], container_cols[2],
	]
	var cont_ok := _spawn_batched_prop_mm(env_root, "ShippingContainersMM", "shipping_container", cont_xforms, {
		"Mat_PropBase": cont_vcol,
		"Mat_PropDark": cont_dark,
	}, cont_colors)
	if not cont_ok:
		for pier_idx in range(2):
			var pier_x: float = -34.0 if pier_idx == 0 else -18.0
			_make_box_mesh(env_root, Vector3(1.4, 1.1, 2.8), Vector3(pier_x + 1.4, 0.4, -42.6), container_cols[pier_idx % 3], 0.6, 0.2)
			_make_box_mesh(env_root, Vector3(1.4, 1.1, 2.8), Vector3(pier_x + 1.4, 1.52, -42.8), container_cols[(pier_idx + 1) % 3], 0.6, 0.2)

	# Harbor Waterfront Apron Terminal Activity (strictly clear of Harbor plots z>=-32.4, label z=-36.2 & road x=-23.25±1.9!)
	var stacker_mats: Dictionary = {
		"Mat_PropDark": _cached_env_mat(Color(0.11, 0.13, 0.17), 0.72, 0.24),
		"Mat_PropBase": _cached_env_mat(Color(0.22, 0.26, 0.34), 0.48, 0.34),
		"Mat_PropAccent": _cached_env_mat(Color(0.94, 0.64, 0.16), 0.40, 0.35),
		"Mat_PropGlass": _cached_env_mat(Color(0.14, 0.34, 0.52), 0.16, 0.55, Color(0.14, 0.42, 0.62), 0.35),
		"Mat_PropNeon": crane_beacon,
	}
	var stacker_xforms: Array[Transform3D] = [
		Transform3D(Basis(Vector3.UP, deg_to_rad(68.0)), Vector3(-28.4, 0.0, -37.9)),
		Transform3D(Basis(Vector3.UP, deg_to_rad(-72.0)), Vector3(-9.6, 0.0, -38.1)),
	]
	_spawn_batched_prop_mm(env_root, "ContainerStackersMM", "container_stacker", stacker_xforms, stacker_mats, [], true)

	# District-Specific Landmarks & Street Ambience (Distinct Identity Across All 4 Quadrants!)
	_build_district_decorations(env_root)

	# 7. District Floating Name Labels in World Space
	_add_district_marker(env_root, "NEON QUARTER", Vector3(-23.0, 0.35, 36.2), Color(0.0, 0.92, 1.0))
	_add_district_marker(env_root, "HARBOR INDUSTRIAL", Vector3(-23.0, 0.35, -36.2), Color(0.98, 0.76, 0.20))
	_add_district_marker(env_root, "MIDTOWN PLAZA", Vector3(23.0, 0.35, 36.2), Color(0.96, 0.32, 0.86))
	_add_district_marker(env_root, "APEX TECH SPIRE", Vector3(23.0, 0.35, -36.2), Color(0.32, 0.72, 1.0))

	# 8. Distant Low-Poly Metropolis Skyline Backdrop across the water
	_build_distant_skyline(env_root)


func _build_district_decorations(parent: Node3D) -> void:
	# 1. Neon Quarter (SW): Contoured glowing cyan urban benches (Batched MM) & corner gateway pylon
	var bench_mats: Dictionary = {
		"Mat_PropBase": _cached_env_mat(Color(0.16, 0.22, 0.30), 0.65, 0.18),
		"Mat_PropAccent": _cached_env_mat(Color(0.24, 0.34, 0.46), 0.50, 0.28),
		"Mat_PropDark": _cached_env_mat(Color(0.10, 0.13, 0.19), 0.72, 0.25),
		"Mat_PropNeon": _cached_env_mat(Color(0.0, 0.90, 1.0), 0.2, 0.0, Color(0.0, 0.90, 1.0), 1.4),
	}
	var bench_xforms: Array[Transform3D] = [
		Transform3D(Basis(Vector3.UP, deg_to_rad(180.0)), Vector3(-4.6, 0.0, 12.5)),
		Transform3D(Basis(Vector3.UP, deg_to_rad(180.0)), Vector3(-4.6, 0.0, 29.0)),
	]
	if not _spawn_batched_prop_mm(parent, "DistrictBenchesMM", "bench", bench_xforms, bench_mats, [], true):
		for bz in [12.5, 29.0]:
			_make_box_mesh(parent, Vector3(0.7, 0.42, 2.0), Vector3(-4.6, 0.21, bz), Color(0.16, 0.22, 0.30), 0.7)
			_make_box_mesh(parent, Vector3(0.74, 0.08, 2.04), Vector3(-4.6, 0.44, bz), Color(0.0, 0.90, 1.0), 0.2, 0.0, Color(0.0, 0.90, 1.0), 1.3)
	_spawn_district_pylon(parent, Vector3(-43.8, 0.0, 36.2), Color(0.0, 0.92, 1.0))

	# 2. Harbor Industrial (NW): Automated freight floodlight & cargo telemetry towers (Batched MM) + corner pylon
	var harbor_flood_neon := _cached_env_mat(Color(1.0, 0.74, 0.20), 0.2, 0.0, Color(1.0, 0.74, 0.20), 2.1)
	if not _lamp_mats.has(harbor_flood_neon):
		_lamp_mats.append(harbor_flood_neon)
	var harbor_equip_mats: Dictionary = {
		"Mat_PropDark": _cached_env_mat(Color(0.14, 0.16, 0.20), 0.65, 0.34),
		"Mat_PropBase": _cached_env_mat(Color(0.24, 0.26, 0.30), 0.50, 0.40),
		"Mat_PropAccent": _cached_env_mat(Color(0.88, 0.66, 0.18), 0.42, 0.36),
		"Mat_PropNeon": harbor_flood_neon,
	}
	var flood_xforms: Array[Transform3D] = [
		Transform3D(Basis.IDENTITY, Vector3(-43.8, 0.0, -12.5)),
		Transform3D(Basis.IDENTITY, Vector3(-43.8, 0.0, -29.0)),
	]
	if not _spawn_batched_prop_mm(parent, "HarborFloodlightsMM", "harbor_loading_equipment", flood_xforms, harbor_equip_mats):
		for hz in [-12.5, -29.0]:
			_make_box_mesh(parent, Vector3(0.28, 4.2, 0.28), Vector3(-43.8, 2.1, hz), Color(0.24, 0.24, 0.28), 0.5, 0.4)
			var flood := _make_box_mesh(parent, Vector3(0.85, 0.32, 0.5), Vector3(-43.5, 4.25, hz), Color(1.0, 0.74, 0.20), 0.2, 0.0, Color(1.0, 0.74, 0.20), 2.1)
			var fmat := flood.material_override as StandardMaterial3D
			if fmat != null and not _lamp_mats.has(fmat):
				_lamp_mats.append(fmat)
	_spawn_district_pylon(parent, Vector3(-43.8, 0.0, -36.2), Color(0.98, 0.76, 0.20))

	# 3. Midtown Plaza (SE): Vibrant magenta-lit holo-billboard kiosks (Batched MM) & gateway pylon
	var kiosk_neon := _cached_env_mat(Color(0.96, 0.28, 0.84), 0.2, 0.0, Color(0.96, 0.28, 0.84), 1.85)
	if not _lamp_mats.has(kiosk_neon):
		_lamp_mats.append(kiosk_neon)
	var kiosk_mats: Dictionary = {
		"Mat_PropBase": _cached_env_mat(Color(0.20, 0.14, 0.28), 0.45, 0.30),
		"Mat_PropAccent": _cached_env_mat(Color(0.56, 0.22, 0.58), 0.35, 0.35),
		"Mat_PropDark": _cached_env_mat(Color(0.11, 0.09, 0.16), 0.60, 0.25),
		"Mat_PropNeon": kiosk_neon,
	}
	var kiosk_xforms: Array[Transform3D] = [
		Transform3D(Basis.IDENTITY, Vector3(13.0, 0.0, 4.55)),
		Transform3D(Basis.IDENTITY, Vector3(33.5, 0.0, 4.55)),
	]
	if not _spawn_batched_prop_mm(parent, "HoloKiosksMM", "holo_kiosk", kiosk_xforms, kiosk_mats, [], true):
		for mx in [13.0, 33.5]:
			_make_box_mesh(parent, Vector3(0.32, 2.6, 0.32), Vector3(mx, 1.3, 4.55), Color(0.20, 0.14, 0.28), 0.4, 0.3)
			_make_box_mesh(parent, Vector3(1.85, 1.15, 0.16), Vector3(mx, 2.35, 4.55), Color(0.96, 0.28, 0.84), 0.2, 0.0, Color(0.96, 0.28, 0.84), 1.65)
	_spawn_district_pylon(parent, Vector3(43.8, 0.0, 36.2), Color(0.96, 0.32, 0.86))

	# 4. Apex Tech Spire (NE): Futuristic cantilevered glass transit shelters (Batched MM) & electric-blue pylon
	var shelter_neon := _cached_env_mat(Color(0.28, 0.78, 1.0), 0.2, 0.0, Color(0.28, 0.78, 1.0), 1.95)
	if not _lamp_mats.has(shelter_neon):
		_lamp_mats.append(shelter_neon)
	var shelter_mats: Dictionary = {
		"Mat_PropBase": _cached_env_mat(Color(0.20, 0.26, 0.36), 0.40, 0.48),
		"Mat_PropAccent": _cached_env_mat(Color(0.26, 0.40, 0.58), 0.35, 0.45),
		"Mat_PropDark": _cached_env_mat(Color(0.11, 0.15, 0.22), 0.60, 0.30),
		"Mat_PropGlass": _cached_env_mat(Color(0.14, 0.34, 0.56), 0.16, 0.55, Color(0.12, 0.45, 0.68), 0.45),
		"Mat_PropNeon": shelter_neon,
	}
	var shelter_xforms: Array[Transform3D] = [
		Transform3D(Basis.IDENTITY, Vector3(13.0, 0.0, -4.65)),
		Transform3D(Basis.IDENTITY, Vector3(33.5, 0.0, -4.65)),
	]
	if not _spawn_batched_prop_mm(parent, "TransitSheltersMM", "transit_shelter", shelter_xforms, shelter_mats, [], true):
		for ax in [13.0, 33.5]:
			_make_box_mesh(parent, Vector3(2.4, 0.14, 1.1), Vector3(ax, 2.25, -4.65), Color(0.16, 0.32, 0.52), 0.2, 0.5)
			_make_box_mesh(parent, Vector3(2.45, 0.08, 0.12), Vector3(ax, 2.32, -4.15), Color(0.28, 0.78, 1.0), 0.2, 0.0, Color(0.28, 0.78, 1.0), 1.9)
			_make_box_mesh(parent, Vector3(0.14, 2.2, 0.14), Vector3(ax - 1.0, 1.1, -5.0), Color(0.22, 0.28, 0.38), 0.4, 0.5)
			_make_box_mesh(parent, Vector3(0.14, 2.2, 0.14), Vector3(ax + 1.0, 1.1, -5.0), Color(0.22, 0.28, 0.38), 0.4, 0.5)
	_spawn_district_pylon(parent, Vector3(43.8, 0.0, -36.2), Color(0.28, 0.74, 1.0))


func _spawn_district_pylon(parent: Node3D, pos: Vector3, col: Color) -> void:
	var neon_m := _cached_env_mat(col, 0.2, 0.0, col, 2.1)
	var ok := _spawn_custom_prop(parent, "district_pylon", pos, 45.0, {
		"Mat_PropDark": _cached_env_mat(Color(0.12, 0.16, 0.24), 0.55, 0.35),
		"Mat_PropBase": _cached_env_mat(Color(0.16, 0.22, 0.32), 0.40, 0.42),
		"Mat_PropNeon": neon_m,
	})
	if ok:
		if not _lamp_mats.has(neon_m):
			_lamp_mats.append(neon_m)
		return
	_make_box_mesh(parent, Vector3(1.2, 0.5, 1.2), pos + Vector3(0.0, 0.25, 0.0), Color(0.14, 0.18, 0.26), 0.6)
	_make_box_mesh(parent, Vector3(0.55, 5.2, 0.55), pos + Vector3(0.0, 2.85, 0.0), Color(0.12, 0.16, 0.24), 0.4, 0.4)
	_make_box_mesh(parent, Vector3(0.62, 0.45, 0.62), pos + Vector3(0.0, 5.1, 0.0), col, 0.2, 0.0, col, 2.1)


func _spawn_streetlamp(parent: Node3D, pos: Vector3, glow_color: Color) -> void:
	_make_box_mesh(parent, Vector3(0.16, 2.8, 0.16), pos + Vector3(0.0, 1.4, 0.0), Color(0.18, 0.22, 0.30), 0.5, 0.4)
	var bulb := _make_box_mesh(parent, Vector3(0.45, 0.16, 0.45), pos + Vector3(0.0, 2.85, 0.0), glow_color, 0.2, 0.0, glow_color, 2.2)
	var bmat := bulb.material_override as StandardMaterial3D
	if bmat != null and not _lamp_mats.has(bmat):
		_lamp_mats.append(bmat)


func _spawn_stylized_tree(parent: Node3D, pos: Vector3) -> void:
	_make_box_mesh(parent, Vector3(1.1, 0.35, 1.1), pos + Vector3(0.0, 0.18, 0.0), Color(0.16, 0.20, 0.26), 0.7)
	_make_box_mesh(parent, Vector3(0.28, 1.2, 0.28), pos + Vector3(0.0, 0.8, 0.0), Color(0.32, 0.22, 0.16), 0.9)
	var crown := MeshInstance3D.new()
	crown.mesh = BuildingMeshBuilder._get_unit_sphere()
	crown.scale = Vector3(0.95, 0.95, 0.95)
	crown.material_override = BuildingMeshBuilder._mat(Color(0.14, 0.56, 0.44), 0.05, 0.75)
	crown.position = pos + Vector3(0.0, 2.0, 0.0)
	crown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(crown)


func _add_district_marker(parent: Node3D, text: String, pos: Vector3, col: Color) -> void:
	var lbl := Label3D.new()
	lbl.text = text
	lbl.position = pos
	lbl.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	lbl.font_size = 76
	lbl.pixel_size = 0.028
	lbl.modulate = col
	lbl.outline_size = 8
	lbl.outline_modulate = Color(0.02, 0.04, 0.09, 0.9)
	parent.add_child(lbl)


func _build_distant_skyline(parent: Node3D) -> void:
	custom_skyline_batches = 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 42077

	# Stage 4 MultiMesh-Batched District Skyline Silhouettes (~12 draw calls total vs 88 procedural boxes!)
	# Strictly non-interactive visual backdrop with zero physics bodies and subtle O(1) day/night emissives.
	if AssetRegistry.has_all_skyline_assets():
		var quadrant_specs: Array[Dictionary] = [
			# NE behind Apex Tech Spire: Tallest corporate supertall skyline (electric cyan-blue)
			{
				"id": "apex_spire", "node": "SkylineApexMM", "count": 14,
				"ang_min": -1.50, "ang_max": -0.06, "dist_min": 68.0, "dist_max": 94.0,
				"w_min": 5.8, "w_max": 8.6, "h_min": 8.4, "h_max": 14.2,
				"dark": Color(0.055, 0.085, 0.155), "glass": Color(0.14, 0.42, 0.72), "neon": Color(0.24, 0.76, 1.0),
			},
			# SE behind Midtown Plaza: Dynamic sloped nightlife/commercial towers (vibrant magenta-violet)
			{
				"id": "midtown_tower", "node": "SkylineMidtownMM", "count": 12,
				"ang_min": 0.06, "ang_max": 1.50, "dist_min": 68.0, "dist_max": 94.0,
				"w_min": 5.4, "w_max": 8.0, "h_min": 7.2, "h_max": 12.0,
				"dark": Color(0.075, 0.065, 0.145), "glass": Color(0.42, 0.22, 0.56), "neon": Color(0.95, 0.30, 0.85),
			},
			# SW behind Neon Quarter: Stepped metropolitan residential blocks (warm glow + cyan collars)
			{
				"id": "residential_block", "node": "SkylineResidentialMM", "count": 12,
				"ang_min": 1.62, "ang_max": 3.06, "dist_min": 68.0, "dist_max": 94.0,
				"w_min": 5.2, "w_max": 7.8, "h_min": 6.6, "h_max": 11.2,
				"dark": Color(0.060, 0.090, 0.140), "glass": Color(0.68, 0.58, 0.38), "neon": Color(0.08, 0.86, 0.96),
			},
			# NW behind Harbor Industrial: Low-profile maritime industrial refineries & stacks (wide shipping channel!)
			{
				"id": "industrial_complex", "node": "SkylineIndustrialMM", "count": 10,
				"ang_min": -3.06, "ang_max": -1.62, "dist_min": 72.0, "dist_max": 96.0,
				"w_min": 6.2, "w_max": 9.2, "h_min": 5.6, "h_max": 9.6,
				"dark": Color(0.075, 0.080, 0.115), "glass": Color(0.55, 0.42, 0.18), "neon": Color(0.98, 0.74, 0.20),
			},
		]
		for spec in quadrant_specs:
			var sky_mesh: Mesh = AssetRegistry.get_skyline_mesh(str(spec["id"]))
			if sky_mesh == null:
				continue
			var count: int = int(spec["count"])
			var dark_m := _cached_env_mat(spec["dark"], 0.78, 0.18)
			var glass_col: Color = spec["glass"]
			var neon_col: Color = spec["neon"]
			var glass_m := StandardMaterial3D.new()
			glass_m.albedo_color = glass_col
			glass_m.roughness = 0.32
			glass_m.metallic = 0.35
			glass_m.emission_enabled = true
			glass_m.emission = glass_col
			glass_m.emission_energy_multiplier = 0.55
			var neon_m := StandardMaterial3D.new()
			neon_m.albedo_color = neon_col
			neon_m.roughness = 0.22
			neon_m.emission_enabled = true
			neon_m.emission = neon_col
			neon_m.emission_energy_multiplier = 1.15
			_skyline_glow_mats.append(glass_m)
			_skyline_glow_mats.append(neon_m)

			var mmi := MultiMeshInstance3D.new()
			mmi.name = str(spec["node"])
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.instance_count = count
			mm.mesh = _prepare_prop_mesh(sky_mesh, {
				"Mat_PropDark": dark_m,
				"Mat_PropGlass": glass_m,
				"Mat_PropNeon": neon_m,
			})
			for i in range(count):
				var frac: float = (float(i) + 0.5) / float(count)
				var angle: float = lerpf(float(spec["ang_min"]), float(spec["ang_max"]), frac) + rng.randf_range(-0.045, 0.045)
				var dist: float = rng.randf_range(float(spec["dist_min"]), float(spec["dist_max"]))
				var sx: float = rng.randf_range(float(spec["w_min"]), float(spec["w_max"]))
				var sy: float = rng.randf_range(float(spec["h_min"]), float(spec["h_max"]))
				# Gently peak skyline height near center of each district backdrop for natural metropolitan silhouette!
				var crest: float = 1.0 + 0.22 * sin(frac * PI)
				var pos := Vector3(cos(angle) * dist, -1.65, sin(angle) * dist)
				var rot := Basis(Vector3.UP, -angle + rng.randf_range(-0.25, 0.25)).scaled(Vector3(sx, sy * crest, sx))
				mm.set_instance_transform(i, Transform3D(rot, pos))
			mmi.multimesh = mm
			parent.add_child(mmi)
			_skyline_mms.append({"mm": mm, "max_count": count})
			custom_skyline_batches += 1
		if custom_skyline_batches == 4:
			return

	# Mandatory Procedural Fallback (Phase 11/12 backdrop)
	var colors: Array[Color] = [
		Color(0.0, 0.85, 0.98),
		Color(0.95, 0.30, 0.85),
		Color(0.98, 0.78, 0.22),
		Color(0.28, 0.65, 1.0),
	]
	for i in range(44):
		var angle: float = (float(i) / 44.0) * TAU + rng.randf_range(-0.04, 0.04)
		var dist: float = rng.randf_range(76.0, 108.0)
		var pos := Vector3(cos(angle) * dist, -1.5, sin(angle) * dist)
		var w: float = rng.randf_range(4.5, 9.5)
		var h: float = rng.randf_range(12.0, 38.0)
		_make_box_mesh(parent, Vector3(w, h, w), pos + Vector3(0.0, h * 0.5, 0.0), Color(0.06, 0.09, 0.16), 0.7, 0.2)
		var nc: Color = colors[i % colors.size()]
		_make_box_mesh(parent, Vector3(w + 0.12, 0.35, w + 0.12), pos + Vector3(0.0, h - 0.6, 0.0), nc, 0.2, 0.0, nc, 1.7)


func _spawn_world_ring_pulse(world_pos: Vector3, col: Color, max_scale: float = 1.65) -> void:
	if _fx_root == null or not is_inside_tree():
		return
	if AudioManager != null and not AudioManager.vfx_enabled:
		return
	var ring := MeshInstance3D.new()
	ring.mesh = BuildingMeshBuilder._get_torus(3.2, 3.6)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(col.r, col.g, col.b, 0.9)
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 2.3
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position = world_pos + Vector3(0.0, 0.35, 0.0)
	ring.scale = Vector3(0.5, 1.0, 0.5)
	_fx_root.add_child(ring)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(max_scale, 1.0, max_scale), 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.65)
	tw.chain().tween_callback(ring.queue_free)


func _on_plot_purchased(plot_id: String) -> void:
	_refresh_all_plot_visuals()
	if GameState.plots.has(plot_id):
		_spawn_world_ring_pulse(GameState.plots[plot_id]["position"], Color(0.18, 0.96, 0.62), 1.45)


func _on_district_unlocked(district_id: String) -> void:
	_refresh_all_plot_visuals()
	var centers: Dictionary = {
		"neon_quarter": Vector3(-18.0, 0.0, 16.0),
		"harbor_industrial": Vector3(-18.0, 0.0, -16.0),
		"midtown_commerce": Vector3(18.0, 0.0, 16.0),
		"apex_spire": Vector3(18.0, 0.0, -16.0),
	}
	if centers.has(district_id):
		var dcol: Color = BusinessCatalog.get_district(district_id).get("color", Color.CYAN)
		_spawn_world_ring_pulse(centers[district_id], dcol, 3.8)
		if camera_rig != null:
			camera_rig.focus_on(centers[district_id], 40.0)
	if living_sim != null:
		living_sim.refresh_from_city_state()


func _ensure_shared_plot_meshes() -> void:
	if _plot_pad_mesh == null:
		_plot_pad_mesh = BoxMesh.new()
		_plot_pad_mesh.size = Vector3(6.8, 0.14, 6.8)
	if _plot_frame_mesh == null:
		# Merge all 4 border strips into 1 shared ArrayMesh (192 border nodes -> 48, zero shadow pass cost!)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var strips: Array[Dictionary] = [
			{"s": Vector3(6.95, 0.18, 0.16), "p": Vector3(0.0, 0.12, 3.42)},
			{"s": Vector3(6.95, 0.18, 0.16), "p": Vector3(0.0, 0.12, -3.42)},
			{"s": Vector3(0.16, 0.18, 6.95), "p": Vector3(3.42, 0.12, 0.0)},
			{"s": Vector3(0.16, 0.18, 6.95), "p": Vector3(-3.42, 0.12, 0.0)},
		]
		var tmp_box := BoxMesh.new()
		for sp in strips:
			tmp_box.size = sp["s"]
			st.append_from(tmp_box, 0, Transform3D(Basis.IDENTITY, sp["p"]))
		_plot_frame_mesh = st.commit()


func _create_interactive_plots() -> void:
	_ensure_shared_plot_meshes()
	var default_pad_mat := _cached_env_mat(Color(0.14, 0.20, 0.28), 0.72, 0.08)
	var default_frame_mat := _cached_env_mat(Color(0.0, 0.9, 1.0), 0.30, 0.05, Color(0.0, 0.9, 1.0), 1.4)

	for pid in GameState.plots:
		var p: Dictionary = GameState.plots[pid]
		var pos: Vector3 = p["position"]
		var holder := Node3D.new()
		holder.name = "Plot_" + pid
		holder.position = pos
		_plots_root.add_child(holder)

		# Shared ground pad mesh (non-shadow-casting flat ground pad)
		var pad := MeshInstance3D.new()
		pad.name = "Pad"
		pad.mesh = _plot_pad_mesh
		pad.material_override = default_pad_mat
		pad.position = Vector3(0.0, 0.07, 0.0)
		pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(pad)

		# Single merged perimeter border frame mesh (1 draw call instead of 4, opaque glowing pass, no shadow cast!)
		var frame := MeshInstance3D.new()
		frame.name = "Frame"
		frame.mesh = _plot_frame_mesh
		frame.material_override = default_frame_mat
		frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(frame)

		# Floating subtle plot tag for empty/purchasable plots (distance-culled for Wide overview clarity!)
		var lbl := Label3D.new()
		lbl.name = "PlotTag"
		lbl.position = Vector3(0.0, 0.55, 0.0)
		lbl.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		lbl.font_size = 38
		lbl.pixel_size = 0.022
		lbl.outline_size = 6
		lbl.outline_modulate = Color(0.02, 0.04, 0.09, 0.9)
		lbl.visibility_range_end = 92.0
		holder.add_child(lbl)

		# Click collider
		var body := StaticBody3D.new()
		body.name = "PlotCollider"
		body.set_meta("plot_id", pid)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(7.0, 1.8, 7.0)
		shape.shape = box
		shape.position = Vector3(0.0, 0.85, 0.0)
		body.add_child(shape)
		holder.add_child(body)

		_plot_visuals[pid] = {
			"pad": pad,
			"frame": frame,
			"label": lbl,
			"body": body,
		}


func _refresh_all_plot_visuals() -> void:
	for pid in _plot_visuals:
		_refresh_plot_visual(pid)


func _refresh_plot_visual(pid: String) -> void:
	if not _plot_visuals.has(pid) or not GameState.plots.has(pid):
		return
	var vis: Dictionary = _plot_visuals[pid]
	var p: Dictionary = GameState.plots[pid]
	var did: String = str(p["district_id"])
	var dinfo: Dictionary = BusinessCatalog.get_district(did)
	var dcol: Color = dinfo.get("color", Color.CYAN)

	var pad: MeshInstance3D = vis["pad"] as MeshInstance3D
	var frame: MeshInstance3D = vis["frame"] as MeshInstance3D
	var lbl: Label3D = vis["label"] as Label3D

	var is_selected: bool = (GameState.selected_plot_id == pid)
	var is_hovered: bool = (_hovered_plot_id == pid)
	var is_pending: bool = (_pending_placement_plot_id == pid)
	var is_unlocked: bool = GameState.is_district_unlocked(did)
	var is_owned: bool = bool(p["owned"])
	var is_occupied: bool = GameState.buildings.has(pid)

	if is_occupied:
		pad.material_override = _cached_env_mat(Color(0.11, 0.14, 0.20), 0.72, 0.08)
		lbl.visible = false
		if is_selected or is_hovered or is_pending:
			frame.visible = true
			var hl: Color = Color(1.0, 0.30, 0.38) if is_pending else (Color(1.0, 0.92, 0.35) if is_selected else Color(0.4, 0.95, 1.0))
			frame.material_override = _cached_env_mat(hl, 0.25, 0.05, hl, 2.8 if (is_selected or is_pending) else 1.8)
		else:
			frame.visible = false
	elif is_owned:
		# Owned empty plot: bright inviting emerald-cyan ready to build!
		pad.material_override = _cached_env_mat(
			Color(0.08, 0.28, 0.26), 0.72, 0.08,
			Color(0.08, 0.75, 0.56), 0.65 if (is_selected or is_hovered or is_pending) else 0.22
		)
		frame.visible = true
		var ecol: Color = Color(0.22, 1.0, 0.58) if is_pending else (Color(1.0, 0.92, 0.35) if is_selected else Color(0.15, 0.98, 0.65))
		frame.material_override = _cached_env_mat(ecol, 0.25, 0.05, ecol, 3.0 if is_pending else (2.6 if (is_selected or is_hovered) else 1.7))
		lbl.visible = true
		lbl.text = "CONFIRM" if is_pending else "BUILD HERE"
		lbl.modulate = Color(0.32, 1.0, 0.72)
	elif is_unlocked:
		# Available plot to buy in unlocked district
		pad.material_override = _cached_env_mat(Color(0.13, 0.17, 0.24), 0.72, 0.08)
		frame.visible = true
		var bcol: Color = Color(1.0, 0.92, 0.35) if is_selected else dcol
		var active_hl: bool = is_hovered or is_selected
		var albedo_b: Color = bcol if active_hl else bcol.darkened(0.42)
		frame.material_override = _cached_env_mat(albedo_b, 0.32, 0.05, bcol, 2.0 if active_hl else 0.72)
		lbl.visible = true
		lbl.text = FormatUtils.money(float(p["price"]))
		lbl.modulate = Color(0.82, 0.90, 1.0, 0.82)
	else:
		# Locked district plot
		pad.material_override = _cached_env_mat(Color(0.08, 0.09, 0.14), 0.72, 0.08)
		frame.visible = is_hovered or is_selected
		if frame.visible:
			frame.material_override = _cached_env_mat(Color(0.45, 0.48, 0.60), 0.40, 0.05, Color(0.45, 0.48, 0.60), 0.8)
		lbl.visible = is_hovered or is_selected
		lbl.text = "LOCKED"
		lbl.modulate = Color(0.65, 0.68, 0.78, 0.75)


func _sync_all_buildings_from_state(animate: bool) -> void:
	for pid in _building_nodes:
		if is_instance_valid(_building_nodes[pid]):
			_building_nodes[pid].queue_free()
	_building_nodes.clear()
	for pid in GameState.buildings:
		_spawn_building_node(pid, GameState.buildings[pid], animate)


func _spawn_building_node(plot_id: String, bdata: Dictionary, animate: bool) -> void:
	if not GameState.plots.has(plot_id):
		return
	var inst := BuildingInstance.new()
	inst.position = GameState.plots[plot_id]["position"]
	_buildings_root.add_child(inst)
	inst.setup(plot_id, str(bdata["business_id"]), int(bdata["level"]), animate)
	_building_nodes[plot_id] = inst


func _on_building_constructed(plot_id: String, bdata: Dictionary) -> void:
	if _building_nodes.has(plot_id) and is_instance_valid(_building_nodes[plot_id]):
		_building_nodes[plot_id].queue_free()
	_spawn_building_node(plot_id, bdata, true)
	_refresh_plot_visual(plot_id)
	if living_sim != null:
		living_sim.refresh_from_city_state()


func _on_building_upgraded(plot_id: String, new_level: int) -> void:
	if _building_nodes.has(plot_id) and is_instance_valid(_building_nodes[plot_id]):
		(_building_nodes[plot_id] as BuildingInstance).rebuild_visuals(new_level, true, true)
	if living_sim != null:
		living_sim.refresh_from_city_state()


func _on_building_demolished(plot_id: String) -> void:
	if _building_nodes.has(plot_id):
		if is_instance_valid(_building_nodes[plot_id]):
			_building_nodes[plot_id].queue_free()
		_building_nodes.erase(plot_id)
	_refresh_plot_visual(plot_id)
	if living_sim != null:
		living_sim.refresh_from_city_state()


func _on_floating_cash_requested(plot_id: String, amount: float) -> void:
	if _building_nodes.has(plot_id) and is_instance_valid(_building_nodes[plot_id]):
		(_building_nodes[plot_id] as BuildingInstance).show_cash_popup(amount)


func _on_economy_updated(snapshot: Dictionary) -> void:
	var per_b: Dictionary = snapshot.get("per_building", {})
	for pid in _building_nodes:
		if is_instance_valid(_building_nodes[pid]) and per_b.has(pid):
			(_building_nodes[pid] as BuildingInstance).update_status_indicator(str(per_b[pid].get("status", "")))


# --- Placement Ghost Preview ---
func _on_placement_mode_changed(business_id: String) -> void:
	_clear_ghost()
	if business_id.is_empty():
		placement_preview_changed.emit("", "", {})
		return
	var def: BusinessDefinition = BusinessCatalog.get_definition(business_id)
	if def == null:
		placement_preview_changed.emit("", "", {})
		return
	_ghost_business_id = business_id
	_ghost_node = BuildingMeshBuilder.build_preview_ghost(def)
	_ghost_node.visible = false
	_ghost_root.add_child(_ghost_node)

	# On touch/portrait mode (or if an eligible empty plot is already selected), immediately snap preview
	if not GameState.selected_plot_id.is_empty():
		var sel_check: Dictionary = GameState.can_construct_on_plot(GameState.selected_plot_id, business_id)
		if bool(sel_check.get("ok", false)):
			preview_placement_plot(GameState.selected_plot_id)
			return
	placement_preview_changed.emit("", business_id, {})


func _clear_ghost() -> void:
	var prev_pending: String = _pending_placement_plot_id
	_pending_placement_plot_id = ""
	if not prev_pending.is_empty():
		_refresh_plot_visual(prev_pending)
	if _ghost_node != null and is_instance_valid(_ghost_node):
		_ghost_node.queue_free()
	_ghost_node = null
	_ghost_business_id = ""
	_last_ghost_valid = false


func get_pending_placement_plot() -> String:
	return _pending_placement_plot_id


func preview_placement_plot(plot_id: String) -> Dictionary:
	if _ghost_business_id.is_empty() or plot_id.is_empty() or not GameState.plots.has(plot_id):
		return {"ok": false, "reason": "Select an owned plot."}
	var prev_pending: String = _pending_placement_plot_id
	_pending_placement_plot_id = plot_id
	if not prev_pending.is_empty() and prev_pending != plot_id:
		_refresh_plot_visual(prev_pending)
	_refresh_plot_visual(plot_id)
	_update_ghost_on_plot(plot_id)
	var check: Dictionary = GameState.can_construct_on_plot(plot_id, _ghost_business_id)
	placement_preview_changed.emit(plot_id, _ghost_business_id, check)
	return check


func confirm_pending_placement() -> bool:
	if _pending_placement_plot_id.is_empty() or GameState.placement_business_id.is_empty():
		return false
	var now_ms: int = Time.get_ticks_msec()
	if now_ms - _last_placement_tx_msec < 250:
		return false
	var target_pid: String = _pending_placement_plot_id
	var biz_id: String = GameState.placement_business_id
	if GameState.construct_building(target_pid, biz_id):
		_last_placement_tx_msec = now_ms
		GameState.set_placement_mode("")
		GameState.select_plot(target_pid)
		return true
	AudioManager.play("error")
	return false


func cancel_placement() -> void:
	if not GameState.placement_business_id.is_empty():
		GameState.set_placement_mode("")
		AudioManager.play("click")


func _update_ghost_on_plot(plot_id: String) -> void:
	if _ghost_node == null or _ghost_business_id.is_empty():
		return
	if plot_id.is_empty() or not GameState.plots.has(plot_id):
		_ghost_node.visible = false
		return
	_ghost_node.visible = true
	_ghost_node.position = GameState.plots[plot_id]["position"]
	var check: Dictionary = GameState.can_construct_on_plot(plot_id, _ghost_business_id)
	var valid: bool = bool(check["ok"])
	_last_ghost_valid = valid
	BuildingMeshBuilder.tint_ghost(_ghost_node, valid)


func handle_world_tap(screen_pos: Vector2, override_plot_id: String = "") -> String:
	var pid: String = override_plot_id if not override_plot_id.is_empty() else _raycast_plot(screen_pos)
	if not GameState.placement_business_id.is_empty():
		if pid.is_empty():
			return ""
		if pid == _pending_placement_plot_id:
			var check: Dictionary = GameState.can_construct_on_plot(pid, GameState.placement_business_id)
			if bool(check.get("ok", false)):
				confirm_pending_placement()
			else:
				AudioManager.play("error")
		else:
			AudioManager.play("click")
			preview_placement_plot(pid)
		return pid

	if not pid.is_empty():
		AudioManager.play("click")
	GameState.select_plot(pid)
	return pid


# --- 3D Picking & Input ---
func _raycast_plot(screen_pos: Vector2) -> String:
	if camera_rig == null:
		return ""
	var cam: Camera3D = camera_rig.get_camera()
	if cam == null:
		return ""
	var origin: Vector3 = cam.project_ray_origin(screen_pos)
	var dir: Vector3 = cam.project_ray_normal(screen_pos)
	var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * 240.0)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return ""
	var collider: Object = hit.get("collider", null)
	if collider != null and collider.has_meta("plot_id"):
		return str(collider.get_meta("plot_id"))
	return ""


func _unhandled_input(event: InputEvent) -> void:
	if demo_city_mode:
		return
	if event.is_action_pressed("cancel_action"):
		if not GameState.placement_business_id.is_empty():
			GameState.set_placement_mode("")
			AudioManager.play("click")
		elif not GameState.selected_plot_id.is_empty():
			GameState.select_plot("")
		return

	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event
		if st.pressed:
			_active_touch_indices[st.index] = st.position
			if _active_touch_indices.size() == 1:
				_touch_tap_index = st.index
				_touch_tap_start_pos = st.position
				_touch_tap_moved = false
			else:
				# Multi-touch pinch/twist invalidates tap
				_touch_tap_moved = true
		else:
			_active_touch_indices.erase(st.index)
			var is_valid_tap: bool = (
				st.index == _touch_tap_index
				and not _touch_tap_moved
				and _active_touch_indices.is_empty()
				and st.position.distance_to(_touch_tap_start_pos) <= 14.0
				and (camera_rig == null or not camera_rig.was_recent_gesture(160))
			)
			if st.index == _touch_tap_index:
				_touch_tap_index = -1
			if is_valid_tap:
				handle_world_tap(st.position)
		return

	if event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event
		if sd.index == _touch_tap_index and sd.position.distance_to(_touch_tap_start_pos) > 14.0:
			_touch_tap_moved = true
		return

	# Ignore touch-emulated mouse events so mobile taps never double-fire PC click/hover logic
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return

	if event is InputEventMouseMotion:
		var over_ui: bool = get_viewport().gui_get_hovered_control() != null
		if over_ui:
			if not _hovered_plot_id.is_empty():
				var prev: String = _hovered_plot_id
				_hovered_plot_id = ""
				_refresh_plot_visual(prev)
			if _ghost_node != null and _pending_placement_plot_id.is_empty():
				_ghost_node.visible = false
			return
		var pid: String = _raycast_plot((event as InputEventMouseMotion).position)
		if pid != _hovered_plot_id:
			var prev: String = _hovered_plot_id
			_hovered_plot_id = pid
			if not prev.is_empty():
				_refresh_plot_visual(prev)
			if not pid.is_empty():
				_refresh_plot_visual(pid)
		if not pid.is_empty() or _pending_placement_plot_id.is_empty():
			_update_ghost_on_plot(pid)

	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if not mb.pressed:
			return
		var over_ui: bool = get_viewport().gui_get_hovered_control() != null
		if over_ui:
			return
		if mb.button_index == MOUSE_BUTTON_RIGHT and not GameState.placement_business_id.is_empty():
			cancel_placement()
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			var pid: String = _raycast_plot(mb.position)
			if not GameState.placement_business_id.is_empty():
				if not pid.is_empty():
					var now_ms: int = Time.get_ticks_msec()
					if now_ms - _last_placement_tx_msec < 200:
						return
					var biz_id: String = GameState.placement_business_id
					if GameState.construct_building(pid, biz_id):
						_last_placement_tx_msec = now_ms
						GameState.set_placement_mode("")
						GameState.select_plot(pid)
				else:
					GameState.set_placement_mode("")
			else:
				if not pid.is_empty():
					AudioManager.play("click")
				GameState.select_plot(pid)


func _process(delta: float) -> void:
	_pulse_time += delta
	# Rotate central crystal obelisk smoothly
	if _central_crystal != null:
		_central_crystal.rotation.y += delta * 0.65
		_central_crystal.position.y = 2.7 + sin(_pulse_time * 1.8) * 0.25


func _populate_demo_skyline() -> void:
	# Vibrant pre-built showcase skyline behind the Main Menu (does not alter GameState!)
	var showcase: Array[Dictionary] = [
		{"pos": Vector3(-8.5, 0, 8.5), "id": "convenience_store", "lv": 3},
		{"pos": Vector3(-17.5, 0, 8.5), "id": "coffee_shop", "lv": 3},
		{"pos": Vector3(-8.5, 0, 17.5), "id": "residential_tower", "lv": 4},
		{"pos": Vector3(-17.5, 0, 17.5), "id": "supermarket", "lv": 3},
		{"pos": Vector3(-8.5, 0, -8.5), "id": "warehouse", "lv": 3},
		{"pos": Vector3(-17.5, 0, -8.5), "id": "manufacturing_plant", "lv": 4},
		{"pos": Vector3(-8.5, 0, -17.5), "id": "farm", "lv": 4},
		{"pos": Vector3(8.5, 0, 8.5), "id": "hotel", "lv": 4},
		{"pos": Vector3(17.5, 0, 8.5), "id": "entertainment_complex", "lv": 5},
		{"pos": Vector3(8.5, 0, 17.5), "id": "shopping_mall", "lv": 4},
		{"pos": Vector3(17.5, 0, 17.5), "id": "cinema", "lv": 3},
		{"pos": Vector3(8.5, 0, -8.5), "id": "corporate_hq", "lv": 5},
		{"pos": Vector3(17.5, 0, -8.5), "id": "tech_hq", "lv": 5},
		{"pos": Vector3(8.5, 0, -17.5), "id": "bank", "lv": 4},
		{"pos": Vector3(17.5, 0, -17.5), "id": "robotics_factory", "lv": 4},
	]
	for item in showcase:
		var inst := BuildingInstance.new()
		inst.position = item["pos"]
		_buildings_root.add_child(inst)
		inst.setup("demo_%s" % str(item["id"]), str(item["id"]), int(item["lv"]), false)
		var lb := inst.get_node_or_null("LevelBadge")
		if lb != null:
			lb.visible = false
