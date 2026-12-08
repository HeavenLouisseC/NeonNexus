# NEON NEXUS — PHASE 13: ASSET PRODUCTION & INTEGRATION PLAN

## 1. Objective

Complete the **100% custom Blender building library** across all 23 Neon Nexus businesses, expand **Harbor Industrial** with bespoke port machinery and reused container stacks, and replace the 88-node procedural distant skyline with **4 district-themed, MultiMesh-batched skyline archetypes**—while preserving every Phase 12 standard, mandatory procedural fallbacks, exact economy parity, and `~60 FPS` Intel Iris Xe performance.

---

## 2. Planned Phase 13 Assets (10 New `.glb` Files -> 31 Total)

### Stage 2 — Remaining 3 Building Categories (`assets/3d/buildings/`)
1. **`bldg_warehouse.glb`** (`Bldg_Warehouse` collection, budget `<= 1,900 tris`, `5` semantic materials):
   - *Tier 1*: Compact reinforced storage facility with 3 recessed roll-up loading bays (`-Y` front), sloped dock overhang awning, safety corner bollards, and rooftop drone helipad ring (`Z ≈ 3.8 m`).
   - *Tier 2*: Expanded side cold-storage wing + secondary loading bay canopy + exterior freight conveyor housing.
   - *Tier 3*: Automated vertical high-bay robotic sorting tower (`Mat_Glass` monitoring strip + perimeter neon collar) + elevated drone deck (`Z ≈ 6.1 m`) + rotating rooftop logistics scanner (`ActivityRotor`).
   - *Tier 4*: Twin cantilevered overhead automated gantry bridges + corner plinth uplight pillars.
   - *Tier 5*: Large futuristic autonomous distribution control spire + glowing multi-ring drone beacon array.
2. **`bldg_industrial_farm.glb`** (`Bldg_IndustrialFarm` collection, budget `<= 1,900 tris`, `6` semantic materials, **zero real-time alpha transparency**):
   - *Tier 1*: Compact controlled-environment agricultural base with reinforced concrete plinth, sloped ribbed glass greenhouse conservatory, visible stepped emerald hydroponic foliage terraces (`Mat_Foliage`), nutrient tank cylinder, and front climate intake doors.
   - *Tier 2*: Expanded double-tier vertical hydroponic bay with exterior structural exoskeleton ribs and glowing green grow-light fascia strips.
   - *Tier 3*: Stacked vertical farming tower core with recessed emerald grow balconies, external vertical nutrient conduits, and rooftop louver vents.
   - *Tier 4*: Automated dual-wing aero-cultivation conservatory + climate condenser pods + grounded corner plinth uplights.
   - *Tier 5*: Sculpted faceted botanical bio-dome crown with meridian structural ribs and glowing solar-collector spire.
3. **`bldg_residential.glb`** (`Bldg_Residential` collection, budget `<= 1,900 tris`, `6` semantic materials):
   - *Tier 1*: Modern urban low-rise apartment block with recessed warm-lit residential lobby (`-Y`), timber/accent entrance canopy, cantilevered front & side balconies, and emerald balcony planter boxes (`Mat_Foliage`).
   - *Tier 2*: Staggered mid-rise residential floors with asymmetrical shifting massing (`±0.28 m`), vertical privacy fins, warm corner apartment windows, and lush mid-level pocket terrace.
   - *Tier 3*: Premium cantilevered residential tower section with wrap-around sky-balconies, green vertical accent strips, and crisp perimeter neon trim collar.
   - *Tier 4*: High-rise luxury penthouse setback with double-height warm panoramic windows, cantilevered roof garden deck, and grounded corner plinth uplights.
   - *Tier 5*: Luxury sculpted eco-penthouse pavilion with terraced greenery, cantilevered architectural shade fins, and slender beacon finial (distinct silhouette from Corporate HQ and Hotel).

### Stage 3 — Harbor & Industrial Environment Expansion (`assets/3d/environment/`)
4. **`prop_harbor_crane.glb`** (`Prop_HarborCrane`, budget `<= 700 tris`, `4` semantic materials):
   - Iconic Ship-to-Shore gantry container crane: A-frame angled steel truss legs grounded at pier deck (`Z=0`), horizontal elevated boom truss extending toward water (`+Y` in Blender / `-Z` North in Godot), side operator control cab, suspended trolley + spreader frame, and twin glowing amber aviation safety lights (`Mat_PropNeon` registered in `_lamp_mats`).
5. **`prop_container_stacker.glb`** (`Prop_ContainerStacker`, budget `<= 420 tris`, `5` semantic materials):
   - Stylized heavy harbor reach-stacker vehicle parked cleanly on the Harbor waterfront apron: heavy counterweighted industrial chassis, 4 oversized low-poly wheels, angled tinted operator cab, raised telescopic hydraulic boom + top-lift spreader head, and amber rooftop safety beacon.
6. **`prop_harbor_loading_equipment.glb`** (`Prop_HarborLoadingEquipment`, budget `<= 360 tris`, `4` semantic materials):
   - Automated harbor freight floodlight & cargo telemetry mast replacing the 2 boxy western Harbor floodlights (`x=-43.8, z=-12.5, -29.0`): braced A-frame industrial tower, elevated twin angled amber LED floodlight arrays (`Mat_PropNeon` registered in `_lamp_mats`), dock sensor box, and safety base plinth.
   - *Reuse*: Additional neat 2-high stacks of existing `prop_shipping_container.glb` placed safely on the Harbor waterfront apron (`z=-37.4`), keeping clear of roads and plots.

### Stage 4 — MultiMesh-Batched Distant Skyline (`assets/3d/districts/`)
7. **`skyline_apex_spire.glb`** (`Skyline_ApexSpire`, `<= 160 tris`, `3` materials) — Tall stepped neo-urban corporate supertall with needle spire (clustered NE behind Apex Tech Spire, `32–56 m`).
8. **`skyline_midtown_tower.glb`** (`Skyline_MidtownTower`, `<= 150 tris`, `3` materials) — Angled beveled entertainment/commercial high-rise with illuminated vertical fins (clustered SE behind Midtown Plaza, `22–38 m`).
9. **`skyline_residential_block.glb`** (`Skyline_ResidentialBlock`, `<= 140 tris`, `3` materials) — Stepped twin-slab futuristic residential block with subtle warm horizontal window bands (clustered SW behind Neon Quarter, `15–30 m`).
10. **`skyline_industrial_complex.glb`** (`Skyline_IndustrialComplex`, `<= 160 tris`, `3` materials) — Broad refinery/silo & twin-stack maritime industrial silhouette with amber aviation tips (clustered NW behind Harbor Industrial, `11–22 m`).

All 4 skyline archetypes render via **4 `MultiMeshInstance3D` nodes** (`~12` total batched draw calls instead of Phase 12's `88` individual `MeshInstance3D` boxes — saving **~76 draw calls!**), with `cast_shadow = OFF`, zero physics/colliders, and subtle O(1) Day/Night window/beacon scaling.

---

## 3. Architecture & Verification Gates

- **Single Source of Truth**: All 10 new `.glb` paths register inside existing `AssetRegistry` (`BUILDING_ASSETS`, `PROP_ASSETS`, and new `SKYLINE_ASSETS` dictionary). Zero duplicate asset loaders.
- **Mandatory Procedural Fallbacks**: Every new building, Harbor prop, and skyline archetype preserves its exact Phase 11/12 procedural fallback when missing or when `AssetRegistry.force_procedural_fallback == true`.
- **QA Expansion**: Expand `tests/qa_verifier.gd` from `15` to **`19` deterministic tests** covering all 10 building categories (all 23 businesses), Harbor props, skyline archetypes, grounding/bounds, placement ghosts, and fallback economy parity.
- **Visual QA**: Create a portable, zero-absolute-path `tests/phase13_visual_runner.gd` + `.tscn` capturing all 8 required Phase 13 1600×900 views and steady-state Low/Medium/High + 24-building stress benchmarks.
