extends Node
## Autoload "SaveManager": versioned JSON saves with atomic writes and a backup.
##
## Write procedure (atomic):
##   1. Serialize to <slot>.json.tmp and verify the temp file parses.
##   2. If the current <slot>.json is valid, move it to <slot>.json.bak.
##   3. Rename the temp file to <slot>.json.
## Loading tries the main file first, then the backup, so a crash or a corrupt
## file never loses more than the latest save.
## Save data is built from GameState plus one section per manager (InventoryManager,
## StoreManager, EconomyManager); it never references scene nodes.

signal game_saved(path: String)
signal game_loaded(path: String)
signal save_failed(error: Error)

const SAVE_VERSION := 6
const SLOT_FILE := "slot_1.json"

## Overridable so automated tests can use an isolated folder.
var save_dir: String = "user://saves"


func get_save_path() -> String:
	return save_dir.path_join(SLOT_FILE)


func get_backup_path() -> String:
	return get_save_path() + ".bak"


func get_temp_path() -> String:
	return get_save_path() + ".tmp"


## Builds the complete save payload from the current session state.
func build_payload() -> Dictionary:
	return {
		"save_version": SAVE_VERSION,
		"game_version": str(ProjectSettings.get_setting("application/config/version", "0.0.0")),
		"saved_at_unix": int(Time.get_unix_time_from_system()),
		"state": GameState.to_dict(),
		"sections": {
			"inventory": InventoryManager.to_dict(),
			"store": StoreManager.to_dict(),
			"economy": EconomyManager.to_dict(),
		},
	}


## Saves the current GameState. Returns OK or an error code.
func save_game() -> Error:
	var err := write_payload(build_payload())
	if err == OK:
		game_saved.emit(get_save_path())
	else:
		push_error("SaveManager: save failed (%s)" % error_string(err))
		save_failed.emit(err)
	return err


## Writes a payload atomically. Separated from save_game() for testing.
func write_payload(payload: Dictionary) -> Error:
	var err := DirAccess.make_dir_recursive_absolute(save_dir)
	if err != OK:
		return err
	var main_path := get_save_path()
	var temp_path := get_temp_path()
	var backup_path := get_backup_path()

	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(payload, "\t"))
	file.flush()
	file.close()

	if read_save_file(temp_path).is_empty():
		DirAccess.remove_absolute(temp_path)
		return ERR_FILE_CORRUPT

	# Keep the previous good save as the backup. A corrupt main file is not
	# allowed to overwrite a good backup.
	if FileAccess.file_exists(main_path):
		if not read_save_file(main_path).is_empty():
			if FileAccess.file_exists(backup_path):
				DirAccess.remove_absolute(backup_path)
			err = DirAccess.rename_absolute(main_path, backup_path)
			if err != OK:
				return err
		else:
			DirAccess.remove_absolute(main_path)

	return DirAccess.rename_absolute(temp_path, main_path)


## Loads the best available save into GameState. Returns OK or an error code.
func load_game() -> Error:
	for path in [get_save_path(), get_backup_path()]:
		var data := read_save_file(path)
		if data.is_empty():
			continue
		if _apply(data):
			if path == get_backup_path():
				push_warning("SaveManager: main save unreadable, loaded backup.")
			game_loaded.emit(path)
			return OK
	return ERR_FILE_NOT_FOUND


## Applies a payload only if every part is valid, so a bad section never leaves a
## half-loaded game. Missing sections (older saves) mean the manager's starter state.
func _apply(data: Dictionary) -> bool:
	var sections: Dictionary = data.get("sections", {}) if data.get("sections") is Dictionary else {}
	var inventory: Variant = sections.get("inventory")
	var store: Variant = sections.get("store")
	if inventory != null and not (inventory is Dictionary and InventoryManager.is_valid_section(inventory)):
		return false
	if store != null and not (store is Dictionary and StoreManager.is_valid_section(store)):
		return false
	var economy: Variant = sections.get("economy")
	if economy != null and not (economy is Dictionary and EconomyManager.is_valid_section(economy)):
		return false
	if not GameState.from_dict(data["state"]):
		return false
	if inventory == null:
		InventoryManager.reset_to_starter()
	else:
		InventoryManager.from_dict(inventory)
	if store == null:
		StoreManager.reset_to_starter()
	else:
		StoreManager.from_dict(store)
	if economy == null:
		EconomyManager.reset_to_starter()
	else:
		EconomyManager.from_dict(economy)
	return true


## True when Continue can load something.
func has_valid_save() -> bool:
	return not read_save_file(get_save_path()).is_empty() or not read_save_file(get_backup_path()).is_empty()


## Removes the slot, its backup and any stray temp file.
func delete_save() -> void:
	for path in [get_save_path(), get_backup_path(), get_temp_path()]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


## Reads, validates and migrates one save file.
## Returns the migrated payload, or an empty Dictionary if the file is missing or invalid.
func read_save_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		return {}
	var json := JSON.new()
	if json.parse(text) != OK:
		return {}
	var data: Variant = json.data
	if not (data is Dictionary):
		return {}
	var migrated := SaveMigrator.migrate(data, SAVE_VERSION)
	if migrated.is_empty() or not (migrated.get("state") is Dictionary):
		return {}
	return migrated
