class_name LivingCitySim
extends Node3D

## Lightweight, zero-physics, MultiMesh-batched Living City environmental simulation.
## Renders up to 84 animated walking pedestrians, 44 multi-class road vehicles with
## roundabout navigation, factory steam puffs, and autonomous warehouse delivery drones
## in ~11 total draw calls with zero per-frame allocations.

const MAX_PEDESTRIANS: int = 84
const MAX_VEHICLES: int = 44
const MAX_STEAM: int = 32
const MAX_DRONES: int = 12

const HIDE_XFORM := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3(0.0, -60.0, 0.0))

const PED_OUTFITS: Array[Color] = [
	Color(0.08, 0.85, 0.96), # Cyan jacket
	Color(0.96, 0.42, 0.34), # Coral coat
	Color(0.98, 0.78, 0.22), # Gold vest
	Color(0.76, 0.36, 0.96), # Violet blazer
	Color(0.18, 0.88, 0.54), # Emerald hoodie
	Color(0.88, 0.92, 0.96), # Crisp ivory suit
	Color(0.24, 0.48, 0.88), # Cobalt jacket
	Color(0.95, 0.34, 0.68), # Magenta coat
]

const PED_HEAD_TONES: Array[Color] = [
	Color(0.92, 0.78, 0.66),
	Color(0.82, 0.64, 0.50),
	Color(0.62, 0.44, 0.34),
	Color(0.96, 0.84, 0.74),
	Color(0.74, 0.56, 0.44),
]

var demo_mode: bool = false

# --- MultiMesh Batch Nodes ---
var _ped_body_mm: MultiMesh
var _ped_head_mm: MultiMesh
var _ped_leg_l_mm: MultiMesh
var _ped_leg_r_mm: MultiMesh

var _veh_body_mm: MultiMesh
var _veh_cabin_mm: MultiMesh
var _veh_head_mm: MultiMesh
var _veh_tail_mm: MultiMesh
var _veh_class_mms: Array[MultiMesh] = []
var _use_custom_vehicles: bool = false
var _use_custom_pedestrians: bool = false
var _veh_head_mat: StandardMaterial3D
var _veh_tail_mat: StandardMaterial3D

var _steam_mm: MultiMesh
var _drone_body_mm: MultiMesh
var _drone_glow_mm: MultiMesh

# --- Pre-allocated State Pools ---
var _peds: Array[Dictionary] = []
var _vehicles: Array[Dictionary] = []
var _steam_puffs: Array[Dictionary] = []
var _drones: Array[Dictionary] = []

var _active_ped_count: int = 26
var _active_veh_count: int = 16
var _active_steam_count: int = 0
var _active_drone_count: int = 0
var _cached_density: int = 1
var _ped_accum_dt: float = 0.0
var _ped_skip_toggle: bool = false
var _ped_mmi_nodes: Array[MultiMeshInstance3D] = []
var _steam_mmi_node: MultiMeshInstance3D = null

var _sim_time: float = 0.0
var _rng := RandomNumberGenerator.new()

# Cached world anchors for active business activity
var _shop_entrances: Array[Vector3] = []
var _factory_stacks: Array[Vector3] = []
var _warehouse_pads: Array[Dictionary] = [] # {origin: Vector3, target: Vector3}

# Sidewalk line segments (strictly outside roads and plot footprints!)
var _sidewalk_segments: Array[Dictionary] = []
# Road lanes (strictly on Grand Boulevards & Secondary Avenues!)
var _road_lanes: Array[Dictionary] = []


func setup(is_demo: bool = false) -> void:
	demo_mode = is_demo
	_rng.seed = 202611
	_define_paths()
	_build_multimeshes()
	_init_pools()
	refresh_from_city_state()


func _define_paths() -> void:
	# Sidewalks running cleanly along Grand Boulevards (X=±4.45, Z=±4.45) and Secondary Avenues
	_sidewalk_segments = [
		{"axis": "z", "fixed": -4.45, "min": 5.2, "max": 35.0, "district": "neon_quarter"},
		{"axis": "x", "fixed": 4.45, "min": -41.0, "max": -5.2, "district": "neon_quarter"},
		{"axis": "z", "fixed": -21.35, "min": 5.2, "max": 34.0, "district": "neon_quarter"},
		{"axis": "z", "fixed": -4.45, "min": -35.0, "max": -5.2, "district": "harbor_industrial"},
		{"axis": "x", "fixed": -4.45, "min": -41.0, "max": -5.2, "district": "harbor_industrial"},
		{"axis": "z", "fixed": 4.45, "min": 5.2, "max": 35.0, "district": "midtown_commerce"},
		{"axis": "x", "fixed": 4.45, "min": 5.2, "max": 41.0, "district": "midtown_commerce"},
		{"axis": "z", "fixed": 21.35, "min": 5.2, "max": 34.0, "district": "midtown_commerce"},
		{"axis": "z", "fixed": 4.45, "min": -35.0, "max": -5.2, "district": "apex_spire"},
		{"axis": "x", "fixed": -4.45, "min": 5.2, "max": 41.0, "district": "apex_spire"},
	]

	# Road lanes strictly inside asphalt corridors
	_road_lanes = [
		# Grand Boulevards (avoid central plaza monument via smooth roundabout curve!)
		{"axis": "z", "lane": 1.75, "dir": 1.0, "min": -37.5, "max": 37.5, "major": true},
		{"axis": "z", "lane": -1.75, "dir": -1.0, "min": -37.5, "max": 37.5, "major": true},
		{"axis": "x", "lane": 1.75, "dir": 1.0, "min": -45.5, "max": 45.5, "major": true},
		{"axis": "x", "lane": -1.75, "dir": -1.0, "min": -45.5, "max": 45.5, "major": true},
		# Secondary District Avenues (no roundabout needed)
		{"axis": "z", "lane": -22.55, "dir": 1.0, "min": -35.5, "max": 35.5, "major": false},
		{"axis": "z", "lane": -23.95, "dir": -1.0, "min": -35.5, "max": 35.5, "major": false},
		{"axis": "z", "lane": 22.55, "dir": 1.0, "min": -35.5, "max": 35.5, "major": false},
		{"axis": "z", "lane": 23.95, "dir": -1.0, "min": -35.5, "max": 35.5, "major": false},
		{"axis": "x", "lane": 22.55, "dir": 1.0, "min": -43.0, "max": 43.0, "major": false},
		{"axis": "x", "lane": 23.95, "dir": -1.0, "min": -43.0, "max": 43.0, "major": false},
		{"axis": "x", "lane": -22.55, "dir": 1.0, "min": -43.0, "max": 43.0, "major": false},
		{"axis": "x", "lane": -23.95, "dir": -1.0, "min": -43.0, "max": 43.0, "major": false},
	]


func _create_mm_node(node_name: String, mesh: Mesh, count: int, mat: Material, use_colors: bool = true) -> MultiMesh:
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = use_colors
	mm.instance_count = count
	mm.mesh = mesh
	mmi.multimesh = mm
	if mat != null:
		mmi.material_override = mat
	for i in range(count):
		mm.set_instance_transform(i, HIDE_XFORM)
		if use_colors:
			mm.set_instance_color(i, Color.WHITE)
	add_child(mmi)
	return mm


func _prepare_vehicle_mesh(src_mesh: Mesh, body_mat: Material, glass_mat: Material, dark_mat: Material) -> Mesh:
	var dup: Mesh = src_mesh.duplicate() as Mesh
	for s in range(dup.get_surface_count()):
		var sm: Material = dup.surface_get_material(s)
		if sm == null:
			continue
		var mname: String = sm.resource_name
		if mname.begins_with("Mat_VehBody"):
			dup.surface_set_material(s, body_mat)
		elif mname.begins_with("Mat_VehCabin"):
			dup.surface_set_material(s, glass_mat)
		elif mname.begins_with("Mat_VehDark"):
			dup.surface_set_material(s, dark_mat)
		elif mname.begins_with("Mat_VehHeadlight"):
			dup.surface_set_material(s, _veh_head_mat)
		elif mname.begins_with("Mat_VehTaillight"):
			dup.surface_set_material(s, _veh_tail_mat)
	return dup


func _prepare_ped_mesh(src_mesh: Mesh, outfit_mat: Material, dark_mat: Material) -> Mesh:
	var dup: Mesh = src_mesh.duplicate() as Mesh
	for s in range(dup.get_surface_count()):
		var sm: Material = dup.surface_get_material(s)
		if sm == null:
			continue
		var mname: String = sm.resource_name
		if mname.begins_with("Mat_PedOutfit") or mname.begins_with("Mat_PedSkin"):
			dup.surface_set_material(s, outfit_mat)
		else:
			dup.surface_set_material(s, dark_mat)
	return dup


func _build_multimeshes() -> void:
	var unit_box := BuildingMeshBuilder._get_unit_box()
	var unit_sphere := BuildingMeshBuilder._get_unit_sphere()

	# Pedestrian materials (vertex-colored so 1 material renders all varied outfits & skin tones!)
	var ped_mat := StandardMaterial3D.new()
	ped_mat.vertex_color_use_as_albedo = true
	ped_mat.roughness = 0.65
	ped_mat.metallic = 0.08

	var ped_leg_mat := StandardMaterial3D.new()
	ped_leg_mat.albedo_color = Color(0.14, 0.17, 0.24)
	ped_leg_mat.roughness = 0.78

	_use_custom_pedestrians = false
	var ped_meshes: Dictionary = AssetRegistry.get_pedestrian_meshes()
	if ped_meshes.has("Ped_Torso") and ped_meshes.has("Ped_Head") and ped_meshes.has("Ped_LegL") and ped_meshes.has("Ped_LegR"):
		_use_custom_pedestrians = true
		var torso_m: Mesh = _prepare_ped_mesh(ped_meshes["Ped_Torso"] as Mesh, ped_mat, ped_leg_mat)
		var head_m: Mesh = _prepare_ped_mesh(ped_meshes["Ped_Head"] as Mesh, ped_mat, ped_leg_mat)
		var leg_l_m: Mesh = _prepare_ped_mesh(ped_meshes["Ped_LegL"] as Mesh, ped_mat, ped_leg_mat)
		var leg_r_m: Mesh = _prepare_ped_mesh(ped_meshes["Ped_LegR"] as Mesh, ped_mat, ped_leg_mat)
		_ped_body_mm = _create_mm_node("PedBodies", torso_m, MAX_PEDESTRIANS, null, true)
		_ped_head_mm = _create_mm_node("PedHeads", head_m, MAX_PEDESTRIANS, null, true)
		_ped_leg_l_mm = _create_mm_node("PedLegL", leg_l_m, MAX_PEDESTRIANS, null, false)
		_ped_leg_r_mm = _create_mm_node("PedLegR", leg_r_m, MAX_PEDESTRIANS, null, false)
	else:
		_ped_body_mm = _create_mm_node("PedBodies", unit_box, MAX_PEDESTRIANS, ped_mat, true)
		_ped_head_mm = _create_mm_node("PedHeads", unit_sphere, MAX_PEDESTRIANS, ped_mat, true)
		_ped_leg_l_mm = _create_mm_node("PedLegL", unit_box, MAX_PEDESTRIANS, ped_leg_mat, false)
		_ped_leg_r_mm = _create_mm_node("PedLegR", unit_box, MAX_PEDESTRIANS, ped_leg_mat, false)

	_ped_mmi_nodes.clear()
	for pname in ["PedBodies", "PedHeads", "PedLegL", "PedLegR"]:
		var pmmi := get_node_or_null(pname) as MultiMeshInstance3D
		if pmmi != null:
			_ped_mmi_nodes.append(pmmi)

	# Vehicle materials (shared across all 4 classes & day/night emission scaling)
	var veh_body_mat := StandardMaterial3D.new()
	veh_body_mat.vertex_color_use_as_albedo = true
	veh_body_mat.roughness = 0.30
	veh_body_mat.metallic = 0.45

	var veh_cabin_mat := StandardMaterial3D.new()
	veh_cabin_mat.vertex_color_use_as_albedo = true
	veh_cabin_mat.roughness = 0.16
	veh_cabin_mat.metallic = 0.62

	var veh_glass_custom := StandardMaterial3D.new()
	veh_glass_custom.albedo_color = Color(0.08, 0.18, 0.30)
	veh_glass_custom.roughness = 0.14
	veh_glass_custom.metallic = 0.65
	veh_glass_custom.emission_enabled = true
	veh_glass_custom.emission = Color(0.08, 0.24, 0.38)
	veh_glass_custom.emission_energy_multiplier = 0.25

	var veh_dark_mat := StandardMaterial3D.new()
	veh_dark_mat.albedo_color = Color(0.08, 0.09, 0.13)
	veh_dark_mat.roughness = 0.78
	veh_dark_mat.metallic = 0.18

	_veh_head_mat = StandardMaterial3D.new()
	_veh_head_mat.albedo_color = Color(0.88, 0.98, 1.0)
	_veh_head_mat.emission_enabled = true
	_veh_head_mat.emission = Color(0.75, 0.95, 1.0)
	_veh_head_mat.emission_energy_multiplier = 2.0

	_veh_tail_mat = StandardMaterial3D.new()
	_veh_tail_mat.albedo_color = Color(1.0, 0.24, 0.36)
	_veh_tail_mat.emission_enabled = true
	_veh_tail_mat.emission = Color(1.0, 0.22, 0.38)
	_veh_tail_mat.emission_energy_multiplier = 2.2

	_veh_class_mms.clear()
	_use_custom_vehicles = false
	var custom_v_meshes: Array[Mesh] = []
	var all_v_ok: bool = true
	for vt in range(4):
		var vm: Mesh = AssetRegistry.get_vehicle_mesh(vt)
		if vm == null:
			all_v_ok = false
			break
		custom_v_meshes.append(_prepare_vehicle_mesh(vm, veh_body_mat, veh_glass_custom, veh_dark_mat))

	if all_v_ok and custom_v_meshes.size() == 4:
		_use_custom_vehicles = true
		var class_names: Array[String] = ["VehSedanMM", "VehSuvMM", "VehShuttleMM", "VehVanMM"]
		var class_caps: Array[int] = [24, 12, 8, 12]
		for vt in range(4):
			_veh_class_mms.append(_create_mm_node(class_names[vt], custom_v_meshes[vt], class_caps[vt], null, true))
	else:
		_veh_body_mm = _create_mm_node("VehChassis", unit_box, MAX_VEHICLES, veh_body_mat, true)
		_veh_cabin_mm = _create_mm_node("VehCabin", unit_box, MAX_VEHICLES, veh_cabin_mat, true)
		_veh_head_mm = _create_mm_node("VehHeadlights", unit_box, MAX_VEHICLES, _veh_head_mat, false)
		_veh_tail_mm = _create_mm_node("VehTaillights", unit_box, MAX_VEHICLES, _veh_tail_mat, false)

	# Industrial Steam Puffs (soft translucent rising puffs)
	var steam_mat := StandardMaterial3D.new()
	steam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	steam_mat.albedo_color = Color(0.82, 0.88, 0.94, 0.34)
	steam_mat.roughness = 0.92
	_steam_mm = _create_mm_node("FactorySteam", unit_sphere, MAX_STEAM, steam_mat, false)
	_steam_mmi_node = get_node_or_null("FactorySteam") as MultiMeshInstance3D

	# Warehouse Autonomous Delivery Drones
	var drone_body_mat := StandardMaterial3D.new()
	drone_body_mat.albedo_color = Color(0.18, 0.24, 0.32)
	drone_body_mat.metallic = 0.45
	drone_body_mat.roughness = 0.35

	var drone_glow_mat := StandardMaterial3D.new()
	drone_glow_mat.albedo_color = Color(0.0, 0.94, 1.0)
	drone_glow_mat.emission_enabled = true
	drone_glow_mat.emission = Color(0.0, 0.94, 1.0)
	drone_glow_mat.emission_energy_multiplier = 2.1

	_drone_body_mm = _create_mm_node("DroneBodies", unit_box, MAX_DRONES, drone_body_mat, false)
	_drone_glow_mm = _create_mm_node("DroneLights", unit_box, MAX_DRONES, drone_glow_mat, false)


func _init_pools() -> void:
	# Initialize Pedestrians
	_peds.clear()
	for i in range(MAX_PEDESTRIANS):
		var is_plaza: bool = (i % 7 == 0)
		var seg_idx: int = i % _sidewalk_segments.size()
		var seg: Dictionary = _sidewalk_segments[seg_idx]
		var dir: float = 1.0 if (i % 2 == 0) else -1.0
		var outfit: Color = PED_OUTFITS[i % PED_OUTFITS.size()]
		var head: Color = PED_HEAD_TONES[i % PED_HEAD_TONES.size()]
		_ped_body_mm.set_instance_color(i, outfit)
		_ped_head_mm.set_instance_color(i, head)
		_peds.append({
			"mode": "plaza" if is_plaza else "sidewalk",
			"seg_idx": seg_idx,
			"t": _rng.randf_range(float(seg["min"]), float(seg["max"])),
			"dir": dir,
			"angle": _rng.randf_range(0.0, TAU),
			"speed": _rng.randf_range(1.35, 2.15),
			"phase": _rng.randf_range(0.0, TAU),
			"height_scale": _rng.randf_range(0.88, 1.12),
			"visit_timer": 0.0,
			"visit_pos": Vector3.ZERO,
			"return_pos": Vector3.ZERO,
			"pos": Vector3.ZERO,
			"yaw": 0.0,
		})

	# Initialize Vehicles (4 classes: Sedan, Executive SUV, Metro Shuttle, Delivery Van)
	_vehicles.clear()
	var class_cursors: Array[int] = [0, 0, 0, 0]
	var sedan_colors: Array[Color] = [
		Color(0.18, 0.42, 0.68), Color(0.46, 0.22, 0.58), Color(0.14, 0.56, 0.60), Color(0.32, 0.38, 0.48)
	]
	for i in range(MAX_VEHICLES):
		var lane_idx: int = i % _road_lanes.size()
		var lane: Dictionary = _road_lanes[lane_idx]
		var vtype: int = 0
		var r: int = i % 10
		if r == 2 or r == 7:
			vtype = 1 # Executive SUV / Limo
		elif r == 5:
			vtype = 2 # Metro Shuttle Bus
		elif r == 3 or r == 8:
			vtype = 3 # Industrial Delivery Van

		var body_col: Color = sedan_colors[i % sedan_colors.size()]
		var cab_col: Color = Color(0.08, 0.18, 0.28)
		var size_b := Vector3(0.84, 0.32, 1.62)
		var size_c := Vector3(0.68, 0.26, 0.85)
		var spd: float = _rng.randf_range(9.0, 12.2)

		match vtype:
			1: # Executive SUV
				body_col = Color(0.14, 0.17, 0.24)
				cab_col = Color(0.72, 0.58, 0.22)
				size_b = Vector3(0.92, 0.42, 2.02)
				size_c = Vector3(0.82, 0.32, 1.25)
				spd = _rng.randf_range(8.2, 10.6)
			2: # Metro Transit Shuttle
				body_col = Color(0.14, 0.64, 0.72)
				cab_col = Color(0.75, 0.92, 0.98)
				size_b = Vector3(0.96, 0.66, 2.75)
				size_c = Vector3(0.88, 0.26, 2.25)
				spd = _rng.randf_range(6.4, 7.8)
			3: # Industrial Delivery Van
				body_col = Color(0.92, 0.68, 0.20)
				cab_col = Color(0.86, 0.90, 0.94)
				size_b = Vector3(0.90, 0.62, 2.10)
				size_c = Vector3(0.86, 0.22, 1.50)
				spd = _rng.randf_range(7.0, 8.8)

		var class_slot: int = class_cursors[vtype]
		class_cursors[vtype] = class_slot + 1
		if _use_custom_vehicles:
			if class_slot < _veh_class_mms[vtype].instance_count:
				_veh_class_mms[vtype].set_instance_color(class_slot, body_col)
		else:
			_veh_body_mm.set_instance_color(i, body_col)
			_veh_cabin_mm.set_instance_color(i, cab_col)

		var span_min: float = float(lane["min"])
		var span_max: float = float(lane["max"])
		_vehicles.append({
			"lane_idx": lane_idx,
			"vtype": vtype,
			"class_slot": class_slot,
			"t": _rng.randf_range(span_min, span_max),
			"base_speed": spd,
			"cur_speed": spd,
			"size_b": size_b,
			"size_c": size_c,
		})

	# Initialize Factory Steam Puffs
	_steam_puffs.clear()
	for i in range(MAX_STEAM):
		_steam_puffs.append({
			"life": _rng.randf(),
			"speed": _rng.randf_range(0.32, 0.52),
			"drift_x": _rng.randf_range(-0.25, 0.35),
			"drift_z": _rng.randf_range(-0.25, 0.25),
		})

	# Initialize Warehouse Drones
	_drones.clear()
	for i in range(MAX_DRONES):
		_drones.append({
			"phase": _rng.randf_range(0.0, TAU),
			"speed": _rng.randf_range(0.45, 0.72),
		})


func set_night_factor(night_0_to_1: float) -> void:
	if _veh_head_mat != null:
		_veh_head_mat.emission_energy_multiplier = lerpf(0.65, 2.85, night_0_to_1)
	if _veh_tail_mat != null:
		_veh_tail_mat.emission_energy_multiplier = lerpf(0.85, 2.95, night_0_to_1)


func refresh_from_city_state() -> void:
	var density_idx: int = AudioManager.env_density if AudioManager != null else 1
	var mobile_profile: bool = PlatformManager != null and PlatformManager.is_mobile()
	_cached_density = density_idx
	var density_mult: float
	var ped_vis_end: float
	if mobile_profile:
		density_mult = 0.34 if density_idx == 0 else (0.72 if density_idx == 1 else 1.10)
		ped_vis_end = 54.0 if density_idx == 0 else (74.0 if density_idx == 1 else 102.0)
	else:
		density_mult = 0.52 if density_idx == 0 else (1.45 if density_idx == 2 else 1.0)
		ped_vis_end = 76.0 if density_idx == 0 else (98.0 if density_idx == 1 else 135.0)
	for pmmi in _ped_mmi_nodes:
		if is_instance_valid(pmmi):
			pmmi.visibility_range_end = ped_vis_end
	if is_instance_valid(_steam_mmi_node):
		_steam_mmi_node.visibility_range_end = ped_vis_end

	_shop_entrances.clear()
	_factory_stacks.clear()
	_warehouse_pads.clear()

	var min_peds: int = 8 if mobile_profile else 12
	var min_vehs: int = 5 if mobile_profile else 8
	if demo_mode:
		_active_ped_count = clampi(int(round(44.0 * density_mult)), min_peds, MAX_PEDESTRIANS)
		_active_veh_count = clampi(int(round(24.0 * density_mult)), min_vehs, MAX_VEHICLES)
		_factory_stacks.append(Vector3(-17.5, 9.8, -10.6))
		_warehouse_pads.append({"origin": Vector3(-8.5, 6.2, -8.5), "target": Vector3(-8.5, 6.5, 8.5)})
		_active_steam_count = clampi(int(round(8.0 * density_mult)), 0, MAX_STEAM)
		_active_drone_count = clampi(int(round(2.0 * density_mult)), 0, MAX_DRONES)
		_hide_inactive_slots()
		return

	var bcount: int = GameState.buildings.size()
	var pop: int = GameState.get_city_population()
	var dev_ratio: float = clampf(float(bcount) / 18.0 + float(pop - 450) / 3000.0, 0.0, 1.0)

	var base_peds: float = lerpf(24.0, 58.0, dev_ratio)
	var base_vehs: float = lerpf(15.0, 32.0, dev_ratio)
	_active_ped_count = clampi(int(round(base_peds * density_mult)), min_peds, MAX_PEDESTRIANS)
	_active_veh_count = clampi(int(round(base_vehs * density_mult)), min_vehs, MAX_VEHICLES)

	if AudioManager != null:
		AudioManager.set_city_activity_level(dev_ratio)

	# Collect active business activity anchors
	var retail_food_positions: Array[Vector3] = []
	for pid in GameState.buildings:
		if not GameState.plots.has(pid):
			continue
		var b: Dictionary = GameState.buildings[pid]
		var def: BusinessDefinition = BusinessCatalog.get_definition(str(b["business_id"]))
		if def == null:
			continue
		var ppos: Vector3 = GameState.plots[pid]["position"]
		var lv: int = int(b["level"])
		if def.category in ["Retail", "Food", "Entertainment", "Financial", "Civic"]:
			_shop_entrances.append(ppos + Vector3(0.0, 0.0, 3.1))
			if def.category == "Retail" or def.category == "Food":
				retail_food_positions.append(ppos)
		if def.arch_style == "industrial":
			var stack_h: float = 2.6 + float(lv) * 1.25 + 2.3 + float(lv) * 0.55
			_factory_stacks.append(ppos + Vector3(-1.7, stack_h, -2.1))
		elif def.arch_style == "warehouse":
			var pad_y: float = 2.8 + float(lv) * 1.15
			var tgt: Vector3 = ppos + Vector3(0.0, pad_y + 2.8, 12.0)
			if not retail_food_positions.is_empty():
				var rp: Vector3 = retail_food_positions[_warehouse_pads.size() % retail_food_positions.size()]
				tgt = rp + Vector3(0.0, 6.5, 0.0)
			_warehouse_pads.append({"origin": ppos + Vector3(0.0, pad_y, 0.0), "target": tgt})

	var vfx_on: bool = AudioManager.vfx_enabled if AudioManager != null else true
	_active_steam_count = 0 if (not vfx_on or _factory_stacks.is_empty()) else mini(MAX_STEAM, _factory_stacks.size() * (3 if density_idx == 0 else (5 if density_idx == 1 else 7)))
	_active_drone_count = 0 if (not vfx_on or _warehouse_pads.is_empty()) else mini(MAX_DRONES, _warehouse_pads.size() * (1 if density_idx == 0 else 2))
	_hide_inactive_slots()


func _hide_inactive_slots() -> void:
	for i in range(_active_ped_count, MAX_PEDESTRIANS):
		_ped_body_mm.set_instance_transform(i, HIDE_XFORM)
		_ped_head_mm.set_instance_transform(i, HIDE_XFORM)
		_ped_leg_l_mm.set_instance_transform(i, HIDE_XFORM)
		_ped_leg_r_mm.set_instance_transform(i, HIDE_XFORM)
	if _use_custom_vehicles:
		for i in range(_active_veh_count, MAX_VEHICLES):
			if i < _vehicles.size():
				var vt: int = int(_vehicles[i]["vtype"])
				var cs: int = int(_vehicles[i]["class_slot"])
				if vt >= 0 and vt < _veh_class_mms.size() and cs < _veh_class_mms[vt].instance_count:
					_veh_class_mms[vt].set_instance_transform(cs, HIDE_XFORM)
	else:
		for i in range(_active_veh_count, MAX_VEHICLES):
			_veh_body_mm.set_instance_transform(i, HIDE_XFORM)
			_veh_cabin_mm.set_instance_transform(i, HIDE_XFORM)
			_veh_head_mm.set_instance_transform(i, HIDE_XFORM)
			_veh_tail_mm.set_instance_transform(i, HIDE_XFORM)
	for i in range(_active_steam_count, MAX_STEAM):
		_steam_mm.set_instance_transform(i, HIDE_XFORM)
	for i in range(_active_drone_count, MAX_DRONES):
		_drone_body_mm.set_instance_transform(i, HIDE_XFORM)
		_drone_glow_mm.set_instance_transform(i, HIDE_XFORM)


func get_active_stats() -> Dictionary:
	return {
		"pedestrians": _active_ped_count,
		"vehicles": _active_veh_count,
		"steam_puffs": _active_steam_count,
		"drones": _active_drone_count,
		"vehicle_source": "blender_glb" if _use_custom_vehicles else "procedural_fallback",
		"pedestrian_source": "blender_glb" if _use_custom_pedestrians else "procedural_fallback",
	}


func _process(delta: float) -> void:
	if PlatformManager != null and PlatformManager.is_app_paused():
		return
	var dt: float = minf(delta, 0.05)
	if not demo_mode and GameState.sim_speed == 0:
		# Pause motion cleanly when player pauses simulation (still feels responsive!)
		return
	var speed_scale: float = 1.0 if demo_mode else clampf(GameState.get_speed_multiplier() * 0.5 + 0.5, 1.0, 2.2)
	var step: float = dt * speed_scale
	_sim_time += step

	# Low density preset (and Mobile Low/Medium) updates pedestrians on alternating frames (30 Hz) to cut CPU matrix cost
	var mobile_throttle: bool = PlatformManager != null and PlatformManager.is_mobile() and _cached_density <= 1
	if _cached_density == 0 or mobile_throttle:
		_ped_accum_dt += step
		_ped_skip_toggle = not _ped_skip_toggle
		if _ped_skip_toggle:
			_update_pedestrians(_ped_accum_dt)
			_ped_accum_dt = 0.0
	else:
		_update_pedestrians(step + _ped_accum_dt)
		_ped_accum_dt = 0.0
	_update_vehicles(step)
	if _active_steam_count > 0:
		_update_steam(step)
	if _active_drone_count > 0:
		_update_drones(step)


func _update_pedestrians(dt: float) -> void:
	for i in range(_active_ped_count):
		var p: Dictionary = _peds[i]
		var mode: String = str(p["mode"])
		var spd: float = float(p["speed"])
		var h_sc: float = float(p["height_scale"])
		var walking: bool = true
		var pos: Vector3 = p["pos"]
		var yaw: float = float(p["yaw"])

		if mode == "plaza":
			var ang: float = float(p["angle"]) + float(p["dir"]) * (spd / 3.35) * dt
			p["angle"] = ang
			var rad: float = 3.32 + (0.14 if float(p["dir"]) > 0.0 else -0.14)
			pos = Vector3(cos(ang) * rad, 0.36, sin(ang) * rad)
			yaw = atan2(-sin(ang) * float(p["dir"]), cos(ang) * float(p["dir"]))
		elif mode == "visiting":
			var rem: float = float(p["visit_timer"]) - dt
			p["visit_timer"] = rem
			var tgt: Vector3 = p["visit_pos"]
			var ret: Vector3 = p["return_pos"]
			if rem > 1.8:
				# Walk from sidewalk into business entrance
				pos = pos.move_toward(tgt, spd * dt)
				var dv: Vector3 = tgt - pos
				if dv.length_squared() > 0.01:
					yaw = atan2(dv.x, dv.z)
				else:
					walking = false
			elif rem > 0.8:
				# Pause inside storefront (customer browsing/dining)
				walking = false
				pos = tgt
			elif rem > 0.0:
				# Walk back to sidewalk
				pos = pos.move_toward(ret, spd * dt)
				var dv2: Vector3 = ret - pos
				if dv2.length_squared() > 0.01:
					yaw = atan2(dv2.x, dv2.z)
			else:
				p["mode"] = "sidewalk"
				pos = ret
		else:
			var seg: Dictionary = _sidewalk_segments[int(p["seg_idx"])]
			var t: float = float(p["t"]) + float(p["dir"]) * spd * dt
			var smin: float = float(seg["min"])
			var smax: float = float(seg["max"])
			if t >= smax:
				t = smax
				p["dir"] = -1.0
			elif t <= smin:
				t = smin
				p["dir"] = 1.0
			p["t"] = t

			var lane_off: float = 0.26 * float(p["dir"])
			if str(seg["axis"]) == "z":
				pos = Vector3(float(seg["fixed"]) + lane_off, 0.08, t)
				yaw = 0.0 if float(p["dir"]) > 0.0 else PI
			else:
				pos = Vector3(t, 0.08, float(seg["fixed"]) + lane_off)
				yaw = PI * 0.5 if float(p["dir"]) > 0.0 else -PI * 0.5

			# Occasionally branch into a nearby active business entrance!
			if not _shop_entrances.is_empty() and (i + int(_sim_time * 3.0)) % 17 == 0 and _rng.randf() < 0.015:
				for ent in _shop_entrances:
					if pos.distance_squared_to(ent) < 18.0:
						p["mode"] = "visiting"
						p["visit_timer"] = _rng.randf_range(3.0, 4.4)
						p["visit_pos"] = ent + Vector3(_rng.randf_range(-0.6, 0.6), 0.14, -0.5)
						p["return_pos"] = pos
						break

		p["pos"] = pos
		p["yaw"] = yaw
		var ph: float = float(p["phase"]) + (spd * 5.2 * dt if walking else 0.0)
		p["phase"] = ph

		var bob: float = absf(sin(ph)) * 0.065 if walking else 0.0
		var swing: float = sin(ph) * 0.52 if walking else 0.0
		var rot_b := Basis(Vector3.UP, yaw)

		if _use_custom_pedestrians:
			var sc_b: Basis = rot_b.scaled(Vector3.ONE * h_sc)
			_ped_body_mm.set_instance_transform(i, Transform3D(sc_b, pos + Vector3(0.0, 0.62 * h_sc + bob, 0.0)))
			_ped_head_mm.set_instance_transform(i, Transform3D(sc_b, pos + Vector3(0.0, 0.96 * h_sc + bob, 0.0)))
			var hip_off: Vector3 = rot_b.x * (0.082 * h_sc)
			var leg_l_cb: Basis = (rot_b * Basis(Vector3.RIGHT, swing)).scaled(Vector3.ONE * h_sc)
			var leg_r_cb: Basis = (rot_b * Basis(Vector3.RIGHT, -swing)).scaled(Vector3.ONE * h_sc)
			_ped_leg_l_mm.set_instance_transform(i, Transform3D(leg_l_cb, pos - hip_off + Vector3(0.0, 0.40 * h_sc + bob * 0.35, 0.0)))
			_ped_leg_r_mm.set_instance_transform(i, Transform3D(leg_r_cb, pos + hip_off + Vector3(0.0, 0.40 * h_sc + bob * 0.35, 0.0)))
		else:
			# Torso
			var body_b: Basis = rot_b.scaled(Vector3(0.28, 0.42 * h_sc, 0.18))
			_ped_body_mm.set_instance_transform(i, Transform3D(body_b, pos + Vector3(0.0, 0.56 * h_sc + bob, 0.0)))
			# Head
			var head_b: Basis = rot_b.scaled(Vector3(0.13, 0.13, 0.13))
			_ped_head_mm.set_instance_transform(i, Transform3D(head_b, pos + Vector3(0.0, 0.89 * h_sc + bob, 0.0)))
			# Left & Right Striding Legs
			var right_v: Vector3 = rot_b.x * 0.07
			var leg_l_b: Basis = (rot_b * Basis(Vector3.RIGHT, swing)).scaled(Vector3(0.09, 0.34 * h_sc, 0.09))
			var leg_r_b: Basis = (rot_b * Basis(Vector3.RIGHT, -swing)).scaled(Vector3(0.09, 0.34 * h_sc, 0.09))
			_ped_leg_l_mm.set_instance_transform(i, Transform3D(leg_l_b, pos - right_v + Vector3(0.0, 0.20 * h_sc, 0.0)))
			_ped_leg_r_mm.set_instance_transform(i, Transform3D(leg_r_b, pos + right_v + Vector3(0.0, 0.20 * h_sc, 0.0)))


func _update_vehicles(dt: float) -> void:
	for i in range(_active_veh_count):
		var v: Dictionary = _vehicles[i]
		var l_idx: int = int(v["lane_idx"])
		var lane: Dictionary = _road_lanes[l_idx]
		var dir: float = float(lane["dir"])
		var t: float = float(v["t"])
		var target_spd: float = float(v["base_speed"])

		# Simple same-lane collision avoidance (yield to vehicle closely ahead)
		for j in range(_active_veh_count):
			if j == i or int(_vehicles[j]["lane_idx"]) != l_idx:
				continue
			var gap: float = (float(_vehicles[j]["t"]) - t) * dir
			if gap > 0.0 and gap < 4.5:
				target_spd = minf(target_spd, float(_vehicles[j]["cur_speed"]) * 0.72)

		var cur_spd: float = lerpf(float(v["cur_speed"]), target_spd, clampf(dt * 4.0, 0.0, 1.0))
		v["cur_speed"] = cur_spd
		t += dir * cur_spd * dt

		var smin: float = float(lane["min"])
		var smax: float = float(lane["max"])
		if t > smax:
			t = smin
		elif t < smin:
			t = smax
		v["t"] = t

		var lane_off: float = float(lane["lane"])
		var pos := Vector3.ZERO
		var yaw: float = 0.0

		# Smooth roundabout arc around Central Plaza Monument (radius ~3.8m) on major boulevards!
		var detour: float = 0.0
		var detour_slope: float = 0.0
		if bool(lane["major"]) and absf(t) < 5.2:
			var norm: float = t / 5.2
			var wave: float = cos(norm * PI * 0.5)
			detour = wave * wave * 2.35 * signf(lane_off)
			detour_slope = -sin(norm * PI) * (PI * 0.5 / 5.2) * 2.35 * signf(lane_off) * dir

		if str(lane["axis"]) == "z":
			pos = Vector3(lane_off + detour, 0.14, t)
			yaw = (0.0 if dir > 0.0 else PI) + atan2(detour_slope, 1.0) * (1.0 if dir > 0.0 else -1.0)
		else:
			pos = Vector3(t, 0.14, lane_off + detour)
			yaw = (PI * 0.5 if dir > 0.0 else -PI * 0.5) - atan2(detour_slope, 1.0) * (1.0 if dir > 0.0 else -1.0)

		var rot := Basis(Vector3.UP, yaw)
		if _use_custom_vehicles:
			var vt: int = int(v["vtype"])
			var cs: int = int(v["class_slot"])
			if vt >= 0 and vt < _veh_class_mms.size() and cs < _veh_class_mms[vt].instance_count:
				_veh_class_mms[vt].set_instance_transform(cs, Transform3D(rot, Vector3(pos.x, 0.05, pos.z)))
		else:
			var sb: Vector3 = v["size_b"]
			var sc: Vector3 = v["size_c"]
			# Main vehicle body
			_veh_body_mm.set_instance_transform(i, Transform3D(rot.scaled(sb), pos + Vector3(0.0, sb.y * 0.5, 0.0)))
			# Upper cabin
			var cab_off: Vector3 = rot.z * (-0.12) + Vector3(0.0, sb.y + sc.y * 0.45, 0.0)
			_veh_cabin_mm.set_instance_transform(i, Transform3D(rot.scaled(sc), pos + cab_off))
			# Glowing front headlights & rear taillights
			var head_off: Vector3 = rot.z * (sb.z * 0.5 + 0.02) + Vector3(0.0, sb.y * 0.52, 0.0)
			var tail_off: Vector3 = rot.z * (-sb.z * 0.5 - 0.02) + Vector3(0.0, sb.y * 0.52, 0.0)
			_veh_head_mm.set_instance_transform(i, Transform3D(rot.scaled(Vector3(sb.x * 0.78, 0.10, 0.06)), pos + head_off))
			_veh_tail_mm.set_instance_transform(i, Transform3D(rot.scaled(Vector3(sb.x * 0.78, 0.10, 0.06)), pos + tail_off))


func _update_steam(dt: float) -> void:
	var n_stacks: int = _factory_stacks.size()
	if n_stacks == 0:
		return
	for i in range(_active_steam_count):
		var st: Dictionary = _steam_puffs[i]
		var life: float = fmod(float(st["life"]) + float(st["speed"]) * dt, 1.0)
		st["life"] = life
		var origin: Vector3 = _factory_stacks[i % n_stacks]
		var pos: Vector3 = origin + Vector3(
			float(st["drift_x"]) * life * 2.2,
			life * 3.8,
			float(st["drift_z"]) * life * 2.2
		)
		var rad: float = lerpf(0.24, 0.72, life) * sin(life * PI)
		_steam_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(rad, rad * 0.85, rad)), pos))


func _update_drones(dt: float) -> void:
	var n_pads: int = _warehouse_pads.size()
	if n_pads == 0:
		return
	for i in range(_active_drone_count):
		var dr: Dictionary = _drones[i]
		var ph: float = float(dr["phase"]) + float(dr["speed"]) * dt
		dr["phase"] = ph
		var pad: Dictionary = _warehouse_pads[i % n_pads]
		var orig: Vector3 = pad["origin"]
		var tgt: Vector3 = pad["target"]
		# Smooth ping-pong delivery arc between warehouse pad and target shop!
		var frac: float = 0.5 - 0.5 * cos(ph)
		var pos: Vector3 = orig.lerp(tgt, frac)
		pos.y += sin(frac * PI) * 4.5 + 0.5
		var rot := Basis(Vector3.UP, ph * 1.4)
		_drone_body_mm.set_instance_transform(i, Transform3D(rot.scaled(Vector3(0.55, 0.16, 0.55)), pos))
		_drone_glow_mm.set_instance_transform(i, Transform3D(rot.scaled(Vector3(0.22, 0.22, 0.22)), pos + Vector3(0.0, -0.08, 0.0)))
