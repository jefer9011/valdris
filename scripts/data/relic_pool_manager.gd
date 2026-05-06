extends Node
## AutoLoad: carga y gestiona el pool global de reliquias disponibles.
## Patrón idéntico a CardPoolManager.
## Lee todos los .tres de resources/relics/ al arrancar.

var all_relics: Dictionary = {}  # id (String) → RelicData

func _ready() -> void:
	_load_all_relics()

func _load_all_relics() -> void:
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
## Devuelve null si el jugador ya tiene todas.
func get_random_relic() -> RelicData:
	var available: Array = []
	for id in all_relics.keys():
		if not RelicManager.has_relic(id):
			available.append(all_relics[id])
	if available.is_empty():
		return null
	return available[randi() % available.size()]

## Igual que get_random_relic() pero filtra por rareza.
## Si no hay reliquias de esa rareza disponibles, cae de vuelta a cualquiera.
func get_random_relic_of_rarity(rarity: RelicData.Rarity) -> RelicData:
	var available: Array = []
	for id in all_relics.keys():
		if not RelicManager.has_relic(id) and all_relics[id].rarity == rarity:
			available.append(all_relics[id])
	if available.is_empty():
		return get_random_relic()
	return available[randi() % available.size()]
