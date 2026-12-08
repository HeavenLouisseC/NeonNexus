# NEON NEXUS: Billionaire City — Consolidated Phase 15 QA Report

**Date:** 2026-12-08  
**Branch:** `feat/phase-15-cross-platform-expansion`  
**Engine / Renderer:** Godot `4.7.2-stable`, GL Compatibility (OpenGL 3.3 Desktop / OpenGL ES 3.0 Android)  
**Test Harnesses:**
- `res://tests/phase14_benchmark_runner.tscn` (`PHASE14_MODE=qa`) — 36 deterministic automated checks
- `res://tests/phase15_responsive_visual_runner.tscn` — 15 multi-aspect responsive UI captures + programmatic bounds auditor
- Live Android 16 Emulator (`Medium_Phone_API_36.1`, `1080x2400` / `2400x1080`, API 36) via `adb`

---

## 1. Automated QA Suite (`36 / 36 PASS`, Exit Code `0`, `37 s`)

| # | Test Name | Status | Verified Result |
|---:|---|---|---|
| 1 | Initial State | **PASS** | `cash=18000, plots=48, starter_owned=true` |
| 2 | Construction & Invalid Placement Guard | **PASS** | `locked=false unowned=false valid=true overlap=false cash=18000->14000` |
| 3 | Employee Recruitment, Staffing & Training | **PASS** | `eff=0.12->1.00, skill=1->2, employees=2` |
| 4 | Deterministic 24h Economy Simulation | **PASS** | `rev=1373.8 exp=680.0 profit=693.8 err=0.00 day=2` |
| 5 | Building Upgrades & Supply Chain Synergy | **PASS** | `lv1_rev=1374 lv2_rev=2292 supply_eff=0.94->1.31` |
| 6 | Research Modifiers & Bank Loans | **PASS** | `rev=155->166 maint=260->234 loan_bal=0` |
| 7 | Versioned Save/Load & Double-Load Integrity | **PASS** | `cash=4940 bld=1 emp=2 lv=2 research=true` |
| 8 | Unstaffed Loss Pressure & Flagship Landmark Cap | **PASS** | `unstaffed_profit=-182 corp_hq_builds=true/true/false` |
| 9 | Tapered 90-Day Rival Valuation Cap | **PASS** | `helios_day90=11429300 all_within_cap=true` |
| 10 | Living City Density & Business Activity | **PASS** | `peds=15/30/43 vehs=9/18/26 steam=5 drones=2` |
| 11 | 4-Channel Procedural Audio & Settings Persistence | **PASS** | `sfx_count=12 missing=0 music_roundtrip=ok` |
| 12 | Dynamic Day/Night Window Illumination | **PASS** | `window_emit day=0.16 -> night=0.77` |
| 13 | Phase 12 Blender GLB Asset Integrity | **PASS** | `buildings=7/7 rising=7/7 vehicles=true peds=true props=11/11` |
| 14 | Phase 12 Procedural Fallback & Economy Parity | **PASS** | `rev_match=true profit_match=true` |
| 15 | Phase 12 Custom GLB Night Emission & Ghost Preview | **PASS** | `src=blender_glb emit=0.16->0.77 ghost=true` |
| 16 | Phase 13 Complete 10-Category Building Library | **PASS** | `new3=3/3 grounded=3/3 ghosts=3/3 all_businesses=23/23` |
| 17 | Phase 13 Harbor Equipment & Distant Skyline GLB Bounds | **PASS** | `harbor_props=3/3 skyline_archetypes=4/4` |
| 18 | Phase 13 Procedural Fallback Parity | **PASS** | `fb_blds=3/3 crane_fb=true sky_fb=true rev_match=true profit_match=true` |
| 19 | Phase 13 Day/Night Emission & Non-Interactive Skyline | **PASS** | `emit=0.16->0.77 skyline_batches=4/4 physics_bodies=0` |
| 20 | Phase 14 Merged Building Mesh Cache & Material Isolation | **PASS** | `shared_mesh=true surfaces=6 isolated_mats=true` |
| 21 | Phase 14 Batched Environment, Plot Grid & Quality Scaling | **PASS** | `mm=8/8 plots=48/48 shadow=76/112/135 glow=false/true/true sky=8/12/14` |
| 22 | Phase 14 Economy Determinism Across Quality Presets | **PASS** | `det_match=true cash=179512 rev=21882 days=2 settings_rt=true` |
| 23 | Phase 15 Business Open/Pause, Pricing & Health Diagnostics | **PASS** | `paused=true log=0.10->0.00 dem=1.25/1.06/0.91 health=97` |
| 24 | Phase 15 Employee Role Specialization & Guards | **PASS** | `eff_match=0.56 eff_off=0.50 mgr_bonus=0.08 bad_plot=false dup=false` |
| 25 | Phase 15 District Stage Gates & Market Saturation | **PASS** | `stg1_blocked=true stg2_ok=true sat_nq=0.12 sat_harbor=0.00` |
| 26 | Phase 15 Simulation-Clock Research & Cancellation | **PASS** | `states=locked/available/in_progress/completed cancel_refund=true dup=false` |
| 27 | Phase 15 Deterministic Rivals, Pressure & Buyout | **PASS** | `det=true rivals=4 press=0.042->0.000 rev=1374->1630` |
| 28 | Phase 15 Multi-Criteria Stage Progression & Objectives | **PASS** | `stage=1->2 div=true log=true claim=true/false history=2` |
| 29 | Phase 15 Save v2 Persistence, v1 Migration & Guard | **PASS** | `v2=true v1_mig=true corrupt_preserved=true` |
| 30 | Phase 15 30-Day (720h) Long-Run Economy Determinism | **PASS** | `day31_cash=231840 det=true finite=true bounds=true` |
| 31 | **Consolidated Phase 15 PlatformManager Capabilities** | **PASS** | `desk=true mob=true profile=android min_touch=46` |
| 32 | **Consolidated Phase 15 Touch Camera Pan/Pinch/Guard** | **PASS** | `deadzone=true pan=true clamp=true zoom=42.0->26.7->48.8 guard=true` |
| 33 | **Consolidated Phase 15 Touch Select & Placement Confirm** | **PASS** | `sel=true desel=true preview=true invalid_blocked=true built=true dup_blocked=true` |
| 34 | **Consolidated Phase 15 Android Lifecycle & Tick Clamp** | **PASS** | `paused=true no_bg_tick=true backup=true resumed=true spike_dh=0.300` |
| 35 | **Consolidated Phase 15 Atomic Save v2 Cross-Platform** | **PASS** | `atomic_saved=true no_tmp=true pc_to_android_parity=true` |
| 36 | **Consolidated Phase 15 Mobile Presets & Economy Parity** | **PASS** | `mob_shadow=off/72/104 desk_med=112 peds=8/17/24 econ_parity=true` |

---

## 2. Responsive UI Multi-Aspect Visual QA (`15 / 15 Captures Inspected`, `0` Overflows)

Executed via `res://tests/phase15_responsive_visual_runner.tscn` (`VIS_EXIT=0`, `overflow_failures=0`) with live orientation transitions in one running session:

- **9:16 Portrait (`720x1280` equivalent, `480x854` logical):** Main Menu, City + Bottom-Sheet Inspector, Touch Placement Preview Ghost + Confirm Build / Cancel Banner, Businesses Portfolio, Employees Marketplace, Research Tree, Overview & Rivals — all verified visually with zero clipping and `>= 44–46 px` touch targets.
- **9:20 Tall Portrait (`1080x2400` equivalent, `480x1066` logical):** Main Menu, City + Bottom-Sheet Inspector, Construction Catalog, Settings (Mobile Profile + Touch Controls reference) — all verified visually.
- **16:9 Phone Landscape (`1280x720`, `1280x720` logical):** Main Menu + Live side-by-side Businesses Drawer & Coffee Shop Inspector with center 3D city viewport — verified visually.
- **20:9 Ultrawide Landscape (`2400x1080` equivalent, `1600x720` logical):** Overview & Inspector side-by-side with full TopBar and centered BottomDock — verified visually.
- **16:9 Desktop PC (`1600x900`):** Full desktop layout regression verified visually — zero regressions.

---

## 3. Live Android 16 Emulator QA (`Medium_Phone_API_36.1`, API 36, `1080x2400` / `2400x1080`)

- **Defects Found & Fixed Before Sign-Off:**
  1. Native Android `AudioTrack` `SIGSEGV` (`SEGV_ACCERR` at page boundary `0x...c000`) during looped WAV resampling (`22050 Hz -> 48000 Hz`) — fixed in `scripts/core/procedural_audio.gd` (16-sample trailing silence pad + safe `loop_end = valid_samples - 8`) and deferred lightweight mobile loop synthesis in `scripts/core/audio_manager.gd`.
  2. Manifest orientation locked to `USER_LANDSCAPE (11)` due to `window/handheld/orientation=4` — updated to `6` (`sensor`) exporting `FULL_USER (13)` for full dynamic Portrait & Landscape support.
- **Post-Fix Emulator Results:**
  - Install (`4.9 s`), Cold Launch in Portrait (`1080x2400`, `OpenGL ES 3.0`, `PID=9392`), Tap `New Empire`, Tap Plot (`BUILD HERE` -> Bottom-Sheet Inspector), Tap `Save` (`empire_save.json` persisted cleanly on Android storage, `3,041 bytes`, zero `.tmp` leftovers), Live Rotation to Landscape (`2400x1080`), Background (`KEYCODE_HOME`) → Resume (`PID=9392` intact), Force-Close (`am force-stop`) → Cold Relaunch (`PID=9655` alive, zero crashes): **ALL PASSED**.
- **Limitation Noted Transparently:** Physical ARM64 Android smartphone testing was not executed because no physical handset was connected to the workstation.
