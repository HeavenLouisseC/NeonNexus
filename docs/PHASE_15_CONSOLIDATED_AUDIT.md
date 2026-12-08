# NEON NEXUS: Billionaire City — Consolidated Phase 15 Audit

**Date:** 2026-12-08  
**Starting Branch (Baseline):** `feat/phase-15-gameplay-progression` (`2ae1f3f`)  
**Consolidated Branch:** `feat/phase-15-cross-platform-expansion` (branched directly from `2ae1f3f`)  
**Historical Milestones Preserved:** `main` (`d69518e`), Phase 10 (`64a8e3e`), Phase 11 (`d54f9ba`), Phase 12 (`c0b7554`), Phase 13 (`347485d`), Phase 14 (`ea1884f`), Phase 15 Gameplay (`2ae1f3f`)  
**Preserved User-Owned Working-Tree Modification:** `scripts/ui/main_menu.gd` (line 333 trailing comma removal in `_open_credits_modal()` — verified untouched and preserved via non-invasive responsive adapter strategy)

---

## 1. Current Implementation & Existing Gameplay Capabilities

Audit of the `2ae1f3f` baseline confirms all core Phase 15 gameplay systems are already implemented in clean autoload singletons and modular controllers:

| System | Primary Script(s) | Current Status |
|---|---|---|
| Core State & Portfolio | `scripts/core/game_state.gd`, `scripts/core/business_catalog.gd` | 23 business types across 6 districts (`Neon Quarter`, `Tech Valley`, `Industrial Zone`, `Commercial Harbor`, `Skyline Financial`, `Luxury Waterfront`), per-building `is_open`, `pricing_tier` (`budget`/`standard`/`premium`), `staff_ids`, `upgrade_level`, `district_id`, operational diagnostics, milestone log, rival state, research queue |
| Economy Simulation | `scripts/economy/economy_manager.gd`, `scripts/economy/economy_config.gd` | Fixed-step hourly simulation (`sim_speed`: 0, 1, 2, 4), Open/Pause with `25%` standby maintenance, Pricing tiers (`budget`: 0.82× price / 1.24× demand, `standard`: 1.0× / 1.0×, `premium`: 1.24× / 0.78×), capacity utilization & demand satisfaction, district sector saturation penalty, dynamic economic events |
| Employee System | `scripts/core/game_state.gd`, `scripts/core/business_catalog.gd` | 8 specialized roles (`barista`, `retail_clerk`, `mechanic`, `technician`, `engineer`, `analyst`, `accountant`, `manager`) with sector matching, `Shift Manager` productivity boost (+12%/manager capped at +25%), combined productivity cap (1.85×), strict assignment validation & payroll |
| Research System | `scripts/core/game_state.gd`, `scripts/economy/economy_manager.gd` | Simulation-clock research progress, `Research Lab` acceleration (+35% per operational lab), cancellation with `50%` RP refund, zero real-time wall-clock exploitation |
| Rival Simulation | `scripts/core/game_state.gd`, `scripts/economy/economy_manager.gd` | 4 deterministic rivals (`NovaCore Corp`, `Apex Horizon`, `Helios Freight`, `Vanguard Lux`), market presence & player market share calculation, competitive market pressure, buyout confirmation flow |
| Progression & Objectives | `scripts/progression/progression_manager.gd` | Multi-criteria Stages 1–6 (net worth, daily profit, buildings, staff, districts, research, buyouts), district stage unlock gates, 18 structured objectives, persistent milestone history |
| Save System | `scripts/saving/save_manager.gd` | `SAVE_VERSION = 2` JSON persistence under `user://saves/` (`autosave.json`, `slot_1.json`–`slot_3.json`), non-destructive `v1 -> v2` migration, schema validation & corrupted JSON fallback |
| 3D City & Living City | `scripts/city/city_world.gd`, `scripts/city/living_city_sim.gd`, `scripts/city/building_mesh_builder.gd`, `scripts/core/asset_registry.gd` | 31 GLB assets + procedural fallbacks, Phase 14 cached building merging, single-mesh plot grid, MultiMesh batching (skyline, streetlamps, trees, pedestrians, vehicles), Low/Medium/High quality presets (`env_density`) |
| Audio | `scripts/core/audio_manager.gd` | 100% procedural synthesized WAV SFX & ambient chord bed (zero external MP3/OGG licensing issues) |
| Test Suite | `tests/qa_verifier.gd`, `tests/phase14_benchmark_runner.gd`, `tests/phase15_visual_qa_runner.gd` | 30 automated QA checks, headless benchmark suite, desktop UI capture suite |

---

## 2. Mobile Compatibility Audit (Desktop Assumptions Identified)

Inspection of `project.godot`, `city_camera.gd`, `city_world.gd`, and all UI scripts revealed concrete desktop-only assumptions that must be adapted without breaking Windows PC behavior:

1. **Display & Orientation (`project.godot`)**:
   - Currently configured with `window/size/viewport_width=1600`, `viewport_height=900`, `window/stretch/mode="canvas_items"`, `window/stretch/aspect="expand"`.
   - `window/handheld/orientation` is not explicitly set to sensor/dual-orientation (`4`), risking locked single-orientation behavior on Android devices.
   - Because `canvas_items` + `expand` scales by height (`900` logical px) in Portrait viewports (`720x1280` → `~506x900` logical px; `1080x2400` → `~405x900` logical px), any control wider than `~390 px` overflows horizontally.
2. **Camera Input (`scripts/camera/city_camera.gd`)**:
   - Currently handles only `InputEventMouseButton`, `InputEventMouseMotion`, and keyboard actions (`WASD`/Arrows/`Q`/`E`/`R`).
   - Zero `InputEventScreenTouch` or `InputEventScreenDrag` handling — no 1-finger pan, no 2-finger pinch zoom, no multi-touch pointer tracking, and no tap-vs-drag gesture guard.
3. **World Picking & Building Placement (`scripts/city/city_world.gd`)**:
   - Currently relies on `InputEventMouseMotion` (hover preview) and `InputEventMouseButton` (single click to select or immediately place).
   - Touchscreens have no hover state; immediate build-on-first-tap would cause accidental purchases during camera pan or finger jitter. Requires tap-to-select, tap-to-preview placement ghost + explicit **Confirm / Cancel** workflow (or confirm on tapping the same previewed valid plot), and anti-double-tap transaction debounce.
4. **Fixed Desktop UI Dimensions (`game_hud.gd`, `inspector_panel.gd`, `management_panels.gd`, `main_menu.gd`, `toast_manager.gd`)**:
   - `TopBar`: Single-row horizontal bar with 10 stat blocks + event badge + clock + 4 speed buttons + Save (`> 1150 px` wide) — overflows severely in Portrait (`405–506 px` logical width) and tight at `1280x720`.
   - `BottomDock`: Fixed `930 px` centered width (`offset_left = -465, offset_right = 465`) — clipped on both sides in Portrait.
   - `ManagementPanels`: Fixed `560 px` left drawer (`offset_right = 572`) — overflows `405–506 px` Portrait screens and overlaps `InspectorPanel` (`330 px`) on narrow viewports.
   - `InspectorPanel`: Fixed right panel (`330 px` wide) — leaves `< 75 px` viewport sliver in Portrait instead of presenting a clean full-width bottom sheet.
   - `MainMenu` (`HeroCard` + `Modal`): `HeroCard` is pinned at `offset_left = 54, offset_right = 486` (`432 px` wide + `54 px` offset = `486 px` right edge), overflowing `1080x2400` (`405 px` logical width). Must be adapted responsively via a dedicated non-invasive `MainMenuResponsive` node in `scenes/menus/main_menu.tscn` so the user-owned edit in `scripts/ui/main_menu.gd` remains untouched.
   - `Touch Targets`: Several compact desktop buttons (`28–34 px` tall) fall short of the `44–48 px` touch target guideline on mobile.
5. **Missing Centralized Platform / Capability Layer**:
   - No centralized `PlatformManager` autoload exists to detect Windows vs Android, touchscreen vs mouse/keyboard, Portrait vs Landscape orientation, safe-area display cutouts (notches/navigation bars), or OS lifecycle signals.
6. **Android Lifecycle & Atomic Saving**:
   - No handlers exist for `NOTIFICATION_APPLICATION_PAUSED`, `NOTIFICATION_APPLICATION_RESUMED`, `NOTIFICATION_APPLICATION_FOCUS_OUT`, or `NOTIFICATION_WM_GO_BACK_REQUEST`.
   - `SaveManager.save_game()` writes directly to the target `.json` path rather than writing atomically to a `.tmp` file and renaming, leaving an interruption window on sudden OS force-close.

---

## 3. Technical, Performance & Save Compatibility Risks

| Risk Area | Risk Assessment | Planned Mitigation |
|---|---|---|
| **Mobile GPU Fillrate & Shadows** | GL Compatibility renderer is already enabled for desktop & mobile, and Phase 14 cut draw calls ~46–50%, but full desktop shadow distance (`140 m`), glow post-processing, and high skyline/crowd density can bottleneck mobile GPUs. | Add mobile-tuned Low / Medium / High presets (`CityWorld` + `LivingCitySim`) tightening shadow distance, glow, skyline density, pedestrian/vehicle caps, and update cadence while keeping economy math 100% identical. |
| **Audio Startup Stall** | `AudioManager` synthesizes ambient PCM buffers in `_ready()`. On slower mobile CPUs, long synthesis loops could add startup time. | Keep synthesis lightweight (shorter seamless loop / low sample cost on mobile while preserving rich desktop audio). |
| **Portrait / Landscape Layout Drift** | Switching orientation mid-session (e.g., while inspecting a building or placing a structure) could leave panels misaligned or colliding. | Reactive `PlatformManager.orientation_changed` signal drives live layout reflow on every HUD, drawer, inspector, toast, and menu element without resetting simulation state. |
| **Accidental Touch Transactions** | Finger lift after pan/pinch or double-tap on purchase/build/upgrade/hire buttons could cause unintended charges. | Strict touch deadzone (`12 px`), multi-touch gesture lock (`was_recent_gesture()`), preview-then-confirm touch build workflow, and `0.25 s` action debounce on touch build confirmation. |
| **Save Corruption on Force-Close** | Android OS may terminate backgrounded apps abruptly. | Atomic write (`*.json.tmp` → `DirAccess.rename_absolute`) + lifecycle pause autosave + pause simulation clock during backgrounding so resuming never triggers duplicate hourly ticks or unearned offline income. |
| **Cross-Platform Save Parity** | Save schema divergence between PC and Android would violate unified architecture. | Preserve `SaveManager.SAVE_VERSION = 2` identically on Windows and Android (`user://saves/`), keeping `v1 -> v2` backward compatibility untouched. |

---

## 4. Android Tooling & Export Infrastructure Status

Direct inspection of the development environment confirms:

| Tool / Component | Status | Details |
|---|---|---|
| Godot Engine | **INSTALLED** | Godot `4.7.2-stable` (Windows x86_64 CLI + GL Compatibility) |
| JDK | **INSTALLED** | JDK 21 (`JAVA_HOME` configured, `keytool` & `jarsigner` available) |
| Android SDK | **INSTALLED** | `ANDROID_HOME` configured with `platforms/android-36`, `build-tools/36.1.0`, `cmdline-tools/latest`, `platform-tools/adb` |
| Android Emulator | **INSTALLED** | `emulator` binary present with configured AVD `Medium_Phone_API_36.1` (`android-36` system image present) |
| Physical Android Device | **NOT CONNECTED** | `adb devices` reports zero attached physical devices |
| Debug Keystore | **AVAILABLE** | Standard `~/.android/debug.keystore` exists (outside Git repo; Godot editor setting points to a non-existent path in `%APPDATA%\Godot\keystores\debug.keystore` and `java_sdk_path` is empty — must be resolved cleanly for CLI export without committing credentials) |
| Godot Android Export Templates | **MISSING (INSTALLABLE)** | `%APPDATA%\Godot\export_templates\4.7.2.stable\` currently has Windows templates only; official Godot `4.7.2-stable` Android templates (`android_debug.apk`, `android_release.apk`, `android_source.zip`) will be installed and CRC32-verified from the official release archive in Stage 8 |
| App Icon & Splash | **PRESENT** | `res://assets/textures/neon_nexus_icon.png` (`256x256` PNG) and dark neon splash `boot_splash/bg_color = Color(0.05, 0.07, 0.13, 1)` |
| `export_presets.cfg` | **WINDOWS ONLY** | Currently defines `[preset.0]` Windows Desktop (`builds/windows/NeonNexus.exe`); needs Android Debug APK, Android Release APK, and Android Release AAB presets |

---

## 5. Recommended Implementation Sequence

1. **Stage 2 — Gameplay System Validation**: Execute the existing 30-test QA suite and verify Windows standalone executable launch (`builds/windows/NeonNexus.exe`); record results in `docs/PHASE_15_GAMEPLAY_VALIDATION.md`.
2. **Stage 3 — Shared Cross-Platform Architecture**: Implement `PlatformManager` autoload (`scripts/core/platform_manager.gd`), register in `project.godot`, enable sensor Portrait/Landscape orientation, and centralize capability/safe-area/lifecycle events.
3. **Stage 4 — Touchscreen Controls**: Upgrade `CityCamera` (1-finger drag pan, 2-finger pinch zoom, gesture guard) and `CityWorld` (tap selection, empty-space deselection, touch placement preview + Confirm/Cancel bar + anti-double-tap debounce) while preserving 100% of PC mouse/keyboard controls.
4. **Stage 5 — Responsive Portrait & Landscape UI**: Refactor `GameHUD`, `InspectorPanel`, `ManagementPanels`, `ToastManager`, and add non-invasive `MainMenuResponsive` so every screen reflows cleanly across `720x1280`, `1080x2400`, `1280x720`, `2400x1080`, and `1600x900` with `>= 44–48 px` mobile touch targets.
5. **Stage 6 & 7 — Mobile Graphics Presets, Android Lifecycle & Atomic Saves**: Add platform-aware mobile Low/Med/High presets (`CityWorld`, `LivingCitySim`, lightweight mobile `AudioManager`), wire pause/resume/back lifecycle in `GameMain` & `EconomyManager`, and add atomic temp-file writes to `SaveManager` v2.
6. **Stage 8 — Android Export Preparation & Builds**: Install official Godot `4.7.2` Android templates, configure Android Debug APK / Release APK / Release AAB presets in `export_presets.cfg`, export `builds/android/NeonNexus-debug.apk` (and fresh `builds/windows/NeonNexus.exe`), and test launch on Android emulator if bootable (honestly documenting emulator vs physical device status).
7. **Stage 9 — Comprehensive Testing & Visual QA**: Expand `QAVerifier` to 36 automated tests, capture & visually inspect screenshots at all 4 mobile resolutions + desktop `1600x900`, and run performance benchmarks across desktop & mobile presets.
8. **Stage 10 — Documentation & Final Commit**: Complete all Phase 15 reports + root docs, verify zero secrets / preserved `scripts/ui/main_menu.gd`, and commit cleanly to `feat/phase-15-cross-platform-expansion`.
