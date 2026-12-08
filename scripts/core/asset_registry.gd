class_name AssetRegistry
extends RefCounted

## Central, fault-tolerant 3D asset resolver for Phase 12 Blender -> Godot (.glb) pipeline.
## Guarantees mandatory procedural fallbacks: if any custom .glb is absent, invalid, or
## force_procedural_fallback is enabled, callers receive null and fall back cleanly to
## Phase 11 procedural geometry without crashes or gameplay changes.

static var force_procedural_fallback: bool = false

const BUILDING_ASSETS: Dictionary = {
	"retail": "res://assets/3d/buildings/bldg_retail_store.glb",
	"retail_mall": "res://assets/3d/buildings/bldg_retail_store.glb",
	"food": "res://assets/3d/buildings/bldg_hospitality_bistro.glb",
	"hotel": "res://assets/3d/buildings/bldg_hospitality_bistro.glb",
	"industrial": "res://assets/3d/buildings/bldg_industrial_factory.glb",
	"industrial_farm": "res://assets/3d/buildings/bldg_industrial_farm.glb",
	"warehouse": "res://assets/3d/buildings/bldg_warehouse.glb",
	"entertainment": "res://assets/3d/buildings/bldg_entertainment_venue.glb",
	"entertainment_dome": "res://assets/3d/buildings/bldg_entertainment_venue.glb",
	"tech": "res://assets/3d/buildings/bldg_tech_hq.glb",
	"tech_tower": "res://assets/3d/buildings/bldg_tech_hq.glb",
	"tech_hq": "res://assets/3d/buildings/bldg_tech_hq.glb",
	"financial": "res://assets/3d/buildings/bldg_financial_bank.glb",
	"corporate_hq": "res://assets/3d/buildings/bldg_corporate_hq.glb",
	"residential": "res://assets/3d/buildings/bldg_residential.glb",
}

const VEHICLE_ASSETS: Array[String] = [
	"res://assets/3d/vehicles/veh_cyber_sedan.glb",
	"res://assets/3d/vehicles/veh_executive_suv.glb",
	"res://assets/3d/vehicles/veh_metro_shuttle.glb",
	"res://assets/3d/vehicles/veh_delivery_van.glb",
]

const PEDESTRIAN_KIT_PATH: String = "res://assets/3d/characters/char_pedestrian_kit.glb"

const PROP_ASSETS: Dictionary = {
	"streetlamp": "res://assets/3d/environment/prop_streetlamp.glb",
	"tree_planter": "res://assets/3d/environment/prop_tree_planter.glb",
	"bench": "res://assets/3d/environment/prop_bench.glb",
	"shipping_container": "res://assets/3d/environment/prop_shipping_container.glb",
	"holo_kiosk": "res://assets/3d/environment/prop_holo_kiosk.glb",
	"transit_shelter": "res://assets/3d/environment/prop_transit_shelter.glb",
	"harbor_crane": "res://assets/3d/environment/prop_harbor_crane.glb",
	"container_stacker": "res://assets/3d/environment/prop_container_stacker.glb",
	"harbor_loading_equipment": "res://assets/3d/environment/prop_harbor_loading_equipment.glb",
	"district_pylon": "res://assets/3d/districts/prop_district_pylon.glb",
	"nexus_monument": "res://assets/3d/districts/prop_nexus_monument.glb",
}

const SKYLINE_ASSETS: Dictionary = {
	"apex_spire": "res://assets/3d/districts/skyline_apex_spire.glb",
	"midtown_tower": "res://assets/3d/districts/skyline_midtown_tower.glb",
	"residential_block": "res://assets/3d/districts/skyline_residential_block.glb",
	"industrial_complex": "res://assets/3d/districts/skyline_industrial_complex.glb",
}

static var _scene_cache: Dictionary = {}
static var _named_mesh_cache: Dictionary = {}
static var _warned: Dictionary = {}


static func clear_caches() -> void:
	_scene_cache.clear()
	_named_mesh_cache.clear()
	_warned.clear()
	BuildingMeshBuilder.clear_merged_caches()


static func _warn_once(key: String, msg: String) -> void:
	if not _warned.has(key):
		_warned[key] = true
		push_warning("[AssetRegistry] " + msg)


static func load_scene(path: String) -> PackedScene:
	if force_procedural_fallback or path.is_empty():
		return null
	if _scene_cache.has(path):
		return _scene_cache[path] as PackedScene
	if not ResourceLoader.exists(path):
		_warn_once(path, "Optional custom 3D asset missing (%s); using procedural fallback." % path)
		_scene_cache[path] = null
		return null
	var res: Resource = ResourceLoader.load(path)
	if res is PackedScene:
		_scene_cache[path] = res
		return res as PackedScene
	_warn_once(path, "Asset failed to load as PackedScene (%s); using procedural fallback." % path)
	_scene_cache[path] = null
	return null


static func get_building_scene(arch_style: String) -> PackedScene:
	if not BUILDING_ASSETS.has(arch_style):
		return null
	return load_scene(str(BUILDING_ASSETS[arch_style]))


static func get_vehicle_mesh(vtype: int) -> Mesh:
	if vtype < 0 or vtype >= VEHICLE_ASSETS.size():
		return null
	var meshes: Dictionary = get_named_meshes(VEHICLE_ASSETS[vtype])
	if meshes.is_empty():
		return null
	for k in meshes:
		return meshes[k] as Mesh
	return null


static func get_pedestrian_meshes() -> Dictionary:
	return get_named_meshes(PEDESTRIAN_KIT_PATH)


static func get_prop_scene(prop_id: String) -> PackedScene:
	if not PROP_ASSETS.has(prop_id):
		return null
	return load_scene(str(PROP_ASSETS[prop_id]))


static func get_prop_mesh(prop_id: String) -> Mesh:
	if not PROP_ASSETS.has(prop_id):
		return null
	var meshes: Dictionary = get_named_meshes(str(PROP_ASSETS[prop_id]))
	if meshes.is_empty():
		return null
	for k in meshes:
		return meshes[k] as Mesh
	return null


static func get_skyline_mesh(sky_id: String) -> Mesh:
	if not SKYLINE_ASSETS.has(sky_id):
		return null
	var meshes: Dictionary = get_named_meshes(str(SKYLINE_ASSETS[sky_id]))
	if meshes.is_empty():
		return null
	for k in meshes:
		return meshes[k] as Mesh
	return null


static func has_all_skyline_assets() -> bool:
	for k in SKYLINE_ASSETS:
		if get_skyline_mesh(str(k)) == null:
			return false
	return true


static func get_named_meshes(path: String) -> Dictionary:
	if force_procedural_fallback or path.is_empty():
		return {}
	if _named_mesh_cache.has(path):
		return _named_mesh_cache[path] as Dictionary
	var packed: PackedScene = load_scene(path)
	if packed == null:
		return {}
	var inst: Node = packed.instantiate()
	if inst == null:
		_warn_once(path + "_inst", "Failed to instantiate 3D asset (%s); using procedural fallback." % path)
		return {}
	var out: Dictionary = {}
	_collect_meshes_recursive(inst, out)
	inst.free()
	_named_mesh_cache[path] = out
	return out


static func _collect_meshes_recursive(node: Node, out: Dictionary) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			out[mi.name] = mi.mesh
	for child in node.get_children():
		_collect_meshes_recursive(child, out)


static func has_custom_building(arch_style: String) -> bool:
	return get_building_scene(arch_style) != null


static func has_all_vehicles() -> bool:
	for i in range(VEHICLE_ASSETS.size()):
		if get_vehicle_mesh(i) == null:
			return false
	return true


static func has_pedestrian_kit() -> bool:
	var m: Dictionary = get_pedestrian_meshes()
	return m.has("Ped_Torso") and m.has("Ped_Head") and m.has("Ped_LegL") and m.has("Ped_LegR")
