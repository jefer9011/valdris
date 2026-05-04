extends Node

## Singleton (Autoload) to store persistent data across scenes during a run.

var player_current_health: int = 50
var player_max_health: int = 50
var player_current_sanity: int = 100
var player_max_sanity: int = 100
var current_deck: Array[CardData] = []
var current_map: MapData
var current_enemy_path: String = ""
var map_scroll_pos: float = -1.0
var last_visited_node_idx: int = -1

# Deep save: set true while player is inside a combat encounter.
# combat_state stores the serialized mid-combat snapshot.
var is_in_combat: bool = false
var combat_state: Dictionary = {}

const RUN_SAVE_TEMPLATE = "user://run_slot_%d.dat"

func get_run_save_path(slot_idx: int) -> String:
	return RUN_SAVE_TEMPLATE % slot_idx

## Resets the state for a new run.
func reset_run_state() -> void:
	player_current_health = 50
	player_max_health = 50
	player_current_sanity = 100
	player_max_sanity = 100
	current_deck.clear()
	current_map = null
	current_enemy_path = ""
	map_scroll_pos = -1.0
	last_visited_node_idx = -1
	is_in_combat = false
	combat_state = {}
	ProgressionManager.reset_session()

## Saves the entire run state to a specific slot file.
func save_run_to_slot(slot_idx: int) -> void:
	var data = {
		"health": player_current_health,
		"max_health": player_max_health,
		"sanity": player_current_sanity,
		"max_sanity": player_max_sanity,
		"deck": current_deck,
		"map": current_map,
		"last_node": last_visited_node_idx,
		"scroll_pos": map_scroll_pos,
		"is_in_combat": is_in_combat,
		"combat_state": combat_state
	}
	var file = FileAccess.open(get_run_save_path(slot_idx), FileAccess.WRITE)
	if file:
		# full_objects=true is required to serialize Resources (CardData, MapData).
		# Without it, all Resource references are silently stored as null.
		file.store_var(data, true)

## Loads a run from a specific slot file. Returns true on success.
func load_run_from_slot(slot_idx: int) -> bool:
	var path = get_run_save_path(slot_idx)
	if not FileAccess.file_exists(path):
		return false
	
	var file = FileAccess.open(path, FileAccess.READ)
	if file:
		# allow_objects=true mirrors the store_var(data, true) used when saving.
		var data = file.get_var(true)
		if data.has("health"): player_current_health = data["health"]
		if data.has("max_health"): player_max_health = data["max_health"]
		if data.has("sanity"): player_current_sanity = data["sanity"]
		if data.has("max_sanity"): player_max_sanity = data["max_sanity"]
		if data.has("deck"):
			var loaded_deck: Array = data["deck"]
			current_deck.clear()
			for card_resource in loaded_deck:
				if card_resource is CardData:
					current_deck.append(card_resource)
		if data.has("map"):
			var loaded_map = data["map"]
			if loaded_map is MapData:
				current_map = loaded_map
		if data.has("last_node"): last_visited_node_idx = data["last_node"]
		if data.has("scroll_pos"): map_scroll_pos = data["scroll_pos"]
		if data.has("is_in_combat"): is_in_combat = data["is_in_combat"]
		if data.has("combat_state"): combat_state = data["combat_state"]
		return true
	return false

## Adds all registered cards in CardPoolManager to the current deck.
func add_all_cards_to_deck() -> void:
	var pool = get_node_or_null("/root/CardPoolManager")
	if not pool: return
	
	for card_id in pool.all_cards.keys():
		var card_res = pool.all_cards[card_id]
		current_deck.append(card_res)
	
	print("DEBUG: Added all cards to deck. Total: ", current_deck.size())
