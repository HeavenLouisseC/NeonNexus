# NEON NEXUS: Billionaire City — Cross-Platform Architecture (Phase 15)

**Date:** 2026-12-08  
**Branch:** `feat/phase-15-cross-platform-expansion`  
**Core Service:** `scripts/core/platform_manager.gd` (Autoload: `PlatformManager`)

---

## 1. Architectural Separation of Concerns

NEON NEXUS operates as **one unified codebase and simulation** serving both Windows PC and Android smartphones in Portrait and Landscape orientations. Platform-specific concerns are strictly isolated from gameplay logic:

```
+-----------------------------------------------------------------------+
|                       PRESENTATION & INPUT LAYER                      |
|  GameHUD / InspectorPanel / ManagementPanels / MainMenuResponsive     |
|  CityCamera (Mouse+Keyboard + Touch Pan/Pinch) / CityWorld (Click+Tap)|
+----------------------------------+------------------------------------+
                                   | signals & queries
                                   v
+-----------------------------------------------------------------------+
|               CENTRALIZED CAPABILITY & LIFECYCLE SERVICE              |
|  PlatformManager (Autoload)                                           |
|  - OS detection (Windows / Android / iOS-ready)                       |
|  - Input capabilities (Touchscreen / Mouse+Keyboard)                  |
|  - Viewport orientation (Portrait / Landscape) + UI tier              |
|  - Safe-area display cutout insets                                    |
|  - Android lifecycle notifications (Pause / Resume / Focus / Back)    |
+----------------------------------+------------------------------------+
                                   | zero platform branching
                                   v
+-----------------------------------------------------------------------+
|                    UNIFIED GAMEPLAY & SAVE LAYER                      |
|  GameState / BusinessCatalog / EconomyManager / EconomyConfig         |
|  ProgressionManager / SaveManager (v2 Atomic JSON)                    |
+-----------------------------------------------------------------------+
```

### Key Guarantees
1. **Zero Economy Divergence:** `EconomyManager`, `EconomyConfig`, `ProgressionManager`, `BusinessCatalog`, and `GameState` contain zero platform checks and execute identical deterministic math on Windows PC and Android.
2. **Single Action API:** Desktop clicks, keyboard shortcuts, and mobile touch taps/buttons all invoke the exact same `GameState` methods (`build_on_plot`, `purchase_plot`, `upgrade_building`, `toggle_building_open`, `set_building_pricing`, `hire_employee`, `assign_employee`, `start_research`, `cancel_research`, `buyout_rival`, `claim_objective`).
3. **Shared Save Format:** `SaveManager` v2 writes identical schema files to Godot's portable `user://saves/` directory on both Windows and Android, using atomic temp-file writes to survive abrupt OS termination.
4. **Non-Scattered Platform Checks:** UI, camera, world picking, graphics presets, and lifecycle hooks query `PlatformManager` rather than scattering `OS.has_feature(...)` calls across scripts.

---

## 2. `PlatformManager` API Reference

Registered as an autoload in `project.godot` with `process_mode = PROCESS_MODE_ALWAYS`:

| Capability / Signal | Purpose |
|---|---|
| `is_windows()`, `is_android()`, `is_ios()`, `is_mobile()` | Platform detection with deterministic override support for automated QA |
| `has_touchscreen()`, `has_mouse_keyboard()`, `is_touch_ui_mode()` | Input modality detection (auto-detects touch on Android or first `InputEventScreenTouch`) |
| `is_portrait()`, `is_landscape()`, `get_viewport_size()` | Live orientation and logical viewport metrics |
| `get_ui_scale_tier()` | Returns `"portrait"`, `"compact_landscape"`, or `"desktop_landscape"` |
| `get_min_touch_target()` | Returns `46.0 px` in touch/portrait mode, `32.0 px` on desktop |
| `get_safe_insets()` | Converts `DisplayServer.get_display_safe_area()` into clamped logical pixel margins for notches and gesture bars |
| `get_recommended_quality_preset()` | Selects appropriate default mobile or desktop quality preset |
| `orientation_changed(is_portrait, viewport_size)` | Emitted reactively on window resize or device rotation |
| `app_lifecycle_paused()`, `app_lifecycle_resumed()` | Emitted on `NOTIFICATION_APPLICATION_PAUSED` / `RESUMED` (and mobile focus loss/gain) |
| `back_requested()` | Emitted on Android hardware/gesture Back (`NOTIFICATION_WM_GO_BACK_REQUEST`) |

---

## 3. Project Display & Input Configuration (`project.godot`)

- `display/window/stretch/mode = "canvas_items"` and `display/window/stretch/aspect = "expand"`: preserves sharp typography across any aspect ratio (`9:16`, `9:20`, `16:9`, `20:9`).
- `display/window/handheld/orientation = 4` (`SCREEN_SENSOR`): enables dynamic Portrait and Landscape rotation on Android smartphones.
- `input_devices/pointing/emulate_touch_from_mouse = false`: preserves native Windows PC mouse behavior.
- `input_devices/pointing/emulate_mouse_from_touch = true`: allows native touch interaction with Godot UI `Button` and `ScrollContainer` controls while `CityCamera` and `CityWorld` filter `InputEvent.DEVICE_ID_EMULATION` (`-1`) from mouse handlers so world touch events never double-fire.
- `rendering/renderer/rendering_method.mobile = "gl_compatibility"`: ensures broad OpenGL ES 3 compatibility across Android GPUs.
