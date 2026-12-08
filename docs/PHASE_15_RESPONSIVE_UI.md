# NEON NEXUS: Billionaire City — Responsive Portrait & Landscape UI (Phase 15)

**Date:** 2026-12-08  
**Branch:** `feat/phase-15-cross-platform-expansion`  
**Modified/Added UI Files:** `scripts/core/platform_manager.gd`, `scripts/ui/ui_theme.gd`, `scripts/ui/game_hud.gd`, `scripts/ui/inspector_panel.gd`, `scripts/ui/management_panels.gd`, `scripts/ui/toast_manager.gd`, `scripts/ui/main_menu_responsive.gd`, `scenes/menus/main_menu.tscn`

---

## 1. Dynamic Logical Viewport Scaling (`PlatformManager`)

To prevent microscopic text or oversized widgets across diverse phone and desktop displays (`canvas_items` + `expand`), `PlatformManager` dynamically selects the logical reference scale based on physical window orientation and aspect ratio:

| Target Viewport | Orientation & Class | `content_scale_size` | Effective Logical Viewport | Physical Touch Target (`46 px` logical) |
|---|---|---|---|---|
| `1600x900` | Windows Desktop Landscape (16:9) | `1600x900` | `1600 x 900` | `32–36 px` (desktop precision) |
| `1280x720` | Compact / Phone Landscape (16:9) | `1280x720` | `1280 x 720` | `46 px` (`1.0x`) |
| `2400x1080` | Wide Phone Landscape (20:9) | `1280x720` | `1600 x 720` | `69 px` (`1.5x`) |
| `720x1280` | Standard Phone Portrait (9:16) | `480x854` | `480 x 854` | `69 px` (`1.5x`) |
| `1080x2400` | Tall Phone Portrait (9:20) | `480x854` | `480 x 1067` | `104 px` (`2.25x`) |

Safe-area insets (`DisplayServer.get_display_safe_area()`) are mapped into logical viewport coordinates and applied as top/bottom/side margins across all HUD bars, drawers, and modals to clear notches, punch-holes, and gesture navigation bars.

---

## 2. Orientation-Specific Interface Design

### 2.1 Landscape Interface (`1600x900`, `1280x720`, `2400x1080`)
- **Top Status Bar:** Single-row executive dashboard showing Stage, Cash, Income/d, Expense/d, Net Profit/d, Workforce, Population, Research Points, Active Market Event pill, Day/Time clock, `|| / 1x / 2x / 4x` speed controls, and Quick Save. Spacing tightens cleanly on `1280x720` so all elements remain visible without overflow.
- **Side-by-Side Workspace:** Left Management Drawer (`min(560, 44% width)`) and Right Contextual Inspector (`clamp(26% width, 290, 330)`) leave the central 3D city viewport visible.
- **Bottom Navigation Dock:** Centered horizontal dock for all 9 interfaces (`Overview`, `Build`, `Businesses`, `Employees`, `Economy`, `Research`, `Objectives`, `Stats`, `Settings`), switching to horizontal scroll automatically on narrower windows.
- **Touch Landscape Enhancements:** On touchscreen devices, touch buttons grow to `>= 44 px` height and a compact bottom-right `Rot L / Rot R / Reset` camera pill appears when the Inspector is closed.

### 2.2 Portrait Interface (`720x1280`, `1080x2400`)
Rather than shrinking the desktop HUD, Portrait activates a dedicated vertical mobile layout:
- **Compact 2-Row Top HUD (`92 px` tall):**
  - Row 1: Color-coded Stage pill (`S1`–`S6`), bold Gold Cash, Net Profit/d, single-thumb Speed Cycle button (`||`/`1x`/`2x`/`4x`, `48x44`), and Quick Save (`56x44`).
  - Row 2: Compact telemetry strip (`Day • Time`, `Staff`, `Population`, `RP`, and tappable `Event` pill).
- **Full-Width Swipeable Bottom Navigation Bar (`62 px` tall):** Pinned above the bottom safe inset with `88x46 px` touch tabs inside a horizontal `ScrollContainer`.
- **Full-Width Contextual Bottom Sheet (`InspectorPanel`):** Opens across the lower half (`anchor_top = 0.46`) leaving the upper half of the 3D city clearly visible above the sheet.
- **Full-Width Scrollable Management Sheet (`ManagementPanels`):** Spans full width (`8 px` margins) between the Top HUD and Bottom Navigation Bar with stacked cards (`VBoxContainer` district/candidate/employee/loan rows, `HFlowContainer` badges and action clusters, smart word wrapping, and `>= 44 px` touch targets).
- **Mutual Exclusion:** Opening any Management sheet in Portrait automatically hides the Inspector bottom sheet, and tapping a 3D plot automatically closes the Management sheet — zero overlapping panels.
- **Placement Banner:** Full-width stacked card right below the Top HUD with wrapped validity text and side-by-side `44 px` **Confirm Build** and **Cancel** buttons.

### 2.3 Main Menu Responsive Adaptation (User-File Preservation)
- Implemented via a sibling `ResponsiveAdapter` node (`scripts/ui/main_menu_responsive.gd`) attached to `scenes/menus/main_menu.tscn`, preserving the user-owned uncommitted modification in `scripts/ui/main_menu.gd` untouched.
- Centers `HeroCard` with full responsive margins and `46 px` touch buttons in Portrait, dynamically wraps the Settings and Controls/Credits modal bodies in a `ScrollContainer`, clamps modal size inside safe-area bounds, and maps Android Back to close open modals.

---

## 3. Component Reuse & Tap Accessibility
- All 9 management screens, Inspector modes, Toast notifications, Celebration banners, Onboarding card, and Main Menu share a single component implementation adapted live via `PlatformManager.orientation_changed`.
- Hover-only desktop tooltips were paired with visible inline text (pricing strategy effects in Inspector, disabled research reasons, district stage requirements, and touch controls guide in Settings).
