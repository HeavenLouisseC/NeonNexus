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
- **5-Tier Procedural Building Evolution**: Every business transforms visually from Level 1 storefronts through Level 5 Landmark Skyscrapers complete with glowing neon spires and rotating holographic halo rings.
- **Dynamic Day / Dusk / Night Cycle**, animated neon hover-traffic along grand boulevards, floating 3D cash popups, and a rotating central Neon Nexus crystal monument.
- **Zero External Paid Dependencies**: 100% procedural 3D meshes and synthesized WAV sound effects generated inside Godot.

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
    audio/            # 8 synthesized procedural WAV SFX
    textures/         # Custom generated game icon
  resources/
    businesses/       # Drop custom BusinessDefinition .tres files here to extend catalog!
  scenes/
    main/game_main.tscn
    menus/main_menu.tscn
  scripts/
    core/             # GameState, BusinessCatalog, AudioManager, FormatUtils, GameMain
    economy/          # EconomyManager (simulation clock, P&L, supply chain)
    progression/      # ProgressionManager (research, stages, objectives, events, rivals)
    saving/           # SaveManager (versioned JSON save/load + autosave)
    buildings/        # BusinessDefinition, BuildingMeshBuilder, BuildingInstance
    city/             # CityWorld (48 plots, lighting, traffic, raycasting, ghost preview)
    camera/           # CityCamera (isometric smooth rig)
    ui/               # UITheme, GameHUD, InspectorPanel, ManagementPanels, FinanceChart, ToastManager, MainMenu
  tests/
    qa_verifier.gd    # Deterministic 7-test QA verification suite
```

### Extending With New Businesses
Create any `.tres` resource extending `BusinessDefinition` (`res://scripts/buildings/business_definition.gd`) and place it in `res://resources/businesses/`. `BusinessCatalog` automatically discovers and registers it at startup with zero economy code changes.

---

## Running & Exporting

1. Open `project.godot` in **Godot 4.7+** (or press **F5** in the Godot Editor).
2. The game boots directly into the animated 3D Main Menu (`res://scenes/menus/main_menu.tscn`).
3. A Windows Desktop export preset is preconfigured in `export_presets.cfg` (requires standard Godot 4.7 export templates installed in the editor to export an `.exe`).

## Known Limitations
- Audio uses procedural synthesized SFX without a looping music track so the repository remains lightweight and 100% self-contained.
- Export binaries require Godot 4.7 export templates to be installed locally via **Editor -> Manage Export Templates**.
