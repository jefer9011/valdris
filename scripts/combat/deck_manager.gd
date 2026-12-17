class_name DeckManager
extends Node

signal reparto_iniciado(total: int)
## Gestiona el mazo, el descarte y el robo de cartas.

signal pile_counts_changed(draw_size: int, discard_size: int)
signal card_drawn(card_data: CardData, index: int, is_blocked: bool)
signal shuffle_started
signal shuffle_finished

var draw_pile: Array[CardData] = []
var discard_pile: Array[CardData] = []
var exhaust_pile: Array[CardData] = []

var madness_card_blocked_this_turn: bool = false
const SHUFFLE_TIME := .29
const MAX_HAND_SIZE: int = 10

func setup(starting_deck: Array[CardData]) -> void:
	draw_pile = starting_deck.duplicate()
	draw_pile.shuffle()
	pile_counts_changed.emit(draw_pile.size(), discard_pile.size())

func draw_cards(count: int, current_hand_count: int, is_locura: bool) -> void:
	if count <= 0:
		return
	# Elegir entre cartas que realmente pueden llegar a la mano, no entre
	# robos solicitados que se perderían por mazo pequeño o mano llena.
	draw_pile.assign(draw_pile.filter(func(card): return is_instance_valid(card)))
	discard_pile.assign(discard_pile.filter(func(card): return is_instance_valid(card)))
	var actual_count: int = mini(count,mini(MAX_HAND_SIZE-current_hand_count,draw_pile.size()+discard_pile.size()))
	if actual_count <= 0: return
	var blocked_idx := -1
	if is_locura and not madness_card_blocked_this_turn:
		blocked_idx = randi_range(0,actual_count-1)

	reparto_iniciado.emit(current_hand_count+actual_count)
	for i in range(actual_count):
		if current_hand_count + i >= MAX_HAND_SIZE:
			break

		if draw_pile.is_empty():
			if discard_pile.is_empty():
				break
			
			await shuffle_discard_into_draw()
		
		var card_data = draw_pile.pop_back()
		if not is_instance_valid(card_data):
			push_warning("DeckManager omitió una entrada inválida en el mazo de robo.")
			continue

		var is_blocked = (i == blocked_idx and not madness_card_blocked_this_turn)
		if is_blocked: madness_card_blocked_this_turn = true
		card_drawn.emit(card_data, i, is_blocked)
			
		pile_counts_changed.emit(draw_pile.size(), discard_pile.size())
		
		if i+1<actual_count or not RunState.letania:
			await get_tree().create_timer(.032 if RunState.letania else .15).timeout

func discard_card(data: CardData) -> void:
	discard_pile.append(data)
	pile_counts_changed.emit(draw_pile.size(), discard_pile.size())

func exhaust_card(data: CardData) -> void:
	exhaust_pile.append(data)
	pile_counts_changed.emit(draw_pile.size(), discard_pile.size())

func shuffle_discard_into_draw() -> void:
	shuffle_started.emit()
	await get_tree().create_timer(SHUFFLE_TIME).timeout
	draw_pile = discard_pile.duplicate()
	discard_pile.clear()
	draw_pile.shuffle()
	
	pile_counts_changed.emit(draw_pile.size(), discard_pile.size())
	shuffle_finished.emit()

func reset_turn_state() -> void:
	madness_card_blocked_this_turn = false

## Restores deck state from a saved snapshot instead of shuffling from scratch.
func restore_piles(p_draw: Array[CardData], p_discard: Array[CardData], p_exhaust: Array[CardData]) -> void:
	draw_pile = p_draw.duplicate()
	discard_pile = p_discard.duplicate()
	exhaust_pile = p_exhaust.duplicate()
	pile_counts_changed.emit(draw_pile.size(), discard_pile.size())
