# NEON NEXUS — PHASE 13: 3D ASSET CATALOG

Phase 13 adds **10 new custom Blender `.glb` assets** (bringing the total repository catalog from `21` to **`31` `.glb` assets**, `30` runtime-integrated + `1` animated character reference), completing 100% custom Blender coverage across all **10 architectural categories (all 23 businesses)**, expanding **Harbor Industrial** machinery, and replacing the 88-node procedural skyline with **4 MultiMesh-batched district skyline archetypes**.

- **Master Blender Source File**: `tools/blender/neon_nexus_master_assets.blend` (`408.9 KB`, protected by `tools/blender/.gdignore`, excluded in `export_presets.cfg`)
- **Texture Dependencies**: **None (`0` bitmap textures)** — all assets adhere strictly to Phase 12 semantic PBR material conventions (`assets/3d/materials/MATERIAL_CONVENTIONS.md`).
- **Coordinate Standard**: Metric `1.0`, grounded flush at `Y = 0.0`, front facing Godot `+Z` (modeled facing Blender `-Y` with `export_yup=True`).

---

## Stage 2 — Remaining 3 Building Categories (Completing 10 / 10 Categories, 23 / 23 Businesses)

| Asset Name | Blender Collection | Exported File | Triangles (All 5 Tiers) | Materials | Dimensions (W × D × H m) | Upgrade Tier Structure | Godot Integration | Procedural Fallback | Visual QA Reference |
| :--- | :--- | :--- | :---: | :---: | :---: | :--- | :--- | :---: | :--- |
| **Logistics Warehouse** | `Bldg_Warehouse` | `assets/3d/buildings/bldg_warehouse.glb` (`189.6 KB`) | `2,548` | `5` (`Mat_Base`, `Mat_Accent`, `Mat_Dark`, `Mat_Glass`, `Mat_Neon`) | `6.30 × 6.30 × 12.69` | `Tier1_Base` (3 bays + dock awning) + `RoofOnly_Lv1` (Lv1 drone pad) -> `Tier2_Upgrade` (mezzanine + side conveyor + raised pad) -> `Tier3_Upgrade` + `Tier3_ActivityRotor` (robotic sorting tower + spinning scanner) -> `Tier4_Upgrade` (tall twin overhead gantry arches + corner uplights) -> `Tier5_Upgrade` (catwalk deck + logistics command spire) | `AssetRegistry.BUILDING_ASSETS["warehouse"]` -> `BuildingMeshBuilder` + `BuildingInstance` | Yes (`_build_industrial` warehouse branch) | `phase13_1_warehouse_tiers.png`, `phase13_5_full_harbor_district.png` |
| **Industrial / Hydroponic Farm** | `Bldg_IndustrialFarm` | `assets/3d/buildings/bldg_industrial_farm.glb` (`191.0 KB`) | `2,576` | `6` (`Mat_Base`, `Mat_Accent`, `Mat_Dark`, `Mat_Glass`, `Mat_Foliage`, `Mat_Neon`) | `6.30 × 6.30 × 12.22` | `Tier1_Base` (ribbed glass greenhouse, foliage planters, nutrient tank) + `RoofOnly_Lv1` (ridge skylight + fans) -> `Tier2_Upgrade` (double-tier foliage trays) -> `Tier3_Upgrade` (vertical tower + conduits) -> `Tier4_Upgrade` (aero-cultivation wings + corner uplights) -> `Tier5_Upgrade` (faceted botanical bio-dome + solar spire). Zero real-time alpha transparency. | `AssetRegistry.BUILDING_ASSETS["industrial_farm"]` -> `BuildingMeshBuilder` | Yes (`_build_industrial` farm branch) | `phase13_2_industrial_farm_tiers.png`, `phase13_5_full_harbor_district.png` |
| **Residential Building** | `Bldg_Residential` | `assets/3d/buildings/bldg_residential.glb` (`145.1 KB`) | `1,736` | `7` (`Mat_Base`, `Mat_Accent`, `Mat_Dark`, `Mat_Glass`, `Mat_WarmWindow`, `Mat_Foliage`, `Mat_Neon`) | `6.30 × 6.30 × 14.07` | `Tier1_Base` (low-rise lobby + balconies + pocket gardens) + `RoofOnly_Lv1` (resident terrace) -> `Tier2_Upgrade` (`+0.24 m` staggered mid-rise) -> `Tier3_Upgrade` (`-0.20 m` counter-staggered eco-tower + stair glass) -> `Tier4_Upgrade` (terraced sky-residence + corner uplights) -> `Tier5_Upgrade` (eco-penthouse pavilion + rooftop gardens) | `AssetRegistry.BUILDING_ASSETS["residential"]` -> `BuildingMeshBuilder` | Yes (`_build_residential`) | `phase13_3_residential_tiers.png`, `phase13_7_full_city_day.png`, `phase13_8_full_city_night.png` |

---

## Stage 3 — Harbor & Industrial Environment Expansion (3 New Props + Container Reuse)

| Asset Name | Blender Collection | Exported File | Triangles | Materials | Dimensions (W × D × H m) | Godot Integration | Procedural Fallback | Visual QA Reference |
| :--- | :--- | :--- | :---: | :---: | :---: | :--- | :---: | :--- |
| **Harbor Gantry Crane** | `Prop_HarborCrane` | `assets/3d/environment/prop_harbor_crane.glb` (`80.2 KB`) | `1,036` | `5` (`Mat_PropBase`, `Mat_PropAccent`, `Mat_PropDark`, `Mat_PropGlass`, `Mat_PropNeon`) | `2.82 × 7.67 × 8.56` | `AssetRegistry.PROP_ASSETS["harbor_crane"]` -> `CityWorld._build_city_environment` (2 pier instances, boom over Neon Bay, beacons in `_lamp_mats`) | Yes (4-box procedural pier crane) | `phase13_4_harbor_crane_terminal.png`, `phase13_5_full_harbor_district.png` |
| **Container Reach-Stacker** | `Prop_ContainerStacker` | `assets/3d/environment/prop_container_stacker.glb` (`34.8 KB`) | `444` | `5` (`Mat_PropBase`, `Mat_PropAccent`, `Mat_PropDark`, `Mat_PropGlass`, `Mat_PropNeon`) | `1.56 × 3.11 × 2.48` | `AssetRegistry.PROP_ASSETS["container_stacker"]` -> `CityWorld._build_city_environment` (2 apron instances parallel to Harbor seawall) | Yes (graceful no-op skip if absent) | `phase13_4_harbor_crane_terminal.png`, `phase13_5_full_harbor_district.png` |
| **Harbor Floodlight & Scanner Tower** | `Prop_HarborLoadingEquipment` | `assets/3d/environment/prop_harbor_loading_equipment.glb` (`24.6 KB`) | `280` | `4` (`Mat_PropBase`, `Mat_PropAccent`, `Mat_PropDark`, `Mat_PropNeon`) | `1.35 × 1.35 × 4.86` | `AssetRegistry.PROP_ASSETS["harbor_loading_equipment"]` -> `CityWorld._build_district_decorations` (2 western Harbor apron towers, LEDs in `_lamp_mats`) | Yes (2-box procedural floodlight mast) | `phase13_5_full_harbor_district.png`, `phase13_8_full_city_night.png` |

*(Reused existing `assets/3d/environment/prop_shipping_container.glb` with color/rotation variation for 3 additional northern Harbor waterfront apron container placements.)*

---

## Stage 4 — MultiMesh-Batched Distant Skyline Silhouettes (4 Non-Interactive Archetypes)

| Asset Name | Blender Collection | Exported File | Triangles | Materials | Unit Dimensions (W × D × H m) | Godot Integration | Procedural Fallback | Visual QA Reference |
| :--- | :--- | :--- | :---: | :---: | :---: | :--- | :---: | :--- |
| **Apex Corporate Spire** | `Skyline_ApexSpire` | `assets/3d/districts/skyline_apex_spire.glb` (`12.3 KB`) | `140` | `3` (`Mat_PropDark`, `Mat_PropGlass`, `Mat_PropNeon`) | `1.04 × 1.04 × 3.88` | `AssetRegistry.SKYLINE_ASSETS["apex_spire"]` -> `CityWorld._build_distant_skyline` (`SkylineApexMM`, 14 instances NE) | Yes (88-box procedural skyline) | `phase13_6_apex_skyline.png` |
| **Midtown Commercial Tower** | `Skyline_MidtownTower` | `assets/3d/districts/skyline_midtown_tower.glb` (`11.2 KB`) | `120` | `3` (`Mat_PropDark`, `Mat_PropGlass`, `Mat_PropNeon`) | `1.13 × 1.06 × 2.94` | `AssetRegistry.SKYLINE_ASSETS["midtown_tower"]` -> `CityWorld._build_distant_skyline` (`SkylineMidtownMM`, 12 instances SE) | Yes (88-box procedural skyline) | `phase13_6_apex_skyline.png`, `phase13_8_full_city_night.png` |
| **Metropolitan Residential Block** | `Skyline_ResidentialBlock` | `assets/3d/districts/skyline_residential_block.glb` (`12.3 KB`) | `132` | `3` (`Mat_PropDark`, `Mat_PropGlass`, `Mat_PropNeon`) | `1.34 × 0.96 × 2.19` | `AssetRegistry.SKYLINE_ASSETS["residential_block"]` -> `CityWorld._build_distant_skyline` (`SkylineResidentialMM`, 12 instances SW) | Yes (88-box procedural skyline) | `phase13_7_full_city_day.png`, `phase13_8_full_city_night.png` |
| **Maritime Industrial Complex** | `Skyline_IndustrialComplex` | `assets/3d/districts/skyline_industrial_complex.glb` (`13.2 KB`) | `156` | `3` (`Mat_PropDark`, `Mat_PropGlass`, `Mat_PropNeon`) | `1.76 × 0.98 × 1.92` | `AssetRegistry.SKYLINE_ASSETS["industrial_complex"]` -> `CityWorld._build_distant_skyline` (`SkylineIndustrialMM`, 10 instances NW) | Yes (88-box procedural skyline) | `phase13_4_harbor_crane_terminal.png`, `phase13_6_apex_skyline.png` |

---

## Aggregate Phase 13 Statistics
- **New `.glb` Assets Added in Phase 13**: `10` (`9,168` new unique triangles, `~714.3 KB` total binary footprint, `0` bitmap textures).
- **Cumulative Repository Total (Phases 12 + 13)**: **`31` `.glb` assets** (`30` runtime-integrated + `1` animated character reference), `26,064` total unique authored triangles, `~1.95 MB` combined `.glb` footprint, `0` bitmap texture dependencies.
