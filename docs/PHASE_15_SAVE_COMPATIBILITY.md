# NEON NEXUS — Phase 15 Save/Load & Data Compatibility Report

## 1. Save Format Versioning

- **Current Version**: `SaveManager.SAVE_VERSION = 2` (`scripts/saving/save_manager.gd`)
- **Minimum Supported Version**: `SaveManager.MIN_SUPPORTED_SAVE_VERSION = 1` (Phase 10–14 saves)
- **Storage Locations**:
  - Manual slot: `user://saves/empire_save.json`
  - Periodic autosave (every 5 in-game days): `user://saves/autosave.json`

---

## 2. Newly Persisted Phase 15 Fields (`v2`)

| Location | Field | Type | Default on `v1 -> v2` Migration |
|---|---|---|---|
| `state.buildings[i]` | `is_open` | `bool` | `true` (building operates normally) |
| `state.buildings[i]` | `pricing_tier` | `int` (`0..2`) | `1` (`Standard` pricing — exact Phase 14 parity) |
| `state` | `active_research` | `Dictionary` | `{}` (no active timed project) |
| `state` | `progression_history` | `Array[Dictionary]` | `[]` |
| `state` | `rival_feed` | `Array[String]` | `[]` |
| `state.rivals[i]` | `strategy`, `strategy_desc`, `base_pressure`, `max_pressure`, `player_share`, `active_pressure`, `presence_tier` | Hydrated from canonical rival profiles | Matched by `id`; saved `valuation` and `acquired` preserved verbatim; missing `nova_tech` added cleanly |

---

## 3. Non-Destructive `v1 -> v2` Migration Strategy

1. **In-Memory Migration Only**: `SaveManager.migrate_state(ver, raw_state)` upgrades `v1` payloads cleanly in memory without overwriting the user's original `v1` file on disk. The file is only updated to `v2` when the player explicitly saves.
2. **Pre-Mutation Validation (`GameState.validate_save_dict`)**:
   - Executed *before* `GameState.new_game(false)` is called inside `from_save_dict()`.
   - Verifies required `cash` and `day` fields, numeric types, finite non-`NaN`/non-`INF` values, `day >= 1`, and valid collection types (`Array` for `buildings`, `employees`, `unlocked_districts`; `Dictionary` for `active_research`).
   - If validation fails, `SaveManager.load_game()` aborts safely, displays a clear warning toast, and **leaves the currently loaded game completely untouched** (preventing corrupted data from silently becoming a blank Day 1 game).
3. **Reference Sanitization & Deduplication**:
   - Buildings with invalid `plot_id` or unknown `business_id` are ignored safely; valid building plots are marked owned; `level` clamped `[1, 5]`, `pricing_tier` clamped `[0, 2]`.
   - Employees with duplicate/empty `id` are deduplicated; `assigned_plot_id` pointing to a nonexistent/demolished building resets cleanly to `""` (unassigned); `skill`, `salary`, and `productivity` are clamped to valid bounds.
   - `unlocked_research` is deduplicated and filtered against `ProgressionManager.research_catalog`; invalid or already-completed `active_research` IDs are cleared safely.
   - `completed_objectives`, `claimed_objectives`, and `unlocked_achievements` are deduplicated on load so rewards can never be re-claimed.

---

## 4. Executed Compatibility Test Matrix (Automated QA Tests 7 & 29)

| Test Case | Result | Verified Behavior |
|---|:---:|---|
| 1. Save & reload fresh game | **PASS** | Exact state parity, zero entity duplication |
| 2. Double-load same save sequentially | **PASS** | Identical building, employee, research, and cash counts |
| 3. Save & reload rich Phase 15 `v2` progression | **PASS** | Persists `is_open=false`, `pricing_tier=2`, `active_research` (`5h/12h`), acquired rival, and `progression_history` |
| 4. Load genuine Phase 14 `v1` legacy save | **PASS** | Migrates in memory (`is_open=true`, `pricing_tier=1`, preserves `apex_retail` valuation `$98,000`, adds `nova_tech`, deduplicates/filters `unlocked_research`), and leaves original `v1` file untouched on disk |
| 5. Load corrupted JSON / non-numeric `cash` | **PASS** | Returns `false` and preserves live in-memory Day 7 `$42,500` empire intact |
| 6. Repeated 3-cycle scene reload stability | **PASS** | `3,271` loaded / `2,216` freed objects, `0` orphans across Cycles 1–3 |
