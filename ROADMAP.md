# NEON NEXUS: BILLIONAIRE CITY — Development Roadmap

## Project Environment
- **Engine**: Godot 4.7.2-stable (`gl_compatibility`, Jolt Physics)
- **MCP Integration**: Godot MCP Toolkit (`godot_mcp_toolkit` + `@npgamedev/godot-mcp-server`)
- **Viewport**: 1600x900 (`canvas_items`, `expand`)
- **Current Branch**: `feat/phase-11-living-city`

---

## Implementation Status

- [x] **Phase 0 — Project Audit**: Verified workspace, Godot 4.7.2 editor, MCP integration, and project configuration.
- [x] **Phase 1 — Foundation**: Modular folder hierarchy, 12 bound InputMap actions, 6 strictly acyclic autoload singletons, procedural stylized 3D city environment, and smooth isometric camera controller.
- [x] **Phase 2 — City Building System**: 4-district / 48-plot interactive grid system, raycast hover & selection, translucent holographic placement ghost preview, invalid placement & overlap guards, land purchasing, and procedural multi-level 3D low-poly architecture for all 23 business types across 7 categories.
- [x] **Phase 3 — Economy Simulation**: Real hourly & daily revenue/expense engine, interconnected city population, demand, supply chain & logistics bonuses, Nexus Credit Bank loans, pause/1x/2x/4x simulation clock, live HUD, and custom-drawn 2D financial history chart.
- [x] **Phase 4 — Business & Employee Management**: Candidate recruitment marketplace, skill levels 1–5, employee training, per-building assignment & peak staffing safeguards, 5-level visual upgrades with spring animations, and right-side Business/Plot Inspector.
- [x] **Phase 5 — Progression, Research & Rivals**: 6 progression stages, 16-technology Research Tree across 7 categories with real gameplay modifiers, 14 dynamic Objectives, 12 Achievements, 6 Random Economic Events, Special Business Contracts, and 3 AI Rival Corporations with buyout mechanics.
- [x] **Phase 6 — Persistence**: Versioned JSON Save/Load system (`SAVE_VERSION = 1`), autosave every 5 game days, strict validation, and zero-duplication state hydration.
- [x] **Phase 7 — Visual & Audio Polish**: Dynamic Day/Dusk/Night lighting cycle, floating 3D cash popups, procedural SFX, dark cyber-finance UI theme, animated toast stack, and interactive Founder's Quick-Start onboarding card.
- [x] **Phase 8 — QA & Optimization**: Deterministic QA verifier, camera input simulation, bug fixes, and clean project diagnostics.
- [x] **Phase 9 — Final Release Preparation**: Animated 3D Main Menu, Settings, Controls & Credits, custom icon, Windows export preset, and project documentation.
- [x] **Phase 10 — Commercial Game Quality Audit & Polish**: Centralized `EconomyConfig`, unstaffed-loss staffing pressure, flagship landmark caps, tapered rival growth, Inspector overflow fix (`clip_contents` + wrapped district card), shared mesh/material caching, top-center non-overlapping toasts, and Active Market Event HUD pill.
- [x] **Phase 11 — The Living City Experience & Release Engineering**:
  - **Living City Simulation (`LivingCitySim`)**: Zero-physics MultiMesh-batched environmental life (~11 total draw calls): up to 84 animated walking pedestrians (varied outfits, stride bobbing, plaza strolls, lane offsets, and customer visits into active businesses), up to 44 multi-class road vehicles (Cyber-Sedans, Executive SUVs, Metro Transit Shuttles, Industrial Delivery Vans with glowing headlights/taillights and Central Plaza Roundabout navigation), pooled factory smokestack steam puffs, and autonomous warehouse delivery drones.
  - **Building & District Identity**: Added Retail framed glass entrances & bollards, Hospitality patio umbrellas & warm lanterns, Industrial pressurized tanks & rotating rooftop exhaust turbines, Entertainment neon beacon prisms, Tech quantum scanner dishes, Financial entrance colonnade pillars, Residential eco-planters, plus 4 distinct district decoration themes (Neon Quarter benches/pylons, Harbor Industrial shipping containers/floodlights/cranes, Midtown Plaza magenta holo-billboards, Apex Tech Spire glass transit shelters).
  - **Dynamic Day/Dusk/Night Illumination**: Real-time O(1) shared-material emission scaling for warm windows, neon signs, streetlamps, and vehicle headlights across Day, Dusk, and Night.
  - **Player Feedback & Game Feel**: Land purchase & district unlock expanding pulse rings, smooth camera focus on district unlocks, golden upgrade shockwave + celebration sparkles, and animated Achievement/Stage showcase banner.
  - **4-Channel Procedural Audio**: Pure-GDScript PCM synthesizer (`ProceduralAudio`) adding seamless looping chill synthwave music, warm city/traffic ambience, and 4 additional interaction SFX (`land_buy`, `hire`, `district`, `menu_transition`) with independent Master, Music, SFX, and City Ambience sliders.
  - **Density Controls & Release Engineering**: Low / Medium / High Living City density setting + VFX toggle (`60.0 FPS` steady on Medium, `58.0 FPS` on High at `104.5 MB` static RAM on Intel Iris Xe), fixed `export_presets.cfg` autoload runtime exclusion safety, audited missing Godot 4.7.2 export templates, and verified **12/12 QA tests PASS** + 5 rendered 1600x900 visual captures.
