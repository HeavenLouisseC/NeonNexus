# NEON NEXUS: BILLIONAIRE CITY — Development Roadmap

## Project Environment
- **Engine**: Godot 4.7.2-stable (`gl_compatibility`, Jolt Physics)
- **MCP Integration**: Godot MCP Toolkit (`godot_mcp_toolkit` + `@npgamedev/godot-mcp-server`) — Connected & Verified
- **Viewport**: 1600x900 (`canvas_items`, `expand`)

---

## Implementation Status

- [x] **Phase 0 — Project Audit**: Verified workspace, Godot 4.7.2 editor, live MCP connection on port 6550, and activated `input_map`, `lsp_code_analysis`, `placeholders`, and `debugger` tool groups.
- [x] **Phase 1 — Foundation**: Modular folder hierarchy, 12 bound InputMap actions, 6 strictly acyclic autoload singletons (`BusinessCatalog`, `AudioManager`, `GameState`, `ProgressionManager`, `EconomyManager`, `SaveManager`), procedural stylized 3D city environment, and smooth isometric camera controller.
- [x] **Phase 2 — City Building System**: 4-district / 48-plot interactive grid system, raycast hover & selection, translucent holographic placement ghost preview, invalid placement & overlap guards, land purchasing, and procedural multi-level 3D low-poly architecture for all 23 business types across 7 categories.
- [x] **Phase 3 — Economy Simulation**: Real hourly & daily revenue/expense engine, interconnected city population, demand, supply chain & logistics bonuses, Nexus Credit Bank loans, pause/1x/2x/4x simulation clock, live HUD, and custom-drawn 2D financial history chart.
- [x] **Phase 4 — Business & Employee Management**: Candidate recruitment marketplace, skill levels 1–5, employee training, per-building assignment & peak staffing safeguards, 5-level visual upgrades with spring animations, and right-side Business/Plot Inspector.
- [x] **Phase 5 — Progression, Research & Rivals**: 6 progression stages, 16-technology Research Tree across 7 categories with real gameplay modifiers, 14 dynamic Objectives, 12 Achievements, 6 Random Economic Events, Special Business Contracts, and 3 AI Rival Corporations with buyout mechanics.
- [x] **Phase 6 — Persistence**: Versioned JSON Save/Load system (`SAVE_VERSION = 1`), autosave every 5 game days, strict validation, and zero-duplication state hydration.
- [x] **Phase 7 — Visual & Audio Polish**: Dynamic Day/Dusk/Night lighting cycle, animated low-poly neon traffic, floating 3D cash popups, 8 procedural WAV SFX, cohesive dark cyber-finance UI theme, animated toast stack, and interactive Founder's Quick-Start onboarding card.
- [x] **Phase 8 — QA & Optimization**: Built `QAVerifier` deterministic 7-test suite (7/7 PASS, `err=0.00`), verified camera input simulation, fixed `ToastManager` synchronous loop bug, fixed `GameHUD` script binding, added peak staffing safeguard, visually verified live gameplay & menu screenshots, and achieved clean project diagnostics.
- [x] **Phase 9 — Final Release Preparation**: Animated 3D Main Menu (`main_menu.tscn`) with Continue/New Game/Settings/Controls & Credits, custom generated icon (`neon_nexus_icon.png`), `export_presets.cfg`, `README.md`, `ROADMAP.md`, and `DEVELOPMENT_LOG.md`.
- [x] **Phase 10 — Commercial Game Quality Audit & Polish**:
  - Centralized economy balance into `EconomyConfig` (`res://scripts/economy/economy_config.gd`): all 23 businesses now require staffing to profit (eliminating zero-worker free profits), realistic 4–7 day early/mid payback curves, flagship landmark caps (`max_instances` on Tech HQ, Investment Firm, Corporate HQ), capped finance synergy (`+100%`), logistic tapered rival growth (`4.5x` ceiling), and cash-deficit alerts.
  - Visual & 3D architecture overhaul: removed detached Lv4–5 corner poles, replaced blocky Tech crowns with glass penthouse fins, added handcrafted Lv1 rooftop HVAC/signage & side windows, illuminated plaza crosswalks, perimeter greenery, Harbor waterfront cranes, and brighter sunlit daytime lighting.
  - UI & Interaction polish: moved Toasts to top-center (zero Inspector overlap), added clickable Active Market Event HUD pill, negative-cash red indicator, non-interrupting panel refresh logic (fixing slider/dropdown interruptions), live Settings slider labels + SFX slider, Assigned Team mini-roster & upgrade staff preview in Inspector, formatted/sorted Objectives, staffing badges in Employee dropdown, and tightened Main Menu Hero Card.
  - Performance optimization: shared unit mesh & material caching in `BuildingMeshBuilder` and `CityWorld`, immediate `remove_child` cleanup on building rebuilds, and throttled `time_updated` signal emissions (~80% reduction in 60Hz signal churn).
  - Full regression verification: **22/22 scripts clean** (`0` errors, `0` warnings), **9/9 deterministic QA tests PASS**, 60.0 FPS verified on Intel Iris Xe under 24-building heavy stress load.
