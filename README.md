# NEON NEXUS: BILLIONAIRE CITY

A stylized low-poly 3D isometric business empire and city-building tycoon built in **Godot 4.7** using GDScript and the **Godot MCP Toolkit by NPGameDev**.

Start as a small entrepreneur with `$18,000` and a single downtown parcel in **Neon Quarter**, then expand across 4 specialized city districts into a multi-sector corporate superpower.

---

## Key Features

### Stylized Low-Poly 3D City
- **4 Specialized Districts & 48 Interactive Plots**:
  - **Neon Quarter** (Starter): +10% Retail & Civic performance
  - **Harbor Industrial**: +20% Industrial output & revenue
  - **Midtown Plaza**: +20% Food & Entertainment demand
  - **Apex Tech Spire**: +25% Technology & Financial yield
- **Blender-to-Godot 3D Asset Pipeline (`assets/3d/` + `AssetRegistry`)**: **31 custom Futuristic Low-Poly Neo-Urbanism `.glb` models** authored in **Blender 5.2.3 LTS** (zero bitmap textures):
  - **All 10 Building Categories (23 / 23 Businesses)**: Retail, Hospitality Bistro, Industrial Factory, Logistics Warehouse, Hydroponic Farm, Entertainment Venue, Technology HQ, Financial Bank, Corporate HQ, and Residential — each with 5 modular upgrade tiers.
  - **4 MultiMesh Road Vehicle Classes**: Cyber Sedan, Executive SUV, Metro Transit Shuttle, and Industrial Delivery Van.
  - **Stylized Pedestrians**: MultiMesh modular commuter kit (`+0` extra draw calls) plus a 24-frame looping `WalkCycle` reference character.
  - **11 Environment & District Props + 4 Batched Distant Skyline Archetypes**: Batched streetlamps & hex tree planters, Harbor Ship-to-Shore gantry cranes, container reach-stackers, freight floodlight towers, corrugated shipping containers, benches, holo-kiosks, transit shelters, district pylons, the animated Central Nexus Monument, and 4 district-themed distant bay skyline silhouettes.
- **Mandatory Procedural Fallbacks**: `AssetRegistry` (`scripts/core/asset_registry.gd`) automatically falls back to Phase 11 procedural geometry if any optional `.glb` asset is missing or disabled, preserving 100% playability and bit-for-bit identical economy simulation.
- **5-Tier Building Evolution**: Every business transforms visually from Level 1 storefronts through Level 5 Landmark Skyscrapers complete with glowing perimeter neon collars, operational rotors, and rotating holographic halo rings.
- **Living City Environmental Simulation (`LivingCitySim`)**: Zero-physics MultiMesh-batched urban life: up to 84 stylized walking pedestrians (varied outfits, hip-pivoted stride animation, plaza promenade strolls, and dynamic visits into active businesses), up to 44 custom 4-class road vehicles navigating smoothly around the Central Plaza Roundabout, rising factory smokestack steam puffs, and autonomous warehouse delivery drones.
- **4 Distinct District Personalities**: Neon Quarter cantilevered benches & cyan gateway pylons, Harbor Industrial waterfront cranes, corrugated shipping containers & amber floodlights, Midtown Plaza magenta holo-billboard kiosks, and Apex Tech Spire sleek glass smart transit shelters.
- **Dynamic Day / Dusk / Night Illumination**: Real-time O(1) shared-material emission scaling dims streetlights at noon and illuminates warm interior windows, vibrant neon signs, streetlamps, and vehicle headlights as dusk and night fall across both custom `.glb` and procedural geometry.
- **4-Channel Procedural Audio & Configurable Density**: Pure-GDScript PCM synthesizer (`ProceduralAudio`) delivering a seamless looping chill synthwave soundtrack, warm city/traffic ambience, and 12 interaction SFX with independent **Master, Music, SFX, and City Ambience** volume sliders plus **Low / Medium / High** Living City density and **Visual Effects** toggles.
- **Zero External Paid Dependencies**: All 3D models (`tools/blender/neon_nexus_master_assets.blend` -> `.glb`, zero bitmap textures) and synthesized audio are self-contained inside the repository.

### Interconnected Economic Simulation
- **23 Data-Driven Businesses** across all 7 categories:
  - **Retail**: Convenience Store, Supermarket, Electronics Store, Shopping Mall
  - **Food & Hospitality**: Coffee Shop, Bistro Restaurant, Fast Food Hub, Neon Grand Hotel
  - **Industrial**: Hydroponic Farm, Food Processing Plant, Manufacturing Plant, Logistics Warehouse
  - **Entertainment**: Cyber Arcade, Holo Cinema, Entertainment Complex
  - **Technology**: Research Laboratory, Software Studio, Robotics Factory, Technology HQ
  - **Financial**: Nexus Bank, Investment Firm, Corporate HQ
  - **Civic**: Neon Residence (expands city population & workforce capacity)
- **Centralized Economy Balance (`EconomyConfig`)**: Revenue, maintenance, production/ingredient costs, employee wages, property upkeep, customer demand, supply chain coverage, logistics/automation/finance synergy caps, flagship landmark caps (`Tech HQ`, `Investment Firm`, `Corporate HQ`), unstaffed-loss pressure (making staffing genuinely meaningful), cash-deficit alerts, and tapered rival valuations are all tuned from [economy_config.gd](file:///c:/Users/ASUS/Documents/GitHub/NeonNexus/scripts/economy/economy_config.gd).
- **Live 2D Financial Chart**: Custom-drawn daily Revenue, Expenses, and Net Profit history graph plus full P&L statement and **Nexus Credit Bank** loans.

### Workforce, Progression, Events & Rivals
- **Employee Management**: Recruitment marketplace, skill levels 1–5, building assignment, employee training, peak staffing safeguards, and workforce capacity expansion.
- **16-Technology Research Tree** spanning Business Efficiency, Manufacturing, Logistics, Marketing, Automation, Advanced Architecture, and Financial Management.
- **6 Progression Stages** (Startup Entrepreneur -> Economic Legend), **14 Claimable Objectives**, and **12 Achievements**.
- **Dynamic Market Events**, **Special Business Contracts**, and **3 AI Rival Corporations** you can acquire via hostile buyouts for permanent sector revenue boosts.

### Persistence & Settings
- **Versioned JSON Save/Load** (`user://saves/empire_save.json` + automatic backup every 5 game days to `user://saves/autosave.json`) with schema validation and full state reset preventing entity duplication.
- Persistent user settings (`user://settings.cfg`) for audio volume, day/night cycle, autosave, and camera sensitivity.

---

## Controls

| Action | Input |
| :--- | :--- |
| Pan Camera | `W` `A` `S` `D`, Arrow Keys, or Middle/Right-Mouse Drag |
| Rotate Camera | `Q` / `E` |
| Zoom In / Out | Mouse Wheel |
| Reset Camera View | `R` |
| Select Plot / Inspect Building | Left-Click |
| Confirm Construction (Placement Mode) | Left-Click on green owned plot |
| Cancel Placement / Close Drawer | Right-Click or `Esc` |
| Pause / Resume Simulation | `Space` |
| Simulation Speed `1x` / `2x` / `4x` | `1` / `2` / `3` |

---

## Project Architecture

```text
res://
  assets/
    3d/               # 31 custom Blender-exported .glb assets (10 buildings, 4 vehicles, 2 characters, 11 props, 4 skyline archetypes)
    audio/            # 8 synthesized procedural WAV SFX
    textures/         # Custom generated game icon
  resources/
    businesses/       # Drop custom BusinessDefinition .tres files here to extend catalog!
  scenes/
    main/game_main.tscn
    menus/main_menu.tscn
  scripts/
    core/             # AssetRegistry, GameState, BusinessCatalog, AudioManager, ProceduralAudio, FormatUtils, GameMain
    economy/          # EconomyConfig, EconomyManager (simulation clock, P&L, supply chain)
    progression/      # ProgressionManager (research, stages, objectives, events, rivals)
    saving/           # SaveManager (versioned JSON save/load + autosave)
    buildings/        # BusinessDefinition, BuildingMeshBuilder (GLB + procedural fallback), BuildingInstance
    city/             # CityWorld (48 plots, 4 district themes, Harbor machinery, batched skyline, lighting, VFX), LivingCitySim
    camera/           # CityCamera (isometric smooth rig)
    ui/               # UITheme, GameHUD, InspectorPanel, ManagementPanels, FinanceChart, ToastManager, MainMenu
  tests/
    qa_verifier.gd    # Deterministic 19-test QA verification suite (incl. all 23 businesses, Harbor/skyline & fallback parity)
    phase11_visual_runner.tscn # Phase 11 automated visual capture & density benchmark runner
    phase12_visual_runner.tscn # Phase 12 full-city visual QA & benchmark runner
    phase13_visual_runner.tscn # Phase 13 portable visual QA & benchmark runner
  tools/
    blender/          # Master Blender source (neon_nexus_master_assets.blend, Godot-ignored via .gdignore)
```

### Extending With New Businesses
Create any `.tres` resource extending `BusinessDefinition` (`res://scripts/buildings/business_definition.gd`) and place it in `res://resources/businesses/`. `BusinessCatalog` automatically discovers and registers it at startup with zero economy code changes.

---

## Running & Exporting (Windows Desktop)

1. Open `project.godot` in **Godot 4.7.2+** (or press **F5** in the Godot Editor).
2. The game boots directly into the animated 3D Main Menu (`res://scenes/menus/main_menu.tscn`).
3. A Windows Desktop export preset is preconfigured in [export_presets.cfg](file:///c:/Users/ASUS/Documents/GitHub/NeonNexus/export_presets.cfg) targeting `build/NeonNexus.exe`.
4. **Installing Export Templates (Required Before Exporting `.exe`)**:
   - In the Godot 4.7.2 Editor, go to **Editor -> Manage Export Templates -> Download and Install** (for `4.7.2.stable`), which populates:
     - `%APPDATA%\Godot\export_templates\4.7.2.stable\windows_debug_x86_64.exe`
     - `%APPDATA%\Godot\export_templates\4.7.2.stable\windows_release_x86_64.exe`
   - Once installed, export via **Project -> Export -> Windows Desktop -> Export Project** or CLI:
     `godot --headless --path . --export-release "Windows Desktop" build/NeonNexus.exe`

## Known Limitations
- Windows `.exe` export requires downloading the official Godot `4.7.2.stable` export templates locally (not installed in `%APPDATA%\Godot\export_templates` during Phase 11 audit).
- Optional `.ico` native executable icon embedding is left blank in `export_presets.cfg` so exports succeed cleanly without requiring `rcedit`; the in-window & taskbar icon uses `res://assets/textures/neon_nexus_icon.png`.
