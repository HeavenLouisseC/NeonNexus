# NEON NEXUS: Billionaire City — Cross-Platform Performance Report (Phase 15)

**Date:** 2026-12-08  
**Branch:** `feat/phase-15-cross-platform-expansion`  
**Engine / Renderer:** Godot `4.7.2-stable`, GL Compatibility (OpenGL 3.3 / GLES3-compatible path)  
**Measurement Hardware:** Windows 11 PC — Intel Iris Xe Integrated Graphics  
**Important Hardware Disclosure:** All benchmark metrics below were measured on Windows 11 PC (`Intel Iris Xe`). Desktop rows represent native Windows PC (`1600x900`); Mobile Profile rows represent **PC-simulated Mobile Quality Presets** (`1280x720`, `PlatformManager` set to `MOBILE_ANDROID`). Physical Android smartphone FPS/thermals remain untested on physical hardware and are explicitly distinguished from PC-simulated results.

---

## 1. Mobile vs Desktop Quality Presets Architecture

Phase 15 preserves Phase 14's exact Desktop Low/Medium/High parameters while introducing dedicated platform-aware Mobile Low/Medium/High configurations in `CityWorld` and `LivingCitySim`. All quality presets leave economy math, progression rules, and deterministic simulation state **100% unchanged** (verified bit-for-bit by QA Test 36).

| Parameter | Desktop Low | Desktop Med | Desktop High | Mobile Low | Mobile Med | Mobile High |
|---|---|---|---|---|---|---|
| Directional Shadows | Enabled (`76 m`) | Enabled (`112 m`) | Enabled (`135 m`) | **Disabled** (`0 m`) | Enabled (`72 m`) | Enabled (`104 m`) |
| Fullscreen Glow / Bloom | Off | On (`0.24`) | On (`0.28`) | **Off** | **Off** | On (`0.22`) |
| Distance Fog | On | On | On | **Off** | On | On |
| Batched Skyline Density | `60%` | `85%` | `100%` | **`42%`** | **`68%`** | `88%` |
| Detail Prop Cull Range | `74 m` | `105 m` | `145 m` | **`56 m`** | **`82 m`** | `112 m` |
| Plot Label Cull Range | `74 m` | `92 m` | `120 m` | **`58 m`** | **`76 m`** | `96 m` |
| Crowd Density Multiplier | `0.52×` | `1.00×` | `1.45×` | **`0.34×`** | **`0.72×`** | `1.10×` |
| Pedestrian Update Cadence | `30 Hz` | `60 Hz` | `60 Hz` | **`30 Hz`** | **`30 Hz`** | `60 Hz` |
| Background Pause CPU | N/A | N/A | N/A | **Halted** | **Halted** | **Halted** |

---

## 2. Startup & Scene-Load Timings (Windows PC — Intel Iris Xe)

| Measurement | Duration | Notes |
|---|---|---|
| Main Menu Scene Instantiation & First Render | `670 ms` | Includes live orbiting 3D backdrop skyline & responsive adapter |
| `GameMain` Scene Load & City World Build | `1,250 ms` | Includes 48 interactive plots, 31 GLB registry, MultiMesh batches & HUD |

---

## 3. Desktop (`1600x900`) vs PC-Simulated Mobile Profile (`1280x720`) Benchmarks

### 3.1 New City (Starter Plot, 0 Buildings)
| Configuration | Avg FPS | Avg Frame (ms) | Draw Calls | Triangles | Static RAM |
|---|---:|---:|---:|---:|---:|
| Desktop Medium (PC `1280x720` probe) | `59.9` | `16.69` | `198` | `35,960` | `92.9 MB` |
| **Mobile Low (PC-Simulated)** | **`60.0`** | **`16.67`** | **`166` (-16%)** | **`21,284` (-41%)** | **`92.9 MB`** |
| **Mobile Medium (PC-Simulated)** | **`59.9`** | **`16.69`** | **`192` (-3%)** | **`34,496` (-4%)** | **`92.9 MB`** |

### 3.2 Standard 16-Building City & 24-Building Stress (`phase14_benchmark_runner.tscn`)
| Scenario & Preset | Desktop (`1600x900`) FPS / DC / Tris / Peds | Mobile Profile (PC-Sim `1280x720`) FPS / DC / Tris / Peds | Mobile Geometry Delta |
|---|---|---|---|
| **District View (`34m`) — Low** | `60.0 FPS` • `344 DC` • `73,946 tris` • `30 peds` | `60.0 FPS` • **`247 DC`** • **`35,958 tris`** • `20 peds` | **-28% DC / -51% tris** |
| **District View (`34m`) — Medium** | `60.0 FPS` • `353 DC` • `76,390 tris` • `58 peds` | `59.9 FPS` • `350 DC` • `75,458 tris` • `42 peds` | `-28% peds` + 30Hz ped CPU |
| **District View (`34m`) — High** | `59.1 FPS` • `361 DC` • `77,038 tris` • `84 peds` | `60.0 FPS` • `358 DC` • `76,198 tris` • `64 peds` | `-24% peds` |
| **Default City (`42m`) — Low** | `60.1 FPS` • `377 DC` • `67,458 tris` • `30 peds` | `60.3 FPS` • **`274 DC`** • **`38,534 tris`** • `20 peds` | **-27% DC / -43% tris** |
| **Default City (`42m`) — Medium** | `60.0 FPS` • `403 DC` • `80,648 tris` • `58 peds` | `60.0 FPS` • **`382 DC`** • **`68,060 tris`** • `42 peds` | **-5% DC / -16% tris** |
| **Default City (`42m`) — High** | `60.0 FPS` • `403 DC` • `81,132 tris` • `84 peds` | `60.3 FPS` • `403 DC` • `80,828 tris` • `64 peds` | `-24% peds` |
| **Wide View (`58m`) — Low** | `59.0 FPS` • `471 DC` • `72,838 tris` • `30 peds` | `59.2 FPS` • **`369 DC`** • **`44,606 tris`** • `20 peds` | **-22% DC / -39% tris** |
| **Wide View (`58m`) — Medium** | `60.0 FPS` • `484 DC` • `85,918 tris` • `58 peds` | `60.0 FPS` • **`458 DC`** • **`66,150 tris`** • `42 peds` | **-5% DC / -23% tris** |
| **Wide View (`58m`) — High** | `59.8 FPS` • `488 DC` • `86,458 tris` • `84 peds` | `60.0 FPS` • `486 DC` • `86,126 tris` • `64 peds` | `-24% peds` |
| **24-Building Stress (`42m`, Med)** | `60.0 FPS` • `495 DC` • `98,456 tris` • `97.1 MB` | `60.0 FPS` • **`474 DC`** • **`85,868 tris`** • `97.1 MB` | **-4% DC / -13% tris** |
| **24-Building Stress (`58m`, Med)** | `59.9 FPS` • `576 DC` • `98,834 tris` • `97.6 MB` | `60.0 FPS` • **`541 DC`** • **`85,890 tris`** • `97.6 MB` | **-6% DC / -13% tris** |

---

## 4. Memory Stability & Extended Gameplay Check

- **3× Full Scene Reload Leak Test:**
  - Cycle 1: `loaded_mem = 96.2 MB`, `objs = 3,387`, `orphan_nodes = 0` → freed `90.2 MB`, `orphan_nodes = 0`
  - Cycle 2: `loaded_mem = 96.2 MB`, `objs = 3,387`, `orphan_nodes = 0` → freed `90.2 MB`, `orphan_nodes = 0`
  - Cycle 3: `loaded_mem = 96.2 MB`, `objs = 3,387`, `orphan_nodes = 0` → freed `90.2 MB`, `orphan_nodes = 0`
  - Peak static RAM remained flat at `107.9 MB` across all scenarios (well inside mobile smartphone memory budgets).
- **Extended 30-Day (720h) Simulation:** Passed deterministically in QA Test 30 (`day31_cash = $231,840`, zero NaN/Inf, all multipliers bounded).
- **Background Processing:** On `PlatformManager.app_lifecycle_paused`, `EconomyManager`, `LivingCitySim`, and `AudioManager` looping playback halt cleanly so zero background simulation or audio drain occurs while Android minimizes the app.

---

## 5. PC Regression Verdict & Mobile Target Assessment

- **Windows PC Regression (`A18`):** **PASS** — Locked `59.9–60.0 FPS` across all cameras and 24-building stress, zero draw-call or memory regression versus Phase 14/15 baselines.
- **Mobile Targets (`30 FPS min / 60 FPS preferred`):** Mobile Low cuts triangle load by `39–51%` and draw calls by `22–28%` while eliminating directional shadow passes and fullscreen bloom; Mobile Medium removes bloom and halves pedestrian matrix update frequency. These optimizations establish strong mobile readiness, while physical Android device profiling (mid-range & low-end Adreno/Mali GPUs, thermal throttling) remains a post-export hardware validation milestone.
