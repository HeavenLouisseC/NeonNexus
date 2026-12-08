# NEON NEXUS — PHASE 12: 3D ASSET CATALOG

All 21 runtime `.glb` models were authored in **Blender 5.2.3 LTS** via Blender MCP (`127.0.0.1:9876`, native addon v2.3) using the **Futuristic Low-Poly Neo-Urbanism** style guide and imported cleanly into **Godot 4.7.2-stable** (`gl_compatibility`).

- **Master Blender Source File**: `tools/blender/neon_nexus_master_assets.blend` (`305.2 KB`, protected by `tools/blender/.gdignore` and excluded from game exports in `export_presets.cfg`)
- **Texture Dependencies**: **None (`0` bitmap textures)** — all assets use lightweight procedural PBR semantic material slots remapped in O(1) at runtime to `BuildingMeshBuilder` / `LivingCitySim` / `CityWorld` cached `StandardMaterial3D` libraries.
- **Coordinate Standard**: Metric `1.0`, grounded flush at `Y = 0.0`, front facing Godot `+Z` (authored facing Blender `-Y` with `export_yup=True`).

---

## Priority A — Signature Buildings (7 Assets, 5 Modular Tiers Each)

| Asset Name | Category | Blender Source | Exported File | Triangles (All 5 Tiers) | Material Slots | Textures | Godot Integration Reference | Procedural Fallback | Integration Status |
| :--- | :--- | :--- | :--- | :---: | :---: | :---: | :--- | :---: | :--- |
| **Retail Store** (`Bldg_Retail`) | Buildings (Retail / Mall) | `tools/blender/neon_nexus_master_assets.blend` | `assets/3d/buildings/bldg_retail_store.glb` (`144.9 KB`) | `1,840` | `6` | None | `AssetRegistry.BUILDING_ASSETS["retail", "retail_mall"]` -> `BuildingMeshBuilder` | Yes (`_build_retail`) | **Integrated & Verified (Lv1–Lv5 + Ghost)** |
| **Hospitality Bistro** (`Bldg_Hospitality`) | Buildings (Food / Hotel) | `tools/blender/neon_nexus_master_assets.blend` | `assets/3d/buildings/bldg_hospitality_bistro.glb` (`126.8 KB`) | `1,628` | `6` | None | `AssetRegistry.BUILDING_ASSETS["food", "hotel"]` -> `BuildingMeshBuilder` | Yes (`_build_hospitality`) | **Integrated & Verified (Lv1–Lv5)** |
| **Industrial Factory** (`Bldg_Industrial`) | Buildings (Industrial) | `tools/blender/neon_nexus_master_assets.blend` | `assets/3d/buildings/bldg_industrial_factory.glb` (`119.5 KB`) | `1,628` | `5` | None | `AssetRegistry.BUILDING_ASSETS["industrial"]` -> `BuildingMeshBuilder` + `ActivityRotor` | Yes (`_build_industrial`) | **Integrated & Verified (Lv1–Lv5 + Rotor)** |
| **Entertainment Venue** (`Bldg_Entertainment`) | Buildings (Entertainment) | `tools/blender/neon_nexus_master_assets.blend` | `assets/3d/buildings/bldg_entertainment_venue.glb` (`176.3 KB`) | `2,476` | `5` | None | `AssetRegistry.BUILDING_ASSETS["entertainment", "entertainment_dome"]` -> `BuildingMeshBuilder` | Yes (`_build_entertainment`) | **Integrated & Verified (Lv1–Lv5 + Rotor)** |
| **Technology HQ** (`Bldg_Tech`) | Buildings (Technology) | `tools/blender/neon_nexus_master_assets.blend` | `assets/3d/buildings/bldg_tech_hq.glb` (`149.2 KB`) | `1,948` | `5` | None | `AssetRegistry.BUILDING_ASSETS["tech", "tech_tower", "tech_hq"]` -> `BuildingMeshBuilder` | Yes (`_build_tech`) | **Integrated & Verified (Lv1–Lv5 + Rotor)** |
| **Financial Institution** (`Bldg_Financial`) | Buildings (Financial) | `tools/blender/neon_nexus_master_assets.blend` | `assets/3d/buildings/bldg_financial_bank.glb` (`116.4 KB`) | `1,464` | `6` | None | `AssetRegistry.BUILDING_ASSETS["financial"]` -> `BuildingMeshBuilder` | Yes (`_build_financial`) | **Integrated & Verified (Lv1–Lv5)** |
| **Corporate HQ** (`Bldg_CorporateHQ`) | Buildings (Flagship Landmark) | `tools/blender/neon_nexus_master_assets.blend` | `assets/3d/buildings/bldg_corporate_hq.glb` (`126.8 KB`) | `1,608` | `6` | None | `AssetRegistry.BUILDING_ASSETS["corporate_hq"]` -> `BuildingMeshBuilder` | Yes (`_build_financial`) | **Integrated & Verified (Lv1–Lv5)** |

*(Intentionally retained as procedural per audit: `warehouse`, `industrial_farm`, and `residential`.)*

---

## Priority B — City Vehicles (4 Assets, MultiMesh Batched)

| Asset Name | Category | Blender Source | Exported File | Triangles | Material Slots | Textures | Godot Integration Reference | Procedural Fallback | Integration Status |
| :--- | :--- | :--- | :--- | :---: | :---: | :---: | :--- | :---: | :--- |
| **Cyber Sedan** (`Veh_CyberSedan`) | Vehicles (Class 0) | `tools/blender/neon_nexus_master_assets.blend` | `assets/3d/vehicles/veh_cyber_sedan.glb` (`28.1 KB`) | `336` | `5` | None | `AssetRegistry.VEHICLE_ASSETS[0]` -> `LivingCitySim` (`VehSedanMM`) | Yes (4-box MultiMesh) | **Integrated & Verified** |
| **Executive SUV** (`Veh_ExecutiveSUV`) | Vehicles (Class 1) | `tools/blender/neon_nexus_master_assets.blend` | `assets/3d/vehicles/veh_executive_suv.glb` (`28.9 KB`) | `348` | `5` | None | `AssetRegistry.VEHICLE_ASSETS[1]` -> `LivingCitySim` (`VehSuvMM`) | Yes (4-box MultiMesh) | **Integrated & Verified** |
| **Metro Transit Shuttle** (`Veh_MetroShuttle`) | Vehicles (Class 2) | `tools/blender/neon_nexus_master_assets.blend` | `assets/3d/vehicles/veh_metro_shuttle.glb` (`33.2 KB`) | `404` | `5` | None | `AssetRegistry.VEHICLE_ASSETS[2]` -> `LivingCitySim` (`VehShuttleMM`) | Yes (4-box MultiMesh) | **Integrated & Verified** |
| **Industrial Delivery Van** (`Veh_DeliveryVan`) | Vehicles (Class 3) | `tools/blender/neon_nexus_master_assets.blend` | `assets/3d/vehicles/veh_delivery_van.glb` (`30.5 KB`) | `372` | `5` | None | `AssetRegistry.VEHICLE_ASSETS[3]` -> `LivingCitySim` (`VehVanMM`) | Yes (4-box MultiMesh) | **Integrated & Verified** |

---

## Priority C — Stylized Pedestrians (2 Assets)

| Asset Name | Category | Blender Source | Exported File | Triangles | Material Slots | Textures | Godot Integration Reference | Procedural Fallback | Integration Status |
| :--- | :--- | :--- | :--- | :---: | :---: | :---: | :--- | :---: | :--- |
| **Pedestrian Modular Kit** (`Char_PedKit`) | Characters (MultiMesh Parts) | `tools/blender/neon_nexus_master_assets.blend` | `assets/3d/characters/char_pedestrian_kit.glb` (`43.4 KB`) | `516` | `3` | None | `AssetRegistry.PEDESTRIAN_KIT_PATH` -> `LivingCitySim` (`PedBodies`, `PedHeads`, `PedLegL`, `PedLegR`) | Yes (box/sphere MultiMesh) | **Integrated & Verified (+0 draw calls)** |
| **Animated Citizen Reference** (`Char_CitizenAnim`) | Characters (WalkCycle Anim) | `tools/blender/neon_nexus_master_assets.blend` | `assets/3d/characters/char_pedestrian_citizen.glb` (`46.4 KB`) | `516` | `3` | None | Imported `.glb` animation-ready reference (`24f` WalkCycle) | N/A (reference asset) | **Imported & Verified (Reference)** |

---

## Priority D — Environment Props & District Landmarks (8 Assets)

| Asset Name | Category | Blender Source | Exported File | Triangles | Material Slots | Textures | Godot Integration Reference | Procedural Fallback | Integration Status |
| :--- | :--- | :--- | :--- | :---: | :---: | :---: | :--- | :---: | :--- |
| **Neo-Urban Streetlamp** (`Prop_Streetlamp`) | Environment (16 instances) | `tools/blender/neon_nexus_master_assets.blend` | `assets/3d/environment/prop_streetlamp.glb` (`14.8 KB`) | `156` | `4` | None | `AssetRegistry.PROP_ASSETS["streetlamp"]` -> `CityWorld` (`StreetlampsCyanMM`, `StreetlampsMagentaMM`) | Yes (`_spawn_streetlamp`) | **Integrated & Verified (Batched MultiMesh)** |
| **Hexagonal Tree Planter** (`Prop_TreePlanter`) | Environment (16 instances) | `tools/blender/neon_nexus_master_assets.blend` | `assets/3d/environment/prop_tree_planter.glb` (`19.1 KB`) | `188` | `5` | None | `AssetRegistry.PROP_ASSETS["tree_planter"]` -> `CityWorld` (`TreePlantersMM`) | Yes (`_spawn_stylized_tree`) | **Integrated & Verified (Batched MultiMesh)** |
| **Urban Neon Bench** (`Prop_Bench`) | Environment (Neon Quarter) | `tools/blender/neon_nexus_master_assets.blend` | `assets/3d/environment/prop_bench.glb` (`18.0 KB`) | `188` | `4` | None | `AssetRegistry.PROP_ASSETS["bench"]` -> `CityWorld._build_district_decorations` | Yes (procedural box bench) | **Integrated & Verified** |
| **Corrugated Shipping Container** (`Prop_ShippingContainer`) | Environment (Harbor Industrial) | `tools/blender/neon_nexus_master_assets.blend` | `assets/3d/environment/prop_shipping_container.glb` (`13.6 KB`) | `164` | `2` | None | `AssetRegistry.PROP_ASSETS["shipping_container"]` -> `CityWorld._build_city_environment` | Yes (procedural pier boxes) | **Integrated & Verified** |
| **Holo-Billboard Kiosk** (`Prop_HoloKiosk`) | Environment (Midtown Plaza) | `tools/blender/neon_nexus_master_assets.blend` | `assets/3d/environment/prop_holo_kiosk.glb` (`15.4 KB`) | `156` | `4` | None | `AssetRegistry.PROP_ASSETS["holo_kiosk"]` -> `CityWorld._build_district_decorations` | Yes (procedural kiosk boxes) | **Integrated & Verified** |
| **Smart Transit Shelter** (`Prop_TransitShelter`) | Environment (Apex Tech Spire) | `tools/blender/neon_nexus_master_assets.blend` | `assets/3d/environment/prop_transit_shelter.glb` (`20.2 KB`) | `212` | `5` | None | `AssetRegistry.PROP_ASSETS["transit_shelter"]` -> `CityWorld._build_district_decorations` | Yes (procedural shelter boxes) | **Integrated & Verified** |
| **District Gateway Pylon** (`Prop_DistrictPylon`) | Districts (All 4 Corners) | `tools/blender/neon_nexus_master_assets.blend` | `assets/3d/districts/prop_district_pylon.glb` (`15.0 KB`) | `160` | `3` | None | `AssetRegistry.PROP_ASSETS["district_pylon"]` -> `CityWorld._spawn_district_pylon` | Yes (procedural pylon) | **Integrated & Verified (4 District Colors)** |
| **Central Nexus Monument** (`Prop_NexusMonument`) | Districts (Central Plaza) | `tools/blender/neon_nexus_master_assets.blend` | `assets/3d/districts/prop_nexus_monument.glb` (`40.2 KB`) | `588` | `4` | None | `AssetRegistry.PROP_ASSETS["nexus_monument"]` -> `CityWorld` (`NexusPedestal` + rotating `NexusCrystal`) | Yes (procedural pedestal/box) | **Integrated & Verified (Animated Crystal)** |

---

## Aggregate Statistics
- **Total Exported `.glb` Assets**: `21` (`20` runtime-integrated + `1` animation-ready reference character)
- **Total Binary Asset Footprint**: `~1.23 MB` across all 21 `.glb` files (`0` bitmap textures)
- **Total Unique Geometry Authored**: `16,896` triangles across the full catalog (`1,464–2,476` tris per 5-tier building; `336–404` tris per vehicle; `516` tris per pedestrian kit; `156–588` tris per environment prop)
- **Runtime Scene Triangle Load (16-building full city, High Density)**: `~51,244–53,924` primitives at **`60.0 FPS`** (`102.5 MB` static RAM on Intel Iris Xe).
