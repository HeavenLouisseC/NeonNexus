# NEON NEXUS — PHASE 12: 3D ASSET PRODUCTION & INTEGRATION PLAN

## 1. Art Direction: Futuristic Low-Poly Neo-Urbanism

- **Visual Language**: Clean chamfered/faceted geometric silhouettes, cantilevered canopies, articulated structural fins, warm backlit interior glass contrasting with cool dark slate exteriors, and disciplined neon trim strips.
- **Readability First**: Proportions tuned specifically for `CityCamera` (`FOV 38°`, `-42°` elevation, `18–82 m` distance). Bold primary silhouettes and roof landmarks take priority over micro-detail.
- **Material Budget**: Zero unnecessary bitmap textures. Shared low-poly PBR materials mapped at runtime to `BuildingMeshBuilder`'s O(1) material cache and Day/Dusk/Night illumination system.
- **Polycount Budgets (Triangles)**:
  - Signature Buildings (full Lv1–Lv5 combined): `400 – 1,200 tris`
  - Vehicles (per class): `160 – 360 tris`
  - Pedestrian Modular Kit (per character): `120 – 220 tris`
  - Environment Props & Landmarks: `60 – 450 tris`

---

## 2. Directory & Naming Architecture

```text
assets/3d/
├── buildings/
│   ├── bldg_retail_store.glb
│   ├── bldg_hospitality_bistro.glb
│   ├── bldg_industrial_factory.glb
│   ├── bldg_entertainment_venue.glb
│   ├── bldg_tech_hq.glb
│   ├── bldg_financial_bank.glb
│   └── bldg_corporate_hq.glb
├── vehicles/
│   ├── veh_cyber_sedan.glb
│   ├── veh_executive_suv.glb
│   ├── veh_metro_shuttle.glb
│   └── veh_delivery_van.glb
├── characters/
│   ├── char_pedestrian_kit.glb        (MultiMesh-ready modular parts: Ped_Torso, Ped_Head, Ped_LegL, Ped_LegR)
│   └── char_pedestrian_citizen.glb    (Animated rigged reference character with looping walk cycle)
├── environment/
│   ├── prop_streetlamp.glb
│   ├── prop_tree_planter.glb
│   ├── prop_bench.glb
│   ├── prop_shipping_container.glb
│   ├── prop_holo_kiosk.glb
│   └── prop_transit_shelter.glb
├── districts/
│   ├── prop_district_pylon.glb
│   └── prop_nexus_monument.glb
├── materials/                         (Shared semantic material convention reference)
└── animations/                        (Documented walk-cycle & rotor conventions)
```

---

## 3. Blender Pipeline Standards

1. **Collections**: One dedicated Blender Collection per asset family (`Buildings`, `Vehicles`, `Characters`, `Environment`, `Districts`) with per-asset sub-collections (`Bldg_Retail`, etc.) so exports select exact hierarchies cleanly.
2. **Coordinate & Orientation Standard**:
   - Metric units (`1.0 m`), Z-up in Blender, **front facing `-Y`** (exports cleanly to Godot `+Z` via `export_yup=True`).
   - All transforms applied (`Location = (0,0,0)`, `Rotation = (0,0,0)`, `Scale = (1,1,1)`), bottom resting strictly on `Z = 0.0`.
   - Smart UV projection applied to meshes cleanly for engine compatibility.
3. **Semantic Material Naming Contract**:
   - Buildings: `Mat_Base`, `Mat_Accent`, `Mat_Dark`, `Mat_Trim`, `Mat_Glass`, `Mat_WarmWindow`, `Mat_Neon`, `Mat_Plinth`, `Mat_Foliage`
   - Vehicles: `Mat_VehBody`, `Mat_VehCabin`, `Mat_VehDark`, `Mat_VehHeadlight`, `Mat_VehTaillight`
   - Pedestrians: `Mat_PedOutfit`, `Mat_PedSkin`, `Mat_PedLegs`
   - Props: `Mat_PropBase`, `Mat_PropAccent`, `Mat_PropDark`, `Mat_PropGlass`, `Mat_PropNeon`, `Mat_PropFoliage`, `Mat_PropTrunk`
4. **Building 5-Tier Modular Hierarchy Contract**:
   - `Tier1_Base` — Always visible (`level >= 1`)
   - `Tier2_Upgrade` — Visible when `level >= 2`
   - `Tier3_Upgrade` — Visible when `level >= 3`
   - `Tier4_Upgrade` — Visible when `level >= 4`
   - `Tier5_Upgrade` — Visible when `level >= 5` (plus procedural `HoloRotor` crown placed cleanly above computed roof height)
   - `ActivityRotor` — Optional animated mechanical/holo sub-node rotated automatically by `BuildingInstance._process`
5. **Export Settings (`bpy.ops.export_scene.gltf`)**:
   - `export_format='GLB'`, `use_selection=True`, `export_apply=True`, `export_yup=True`, `export_materials='EXPORT'`, `export_animations=True` (for animated assets), `export_lights=False`, `export_cameras=False`.

---

## 4. Godot Integration & Mandatory Procedural Fallback Architecture

Create a centralized, fault-tolerant `AssetRegistry` (`scripts/core/asset_registry.gd`, `class_name AssetRegistry`):
- Resolves asset paths by logical ID (building style, vehicle class, pedestrian part, environment prop).
- Checks `ResourceLoader.exists(path)` and safely loads + caches `PackedScene` or extracted `Mesh` resources.
- Exposes `AssetRegistry.force_procedural_fallback: bool` (default `false`) to allow deterministic QA verification of missing-asset fallbacks without deleting files.
- Logs a single concise warning per missing/invalid asset (`push_warning`) and cleanly returns `null` so `BuildingMeshBuilder`, `LivingCitySim`, and `CityWorld` fall back to Phase 11 procedural geometry with zero errors or crashes.
- Keeps strict separation: `.glb` scenes contain **visual geometry only** — zero business logic, zero collision bodies (existing `PlotCollider` handles picking), zero traffic/pedestrian scripts.

---

## 5. Staged Execution Schedule

| Stage | Milestone | Gate / Verification |
| :---: | :--- | :--- |
| **1** | Git safety, MCP discovery, Asset Audit & Plan | Branch created, `PHASE_12_ASSET_AUDIT.md` & `PHASE_12_ASSET_PLAN.md` complete |
| **2** | Blender scene standards, material library & export helper script | Verified collection setup, semantic materials, and clean `.glb` export |
| **3** | Build & integrate 1st signature building (`bldg_retail_store.glb`) + `AssetRegistry` | Godot import + visual render inspection of Lv1–Lv5 + ghost preview |
| **4** | Verify fallback, performance, visual quality & regression on Stage 3 | Missing-asset fallback test + QA 12/12 PASS before expanding library |
| **5** | Build & integrate remaining 6 signature buildings | Blender `look` checks + Godot renders across all 7 building categories |
| **6** | Build & integrate 4 vehicle classes into `LivingCitySim` MultiMesh | Verify orientation, roundabout curves, headlights, & fallback |
| **7** | Build & integrate stylized pedestrians (`char_pedestrian_kit.glb` + animated citizen) | Verify stride animation, color variety, zero extra draw calls, & fallback |
| **8** | Build & integrate 8 environment & district props into `CityWorld` | Verify all 4 district personalities, Central Plaza monument, & day/night lamps |
| **9** | Full-city integration, benchmarks (Low/Med/High), visual QA captures & expanded regression tests | All QA tests PASS (including fallback & asset integrity tests); screenshots reviewed |
| **10** | Asset catalog, ROADMAP/DEVLOG/README updates, clean diff & commit on feature branch | `PHASE_12_ASSET_CATALOG.md`, commit `feat(assets): establish Blender to Godot 3D asset pipeline` (not merged to `main`) |
