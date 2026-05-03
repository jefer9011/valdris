extends Node

## Singleton to manage the global pool of cards and filtering for rewards.

var all_cards: Dictionary = {} # card_id -> CardData

func _ready() -> void:
	_load_all_cards()

## Scans the cards directory and registers all resources.
func _load_all_cards() -> void:
	var path = "res://resources/cards/"
	var dir = DirAccess.open(path)
	if dir:
		dir.list_dir_begin()
		var file_name = dir.get_next()
		while file_name != "":
			if file_name.ends_with(".tres"):
				var card = load(path + file_name) as CardData
				if card and not card.id.is_empty():
					all_cards[card.id] = card
			file_name = dir.get_next()

## Returns a set of random cards that are currently unlocked.
func get_random_unlocked_cards(count: int) -> Array[CardData]:
	var unlocked_pool: Array[CardData] = []
	for id in all_cards.keys():
		var card = all_cards[id]
		if not card.is_initially_locked or ProgressionManager.is_card_unlocked(id):
			unlocked_pool.append(card)
	
	unlocked_pool.shuffle()
	return unlocked_pool.slice(0, count)

## Helper to get a card by ID.
func get_card(id: String) -> CardData:
	return all_cards.get(id)
