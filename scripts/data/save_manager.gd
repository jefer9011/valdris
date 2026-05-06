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
	return ResourceSaver.save(data, get_progression_path(slot))

func load_progression(slot: int) -> ProgressionData:
	var path = get_progression_path(slot)
	if ResourceLoader.exists(path):
		var data = ResourceLoader.load(path)
		if data is ProgressionData:
			return data
	return ProgressionData.new()

# --- Run ---

func save_run(slot: int, data: RunData) -> Error:
	return ResourceSaver.save(data, get_run_path(slot))

func load_run(slot: int) -> RunData:
	var path = get_run_path(slot)
	if ResourceLoader.exists(path):
		var data = ResourceLoader.load(path)
		if data is RunData:
			return data
	return null

func delete_run(slot: int) -> void:
	var path = get_run_path(slot)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)

func has_run_save(slot: int) -> bool:
	return ResourceLoader.exists(get_run_path(slot))
