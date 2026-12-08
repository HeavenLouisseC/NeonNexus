# NEON NEXUS — PHASE 13: ASSET & ENVIRONMENT AUDIT

## 1. Git Baseline & Branch Safety

- **Repository**: `NeonNexus` (active workspace root)
- **Verified Phase 12 Branch & Commit**: `feat/phase-12-blender-asset-pipeline` at `c0b7554` (`feat(assets): establish Blender to Godot 3D asset pipeline`), clean working tree (`0` uncommitted files).
- **Preserved Ancestors**:
  - `d69518e` (`Merge pull request #2 from HeavenLouisseC/feat/phase-11-living-city`)
  - `d54f9ba` (Phase 11 Living City)
  - `64a8e3e` (Phase 10 Commercial Polish)
  - `5a27a25` (`Merge pull request #1` — Phases 0–9)
- **Active Phase 13 Branch**: Created `feat/phase-13-city-expansion` directly from `c0b7554` without modifying `main` or `feat/phase-12-blender-asset-pipeline`.

---

## 2. Dual-MCP & Tooling Audit

### Blender MCP (`blender`)
- **Endpoint**: `127.0.0.1:9876` (connected live via `blender-mcp` PID `15520` -> Blender `PID 1568`).
- **Blender Version**: **5.2.3 LTS** (`native` addon v2.3, protocol v19, `up_to_date: true`).
- **Verified Tools**: `get_addon_status`, `get_scene_info`, `execute_blender_code`, `look`, plus native `bpy.ops.export_scene.gltf(export_format='GLB')`.
- **Master File State**: Live Blender session had the Phase 12 collections (`Studio`, `Buildings`, `Vehicles`, `Characters`, `Environment`, `Districts`) and 24 shared semantic materials loaded; note `bpy.data.filepath` still pointed to the pre-relocation path `assets/3d/neon_nexus_master_assets.blend`, so Stage 2 must explicitly save all master updates to `tools/blender/neon_nexus_master_assets.blend` (protected by `tools/blender/.gdignore`).

### Godot MCP Toolkit (`godot-mcp-toolkit`)
- **Engine Binary**: Godot `4.7.2-stable` (`GL Compatibility`, `Jolt Physics`).
- **Port Discrepancy Investigation (`6550` vs `6551`)**:
  - Running Godot 4.7.2 Editor (`PID 24676`) has its `godot_mcp_toolkit` editor plugin listening on `127.0.0.1:6551`.
  - `.mcp.json` launches `@npgamedev/godot-mcp-server@1.1.2` without a pinned port override, causing `project_get_settings` to return `CONNECT_FAILED: WebSocket error: connect ECONNREFUSED 127.0.0.1:6550`.
  - Per Section 3 MCP Safety rules (do not terminate unrelated processes, do not create duplicate servers, and do not modify `.mcp.json` unnecessarily), `.mcp.json` and `PID 24676` are left completely untouched.
- **Supported Local Workflow**: All Godot `.glb` reimports (`--headless --import`), automated regression tests, performance benchmarks, and 1600×900 visual QA captures run through the installed **Godot 4.7.2-stable CLI** (`Godot_v4.7.2-stable_win64_console.exe`).

---

## 3. Repository File Path Verification

- Confirmed actual catalog script path is `scripts/core/business_catalog.gd` (not `scripts/data/business_catalog.gd`).
- Confirmed convention documents reside at `assets/3d/materials/MATERIAL_CONVENTIONS.md` and `assets/3d/animations/ANIMATION_CONVENTIONS.md`.
- Confirmed `21` existing `.glb` files and `21` matching `.glb.import` files under `assets/3d/`.

---

## 4. Existing Asset Inventory & Gap Analysis

### A. Existing Phase 12 Assets (Preserved Untouched)
- **Buildings (`assets/3d/buildings/`, 7 GLBs)**: `bldg_retail_store`, `bldg_hospitality_bistro`, `bldg_industrial_factory`, `bldg_entertainment_venue`, `bldg_tech_hq`, `bldg_financial_bank`, `bldg_corporate_hq` — covering 20 of 23 business types via `AssetRegistry.BUILDING_ASSETS`.
- **Vehicles (`assets/3d/vehicles/`, 4 GLBs)**: `veh_cyber_sedan`, `veh_executive_suv`, `veh_metro_shuttle`, `veh_delivery_van` — MultiMesh-batched in `LivingCitySim`.
- **Characters (`assets/3d/characters/`, 2 GLBs)**: `char_pedestrian_kit` (MultiMesh runtime), `char_pedestrian_citizen` (24-frame walk reference).
- **Environment & Districts (`assets/3d/environment/` & `assets/3d/districts/`, 8 GLBs)**: `prop_streetlamp` (16 batched), `prop_tree_planter` (16 batched), `prop_bench`, `prop_shipping_container`, `prop_holo_kiosk`, `prop_transit_shelter`, `prop_district_pylon`, `prop_nexus_monument`.

### B. Remaining Procedural Assets Targeted for Phase 13

| Target System | Current Location | Current Implementation | Visual & Technical Limitations | Phase 13 Upgrade Strategy | Key Integration Constraints |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Logistics Warehouse** (`arch_style == "warehouse"`) | `building_mesh_builder.gd` L315–327 | Single `BoxMesh` hall + 3 flat door boxes + rooftop `CylinderMesh`/`TorusMesh` drone pad | Blocky warehouse silhouette; lacks reinforced buttresses, loading dock canopies, conveyor/gantry architecture, and distinct Lv1–Lv5 visual milestones | Create `assets/3d/buildings/bldg_warehouse.glb` (5 modular tiers + clear rooftop drone pad + animated radar/scanner `ActivityRotor`) | `LivingCitySim` launches drones from `(ppos.x, 2.8 + lv*1.15, ppos.z)`; rooftop drone landing zone must align cleanly without clipping |
| **Hydroponic / Industrial Farm** (`arch_style == "industrial_farm"`) | `building_mesh_builder.gd` L305–313 | Plain base box + blue glass box + neon bands + single flattened sphere dome | Generic blue block; lacks greenhouse rib framing, vertical grow towers, nutrient silos, and rooftop climate ventilation | Create `assets/3d/buildings/bldg_industrial_farm.glb` (5 modular tiers, opaque reflective `Mat_Glass` + `Mat_Foliage` vertical grow modules, zero real-time alpha transparency) | Must stay strictly inside `6.4 m` plinth; avoid transparent surfaces for GL Compatibility performance |
| **Neon Residence** (`arch_style == "residential"`) | `building_mesh_builder.gd` L451–470 | Stacked offset boxes with glowing strips & 2 floating rooftop spheres | Repetitive stacked blocks; rooftop spheres look abstract; lacks terraced modern apartment massing & balcony articulation | Create `assets/3d/buildings/bldg_residential.glb` (5 modular tiers: staggered cantilevered apartments, recessed balconies, `Mat_Foliage` eco-terraces, resident sky-garden crown) | Must read unmistakably as futuristic housing—distinct from `Corporate HQ` and `Hospitality Hotel` |
| **Harbor Cranes & Terminal Equipment** | `city_world.gd` L320–330, L352–359 | 2 piers at `x=-34, -18; z=-43.5` with raw 4-box cranes; 2 boxy western floodlight masts (`x=-43.8, z=-12.5, -29.0`); 4 `prop_shipping_container.glb` | Cranes look like T-shaped sticks; waterfront apron between Harbor plots (`z=-32.4`) and seawall (`z=-40.0`) feels sparse | Create `prop_harbor_crane.glb`, `prop_container_stacker.glb`, `prop_harbor_loading_equipment.glb` + reuse existing `prop_shipping_container.glb` in waterfront apron stacks | Zero collision/intersection with plots (`z >= -32.4`), roads (`x = -23.25 ± 1.9`), piers, or vehicles; no physics bodies; preserve procedural fallback |
| **Distant Skyline Backdrop** | `city_world.gd` L415–433 | 44 loop iterations spawning **88 individual `MeshInstance3D` boxes** (`44` uniform boxes + `44` top rings = 88 draw calls!) | Uniform random rectangles around entire horizon with no district identity or height gradation, costing 88 draw calls | Create 4 ultra-low-poly district skyline archetypes (`skyline_apex_spire.glb`, `skyline_midtown_tower.glb`, `skyline_residential_block.glb`, `skyline_industrial_complex.glb`) rendered via **4 `MultiMeshInstance3D` batches** (`~12` draw calls total!) | Strictly non-interactive visual background (`r = 74–112 m`), `cast_shadow = OFF`, subtle night emissives, saves **~76 draw calls** vs Phase 12! |
