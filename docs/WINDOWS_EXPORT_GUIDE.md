# NEON NEXUS: Billionaire City — Windows Desktop Export Guide

**Engine Version:** Godot `4.7.2-stable` (`GL Compatibility`, `x86_64`)  
**Export Presets File:** `export_presets.cfg`

---

## 1. Prerequisites
1. **Godot Engine `4.7.2-stable` (Windows x86_64)** — both the GUI editor (`Godot_v4.7.2-stable_win64.exe`) and console executable (`Godot_v4.7.2-stable_win64_console.exe`).
2. **Matching Official Export Templates (`4.7.2.stable`)** installed at:
   `%APPDATA%\Godot\export_templates\4.7.2.stable\`
   Required Windows files:
   - `version.txt` (`4.7.2.stable`)
   - `windows_debug_x86_64.exe` & `windows_debug_x86_64_console.exe`
   - `windows_release_x86_64.exe` & `windows_release_x86_64_console.exe`
   Install via **Godot Editor -> Editor -> Manage Export Templates -> Download and Install**.

---

## 2. Configured Windows Presets (`export_presets.cfg`)

| Preset Name | Export Mode | Output Path | Console Wrapper | Purpose |
|---|---|---|---|---|
| `Windows Desktop (Debug)` | `--export-debug` | `builds/windows/debug/NeonNexus.exe` | Enabled (`NeonNexus.console.exe`) | Local debugging, log diagnostics, QA testing |
| `Windows Desktop (Release)` | `--export-release` | `builds/windows/release/NeonNexus.exe` | Disabled (GUI-only) | Clean standalone player distribution |

### Key Shared Configuration
- **Product Name:** `NEON NEXUS: Billionaire City`
- **Architecture:** `x86_64` (`AMD64`)
- **Renderer:** `gl_compatibility` (preserved untouched)
- **VRAM Texture Compression:** `s3tc_bptc = true`
- **Pack Format:** External companion `.pck` (`binary_format/embed_pck = false` -> produces `NeonNexus.exe` + `NeonNexus.pck`)
- **Resource Exclusion Filter:**
  `tests/*,tools/*,docs/*,assets/blender_sources/*,ROADMAP.md,DEVELOPMENT_LOG.md,README.md,PHASE_*.md,.mcp.json`
  *(Note: `addons/godot_mcp_toolkit/*` is intentionally kept included because `MCPRuntimeServer` is a registered autoload that safely self-disables in exported builds.)*

---

## 3. How to Export

### Option A — Repeatable Build Scripts (Recommended)
Run from the repository root (or double-click in File Explorer):
```bat
tools\export_windows_debug.bat
tools\export_windows_release.bat
```
If Godot is installed in a custom directory, set `GODOT_EXE` first:
```powershell
$env:GODOT_EXE = "C:\Path\To\Godot_v4.7.2-stable_win64_console.exe"
.\tools\export_windows_release.bat
```

### Option B — Direct Godot CLI
```powershell
$env:GODOT_MCP_RUNTIME = "0"
godot --headless --path . --export-debug "Windows Desktop (Debug)" "builds/windows/debug/NeonNexus.exe"
godot --headless --path . --export-release "Windows Desktop (Release)" "builds/windows/release/NeonNexus.exe"
```

### Option C — Godot Editor GUI
1. If Godot Editor was already open before pulling `export_presets.cfg` updates, close and reopen the project so the editor loads the latest presets from disk.
2. Open **Project -> Export...**.
3. Select **Windows Desktop (Debug)** or **Windows Desktop (Release)** and click **Export Project...**.

---

## 4. Packaging & Standalone Verification
Distribute both files from `builds/windows/release/` together in a `.zip` archive:
- `NeonNexus.exe` (`~109.1 MB`)
- `NeonNexus.pck` (`~1.20 MB`)

Verify by copying that folder anywhere outside the Git repository and launching `NeonNexus.exe`:
- Main Menu loads over the animated 3D skyline with zero missing textures or models (`31/31` `.glb` imports, `26` compiled `.gdc` scripts, `2` main scenes packed; `0` dev/test files).
- Save data is stored in `%APPDATA%\Godot\app_userdata\NEON NEXUS Billionaire City\saves\` independently of the installation folder.

---

## 5. Optional Windows Executable Icon Embedding (`rcedit`)
The game window and taskbar icon automatically display `res://assets/textures/neon_nexus_icon.png`. Embedding a custom `.ico` directly into the `.exe` File Explorer icon is optional and requires:
1. Downloading `rcedit-x64.exe` and setting its path in **Editor -> Editor Settings -> Export -> Windows -> rcedit**.
2. Providing a `.ico` asset in `application/icon` on the Windows presets.
Leaving `application/icon=""` ensures builds succeed cleanly on any machine without requiring `rcedit`.
