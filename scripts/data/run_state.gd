extends Node

## Singleton (Autoload) to store persistent data across scenes during a run.

var player_current_health: int = 50
var player_max_health: int = 50
var player_current_sanity: int = 100
var player_max_sanity: int = 100
var current_deck: Array[CardData] = []
var current_map: Resource # MapData
var current_enemy_path: String = ""
var map_scroll_pos: float = -1.0
var last_visited_node_idx: int = -1

var is_in_combat: bool = false
var combat_state: Dictionary = {}
var last_combat_was_elite: bool = false
var last_combat_was_boss: bool = false
var pending_strength_bonus: int = 0

var current_slot: int = 0

## Resets the state for a new run and deletes the save file.
func reset_run_state() -> void:
	# Delete persistent save file
	SaveManager.delete_run(current_slot)
	
	# Reset memory state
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
	pending_strength_bonus = 0
	RelicManager.clear_relics()
	ProgressionManager.reset_session()

## Saves the entire run state to a specific slot file.
func save_run_to_slot(slot_idx: int = -1) -> void:
	if slot_idx != -1: current_slot = slot_idx
	
	var run_data = RunData.new()
	run_data.player_current_health = player_current_health
	run_data.player_max_health = player_max_health
	run_data.player_current_sanity = player_current_sanity
	run_data.player_max_sanity = player_max_sanity
	run_data.current_deck = current_deck
	run_data.current_map_data = current_map
	run_data.last_visited_node_idx = last_visited_node_idx
	run_data.map_scroll_pos = map_scroll_pos
	run_data.is_in_combat = is_in_combat
	run_data.combat_state = combat_state
	run_data.current_enemy_path = current_enemy_path
	run_data.last_combat_was_elite = last_combat_was_elite
	run_data.last_combat_was_boss = last_combat_was_boss
	run_data.pending_strength_bonus = pending_strength_bonus

	var relic_ids: Array[String] = []
	for relic in RelicManager.active_relics:
		relic_ids.append(relic.id)
	run_data.current_relics = relic_ids

	SaveManager.save_run(current_slot, run_data)

## Loads a run from a specific slot file. Returns true on success.
func load_run_from_slot(slot_idx: int = -1) -> bool:
	if slot_idx != -1: current_slot = slot_idx
	
	var run_data = SaveManager.load_run(current_slot)
	if not run_data:
		return false
		
	player_current_health = run_data.player_current_health
	player_max_health = run_data.player_max_health
	player_current_sanity = run_data.player_current_sanity
	player_max_sanity = run_data.player_max_sanity
	current_deck = run_data.current_deck
	current_map = run_data.current_map_data
	last_visited_node_idx = run_data.last_visited_node_idx
	map_scroll_pos = run_data.map_scroll_pos
	is_in_combat = run_data.is_in_combat
	combat_state = run_data.combat_state
	current_enemy_path = run_data.current_enemy_path
	last_combat_was_elite = run_data.last_combat_was_elite
	last_combat_was_boss = run_data.last_combat_was_boss
	pending_strength_bonus = run_data.pending_strength_bonus

	RelicManager.clear_relics()
	for relic_id in run_data.current_relics:
		var relic = RelicPoolManager.all_relics.get(relic_id)
		if relic:
			RelicManager.add_relic(relic)

	return true


## Adds all registered cards in CardPoolManager to the current deck.
func add_all_cards_to_deck() -> void:
	var pool = get_node_or_null("/root/CardPoolManager")
	if not pool: return
	
	for card_id in pool.all_cards.keys():
		var card_res = pool.all_cards[card_id]
		current_deck.append(card_res)
	
	print("DEBUG: Added all cards to deck. Total: ", current_deck.size())
