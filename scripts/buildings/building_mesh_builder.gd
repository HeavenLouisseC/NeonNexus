class_name BuildingMeshBuilder
extends RefCounted

## Procedural stylized low-poly 3D building builder with shared mesh & material caching,
## dynamic day/night window & sign illumination, and category-specific operational rotors.

static var _mat_cache: Dictionary = {}
static var _unit_box: BoxMesh = null
static var _unit_sphere: SphereMesh = null
static var _cyl_cache: Dictionary = {}
static var _torus_cache: Dictionary = {}
static var _merged_bldg_cache: Dictionary = {} # "arch_style|level" -> {mesh, mat_names, roof_y, rotors}

## Shared material registries updated in O(1) as time of day shifts
static var _window_mats: Array[StandardMaterial3D] = []
static var _neon_mats: Array[StandardMaterial3D] = []
static var _current_night_factor: float = 0.0


static func clear_merged_caches() -> void:
	_merged_bldg_cache.clear()


static func _get_torus(inner_r: float, outer_r: float) -> TorusMesh:
	var tkey: String = "%.2f|%.2f" % [inner_r, outer_r]
	if _torus_cache.has(tkey):
		return _torus_cache[tkey]
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner_r
	mesh.outer_radius = outer_r
	mesh.rings = 18
	mesh.ring_segments = 10
	_torus_cache[tkey] = mesh
	return mesh


static func _get_unit_box() -> BoxMesh:
	if _unit_box == null:
		_unit_box = BoxMesh.new()
		_unit_box.size = Vector3.ONE
	return _unit_box


static func _get_unit_sphere() -> SphereMesh:
	if _unit_sphere == null:
		_unit_sphere = SphereMesh.new()
		_unit_sphere.radius = 1.0
		_unit_sphere.height = 2.0
		_unit_sphere.radial_segments = 14
		_unit_sphere.rings = 8
	return _unit_sphere


static func _mat(albedo: Color, metallic: float = 0.12, roughness: float = 0.55, emission: Color = Color.BLACK, emit_energy: float = 0.0, tag: String = "") -> StandardMaterial3D:
	var key: String = "%s|%.2f|%.2f|%s|%.2f|%s" % [albedo.to_html(true), metallic, roughness, emission.to_html(false), emit_energy, tag]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.metallic = metallic
	m.roughness = roughness
	if emit_energy > 0.01:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = emit_energy
		m.set_meta("base_emit", emit_energy)
	_mat_cache[key] = m
	if tag == "window":
		_window_mats.append(m)
		_apply_night_to_mat(m, "window", _current_night_factor)
	elif tag == "neon":
		_neon_mats.append(m)
		_apply_night_to_mat(m, "neon", _current_night_factor)
	return m


static func _apply_night_to_mat(m: StandardMaterial3D, tag: String, night_f: float) -> void:
	if not m.emission_enabled:
		return
	var base_e: float = float(m.get_meta("base_emit", 1.0))
	if tag == "window":
		m.emission_energy_multiplier = base_e * lerpf(0.32, 1.55, night_f)
	elif tag == "neon":
		m.emission_energy_multiplier = base_e * lerpf(0.68, 1.45, night_f)


static func set_night_factor(night_0_to_1: float, force: bool = false) -> void:
	var clamped: float = clampf(night_0_to_1, 0.0, 1.0)
	if not force and absf(clamped - _current_night_factor) < 0.005:
		return
	_current_night_factor = clamped
	for m in _window_mats:
		if is_instance_valid(m):
			_apply_night_to_mat(m, "window", _current_night_factor)
	for m in _neon_mats:
		if is_instance_valid(m):
			_apply_night_to_mat(m, "neon", _current_night_factor)


static func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, node_name: String = "", cast_shadows: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if not node_name.is_empty():
		mi.name = node_name
	mi.mesh = _get_unit_box()
	mi.scale = size
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func _add_cyl(parent: Node3D, top_r: float, bot_r: float, h: float, pos: Vector3, mat: Material, segments: int = 12, node_name: String = "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if not node_name.is_empty():
		mi.name = node_name
	var ratio_key: String = "%.2f|%.2f|%d" % [top_r, bot_r, segments]
	var mesh: CylinderMesh
	if _cyl_cache.has(ratio_key):
		mesh = _cyl_cache[ratio_key]
	else:
		mesh = CylinderMesh.new()
		mesh.top_radius = top_r
		mesh.bottom_radius = bot_r
		mesh.height = 1.0
		mesh.radial_segments = segments
		_cyl_cache[ratio_key] = mesh
	mi.mesh = mesh
	mi.scale = Vector3(1.0, h, 1.0)
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi


static func _add_sphere(parent: Node3D, radius: float, pos: Vector3, mat: Material, scale_vec: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _get_unit_sphere()
	mi.material_override = mat
	mi.position = pos
	mi.scale = scale_vec * radius
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func _add_torus(parent: Node3D, inner_r: float, outer_r: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _get_torus(inner_r, outer_r)
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func build_building(parent: Node3D, def: BusinessDefinition, level: int) -> float:
	var base_mat := _mat(def.primary_color, 0.18, 0.48)
	var accent_mat := _mat(def.accent_color, 0.28, 0.38)
	var dark_mat := _mat(def.primary_color.darkened(0.42), 0.22, 0.62)
	var trim_mat := _mat(Color(0.24, 0.30, 0.40), 0.35, 0.42)
	var glass_mat := _mat(Color(0.14, 0.30, 0.48), 0.58, 0.16, def.neon_color.darkened(0.38), 0.50, "window")
	var warm_win_mat := _mat(Color(0.96, 0.87, 0.66), 0.08, 0.24, Color(1.0, 0.82, 0.48), 0.82, "window")
	var neon_mat := _mat(def.neon_color, 0.05, 0.18, def.neon_color, 1.55, "neon")
	var halo_mat := _mat(def.neon_color, 0.0, 0.12, def.neon_color, 1.95, "neon")
	var plinth_mat := _mat(Color(0.14, 0.18, 0.25), 0.12, 0.70)
	var foliage_mat := _mat(Color(0.14, 0.56, 0.44), 0.05, 0.75)

	var mat_map: Dictionary = {
		"Mat_Base": base_mat,
		"Mat_Accent": accent_mat,
		"Mat_Dark": dark_mat,
		"Mat_Trim": trim_mat,
		"Mat_Glass": glass_mat,
		"Mat_WarmWindow": warm_win_mat,
		"Mat_Neon": neon_mat,
		"Mat_Plinth": plinth_mat,
		"Mat_Foliage": foliage_mat,
	}

	var custom_scene: PackedScene = AssetRegistry.get_building_scene(def.arch_style)
	if custom_scene != null:
		var custom_roof_y: float = _build_from_custom_scene(parent, custom_scene, def, level, mat_map, halo_mat)
		if custom_roof_y > 0.5:
			parent.set_meta("asset_source", "blender_glb")
			return custom_roof_y

	parent.set_meta("asset_source", "procedural_fallback")

	# Sleek architectural sidewalk plinth with glowing entrance welcome strip
	_add_box(parent, Vector3(6.4, 0.24, 6.4), Vector3(0.0, 0.12, 0.0), plinth_mat, "", false)
	_add_box(parent, Vector3(5.6, 0.08, 0.14), Vector3(0.0, 0.26, 3.05), neon_mat, "", false)

	var style: String = def.arch_style
	var roof_y: float = 3.0

	match style:
		"industrial", "industrial_farm", "warehouse":
			roof_y = _build_industrial(parent, style, level, base_mat, accent_mat, dark_mat, trim_mat, glass_mat, neon_mat)
		"entertainment", "entertainment_dome":
			roof_y = _build_entertainment(parent, style, level, base_mat, accent_mat, dark_mat, glass_mat, neon_mat)
		"tech", "tech_tower", "tech_hq":
			roof_y = _build_tech(parent, style, level, base_mat, accent_mat, dark_mat, trim_mat, glass_mat, neon_mat)
		"financial", "corporate_hq":
			roof_y = _build_financial(parent, style, level, base_mat, accent_mat, dark_mat, glass_mat, neon_mat)
		"residential":
			roof_y = _build_residential(parent, level, base_mat, accent_mat, dark_mat, warm_win_mat, neon_mat, foliage_mat)
		"food", "hotel":
			roof_y = _build_hospitality(parent, style, level, base_mat, accent_mat, dark_mat, trim_mat, warm_win_mat, glass_mat, neon_mat)
		_:
			roof_y = _build_retail(parent, style, level, base_mat, accent_mat, dark_mat, trim_mat, glass_mat, neon_mat)

	# Level 4+ Architectural Plinth Uplight Pillars (grounded cleanly at base corners)
	if level >= 4:
		var corner_offsets: Array[Vector3] = [
			Vector3(-2.9, 0.55, -2.9),
			Vector3(2.9, 0.55, -2.9),
			Vector3(-2.9, 0.55, 2.9),
			Vector3(2.9, 0.55, 2.9),
		]
		for co in corner_offsets:
			_add_box(parent, Vector3(0.24, 0.72, 0.24), co, dark_mat, "", false)
			_add_box(parent, Vector3(0.28, 0.16, 0.28), co + Vector3(0.0, 0.38, 0.0), neon_mat, "", false)

	# Level 5 Landmark Rotating Holo-Ring Crown
	if level >= 5:
		roof_y = _add_level5_holo_crown(parent, roof_y, halo_mat)

	return roof_y


static func _add_level5_holo_crown(parent: Node3D, roof_y: float, halo_mat: Material) -> float:
	var rotor := Node3D.new()
	rotor.name = "HoloRotor"
	rotor.position = Vector3(0.0, roof_y + 1.35, 0.0)
	parent.add_child(rotor)
	var ring := _add_torus(rotor, 1.45, 1.58, Vector3.ZERO, halo_mat)
	ring.rotation_degrees = Vector3(14.0, 0.0, 0.0)
	ring.visibility_range_end = 115.0
	var core := _add_box(rotor, Vector3(0.62, 0.62, 0.62), Vector3.ZERO, halo_mat, "", false)
	core.rotation_degrees = Vector3(45.0, 45.0, 0.0)
	core.visibility_range_end = 115.0
	return roof_y + 2.4


static func _should_keep_tier_node(node_name: String, level: int) -> bool:
	if node_name.begins_with("RoofOnly_Lv1"):
		return level == 1
	if node_name.begins_with("RoofOnly_Lv2"):
		return level == 2
	if node_name.begins_with("Tier2_"):
		return level >= 2
	if node_name.begins_with("Tier3_"):
		return level >= 3
	if node_name.begins_with("Tier4_"):
		return level >= 4
	if node_name.begins_with("Tier5_"):
		return level >= 5
	return true


const _SEMANTIC_MAT_KEYS: Array[String] = [
	"Mat_Base", "Mat_Accent", "Mat_Dark", "Mat_Trim",
	"Mat_Glass", "Mat_WarmWindow", "Mat_Neon", "Mat_Plinth", "Mat_Foliage",
]


static func _resolve_semantic_key(mname: String) -> String:
	for prefix in _SEMANTIC_MAT_KEYS:
		if mname == prefix or mname.begins_with(prefix + "."):
			return prefix
	return "Mat_Base"


static func _get_variant_scale(arch_style: String) -> Vector3:
	match arch_style:
		"retail_mall":
			return Vector3(1.04, 1.12, 1.04)
		"hotel":
			return Vector3(1.03, 1.24, 1.03)
		"entertainment_dome":
			return Vector3(1.04, 1.14, 1.04)
		"tech_tower":
			return Vector3(1.00, 1.10, 1.00)
		"tech_hq":
			return Vector3(1.04, 1.18, 1.04)
	return Vector3.ONE


static func _get_or_build_merged_custom(packed: PackedScene, arch_style: String, level: int) -> Dictionary:
	var cache_key: String = "%s|%d" % [arch_style, level]
	if _merged_bldg_cache.has(cache_key):
		return _merged_bldg_cache[cache_key]

	var inst := packed.instantiate() as Node3D
	if inst == null:
		return {}

	var vscale: Vector3 = _get_variant_scale(arch_style)
	var scale_xform := Transform3D(Basis.from_scale(vscale), Vector3.ZERO)
	var buckets: Dictionary = {} # semantic_mat_key -> SurfaceTool
	var rotors: Array[Dictionary] = []
	var max_y: float = 0.0

	var stack: Array[Dictionary] = [{"node": inst, "xform": scale_xform}]
	while not stack.is_empty():
		var item: Dictionary = stack.pop_back()
		var node: Node = item["node"]
		var xform: Transform3D = item["xform"]
		for child in node.get_children():
			if not _should_keep_tier_node(child.name, level):
				continue
			var cxform: Transform3D = xform
			if child is Node3D:
				cxform = xform * (child as Node3D).transform
			if child is MeshInstance3D:
				var mi := child as MeshInstance3D
				if mi.mesh != null:
					var aabb: AABB = mi.mesh.get_aabb()
					for ci in range(8):
						var pt: Vector3 = cxform * aabb.get_endpoint(ci)
						if pt.y > max_y:
							max_y = pt.y
					if mi.name.contains("ActivityRotor"):
						var r_keys: PackedStringArray = PackedStringArray()
						for s in range(mi.mesh.get_surface_count()):
							var sm: Material = mi.mesh.surface_get_material(s)
							r_keys.append(_resolve_semantic_key(sm.resource_name if sm != null else ""))
						rotors.append({
							"name": mi.name,
							"mesh": mi.mesh,
							"xform": cxform,
							"mat_keys": r_keys,
						})
					else:
						for s in range(mi.mesh.get_surface_count()):
							var sm: Material = mi.mesh.surface_get_material(s)
							var sem_key: String = _resolve_semantic_key(sm.resource_name if sm != null else "")
							var st: SurfaceTool
							if buckets.has(sem_key):
								st = buckets[sem_key]
							else:
								st = SurfaceTool.new()
								st.begin(Mesh.PRIMITIVE_TRIANGLES)
								buckets[sem_key] = st
							st.append_from(mi.mesh, s, cxform)
			stack.append({"node": child, "xform": cxform})

	inst.free()

	if buckets.is_empty() or max_y <= 0.5:
		return {}

	var merged := ArrayMesh.new()
	var mat_keys: PackedStringArray = PackedStringArray()
	for sem_key in _SEMANTIC_MAT_KEYS:
		if buckets.has(sem_key):
			var st: SurfaceTool = buckets[sem_key]
			st.commit(merged)
			mat_keys.append(sem_key)

	var entry: Dictionary = {
		"mesh": merged,
		"mat_keys": mat_keys,
		"roof_y": max_y,
		"rotors": rotors,
	}
	_merged_bldg_cache[cache_key] = entry
	return entry


static func _build_from_custom_scene(parent: Node3D, packed: PackedScene, def: BusinessDefinition, level: int, mat_map: Dictionary, halo_mat: Material) -> float:
	var entry: Dictionary = _get_or_build_merged_custom(packed, def.arch_style, level)
	if entry.is_empty():
		return 0.0

	var root := Node3D.new()
	root.name = "CustomModelRoot"
	parent.add_child(root)

	# Single merged static MeshInstance3D sharing cached ArrayMesh across all buildings of this (arch_style, level)!
	var body_mi := MeshInstance3D.new()
	body_mi.name = "MergedBuildingMesh"
	body_mi.mesh = entry["mesh"] as ArrayMesh
	body_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var mkeys: PackedStringArray = entry["mat_keys"]
	for s in range(mkeys.size()):
		var k: String = mkeys[s]
		if mat_map.has(k):
			body_mi.set_surface_override_material(s, mat_map[k])
	root.add_child(body_mi)

	# Independent animated ActivityRotor child nodes (if any) with distance visibility LOD
	var rotors: Array = entry["rotors"]
	for r in rotors:
		var rmi := MeshInstance3D.new()
		rmi.name = str(r["name"])
		rmi.mesh = r["mesh"] as Mesh
		rmi.transform = r["xform"]
		rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rmi.visibility_range_end = 82.0
		var rkeys: PackedStringArray = r["mat_keys"]
		for s in range(rkeys.size()):
			var rk: String = rkeys[s]
			if mat_map.has(rk):
				rmi.set_surface_override_material(s, mat_map[rk])
		root.add_child(rmi)

	var max_y: float = float(entry["roof_y"])
	if level >= 5:
		max_y = _add_level5_holo_crown(parent, max_y, halo_mat)

	return max_y


static func _add_rooftop_units(parent: Node3D, top_y: float, dark_mat: Material, trim_mat: Material, neon_mat: Material) -> void:
	_add_box(parent, Vector3(1.15, 0.38, 0.95), Vector3(-1.1, top_y + 0.32, -0.75), trim_mat, "", false)
	_add_box(parent, Vector3(0.75, 0.24, 0.75), Vector3(1.15, top_y + 0.25, -0.85), dark_mat, "", false)
	_add_box(parent, Vector3(1.65, 0.10, 0.45), Vector3(0.15, top_y + 0.20, 0.65), neon_mat, "", false)


static func _build_retail(parent: Node3D, style: String, level: int, base_mat: Material, accent_mat: Material, dark_mat: Material, trim_mat: Material, glass_mat: Material, neon_mat: Material) -> float:
	var is_mall: bool = (style == "retail_mall")
	var base_w: float = 5.4 if is_mall else 4.7
	var base_d: float = 5.2 if is_mall else 4.5
	var floor_h: float = 1.65
	var stories: int = level + (1 if is_mall else 0)
	var total_h: float = float(stories) * floor_h + 0.65

	_add_box(parent, Vector3(base_w, total_h, base_d), Vector3(0.0, 0.24 + total_h * 0.5, 0.0), base_mat)
	# Illuminated front storefront display glass + central framed entry doors + side display windows
	_add_box(parent, Vector3(base_w - 0.75, 1.25, 0.18), Vector3(0.0, 0.95, base_d * 0.5 + 0.04), glass_mat, "", false)
	_add_box(parent, Vector3(1.15, 1.35, 0.24), Vector3(0.0, 0.95, base_d * 0.5 + 0.08), dark_mat, "", false)
	_add_box(parent, Vector3(0.92, 1.15, 0.28), Vector3(0.0, 0.92, base_d * 0.5 + 0.08), neon_mat, "", false)
	_add_box(parent, Vector3(0.18, 1.25, base_d - 1.3), Vector3(base_w * 0.5 + 0.04, 0.95, 0.0), glass_mat, "", false)
	_add_box(parent, Vector3(0.18, 1.25, base_d - 1.3), Vector3(-base_w * 0.5 - 0.04, 0.95, 0.0), glass_mat, "", false)
	# Sleek storefront canopy awning + sidewalk display bollards
	_add_box(parent, Vector3(base_w + 0.35, 0.22, 0.95), Vector3(0.0, 1.82, base_d * 0.5 + 0.35), accent_mat)
	_add_box(parent, Vector3(base_w + 0.4, 0.10, 0.12), Vector3(0.0, 1.82, base_d * 0.5 + 0.84), neon_mat, "", false)
	for bx in [-2.1, 2.1]:
		_add_box(parent, Vector3(0.22, 0.65, 0.22), Vector3(bx, 0.56, 2.85), trim_mat, "", false)
		_add_box(parent, Vector3(0.24, 0.14, 0.24), Vector3(bx, 0.92, 2.85), neon_mat, "", false)

	for s in range(1, stories):
		var wy: float = 0.24 + float(s) * floor_h + 0.8
		_add_box(parent, Vector3(base_w + 0.08, 0.52, base_d - 0.65), Vector3(0.0, wy, 0.0), glass_mat, "", false)
		_add_box(parent, Vector3(base_w - 0.65, 0.52, base_d + 0.08), Vector3(0.0, wy, 0.0), glass_mat, "", false)

	var top_y: float = 0.24 + total_h
	_add_box(parent, Vector3(base_w + 0.22, 0.26, base_d + 0.22), Vector3(0.0, top_y + 0.13, 0.0), dark_mat)
	if level == 1:
		_add_rooftop_units(parent, top_y, dark_mat, trim_mat, neon_mat)
		_add_box(parent, Vector3(2.3, 0.52, 0.18), Vector3(0.0, top_y + 0.52, base_d * 0.42), accent_mat, "", false)
		_add_box(parent, Vector3(2.05, 0.26, 0.22), Vector3(0.0, top_y + 0.52, base_d * 0.42), neon_mat, "", false)
		top_y += 0.8
	elif level >= 2:
		_add_box(parent, Vector3(3.2, 0.85, 0.24), Vector3(0.0, top_y + 0.78, base_d * 0.32), accent_mat)
		_add_box(parent, Vector3(2.9, 0.52, 0.28), Vector3(0.0, top_y + 0.78, base_d * 0.32), neon_mat, "", false)
		top_y += 1.2
	if level >= 3:
		var atrium_h: float = 1.6 + float(level - 3) * 1.1
		_add_box(parent, Vector3(base_w * 0.62, atrium_h, base_d * 0.62), Vector3(0.0, top_y - 0.8 + atrium_h * 0.5, -0.35), glass_mat)
		_add_box(parent, Vector3(base_w * 0.66, 0.14, base_d * 0.66), Vector3(0.0, top_y - 0.8 + atrium_h, -0.35), neon_mat, "", false)
		top_y += atrium_h - 0.5
	return top_y


static func _build_hospitality(parent: Node3D, style: String, level: int, base_mat: Material, accent_mat: Material, dark_mat: Material, trim_mat: Material, warm_mat: Material, glass_mat: Material, neon_mat: Material) -> float:
	var is_hotel: bool = (style == "hotel")
	var w: float = 4.9 if is_hotel else 4.5
	var d: float = 4.6 if is_hotel else 4.2
	var stories: int = (level + 2) if is_hotel else level
	var floor_h: float = 1.7
	var total_h: float = float(stories) * floor_h + 0.55

	_add_box(parent, Vector3(w, total_h, d), Vector3(0.0, 0.24 + total_h * 0.5, -0.2), base_mat)
	_add_box(parent, Vector3(w - 0.7, 1.2, 0.2), Vector3(0.0, 0.92, d * 0.5 - 0.16), warm_mat, "", false)
	_add_box(parent, Vector3(0.18, 1.1, d - 1.4), Vector3(w * 0.5 + 0.04, 0.92, -0.2), warm_mat, "", false)
	_add_box(parent, Vector3(w + 0.3, 0.25, 1.1), Vector3(0.0, 1.75, d * 0.5 + 0.28), accent_mat)
	_add_box(parent, Vector3(w + 0.32, 0.10, 0.12), Vector3(0.0, 1.68, d * 0.5 + 0.84), neon_mat, "", false)

	# Outdoor café patio tables WITH stylized patio umbrellas & warm table lanterns!
	for tx in [-1.5, 0.0, 1.5]:
		_add_cyl(parent, 0.32, 0.28, 0.45, Vector3(tx, 0.46, 2.55), accent_mat, 8)
		if tx != 0.0:
			_add_cyl(parent, 0.04, 0.04, 1.05, Vector3(tx, 0.95, 2.55), trim_mat, 6)
			_add_cyl(parent, 0.08, 0.65, 0.22, Vector3(tx, 1.48, 2.55), accent_mat, 8)
		else:
			_add_sphere(parent, 0.14, Vector3(tx, 0.80, 2.55), warm_mat)

	for s in range(1, stories):
		var wy: float = 0.24 + float(s) * floor_h + 0.75
		_add_box(parent, Vector3(w + 0.12, 0.56, d - 0.7), Vector3(0.0, wy, -0.2), warm_mat if s % 2 == 1 else glass_mat, "", false)
		_add_box(parent, Vector3(w - 0.7, 0.56, d + 0.12), Vector3(0.0, wy, -0.2), warm_mat, "", false)

	var top_y: float = 0.24 + total_h
	_add_box(parent, Vector3(w + 0.25, 0.28, d + 0.25), Vector3(0.0, top_y + 0.14, -0.2), dark_mat)
	if level == 1 and not is_hotel:
		_add_rooftop_units(parent, top_y, dark_mat, trim_mat, neon_mat)
		_add_cyl(parent, 0.55, 0.55, 0.16, Vector3(0.0, top_y + 0.62, d * 0.35), neon_mat, 12)
		top_y += 0.85
	elif level >= 2 or is_hotel:
		var ph_h: float = 1.15 + float(maxi(0, level - 2)) * 0.75
		_add_box(parent, Vector3(w * 0.65, ph_h, d * 0.65), Vector3(0.0, top_y + 0.28 + ph_h * 0.5, -0.2), accent_mat)
		_add_box(parent, Vector3(w * 0.68, 0.16, d * 0.68), Vector3(0.0, top_y + 0.28 + ph_h, -0.2), neon_mat, "", false)
		top_y += ph_h + 0.4
	return top_y


static func _build_industrial(parent: Node3D, style: String, level: int, base_mat: Material, accent_mat: Material, dark_mat: Material, trim_mat: Material, glass_mat: Material, neon_mat: Material) -> float:
	if style == "industrial_farm":
		var h: float = 2.2 + float(level) * 1.45
		_add_box(parent, Vector3(5.2, 0.9, 5.0), Vector3(0.0, 0.69, 0.0), base_mat)
		_add_box(parent, Vector3(4.8, h, 4.6), Vector3(0.0, 1.14 + h * 0.5, 0.0), glass_mat)
		for lv in range(level + 1):
			var ty: float = 1.45 + float(lv) * 1.35
			_add_box(parent, Vector3(4.95, 0.18, 4.75), Vector3(0.0, ty, 0.0), neon_mat, "", false)
		_add_sphere(parent, 2.1, Vector3(0.0, 1.14 + h, 0.0), glass_mat, Vector3(1.0, 0.45, 1.0))
		return 1.14 + h + 1.0

	if style == "warehouse":
		var h: float = 2.4 + float(level) * 1.15
		_add_box(parent, Vector3(5.6, h, 5.2), Vector3(0.0, 0.24 + h * 0.5, 0.0), base_mat)
		for bx in [-1.6, 0.0, 1.6]:
			_add_box(parent, Vector3(1.15, 1.45, 0.16), Vector3(bx, 0.98, 2.62), dark_mat, "", false)
			_add_box(parent, Vector3(1.22, 0.14, 0.18), Vector3(bx, 1.76, 2.62), neon_mat, "", false)
		var top_y: float = 0.24 + h
		_add_cyl(parent, 1.75, 1.85, 0.2, Vector3(0.0, top_y + 0.1, 0.0), dark_mat, 16)
		_add_torus(parent, 1.25, 1.4, Vector3(0.0, top_y + 0.22, 0.0), neon_mat)
		if level >= 3:
			_add_box(parent, Vector3(1.6, 2.2 + float(level - 3) * 0.9, 1.6), Vector3(-1.8, top_y + 1.1, -1.5), accent_mat)
			top_y += 2.2 + float(level - 3) * 0.9
		return top_y + 0.5

	var fh: float = 2.6 + float(level) * 1.25
	_add_box(parent, Vector3(5.4, fh, 4.4), Vector3(0.0, 0.24 + fh * 0.5, 0.35), base_mat)
	for rx in [-1.6, 0.0, 1.6]:
		_add_box(parent, Vector3(1.3, 0.65, 4.2), Vector3(rx, 0.24 + fh + 0.3, 0.35), accent_mat)
	_add_box(parent, Vector3(5.52, 0.18, 4.52), Vector3(0.0, 0.24 + fh * 0.72, 0.35), neon_mat, "", false)
	# Side cylindrical pressurized industrial tank
	_add_cyl(parent, 0.72, 0.72, 2.2, Vector3(2.3, 1.34, -1.9), trim_mat, 10)
	_add_cyl(parent, 0.76, 0.76, 0.14, Vector3(2.3, 2.1, -1.9), neon_mat, 10)

	# Animated operational rooftop exhaust turbine!
	var rotor := Node3D.new()
	rotor.name = "ActivityRotor"
	rotor.position = Vector3(1.2, 0.24 + fh + 0.72, 1.0)
	parent.add_child(rotor)
	_add_box(rotor, Vector3(1.25, 0.08, 0.24), Vector3.ZERO, trim_mat, "", false)
	_add_box(rotor, Vector3(0.24, 0.08, 1.25), Vector3.ZERO, trim_mat, "", false)

	var stack_count: int = clampi(level, 1, 3)
	var max_stack: float = 0.24 + fh + 2.4 + float(level) * 0.65
	for i in range(stack_count):
		var sx: float = -1.7 + float(i) * 1.7
		var sh: float = fh + 2.2 + float(level) * 0.55
		_add_cyl(parent, 0.34, 0.48, sh, Vector3(sx, 0.24 + sh * 0.5, -2.1), dark_mat, 10)
		_add_cyl(parent, 0.38, 0.38, 0.24, Vector3(sx, 0.24 + sh - 0.3, -2.1), neon_mat, 10)
	return max_stack


static func _build_entertainment(parent: Node3D, style: String, level: int, base_mat: Material, accent_mat: Material, dark_mat: Material, glass_mat: Material, neon_mat: Material) -> float:
	var is_dome: bool = (style == "entertainment_dome")
	var h: float = 2.6 + float(level) * 1.55 + (1.4 if is_dome else 0.0)
	_add_box(parent, Vector3(5.4, h, 5.2), Vector3(0.0, 0.24 + h * 0.5, 0.0), base_mat)
	for mx in [-2.55, 2.55]:
		_add_box(parent, Vector3(0.32, h + 0.4, 0.45), Vector3(mx, 0.24 + h * 0.5 + 0.2, 2.65), neon_mat, "", false)
	_add_box(parent, Vector3(5.5, 0.55, 0.55), Vector3(0.0, 2.15, 2.75), accent_mat)
	_add_box(parent, Vector3(5.2, 0.22, 0.62), Vector3(0.0, 2.15, 2.75), neon_mat, "", false)
	for lv in range(level):
		var sy: float = 1.2 + float(lv) * 1.55
		_add_box(parent, Vector3(5.55, 0.16, 5.35), Vector3(0.0, sy, 0.0), neon_mat, "", false)

	var top_y: float = 0.24 + h
	if is_dome or level >= 3:
		var dome_r: float = 2.35 if is_dome else 1.85
		_add_sphere(parent, dome_r, Vector3(0.0, top_y, 0.0), glass_mat, Vector3(1.0, 0.68, 1.0))
		_add_torus(parent, dome_r * 0.92, dome_r * 1.04, Vector3(0.0, top_y + 0.15, 0.0), neon_mat)
		top_y += dome_r * 0.75
	else:
		_add_box(parent, Vector3(4.2, 0.4, 4.0), Vector3(0.0, top_y + 0.2, 0.0), dark_mat)
		# Rotating neon spotlight beacon on Lv1-2 arcades & cinemas!
		var rotor := Node3D.new()
		rotor.name = "ActivityRotor"
		rotor.position = Vector3(0.0, top_y + 0.85, 0.0)
		parent.add_child(rotor)
		var prism := _add_box(rotor, Vector3(0.75, 0.55, 0.75), Vector3.ZERO, neon_mat, "", false)
		prism.rotation_degrees = Vector3(25.0, 45.0, 0.0)
		top_y += 1.2
	return top_y


static func _build_tech(parent: Node3D, style: String, level: int, base_mat: Material, accent_mat: Material, dark_mat: Material, trim_mat: Material, glass_mat: Material, neon_mat: Material) -> float:
	var is_hq: bool = (style == "tech_hq")
	var base_h: float = 3.2 + float(level) * 2.0 + (2.4 if is_hq else 0.0)
	_add_box(parent, Vector3(5.4, 2.2, 5.4), Vector3(0.0, 1.34, 0.0), dark_mat)
	_add_box(parent, Vector3(5.55, 0.16, 5.55), Vector3(0.0, 2.45, 0.0), neon_mat, "", false)
	_add_box(parent, Vector3(4.3, base_h, 4.3), Vector3(0.0, 2.44 + base_h * 0.5, 0.0), glass_mat)
	for rx in [-2.18, 0.0, 2.18]:
		_add_box(parent, Vector3(0.24, base_h + 0.25, 4.46), Vector3(rx, 2.44 + base_h * 0.5, 0.0), base_mat)
	var band_count: int = maxi(2, int(base_h / 2.2))
	for b in range(band_count):
		var by: float = 3.4 + float(b) * 2.2
		if by < 2.44 + base_h - 0.5:
			_add_box(parent, Vector3(4.48, 0.14, 4.48), Vector3(0.0, by, 0.0), trim_mat, "", false)
	_add_box(parent, Vector3(0.18, base_h, 4.54), Vector3(0.0, 2.44 + base_h * 0.5, 0.0), neon_mat, "", false)
	_add_box(parent, Vector3(4.54, base_h, 0.18), Vector3(0.0, 2.44 + base_h * 0.5, 0.0), neon_mat, "", false)

	var top_y: float = 2.44 + base_h
	_add_box(parent, Vector3(4.55, 0.22, 4.55), Vector3(0.0, top_y + 0.11, 0.0), dark_mat)
	if level >= 2 or is_hq:
		var crown_h: float = 1.45 + float(level - 1) * 0.55
		_add_box(parent, Vector3(3.1, crown_h, 3.1), Vector3(0.0, top_y + 0.22 + crown_h * 0.5, 0.0), dark_mat)
		_add_box(parent, Vector3(3.22, crown_h * 0.55, 2.4), Vector3(0.0, top_y + 0.22 + crown_h * 0.5, 0.0), glass_mat, "", false)
		_add_box(parent, Vector3(2.4, crown_h * 0.55, 3.22), Vector3(0.0, top_y + 0.22 + crown_h * 0.5, 0.0), glass_mat, "", false)
		_add_box(parent, Vector3(3.26, 0.16, 3.26), Vector3(0.0, top_y + 0.22 + crown_h, 0.0), neon_mat, "", false)
		_add_box(parent, Vector3(0.24, 1.3, 2.2), Vector3(-1.1, top_y + 0.22 + crown_h + 0.6, 0.0), accent_mat)
		_add_box(parent, Vector3(0.24, 1.3, 2.2), Vector3(1.1, top_y + 0.22 + crown_h + 0.6, 0.0), accent_mat)
		_add_cyl(parent, 0.05, 0.20, 2.5, Vector3(0.0, top_y + 0.22 + crown_h + 1.25, 0.0), neon_mat, 8)
		top_y += crown_h + 2.4
	else:
		# Rotating quantum scanner array on Lv1 Research Lab / Software Studio!
		var rotor := Node3D.new()
		rotor.name = "ActivityRotor"
		rotor.position = Vector3(0.0, top_y + 0.85, 0.0)
		parent.add_child(rotor)
		var dish := _add_torus(rotor, 0.72, 0.85, Vector3.ZERO, neon_mat)
		dish.rotation_degrees = Vector3(55.0, 0.0, 0.0)
		top_y += 1.4
	return top_y


static func _build_financial(parent: Node3D, style: String, level: int, base_mat: Material, accent_mat: Material, dark_mat: Material, glass_mat: Material, neon_mat: Material) -> float:
	var is_corp_hq: bool = (style == "corporate_hq")
	var tiers: int = (3 + level) if is_corp_hq else (2 + level)
	var cur_y: float = 0.24
	var cur_w: float = 5.6 if is_corp_hq else 5.0

	# Prestigious Art-Deco Entrance Colonnade Pillars at ground front
	for px in [-1.8, -0.65, 0.65, 1.8]:
		_add_cyl(parent, 0.20, 0.24, 2.15, Vector3(px, 1.32, cur_w * 0.5 + 0.18), accent_mat, 8)

	for t in range(tiers):
		var th: float = 2.25 if t == 0 else (2.0 + (0.45 if is_corp_hq else 0.0))
		_add_box(parent, Vector3(cur_w, th, cur_w), Vector3(0.0, cur_y + th * 0.5, 0.0), base_mat if t % 2 == 0 else glass_mat)
		_add_box(parent, Vector3(cur_w + 0.18, 0.22, cur_w + 0.18), Vector3(0.0, cur_y + th, 0.0), accent_mat)
		_add_box(parent, Vector3(cur_w + 0.22, 0.10, cur_w + 0.22), Vector3(0.0, cur_y + th + 0.12, 0.0), neon_mat, "", false)
		cur_y += th
		cur_w = maxf(1.8, cur_w - 0.62)

	var spire_h: float = 3.6 if is_corp_hq else (1.8 + float(level) * 0.4)
	_add_cyl(parent, 0.05, 0.35, spire_h, Vector3(0.0, cur_y + spire_h * 0.5, 0.0), neon_mat, 8)
	_add_box(parent, Vector3(1.4, 0.3, 1.4), Vector3(0.0, cur_y + 0.15, 0.0), dark_mat)
	return cur_y + spire_h


static func _build_residential(parent: Node3D, level: int, base_mat: Material, accent_mat: Material, dark_mat: Material, warm_mat: Material, neon_mat: Material, foliage_mat: Material) -> float:
	var floors: int = level + 1
	var fh: float = 1.55
	var cur_y: float = 0.24
	for f in range(floors):
		var offset_x: float = 0.22 if f % 2 == 1 else -0.22
		_add_box(parent, Vector3(4.6, fh - 0.12, 4.4), Vector3(offset_x, cur_y + fh * 0.5, 0.0), base_mat)
		_add_box(parent, Vector3(4.72, 0.55, 3.4), Vector3(offset_x, cur_y + fh * 0.55, 0.0), warm_mat, "", false)
		_add_box(parent, Vector3(3.6, 0.55, 4.52), Vector3(offset_x, cur_y + fh * 0.55, 0.0), warm_mat, "", false)
		_add_box(parent, Vector3(4.95, 0.16, 4.75), Vector3(offset_x, cur_y + fh, 0.0), accent_mat)
		# Balcony emerald eco-planter accent
		_add_box(parent, Vector3(1.4, 0.22, 0.35), Vector3(offset_x + (1.3 if f % 2 == 0 else -1.3), cur_y + fh + 0.14, 2.2), foliage_mat, "", false)
		if f == floors - 1:
			_add_box(parent, Vector3(4.8, 0.12, 4.6), Vector3(offset_x, cur_y + fh + 0.14, 0.0), neon_mat, "", false)
		cur_y += fh

	_add_box(parent, Vector3(3.0, 0.38, 2.8), Vector3(0.0, cur_y + 0.25, 0.0), dark_mat)
	_add_sphere(parent, 0.62, Vector3(-0.7, cur_y + 0.85, 0.0), foliage_mat)
	_add_sphere(parent, 0.52, Vector3(0.7, cur_y + 0.78, 0.2), neon_mat)
	return cur_y + 1.2


static func build_preview_ghost(def: BusinessDefinition) -> Node3D:
	var root := Node3D.new()
	root.name = "PlacementGhost"
	build_building(root, def, 1)
	tint_ghost(root, true)
	return root


static func tint_ghost(root: Node3D, is_valid: bool) -> void:
	var col: Color = Color(0.1, 0.95, 0.65, 0.52) if is_valid else Color(1.0, 0.22, 0.30, 0.52)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 1.15
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_apply_mat_recursive(root, mat)


static func _apply_mat_recursive(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = mat
		(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_apply_mat_recursive(child, mat)
