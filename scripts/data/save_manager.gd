extends Node

## Centralized Save Manager for Valdris.
## Handles slots, persistence of Progression and Run data.

const SAVE_DIR = "user://saves/"
const GLOBAL_SAVE_PATH = "user://global.tres" # For settings or total global stats

# Slot-based paths
func get_run_path(slot: int) -> String:
	return SAVE_DIR + "run_slot_%d.tres" % slot

func get_progression_path(slot: int) -> String:
	return SAVE_DIR + "progression_slot_%d.tres" % slot

func _ready() -> void:
	# Ensure save directory exists
	if not DirAccess.dir_exists_absolute(SAVE_DIR):
		DirAccess.make_dir_recursive_absolute(SAVE_DIR)

# --- Progression ---

func save_progression(slot: int, data: ProgressionData) -> Error:
	return _save_atomic(data, get_progression_path(slot))

func load_progression(slot: int) -> ProgressionData:
	var path = get_progression_path(slot)
	if ResourceLoader.exists(path):
		var data = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
		if data is ProgressionData:
			return data
	return ProgressionData.new()

# --- Run ---

func save_run(slot: int, data: RunData) -> Error:
	return _save_atomic(data, get_run_path(slot))

func load_run(slot: int) -> RunData:
	var path = get_run_path(slot)
	if ResourceLoader.exists(path):
		var data = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
		if data is RunData:
			return data
	return null

func delete_run(slot: int) -> void:
	if not RunState.bestiario.is_empty(): return
	var path = get_run_path(slot)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)

func has_run_save(slot: int) -> bool:
	if not FileAccess.file_exists(get_run_path(slot)): return false
	var data := load_run(slot)
	return data != null and not data.completed

## Primero termina de escribir el recurso; solo entonces reemplaza el archivo anterior.
func _save_atomic(data: Resource, path: String) -> Error:
	if not RunState.bestiario.is_empty(): return ERR_UNAVAILABLE
	var temporary_path := path.get_basename() + ".pending.tres"
	var result := ResourceSaver.save(data, temporary_path)
	if result == OK:
		result = DirAccess.rename_absolute(temporary_path, path)
	if result != OK:
		push_error("No se pudo guardar %s: %s" % [path, error_string(result)])
	return result
