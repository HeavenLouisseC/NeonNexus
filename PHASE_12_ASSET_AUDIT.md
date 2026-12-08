# NEON NEXUS — PHASE 12: 3D ASSET AUDIT

## 1. Environment & Tooling Verification

- **Project Path**: `C:/Users/ASUS/Documents/GitHub/NeonNexus`
- **Engine**: Godot `4.7.2-stable` (`gl_compatibility`, Jolt Physics, `1600x900` viewport)
- **Git Baseline**:
  - `main` branch verified clean at `d69518e` (`Merge pull request #2 from HeavenLouisseC/feat/phase-11-living-city`), preserving Phase 10 (`64a8e3e`) and Phase 11 (`d54f9ba`).
  - Active development branch created: `feat/phase-12-blender-asset-pipeline`.
- **Dual-MCP Discovery**:
  - **Blender MCP (`blender`)**: Connected and verified live on `127.0.0.1:9876` via `blender-mcp` native addon v2.3 (protocol v19) inside **Blender 5.2.3 LTS** (`BLENDER_EEVEE`, metric unit scale `1.0`). Confirmed tools: `get_addon_status`, `get_scene_info`, `execute_blender_code`, `look`. Native `bpy.ops.export_scene.gltf(export_format='GLB')` available for `.glb` export.
  - **Godot MCP Toolkit (`godot-mcp-toolkit`)**: Godot `4.7.2-stable` Editor (`PID 24676`) is open on the project with the plugin listening on WebSocket `127.0.0.1:6551`, while the existing `.mcp.json` client config launches `@npgamedev/godot-mcp-server@1.1.2` targeting default port `127.0.0.1:6550` (`CONNECT_FAILED: ECONNREFUSED 127.0.0.1:6550`). Per Phase 12 policy (do not alter MCP configuration files without approval), we preserve `.mcp.json` untouched and execute Godot asset import, scene validation, automated regression testing, performance benchmarking, and 1600×900 visual capture via the supported local Godot `4.7.2-stable` CLI workflow (`Godot_v4.7.2-stable_win64_console.exe`).

---

## 2. Current Rendering, Coordinate, & Scale Conventions

| Property | Current Engine Specification | Blender Export Target |
| :--- | :--- | :--- |
| **Coordinate System** | Right-handed, `+Y` Up, `+Z` Front (toward SE camera) | Model `+Z` Up, **`-Y` Front** -> glTF `export_yup=True` maps to Godot `+Y` Up, `+Z` Front |
| **Unit Scale** | `1.0` unit = `1.0` meter | Metric `1.0` (`unit_scale = 1.0`) |
| **Camera View** | `CityCamera`: `FOV 38°`, Pitch `-42°`, Default Yaw `-38°`, Zoom `18–82 m` (default `42 m`) | Readable silhouettes from elevated 3/4 isometric view (`+Z` and `+X` faces primary) |
| **Plot Pad Footprint** | `6.8 m × 6.8 m`, plinth `6.4 m × 6.4 m × 0.24 m`, `9.0 m` center-to-center spacing | Building meshes fit strictly inside `5.8 m × 5.8 m` (`±2.9 m` X/Z), plinth `6.4 m` |
| **Pivot / Origin** | Ground-center bottom `(0, 0, 0)` for all buildings, vehicles, pedestrians, and props | Applied transforms (`Location = 0`, `Rotation = 0`, `Scale = 1`), bottom flush at `Z = 0` |
| **Lighting & Materials** | `GL Compatibility`, ACES tonemap, subtle glow (`0.28`), O(1) shared `StandardMaterial3D` day/night emission scaling | Low-poly PBR flat/beveled materials using semantic slot names; zero redundant image textures |

---

## 3. Existing Asset Inventory & Visual Audit

| Asset Domain | Current File / System | Current Implementation | Visual Limitations | Phase 12 Decision | Expected Perf Impact | Integration Risks |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Signature Buildings (7 categories)** | `scripts/buildings/building_mesh_builder.gd` + `building_instance.gd` | Procedural stacks of `BoxMesh`, `CylinderMesh`, `SphereMesh`, `TorusMesh` with shared material cache and 5 upgrade tiers | Blocky silhouettes; buildings share repetitive box proportions; flat roofs and awnings lack architectural bevels, cantilevers, trusses, or sculpted details | **Upgrade 7 signature styles via Blender `.glb`** with modular `Tier1`–`Tier5` nodes + semantic material remapping; preserve procedural fallback for all 23 businesses | Neutral to +1–2 ms max if polycounts kept `< 900 tris` per building and materials remapped to `BuildingMeshBuilder` shared cache | Roof height mismatch breaking `Label3D` badges; loss of per-business color differentiation; loss of Day/Night window emission or placement ghost tinting |
| **Secondary Buildings (`warehouse`, `industrial_farm`, `residential`)** | `scripts/buildings/building_mesh_builder.gd` | Procedural modular greenhouses, drone pads, eco-balcony towers | Already clean and readable; replacing all 23 at once risks scope creep | **Retain Procedural** (preserve existing systems; do not replace everything) | `0` change | None |
| **Road Vehicles (4 classes, up to 44 active)** | `scripts/city/living_city_sim.gd` | 4 `MultiMeshInstance3D` nodes (`VehChassis`, `VehCabin`, `VehHeadlights`, `VehTaillights`) using `BoxMesh` | All 4 classes read as stacked rectangular bricks; no wheel arches, angled windshields, tapered hoods, or van/shuttle silhouette distinction | **Upgrade all 4 classes via Blender `.glb`** rendered through 4 per-class `MultiMeshInstance3D` batches (4 shared materials per mesh) | +8 to +12 batched draw calls (~`44` instances total, `< 350 tris` per class); negligible CPU cost, zero physics | Wrong forward axis causing sideways driving; pivot offset sinking tires into asphalt; breaking roundabout orientation or night headlight scaling |
| **Pedestrians (up to 84 active)** | `scripts/city/living_city_sim.gd` | 4 `MultiMeshInstance3D` nodes (`PedBodies`, `PedHeads`, `PedLegL`, `PedLegR`) using `BoxMesh` / `SphereMesh` | Cube torsos and cylinder/box sticks lack stylized human proportions (shoulders, coat hem, hair silhouette, boots) | **Upgrade via Blender modular low-poly pedestrian kit `.glb`** feeding the existing 4 `MultiMeshInstance3D` batches + provide animated reference `.glb` | **+0 draw calls** (same 4 `MultiMesh` batches!), ~`140 tris` per pedestrian | Leg pivot drift during stride swing; vertex color multiplication tinting unintended areas if material `vertex_color_use_as_albedo` is misconfigured |
| **Streetlamps (16)** | `scripts/city/city_world.gd` (`_spawn_streetlamp`) | 2 stacked boxes per lamp (straight pole + floating square bulb) | Rigid blocky T-less pole; lacks futuristic curved arm and luminaire housing | **Upgrade via `prop_streetlamp.glb`** (batched / shared mesh + `_lamp_mats` night scaling) | Low (~`110 tris` × 16, instanced or shared mesh, `cast_shadow = OFF`) | Forgetting to register emissive luminaire material in `_lamp_mats` would break day/night dimming |
| **Trees & Planters (16)** | `scripts/city/city_world.gd` (`_spawn_stylized_tree`) | Square box planter + box trunk + sphere canopy | Generic lollipop sphere silhouette | **Upgrade via `prop_tree_planter.glb`** (faceted hexagonal planter + sculpted multi-tier low-poly foliage) | Low (~`180 tris` × 16, `cast_shadow = OFF`) | Scale must match `1.1 m` base footprint so perimeter trees do not clip roads or plots |
| **District Props & Landmarks** | `scripts/city/city_world.gd` (`_build_district_decorations`, piers, Central Plaza) | Raw boxes for Neon Quarter benches, Midtown holo-kiosks, Apex transit shelters, Harbor containers, 4 district pylons, and Central Nexus monument | Plain rectangular boxes diminish district personality at medium zoom | **Upgrade 6 reusable props/landmarks via Blender `.glb`** (`prop_bench`, `prop_holo_kiosk`, `prop_transit_shelter`, `prop_shipping_container`, `prop_district_pylon`, `prop_nexus_monument`) | Low (~`3,500` total triangles added statically, zero shadows) | District color tinting must remain distinct across Neon Quarter (cyan), Harbor (amber), Midtown (magenta), Apex (electric blue) |
| **Ground Deck, Roads, Water, Distant Skyline, Plot Frames** | `scripts/city/city_world.gd` | Procedural `BoxMesh` island deck, roads, crosswalks, 44 distant backdrop towers, dynamic plot selection borders | Clean, crisp, lightweight, tightly coupled to interactive plot state & raycast colliders | **Retain Procedural** | `0` change | None |

---

## 4. Phase 11 Performance Baseline (Reference)

From Phase 11 (`tests/phase11_visual_runner.tscn` on Godot `4.7.2-stable`, GL Compatibility, `1600×900`, Intel Iris Xe):
- **Medium Density (12 buildings, 58 peds, 32 vehicles, 5 steam, 2 drones)**: `60.0 FPS`, `360` draw calls, `104.5 MB` static RAM.
- **High Density (12 buildings, 84 peds, 44 vehicles, 7 steam, 2 drones)**: `58.0 FPS`, `341` draw calls, `104.5 MB` static RAM.
- **24-Building Stress Scenario**: `~228.9 MB` static RAM.

Phase 12 must preserve `~55–60 FPS` at Medium density, avoid texture memory bloat, maintain zero orphan nodes, and keep procedural fallback 100% functional if any `.glb` asset is absent.
