# NEON NEXUS: Billionaire City — Touchscreen Controls Specification (Phase 15)

**Date:** 2026-12-08  
**Branch:** `feat/phase-15-cross-platform-expansion`  
**Modified Scripts:** `scripts/camera/city_camera.gd`, `scripts/city/city_world.gd`, `scripts/ui/game_hud.gd`

---

## 1. Camera Controls (`CityCamera`)

| Gesture / Control | Action | Bounds & Guardrails |
|---|---|---|
| **1-Finger Drag** | Pan city camera along ground plane relative to camera yaw | `12 px` deadzone separates tap from pan; speed scales smoothly with current zoom and `AudioManager.camera_sensitivity`; clamped to `[-bounds_x, bounds_x]` (`±48`) and `[-bounds_z, bounds_z]` (`±40`) |
| **2-Finger Pinch / Spread** | Smooth zoom in / out | Clamped strictly to `[min_zoom, max_zoom]` (`18.0` – `82.0`); scales with `pinch_zoom_sensitivity` (`0.085`) and sensitivity setting |
| **2-Finger Twist** | Gentle yaw orbit rotation | Active only for deliberate angular deltas (`0.008–0.45 rad`) while pinching; complements on-screen compact Rotate/Reset controls in touch HUD |
| **Finger Lift Transition** | Multi-touch → single-touch handoff | Re-anchors remaining finger start coordinates when leaving pinch mode and sets `_last_gesture_end_msec` so lifting fingers never triggers accidental selection or camera jumps |
| **PC Controls Preserved** | `WASD` / Arrows pan, `Q`/`E` rotate, `R` reset, Mouse Wheel zoom, Middle/Right-Mouse drag | Touch-emulated mouse events (`InputEvent.DEVICE_ID_EMULATION`) are explicitly filtered from mouse camera handlers |

---

## 2. World Selection & Tap Filtering (`CityWorld`)

- **Tap vs Gesture Discrimination:** A touch counts as a tap only when:
  1. Single active finger (`_active_touch_indices` size returns to `0`).
  2. Total drag travel `<= 14 px` from initial press.
  3. `CityCamera.was_recent_gesture(160)` is `false` (blocking residual lift taps after pan or pinch).
  4. The event reached `_unhandled_input` (meaning no UI `Control` consumed it).
- **Selection Behavior:**
  - Tapping a building or plot selects it cleanly and opens the contextual `InspectorPanel` (side panel in Landscape, full-width bottom sheet in Portrait).
  - Tapping empty water/non-plot space deselects the current plot cleanly without leaving dangling panels open.
  - Zero hover dependency — all plot highlights, building badges, and inspector actions work purely by tap.

---

## 3. Touch Building Placement Workflow

Touch placement eliminates the desktop hover assumption and prevents accidental spending:

1. **Enter Placement Mode:** Player selects a business in the `Build` drawer (`GameState.set_placement_mode(business_id)`). On touch/portrait mode, the Build drawer closes automatically to reveal the full 3D city.
2. **Smart Auto-Preview:** If a valid owned empty plot is already selected, the holographic preview ghost immediately snaps onto that plot and highlights the plot pad with `"CONFIRM"`.
3. **Reposition by Tap:** Tapping any plot moves the holographic preview ghost onto that parcel and tints it **emerald green** (valid) or **crimson red** (invalid, displaying the exact `GameState.can_construct_on_plot` reason such as insufficient cash, unowned plot, or stage lock).
4. **Explicit Confirmation & Cancellation:**
   - The top Placement Banner displays a touch-sized **Confirm Build ($X)** button (enabled only when valid) and **Cancel** button (`>= 44 px` height).
   - Tapping the already-previewed valid plot a second time also confirms construction.
   - Tapping empty non-plot space during touch placement does NOT accidentally spend money or cancel placement.
5. **Anti-Double-Tap Transaction Guard:** Both touch confirmation and desktop placement enforce a `200–250 ms` transaction cooldown (`_last_placement_tx_msec`) preventing duplicate charges from bouncy or rapid repeated taps.
6. **PC Placement Preserved:** Desktop mouse hover ghost + single Left-Click build + Right-Click/`Esc` cancel remains 100% intact.

---

## 4. Contextual Touch Alternatives

- All hover-only desktop affordances (plot inspection, placement validity tooltip, pricing strategy descriptions, employee role specialization tags, research prerequisites, rival buyout confirmation) are rendered as visible inline text or tap-accessible cards/modals with zero hover requirement.
- On touch/mobile devices, `GameHUD` exposes compact corner camera controls (`↺`, `↻`, `Reset`) so players can rotate and recenter the city effortlessly with one thumb in Portrait or Landscape.
