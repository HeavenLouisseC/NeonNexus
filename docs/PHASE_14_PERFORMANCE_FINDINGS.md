# NEON NEXUS — PHASE 14: PERFORMANCE BOTTLENECK FINDINGS

Ranked strictly by measured Stage 1 impact (draw calls, frame-time stability / 1% lows, CPU overhead, and memory allocations) vs. implementation risk.

---

## Ranked Bottleneck Analysis

### Rank 1 (CRITICAL IMPACT / LOW RISK) — Unmerged Multi-Tier Custom Building Draw Calls (`~300–520` Draw Calls)
- **Evidence**: Each Phase 12/13 custom `.glb` building instantiates `Tier1_Base` through `Tier5_Upgrade` as up to **5 separate `MeshInstance3D` nodes**, each splitting `4–7` semantic material surfaces (`20–26` surfaces per Lv5 building), plus directional shadow passes on Tiers 1–3 (`~15` extra shadow draw calls/building). In the 24-building Wide view, buildings alone account for **`~550+` draw calls** (`1,042` total).
- **Root Cause**: `BuildingMeshBuilder._build_from_custom_scene()` instantiates the raw `.glb` hierarchy per building without merging static surfaces sharing identical semantic materials across visible tiers.
- **Planned Optimization**: Merge all static (non-`ActivityRotor`) visible surfaces per `(arch_style, level)` **by semantic material slot** into **one single statically cached `ArrayMesh`** (`_merged_bldg_mesh_cache["arch_style|level"]`).
  - Reduces every Lv2–Lv5 building from `15–26` draw calls down to **`5–6` draw calls** (up to **4× reduction**!) and cuts building `MeshInstance3D` nodes by ~75% while preserving 100% identical geometry, per-business material remapping, O(1) day/night emission, ghost previews, `ActivityRotor`/`HoloRotor` animations, and procedural fallbacks.

### Rank 2 (CRITICAL IMPACT / LOW RISK) — Interactive Plot Grid Duplication (`~160–220` Draw Calls & `240` Unique `BoxMesh`es)
- **Evidence**: `CityWorld._create_interactive_plots()` allocates `48` unique pad `BoxMesh`es, `48` unique pad `StandardMaterial3D`s, **`192` separate border strip `MeshInstance3D` nodes** (`4` per plot × `48` plots) with `192` unique `BoxMesh`es, and `48` alpha-blended `StandardMaterial3D` frame materials (`TRANSPARENCY_ALPHA`).
- **Root Cause**: Each plot border was assembled from 4 separate transparent `BoxMesh` children instead of a single shared perimeter `ArrayMesh` and pooled state materials.
- **Planned Optimization**:
  1. Share **one** cached `BoxMesh` across all 48 plot pads and **one** cached 4-strip merged perimeter `ArrayMesh` across all 48 plot frames (eliminating **`144` `MeshInstance3D` nodes and up to `144` transparent draw calls** immediately!).
  2. Replace `96` per-plot material instances with a compact shared palette of cached state materials (occupied, owned, available-per-district, hovered, selected, locked), preserving 100% independent hover/selection/ownership/district states.

### Rank 3 (HIGH IMPACT / LOW RISK) — 20 Hz `ProceduralSkyMaterial` & Day/Night Re-Emission Spikes (`min_fps 19.9–26.8`, `1% low 23.6–37.9 FPS`)
- **Evidence**: Even with `avg_fps = 57–59`, `DEFAULT_42M` and `STRESS_24BLD` suffered sharp frame-time spikes (`30–50 ms`, `min_fps = 19.9–24.9`).
- **Root Cause**:
  1. `EconomyManager._process()` emits `time_updated` every `0.05` game hours (`~20 times/sec` at 1x speed).
  2. Every emission invokes `CityWorld._update_day_night_lighting()`, which unconditionally mutates `ProceduralSkyMaterial` colors (`sky_top_color`, `sky_horizon_color`, `ground_horizon_color`) — forcing Godot's GL Compatibility sky shader/cubemap update ~20×/sec even during steady midday!
  3. Every building also ran `_process()` unconditionally even when it had neither `_holo_rotor` nor `_activity_rotor`.
- **Planned Optimization**:
  1. Throttle `CityWorld._update_day_night_lighting()` sky/material updates to meaningful hour deltas (`>= 0.16 h` unless forced by settings/load/demo) and gate `BuildingMeshBuilder.set_night_factor()` when `night_factor` delta `< 0.005`.
  2. Call `set_process(_holo_rotor != null or _activity_rotor != null)` in `BuildingInstance.rebuild_visuals()` to eliminate idle GDScript `_process` calls on non-animated buildings.

### Rank 4 (MEDIUM-HIGH IMPACT / LOW RISK) — Unbatched Static Road Markings, Crosswalks & Repeated Harbor/District Props (`~80` Draw Calls)
- **Evidence**: `CityWorld._build_city_environment()` spawns **34 individual lane center strip `MeshInstance3D`s**, **16 individual crosswalk zebra strips**, **4 seawall strips**, **7 individual `prop_shipping_container` `MeshInstance3D`s** (calling `src.duplicate()` on each!), **4 individual `prop_district_pylon`s**, and **2 each** of `harbor_crane`, `container_stacker`, `harbor_loading_equipment`, `bench`, `holo_kiosk`, and `transit_shelter`.
- **Planned Optimization**:
  - Batch the 17 cyan lane strips, 17 magenta lane strips, 16 crosswalk strips, 4 seawall strips, and repeated identical Harbor/district props (containers, cranes, stackers, floodlight towers, benches, kiosks, shelters) into `MultiMeshInstance3D` batches (reusing cached prepared meshes instead of duplicating meshes per instance!).
  - Eliminates **`~65–80` draw calls** and **`~70` scene nodes** with **zero visual change** and full procedural fallback preserved.

### Rank 5 (MEDIUM IMPACT / LOW RISK) — Unscaled Density Presets & Missing Visibility Ranges / Lightweight LOD
- **Evidence**: In Stage 1 Baseline, `Low`, `Medium`, and `High` presets produced virtually identical draw calls (`757 / 757 / 757` at Default, `672 / 668 / 672` at District) and identical shadow/post-processing cost, while `Label3D` badges and small decorative rotors rendered at all camera distances.
- **Planned Optimization**:
  1. Give **Low / Medium / High** density presets real, meaningful rendering & simulation scaling:
     - **Low**: `0.52x` Living City population, `SunLight` shadows tightened to `78 m`, `WorldEnvironment` bloom/glow off, `LivingCitySim` updates pedestrians on alternating frames (`30 Hz` with `2*dt` stride parity — zero speed change, 50% less pedestrian CPU matrix math!).
     - **Medium (Default)**: `1.0x` Living City, `115 m` shadows, subtle ACES glow on, full `60 Hz` motion.
     - **High**: `1.45x` Living City, full `135 m` shadows, full glow & maximum ambient VFX.
  2. Apply clean, pop-free `visibility_range_end` LOD cutoffs on non-critical fine details (`LevelBadge` fades beyond `74 m` while critical `StatusBadge` alerts stay visible to `96 m`; `PlotTag` price labels fade beyond `82 m`; `ActivityRotor` / small sidewalk props fade beyond `85–95 m`) — zero popping at District (`34 m`) or Default (`42 m`) gameplay zoom!

### Rank 6 (LOW-MEDIUM IMPACT / LOW RISK) — Mesh & Material Duplication in `CityWorld` & `AssetRegistry`
- **Evidence**: `_prepare_prop_mesh()` in `CityWorld` called `src.duplicate()` per spawned prop instance instead of caching by `(prop_id, override_key)`. Also `BuildingInstance._spawn_ring_burst()` allocated a fresh `TorusMesh` and `StandardMaterial3D` per burst.
- **Planned Optimization**: Cache prepared prop meshes in `CityWorld._prepared_prop_cache` and reuse `BuildingMeshBuilder._torus_cache` for VFX ring bursts.
- **Economy Simulation Audit**: `EconomyManager._process()` already throttles to discrete hourly ticks (`1 Hz` at 1x speed) and `recalculate_snapshot()` is lightweight and strictly deterministic — **no changes needed** (preserving 100% bit-for-bit revenue/profit determinism!).
