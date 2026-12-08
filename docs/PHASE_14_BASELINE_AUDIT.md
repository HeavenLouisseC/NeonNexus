# NEON NEXUS — PHASE 14: BASELINE AUDIT

## 1. Git Baseline & Branch Safety

- **Base Phase 13 Branch & Commit**: `feat/phase-13-city-expansion` at `347485d` (`feat(assets): complete city architecture and harbor expansion`)
- **Preserved Ancestors**:
  - `c0b7554` (`feat/phase-12-blender-asset-pipeline` — Phase 12)
  - `d69518e` (`main` — PR #2 merging Phases 10–11)
  - `d54f9ba` (Phase 11 Living City), `64a8e3e` (Phase 10 Commercial Polish)
- **Active Phase 14 Branch**: `feat/phase-14-performance-optimization` created cleanly from `347485d` with zero uncommitted changes (`main` and all prior phase branches untouched).

---

## 2. Project & Environment Audit

- **Engine**: Godot `4.7.2-stable` (`GL Compatibility` renderer, Jolt Physics, `1600×900` viewport, `canvas_items` stretch).
- **Hardware**: Windows 11 with **Intel(R) Iris(R) Xe Graphics** (`OpenGL API 3.3.0 - Build 31.0.101.4255`).
- **3D Asset Catalog**: `31 / 31` `.glb` assets imported cleanly (`0` errors, `0` bitmap textures).
- **Blender MCP (`blender`)**: Connected live on `127.0.0.1:9876` (**Blender 5.2.3 LTS**, native addon v2.3, protocol v19, `up_to_date: true`).
- **Godot MCP (`godot-mcp-toolkit`)**: Still unavailable via default client (`project_get_settings` returned `CONNECT_FAILED: WebSocket error: connect ECONNREFUSED 127.0.0.1:6550`); live Godot Editor (`PID 24676`) plugin confirmed listening on `127.0.0.1:6551` while `.mcp.json` targets default port `6550`. Full investigation scheduled in Stage 6 (`docs/PHASE_14_MCP_STATUS.md`).
- **Windows Export Templates**: Confirmed `%APPDATA%\Godot\export_templates` currently contains no `4.7.2.stable` templates (empty). Addressed in Stage 7 (`docs/PHASE_14_WINDOWS_BUILD_REPORT.md`).
- **Persistence & Settings**: `SaveManager` (`SAVE_VERSION = 1`, JSON slots in `user://saves/`) and `AudioManager` (`user://settings.cfg`) verified intact.

---

## 3. Repeatable Stage 1 Baseline Benchmarks

Executed via `tests/phase14_benchmark_runner.tscn` (`PHASE14_MODE=benchmark`, `GODOT_MCP_RUNTIME=0`, 1600×900 OpenGL 3.3 GL Compatibility, Intel Iris Xe, **16 multi-tier all-Blender buildings** across all 4 districts, 27 custom props, 4 skyline batches, `sim_speed = 1x`, 75 consecutive rendered frames per cell after camera settle):

| Camera | Density | Avg FPS | Min FPS | 1% Low FPS | Avg Frame (ms) | Draw Calls | Render Objs | Triangles | Nodes | Static RAM (MB) | Peak RAM (MB) | Peds / Vehs |
| :--- | :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | :---: |
| **District (`34 m`)** | Low | `59.2` | `34.8` | `46.5` | `17.00` | `672` | `938` | `72,778` | `912` | `96.5` | `106.8` | `30 / 17` |
| **District (`34 m`)** | Medium | `59.2` | `34.0` | `46.6` | `16.80` | `668` | `934` | `72,490` | `912` | `96.5` | `106.8` | `58 / 32` |
| **District (`34 m`)** | High | `58.4` | `26.8` | `34.4` | `17.20` | `672` | `875` | `72,026` | `924` | `96.6` | `106.8` | `84 / 44` |
| **Default (`42 m`)** | Low | `59.1` | `33.5` | `47.9` | `17.00` | `757` | `960` | `75,426` | `908` | `96.2` | `106.8` | `30 / 17` |
| **Default (`42 m`)** | Medium | `57.7` | `23.5` | `37.4` | `17.40` | `757` | `961` | `75,428` | `908` | `96.2` | `106.8` | `58 / 32` |
| **Default (`42 m`)** | High | `58.4` | `24.9` | `37.9` | `17.20` | `757` | `961` | `75,428` | `908` | `96.2` | `106.8` | `84 / 44` |
| **Wide (`58 m`)** | Low | `58.4` | `26.6` | `34.9` | `17.20` | `937` | `1,385` | `84,440` | `940` | `96.9` | `106.8` | `30 / 17` |
| **Wide (`58 m`)** | Medium | `59.2` | `31.7` | `54.8` | `17.00` | `913` | `1,361` | `84,108` | `924` | `96.6` | `106.8` | `58 / 32` |
| **Wide (`58 m`)** | High | `58.5` | `21.6` | `48.7` | `17.20` | `913` | `1,361` | `84,108` | `924` | `96.5` | `106.8` | `84 / 44` |

### 24-Building Stress Baseline (Medium Density)

| Camera | Buildings | Avg FPS | Min FPS | 1% Low FPS | Avg Frame (ms) | Draw Calls | Render Objs | Triangles | Nodes | Static RAM (MB) | Peak RAM (MB) |
| :--- | :---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **Default (`42 m`)** | `24` | `57.0` | `19.9` | `23.6` | `17.60` | `955` | `1,158` | `91,118` | `1,018` | `97.6` | `106.8` |
| **Wide (`58 m`)** | `24` | `53.6` | `27.0` | `30.9` | `18.60` | `1,042` | `1,245` | `92,770` | `994` | `97.1` | `106.8` |

### Repeated Scene Reload Baseline (3 Consecutive Cycles of `game_main.tscn`)

| Cycle | Loaded Static RAM | Loaded Objects | Loaded Orphans | Freed Static RAM | Freed Objects | Freed Orphans |
| :---: | ---: | ---: | :---: | ---: | ---: | :---: |
| **1** | `96.1 MB` | `3,852` | `0` | `88.4 MB` | `2,160` | `0` |
| **2** | `96.1 MB` | `3,852` | `0` | `88.4 MB` | `2,160` | `0` |
| **3** | `96.1 MB` | `3,852` | `0` | `88.4 MB` | `2,160` | `0` |

Baseline scene reloads show **zero leak growth** (`0` orphans, identical `88.4 MB` / `2,160` objects after every unload). Primary performance issues are **excessive draw calls (`668–1,042`)**, **frequent frame-time spikes (`min_fps 19.9–26.8`, `1% low 23.6–37.9 FPS`)**, and **identical draw-call cost across Low/Medium/High presets**.
