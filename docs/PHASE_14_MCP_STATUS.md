# NEON NEXUS — Phase 14 MCP Connectivity & Port Audit

## Summary

| MCP Server | Transport / Endpoint | Status During Phase 14 | Notes |
|---|---|---|---|
| **Blender MCP** | `127.0.0.1:9876` (Blender 5.2.3 LTS, addon v2.3) | **Connected & Verified** | Live scene/status queries succeed; no new 3D assets required in Phase 14. |
| **Godot MCP Toolkit** (`@npgamedev/godot-mcp-server@1.1.2`) | WebSocket (`127.0.0.1:6550–6560` scanned band) | **Editor Live on `6551` / Client Dialed `6550` (`ECONNREFUSED`)** | Root cause diagnosed via toolkit registry & docs; live editor process preserved untouched. |

---

## Root-Cause Diagnosis (`6550` vs `6551`)

1. **Observed Listener State**:
   - The running Godot 4.7.2 stable Editor (`--editor` on this project) has the Godot MCP Toolkit editor plugin active and bound to **`127.0.0.1:6551`**, which is inside the toolkit's default scanned editor port range (`6550–6560` defined in `addons/godot_mcp_toolkit/transport/mcp_server.gd`).
2. **Observed Client Error**:
   - Calling `godot-mcp-toolkit` tools (`project_get_settings`) returned:
     `CONNECT_FAILED: WebSocket error: connect ECONNREFUSED 127.0.0.1:6550`
3. **Observed Project Config (`.mcp.json`)**:
   - `.mcp.json` launches `npx -y @npgamedev/godot-mcp-server@1.1.2` in **Scanned Mode** (no `GODOT_MCP_EDITOR_PORT` pin).
   - In Scanned Mode, the editor plugin scans `6550–6560`, binds the first free port, and publishes its active port to the machine-wide registry at `%APPDATA%\godot-mcp-toolkit\projects.json` (and `%APPDATA%\godot-mcp-toolkit\entries\`). The Node MCP server reads that registry to discover the active port automatically.
4. **Verified Registry Desync**:
   - Inspection of `%APPDATA%\godot-mcp-toolkit\projects.json` and `%APPDATA%\godot-mcp-toolkit\entries\` revealed that the project entry contained `"port": -1` (no active editor entry file) and only a Mode-B runtime entry (`runtime_port: 6570`), which is written whenever `godot` runs a project scene/test without `GODOT_MCP_RUNTIME=0`.
   - Because no editor port was published in `projects.json`, `@npgamedev/godot-mcp-server@1.1.2` fell back to dialing the default base port **`127.0.0.1:6550`**, while the still-open editor remained listening on **`127.0.0.1:6551`**.

---

## Configuration Decision & Non-Destructive Preservation

- **Preserved `.mcp.json` in Scanned Mode**: As documented in [`addons/godot_mcp_toolkit/docs/advanced_configuration.md`](../addons/godot_mcp_toolkit/docs/advanced_configuration.md) (*"Listen ports — An environment variable is not a sync channel"*), pinning `GODOT_MCP_EDITOR_PORT=6551` inside `.mcp.json` applies **only** to the MCP server process and is **not** inherited by a GUI-launched Godot Editor on Windows. Hardcoding `6551` in `.mcp.json` would therefore break auto-discovery on the next clean editor launch when port `6550` is free.
- **Preserved Live Editor Process**: The user's running Godot 4.7.2 Editor session was intentionally neither terminated nor restarted, and the external machine-wide registry under `%APPDATA%\godot-mcp-toolkit\` was not manually tampered with.
- **Adopted `GODOT_MCP_RUNTIME=0` for All Headless Runs**: Per `advanced_configuration.md` (*"Keeping a run off the runtime channel"*), Phase 14 automated QA, benchmark, visual-capture, and export commands set `GODOT_MCP_RUNTIME=0` so CLI executions never bind a runtime port (`6570–6585`) or overwrite registry state.

---

## How to Reconnect Live Godot Editor MCP (User Steps)

1. **Recommended (Scanned Mode — zero config drift):**
   - In the open Godot Editor, toggle **Project → Project Settings → Plugins → Godot MCP Toolkit** off and back on (or restart the Godot Editor cleanly). This re-publishes the live editor port and auth token to `%APPDATA%\godot-mcp-toolkit\projects.json`.
   - Reconnect/reload the `godot-mcp-toolkit` MCP server in your IDE client.
2. **Optional (Pinned Port for Multi-Editor / CI Workflows):**
   - Launch both the Godot Editor and your MCP client from the same shell environment with `GODOT_MCP_EDITOR_PORT=6551` exported so both processes inherit the same pinned port.

---

## Phase 14 Verification Fallback Used

Because live Godot Editor MCP tools were unreachable on `6550`, all Phase 14 verification was executed directly against the exact installed **Godot 4.7.2 stable** engine binary using reproducible project scenes (`tests/phase14_benchmark_runner.tscn` and `tests/qa_verifier.gd`) with `GODOT_MCP_RUNTIME=0`, including real GPU-rendered `GL Compatibility` viewport benchmarking, `22/22` automated QA regression verification, and `12` rendered Visual QA captures.
