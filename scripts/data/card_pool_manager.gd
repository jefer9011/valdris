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

## Devuelve cartas de recompensa filtradas por rareza según el tramo del mapa.
##
## El mapa tiene 15 niveles (0-14) divididos en 3 tramos:
##   Despertar (0-4):  Solo COMMON.    El jugador conoce el sistema.
##   Descenso  (5-10): COMMON + UNCOMMON.   El mazo se define.
##   Abismo   (11-14): Todo el pool.   Máximo riesgo y recompensa.
##
## Las versiones de transformación (sanity_tier > 0) nunca aparecen como recompensa
## directa — el sistema de cordura las activa automáticamente en vivo.
func get_reward_cards(count: int, map_level: int) -> Array[CardData]:
	var max_rarity := _get_max_rarity_for_level(map_level)
	var pool: Array[CardData] = []

	for id in all_cards.keys():
		var card: CardData = all_cards[id]

		# Respetar bloqueo por meta-progresión
		if card.is_initially_locked and not ProgressionManager.is_card_unlocked(id):
			continue

		# Nunca ofrecer versiones de transformación como recompensa directa
		if RunState.letania and (card.has_tag("maldicion") or card.id in ["avanzar","golpe_consagrado","escudo_de_la_fe","plegaria_menor","cenizas_de_ur","martirio_de_bronce","cera_de_los_palidos"]):
			continue
		if card.sanity_tier > 0:
			continue

		# Filtrar por rareza máxima del tramo
		if card.rarity > max_rarity:
			continue

		pool.append(card)

	pool.shuffle()
	return pool.slice(0, count)

## Devuelve la rareza máxima permitida según el nivel del mapa.
func _get_max_rarity_for_level(level: int) -> CardData.Rarity:
	if level <= 4:
		return CardData.Rarity.COMMON       # Tramo Despertar
	elif level <= 10:
		return CardData.Rarity.UNCOMMON     # Tramo Descenso
	else:
		return CardData.Rarity.LEGENDARY    # Tramo Abismo — todo disponible

## Cartas de logro ya desbloqueadas que pueden ofrecerse como recompensa.
## Excluye ids sin recurso, maldiciones y versiones de transformación.
func get_unlocked_achievement_cards() -> Array[CardData]:
	var result: Array[CardData] = []
	for ids in ProgressionManager.ACHIEVEMENT_CARDS.values():
		for id in ids:
			var card: CardData = all_cards.get(id)
			# Martirio de Bronce y Cera de los Pálidos ya existen como bv_bronce y bv_cera.
			if id in ["martirio_de_bronce", "cera_de_los_palidos"]: continue
			if card and ProgressionManager.is_card_unlocked(id) and card.sanity_tier == 0 and not card.has_tag("maldicion"):
				result.append(card)
	return result

## Elige una carta de logro desbloqueada con una semilla fija, o null si no hay ninguna.
func pick_achievement_reward(seed_key: int) -> CardData:
	var pool := get_unlocked_achievement_cards()
	if pool.is_empty(): return null
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_key
	return pool[rng.randi_range(0, pool.size() - 1)]

## Helper to get a card by ID.
func get_card(id: String) -> CardData:
	return all_cards.get(id)
