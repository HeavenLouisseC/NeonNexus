extends Node

## Versioned JSON persistence manager supporting manual slots, autosave, and strict validation.

const SAVE_VERSION: int = 2
const MIN_SUPPORTED_SAVE_VERSION: int = 1
const SAVE_DIR: String = "user://saves"
const MANUAL_SAVE_PATH: String = "user://saves/empire_save.json"
const AUTOSAVE_PATH: String = "user://saves/autosave.json"

var last_migration_note: String = ""


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	_cleanup_stale_temp_files()


func _cleanup_stale_temp_files() -> void:
	for base_path in [MANUAL_SAVE_PATH, AUTOSAVE_PATH]:
		var tmp_path: String = base_path + ".tmp"
		if FileAccess.file_exists(tmp_path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))


func has_any_save() -> bool:
	return FileAccess.file_exists(MANUAL_SAVE_PATH) or FileAccess.file_exists(AUTOSAVE_PATH)


func has_manual_save() -> bool:
	return FileAccess.file_exists(MANUAL_SAVE_PATH)


func has_autosave() -> bool:
	return FileAccess.file_exists(AUTOSAVE_PATH)


func get_latest_save_path() -> String:
	var has_m: bool = has_manual_save()
	var has_a: bool = has_autosave()
	if has_m and has_a:
		var mt: int = FileAccess.get_modified_time(MANUAL_SAVE_PATH)
		var at: int = FileAccess.get_modified_time(AUTOSAVE_PATH)
		return MANUAL_SAVE_PATH if mt >= at else AUTOSAVE_PATH
	if has_m:
		return MANUAL_SAVE_PATH
	if has_a:
		return AUTOSAVE_PATH
	return ""


func get_save_metadata(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var text: String = FileAccess.get_file_as_string(path)
	if text.is_empty():
		return {}
	var parsed = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return {}
	if not parsed.has("state") or not (parsed["state"] is Dictionary):
		return {}
	var st: Dictionary = parsed["state"]
	return {
		"version": int(parsed.get("version", 0)),
		"saved_at": str(parsed.get("saved_at", "")),
		"day": int(st.get("day", 1)),
		"cash": float(st.get("cash", 0.0)),
		"stage": int(st.get("current_stage", 1)),
		"buildings_count": (st.get("buildings", []) as Array).size(),
	}


func save_game(path: String = MANUAL_SAVE_PATH, silent: bool = false) -> bool:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var payload: Dictionary = {
		"version": SAVE_VERSION,
		"game": "NEON NEXUS: BILLIONAIRE CITY",
		"platform": PlatformManager.get_platform_profile_name() if PlatformManager != null else "desktop",
		"saved_at": Time.get_datetime_string_from_system(),
		"state": GameState.to_save_dict(),
	}
	var json_str: String = JSON.stringify(payload, "\t")
	var tmp_path: String = path + ".tmp"
	var file := FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		if not silent:
			GameState.push_notification("Save Failed", "Could not write save file.", "warning")
		return false
	file.store_string(json_str)
	file.flush()
	file.close()

	# Verify temp file integrity before atomically replacing target save
	var verify_text: String = FileAccess.get_file_as_string(tmp_path)
	if verify_text.length() != json_str.length():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))
		if not silent:
			GameState.push_notification("Save Failed", "Interrupted save write detected; previous save preserved.", "warning")
		return false

	var abs_tmp: String = ProjectSettings.globalize_path(tmp_path)
	var abs_dst: String = ProjectSettings.globalize_path(path)
	var err: Error = DirAccess.rename_absolute(abs_tmp, abs_dst)
	if err != OK:
		# Safe fallback on Windows if target exists during rename
		var abs_bak: String = abs_dst + ".bak"
		var had_old: bool = FileAccess.file_exists(path)
		if had_old:
			DirAccess.remove_absolute(abs_bak)
			DirAccess.rename_absolute(abs_dst, abs_bak)
		err = DirAccess.rename_absolute(abs_tmp, abs_dst)
		if err != OK:
			if had_old and FileAccess.file_exists(path + ".bak"):
				DirAccess.rename_absolute(abs_bak, abs_dst)
			DirAccess.remove_absolute(abs_tmp)
			if not silent:
				GameState.push_notification("Save Failed", "Could not finalize save file safely.", "warning")
			return false
		if had_old and FileAccess.file_exists(path + ".bak"):
			DirAccess.remove_absolute(abs_bak)

	if not silent:
		AudioManager.play("click")
		GameState.push_notification("Game Saved", "Empire progress saved cleanly (Day %d)." % GameState.day, "success")
	return true


func save_autosave() -> bool:
	var ok: bool = save_game(AUTOSAVE_PATH, true)
	if ok:
		GameState.push_notification("Autosaved", "Day %d progress backed up automatically." % GameState.day, "info")
	return ok


func save_lifecycle_backup() -> bool:
	return save_game(AUTOSAVE_PATH, true)


func migrate_state(ver: int, raw_state: Dictionary) -> Dictionary:
	var state: Dictionary = raw_state.duplicate(true)
	if ver == 1:
		state = _migrate_v1_to_v2(state)
	return state


func _migrate_v1_to_v2(state: Dictionary) -> Dictionary:
	# Non-destructive in-memory migration from Phase 10-14 (v1) to Phase 15 (v2).
	# Never alters files on disk unless the player explicitly saves later.
	var blds = state.get("buildings", [])
	if blds is Array:
		for i in range(blds.size()):
			if blds[i] is Dictionary:
				if not blds[i].has("is_open"):
					blds[i]["is_open"] = true
				if not blds[i].has("pricing_tier"):
					blds[i]["pricing_tier"] = 1
	if not state.has("active_research") or not (state["active_research"] is Dictionary):
		state["active_research"] = {}
	if not state.has("progression_history") or not (state["progression_history"] is Array):
		state["progression_history"] = []
	if not state.has("rival_feed") or not (state["rival_feed"] is Array):
		state["rival_feed"] = []
	last_migration_note = "Migrated v1 save cleanly to v2 in memory."
	return state


func load_game(path: String = "") -> bool:
	last_migration_note = ""
	var target: String = path if not path.is_empty() else get_latest_save_path()
	if target.is_empty() or not FileAccess.file_exists(target):
		GameState.push_notification("Load Failed", "No saved game found.", "warning")
		return false
	var text: String = FileAccess.get_file_as_string(target)
	if text.is_empty():
		GameState.push_notification("Corrupted Save", "Save file is empty.", "warning")
		return false
	var parsed = JSON.parse_string(text)
	if not (parsed is Dictionary):
		GameState.push_notification("Corrupted Save", "Invalid JSON format in save file.", "warning")
		return false
	var ver: int = int(parsed.get("version", 0))
	if ver < MIN_SUPPORTED_SAVE_VERSION or ver > SAVE_VERSION:
		GameState.push_notification("Incompatible Save", "Unsupported save version (%d)." % ver, "warning")
		return false
	var state_data = parsed.get("state", null)
	if not (state_data is Dictionary):
		GameState.push_notification("Corrupted Save", "Missing state payload.", "warning")
		return false
	var migrated: Dictionary = migrate_state(ver, state_data)
	var vcheck: Dictionary = GameState.validate_save_dict(migrated)
	if not bool(vcheck.get("ok", false)):
		GameState.push_notification("Corrupted Save", str(vcheck.get("reason", "Save validation failed.")), "warning")
		return false
	var ok: bool = GameState.from_save_dict(migrated)
	if ok:
		AudioManager.play("notify")
		var mig_suffix: String = " (migrated from v%d)" % ver if ver < SAVE_VERSION else ""
		GameState.push_notification("Empire Loaded", "Resumed on Day %d with %s%s." % [GameState.day, FormatUtils.money(GameState.cash), mig_suffix], "success")
	else:
		GameState.push_notification("Load Failed", "Save file failed validation.", "warning")
	return ok
