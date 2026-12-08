# Installing NEON NEXUS: Billionaire City on Windows (v1.0.0)

This guide explains how to download, verify, extract, and play **NEON NEXUS: Billionaire City** on a 64-bit Windows PC. No installer wizard or Godot Editor is required.

---

## System Requirements

| Component | Minimum | Recommended |
|---|---|---|
| Operating System | Windows 10 (64-bit) | Windows 11 (64-bit) |
| Processor | Dual-core 64-bit (`x86_64`) | Quad-core 64-bit (`x86_64`) |
| Graphics | OpenGL 3.3 compatible GPU | Intel Iris Xe / dedicated OpenGL 3.3+ GPU |
| Memory (RAM) | 4 GB | 8 GB or more |
| Disk Space | 150 MB free | 250 MB free |

---

## Step-by-Step Installation

1. **Download the Release Package**
   - Go to the [GitHub Releases](https://github.com/HeavenLouisseC/NeonNexus/releases) page for `v1.0.0`.
   - Download **`NeonNexus-Windows-x64-v1.0.0.zip`** (and optionally **`SHA256SUMS.txt`**).

2. **(Optional) Verify the Download Checksum**
   Open PowerShell in your `Downloads` folder and run:
   ```powershell
   Get-FileHash -Algorithm SHA256 .\NeonNexus-Windows-x64-v1.0.0.zip
   ```
   Compare the printed SHA-256 hash against the value listed inside `SHA256SUMS.txt`.

3. **Extract the Entire Archive**
   - Right-click `NeonNexus-Windows-x64-v1.0.0.zip` and choose **Extract All...**.
   - Extract to a permanent folder such as `C:\Games\NeonNexus\`.
   - **Important:** Do **not** run `NeonNexus.exe` directly from inside the ZIP preview window, and always keep `NeonNexus.exe` and `NeonNexus.pck` together in the same folder.

4. **Launch the Game**
   - Open the extracted folder and double-click **`NeonNexus.exe`**.
   - **Windows SmartScreen Notice:** Because this indie release is not signed with a paid Authenticode certificate, Windows Defender SmartScreen may display *"Windows protected your PC"* on first run. If you verified the download from the official GitHub Release and `SHA256SUMS.txt`, click **More info** -> **Run anyway**.

---

## Controls Quick Reference

| Action | Input |
|---|---|
| Pan Camera | `W` `A` `S` `D`, Arrow Keys, or Middle/Right-Mouse Drag |
| Rotate Camera | `Q` / `E` |
| Zoom In / Out | Mouse Wheel |
| Reset Camera | `R` |
| Select / Construct | Left-Click |
| Cancel / Close Panel | Right-Click or `Esc` |
| Pause / Resume Simulation | `Space` |
| Simulation Speed (`1x` / `2x` / `4x`) | `1` / `2` / `3` |

---

## Save Files & Uninstalling

- **Save Data Location:** `%APPDATA%\Godot\app_userdata\NEON NEXUS Billionaire City\` (`saves\empire_save.json`, `saves\autosave.json`, `settings.cfg`).
- **To Uninstall:** Delete the extracted game folder (and optionally delete the save folder above). No Windows Registry entries are created.

---

## Troubleshooting

- **"Could not find game data / PCK" error:** Ensure you extracted the full ZIP and kept `NeonNexus.pck` in the exact same folder as `NeonNexus.exe`.
- **Low FPS on older integrated GPUs:** Open **Settings** (Main Menu or bottom dock) and switch **Living City Density / Graphics** to **Low**.
- **Audio sliders:** Adjust **Master**, **Music**, **SFX**, and **City Ambience** independently in **Settings**.
