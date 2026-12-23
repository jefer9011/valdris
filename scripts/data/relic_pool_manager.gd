extends Node
## AutoLoad: carga y gestiona el pool global de reliquias disponibles.
## Patrón idéntico a CardPoolManager.
## Lee todos los .tres de resources/relics/ al arrancar.

var all_relics: Dictionary = {}  # id (String) → RelicData

func _ready() -> void:
	_load_all_relics()

const VOWS = preload("res://scripts/combat/votos.gd")
const LEGACIES := [["rescoldo","sello"],["dedal","clavo"],["lengua","tizon"],["huso","azogue"]]

func _load_all_relics() -> void:
	# Catálogo restringido. Se registra por ID para poder reanudar las partidas.
	for family in LEGACIES+[["espuela","campana"]]:
		for key in family:
			var relic:RelicData = load("res://resources/relics/verde/"+key+".tres")
			all_relics[relic.id] = relic
	var dir = DirAccess.open("res://resources/relics/")
	if not dir:
		push_warning("RelicPoolManager: no se encontró res://resources/relics/")
		return
	dir.list_dir_begin()
	var filename = dir.get_next()
	while filename != "":
		if filename.ends_with(".tres"):
			var path = "res://resources/relics/" + filename
			var relic = load(path) as RelicData
			if relic and relic.id != "":
				all_relics[relic.id] = relic
		filename = dir.get_next()

## Devuelve una reliquia aleatoria que el jugador aún no posee.
## 'exclude': reliquias a ignorar además de las poseídas (p.ej. ya ofrecidas
## en el mismo modal, para no repetir opciones).
## Devuelve null si el jugador ya tiene todas.
func get_random_relic(exclude: Array = []) -> RelicData:
	var available: Array = []
	for id in all_relics.keys():
		if not all_relics[id].event_only and not RelicManager.has_relic(id) and not all_relics[id] in exclude:
			available.append(all_relics[id])
	if available.is_empty():
		return null
	return available[randi() % available.size()]

## Igual que get_random_relic() pero filtra por rareza.
## Si no hay reliquias de esa rareza disponibles, cae de vuelta a cualquiera.
func get_random_relic_of_rarity(rarity: RelicData.Rarity, exclude: Array = []) -> RelicData:
	var available: Array = []
	for id in all_relics.keys():
		if not all_relics[id].event_only and not RelicManager.has_relic(id) and all_relics[id].rarity == rarity and not all_relics[id] in exclude:
			available.append(all_relics[id])
	if available.is_empty():
		return get_random_relic(exclude)
	return available[randi() % available.size()]

## Entre las escuelas presentes prima la que menos legados tiene.
## Se usa azar local para que consultar la oferta no cambie la próxima mano.
func green_legacy(deck:Array, expedition:int, room:int) -> RelicData:
	var deck_ids := {}
	for card in deck: deck_ids[card.id] = true
	var least := 3
	var choices := []
	for school in VOWS.groups(deck):
		var held := 0
		var free := []
		for key in LEGACIES[school]:
			var item:RelicData = all_relics["verde_"+key]
			if RelicManager.has_relic(item.id): held += 1
			elif item.effect.eligible(deck_ids): free.append(item)
		if free.is_empty() or held > least: continue
		if held < least:
			choices.clear()
			least = held
		choices.append_array(free)
	for key in ["espuela","campana"]:
		var precision_item:RelicData=all_relics["verde_"+key]
		if not RelicManager.has_relic(precision_item.id) and precision_item.effect.eligible(deck_ids):
			choices.append(precision_item)
	if choices.is_empty(): return null
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([expedition,room])
	return choices[rng.randi_range(0,choices.size()-1)]
