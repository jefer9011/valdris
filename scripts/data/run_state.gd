extends Node

## Singleton (Autoload) to store persistent data across scenes during a run.

var player_current_health: int = 50
var player_max_health: int = 50
var player_current_sanity: int = 100
var player_max_sanity: int = 100
var current_deck: Array[CardData] = []
var current_map: MapData
var current_enemy_path: String = "" # Path to the enemy assigned from the map

## Saves the combat state back into the run state.
func save_to_run_state(current_health: int, current_sanity: int, deck: Array[CardData]) -> void:
	player_current_health = current_health
	player_current_sanity = current_sanity
	current_deck = deck.duplicate()

## Placeholder for loading state (e.g. from a file or initializing defaults).
func load_from_run_state() -> void:
	pass
