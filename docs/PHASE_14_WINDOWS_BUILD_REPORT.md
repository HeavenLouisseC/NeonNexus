# NEON NEXUS — Phase 14 Windows Standalone Release Build Report

## 1. Export Configuration Audit

- **Preset Name**: `Windows Desktop` (`export_presets.cfg`)
- **Target Platform**: Windows x86_64 (`binary_format/architecture="x86_64"`)
- **Renderer**: `GL Compatibility` (`OpenGL 3.3.0`)
- **Engine Version**: Godot `4.7.2-stable` official (`ed1daf0bf`)
- **Export Templates Installed**: Official Godot `4.7.2-stable` Windows x86_64 templates (`version.txt`, `windows_release_x86_64.exe`, `windows_release_x86_64_console.exe`, `windows_debug_x86_64.exe`, `windows_debug_x86_64_console.exe`) installed in `%APPDATA%\Godot\export_templates\4.7.2.stable\` and CRC32-verified against the official GitHub release archive (`Godot_v4.7.2-stable_export_templates.tpz`).
- **Output Directory**: `builds/windows/` (ignored in `.gitignore` so large release binaries are not tracked in Git).
- **Packaging Exclusions (`exclude_filter`)**:
  `tests/*,tools/*,docs/*,assets/blender_sources/*,ROADMAP.md,DEVELOPMENT_LOG.md,README.md,PHASE_*.md,.mcp.json`
- **Editor Addon Safety**: `MCPRuntimeServer` automatically self-terminates when `not OS.has_feature("editor")`, and the toolkit's built-in export plugin strips editor-only scripts cleanly during export.

---

## 2. Export Command & Build Artifacts

Export command executed from `<project-root>`:

```powershell
$env:GODOT_MCP_RUNTIME='0'
godot --headless --path . --export-release "Windows Desktop" "builds/windows/NeonNexus.exe"
```

- **Export Exit Code**: `0` (102 packing steps completed in ~13 s, zero errors, zero missing resource warnings).

| Artifact | Size (Bytes) | Size (MB) | Contents |
|---|---:|---:|---|
| `builds/windows/NeonNexus.exe` | `109,134,336` | `104.08 MB` | Official Godot 4.7.2 x86_64 Release Windows executable with embedded metadata (`NEON NEXUS: Billionaire City`, v1.0.0.0) |
| `builds/windows/NeonNexus.pck` | `1,120,956` | `1.07 MB` | Packed scenes (`main_menu`, `game_main`), compiled `.gdc` scripts, all 31 imported Blender `.glb` `.scn` assets, 12 audio `.sample` assets, and UI/icon textures |
| **Total Distributable Footprint** | **`110,255,292`** | **`105.15 MB`** | Self-contained Windows release folder (copy `NeonNexus.exe` + `NeonNexus.pck` together) |

### Asset Inclusion Verification

Confirmed directly in the `savepack` export manifest:
- **Buildings (10/10 GLBs)**: retail, hospitality bistro, industrial factory, entertainment venue, tech HQ, financial bank, corporate HQ, warehouse, industrial farm, residential.
- **Vehicles & Characters (6/6 GLBs)**: sedan, executive SUV, metro shuttle, delivery van, pedestrian kit, pedestrian citizen.
- **Districts, Harbor & Skyline (15/15 GLBs)**: Nexus monument, district pylon, streetlamp, tree planter, bench, holo-kiosk, transit shelter, shipping container, harbor crane, container stacker, harbor loading equipment, plus all 4 skyline archetypes (`apex_spire`, `midtown_tower`, `residential_block`, `industrial_complex`).
- **Exclusions Confirmed**: Zero files from `tests/`, `tools/`, `docs/`, `assets/blender_sources/`, or Phase markdown reports were included in `NeonNexus.pck`.

---

## 3. Standalone Runtime Launch Verification

Launched `builds/windows/NeonNexus.exe` directly from `builds/windows/` (no Godot editor, no headless flag — real GPU window rendering):

1. **180-Frame Clean Launch Smoke Test**:
   - Command: `NeonNexus.exe --log-file standalone_launch.log --quit-after 180`
   - Exit Code: **`0`**
   - GPU / Renderer Log:
     ```
     Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org
     OpenGL API 3.3.0 - Build 31.0.101.4255 - Compatibility - Using Device: Intel - Intel(R) Iris(R) Xe Graphics
     ```
   - Script Errors / Warnings / Missing Assets: **`0`**
2. **300-Frame Runtime Stability & Working-Set Check**:
   - Command: `NeonNexus.exe --log-file standalone_verify.log --quit-after 300`
   - Exit Code: **`0`**
   - Total Runtime (boot + 300 rendered frames of Main Menu live 15-building 3D demo city + `LivingCitySim` + audio): **`7.75 s`** (~2.7 s boot + 5.0 s at 60 FPS)
   - Process Working Set Memory: **`340.6 MB`**
   - Script Errors / Warnings: **`0`**
3. **Release Template Security Check**:
   - Passing arbitrary scene paths via CLI (`res://scenes/main/game_main.tscn`) is cleanly rejected by the official release template (`disable_path_overrides=yes`), confirming production release hardening.

---

## 4. Distribution & Reproduction Notes

To distribute or archive the build, zip the contents of `builds/windows/` (`NeonNexus.exe` + `NeonNexus.pck`) keeping both files in the same directory. Save files and user settings are written strictly to Godot's standard Windows user directory (`%APPDATA%\Godot\app_userdata\NEON NEXUS_ Billionaire City\`), keeping the installation folder read-only friendly.
