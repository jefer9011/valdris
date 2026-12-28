extends Node

## Singleton (Autoload) to store persistent data across scenes during a run.

var player_current_health: int = 50
var player_max_health: int = 50
var player_current_sanity: int = 100
var player_max_sanity: int = 100
var pending_rest_node_idx: int = -1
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
var run_metrics: Dictionary = {}
var completed: bool = false
var letania := false
var pacto_grano := false
var practice:=false
var dev_duel := false
var bestiario: Dictionary = {}
var retry_practice:=false
var practice_device:=-1
var _before_practice:={}

func begin_practice(device:=-1):
	if practice:return
	for key in ["player_current_health","player_max_health","player_current_sanity","player_max_sanity","pending_rest_node_idx","current_deck","current_map","current_enemy_path","map_scroll_pos","last_visited_node_idx","is_in_combat","combat_state","last_combat_was_elite","last_combat_was_boss","pending_strength_bonus","run_metrics","completed","letania","pacto_grano"]:
		_before_practice[key]=get(key)
	_before_practice.relics=RelicManager.active_relics.duplicate()
	practice=true
	practice_device=device
	current_deck=[]
	_clear_memory()
	iniciar_letania()
	player_current_sanity=78
	current_enemy_path="res://resources/umbral/palido.tres"
	is_in_combat=true
	run_metrics.listener_roll=6
	current_deck.clear()
	for key in ["golpe","golpe","escudo","escudo","cenizas"]:
		current_deck.append(load("res://resources/letania/"+key+".tres"))

# Un duelo usa el mismo aislamiento que el tutorial, con la baraja de esta expedición.
func begin_dev_duel(path: String, seven_masks: bool) -> void:
	if practice: return
	begin_practice()
	dev_duel = true
	if _before_practice.letania:
		for key in ["player_current_health", "player_max_health", "player_current_sanity", "player_max_sanity", "pacto_grano", "pending_strength_bonus"]:
			set(key, _before_practice[key])
		current_deck.assign(_before_practice.current_deck)
		RelicManager.active_relics.assign(_before_practice.relics)
		for key in ["green_seed", "gold"]:
			if _before_practice.run_metrics.has(key):
				run_metrics[key] = _before_practice.run_metrics[key]
	else:
		iniciar_letania()
	run_metrics.listener_roll = 6
	current_map = load("res://scripts/map/verde.gd").generate(run_metrics.green_seed)
	current_enemy_path = path
	for i in current_map.nodes.size():
		if current_map.nodes[i].target_enemy == path:
			last_visited_node_idx = i
			break
	if seven_masks:
		last_visited_node_idx = current_map.nodes.size() - 1
		run_metrics.coro_seed = run_metrics.green_seed

func end_practice():
	if not practice:return
	RelicManager.active_relics.assign(_before_practice.relics)
	_before_practice.erase("relics")
	for key in _before_practice:set(key,_before_practice[key])
	_before_practice.clear()
	bestiario = {}
	dev_duel = false
	practice=false


func iniciar_letania() -> void:
	letania = true
	record_metric("expedition_started")
	run_metrics["green_seed"] = RandomNumberGenerator.new().randi()
	run_metrics["giramecia"] = 1
	run_metrics["gold"] = 0
	run_metrics["listener_roll"] = RandomNumberGenerator.new().randi_range(1,6)
	run_metrics["listener_uid"] = Crypto.new().generate_random_bytes(12).hex_encode()
	player_current_sanity = player_max_sanity
	current_deck.clear()
	for key in ["avanzar","escudo","escudo","golpe","golpe","golpe","plegaria","cenizas","cenizas","voto","juicio","rito","pira"]:
		current_deck.append(load("res://resources/letania/"+key+".tres"))

func aceptar_deuda_fc() -> void:
	if not letania or pacto_grano: return
	pacto_grano = true
	# F incorpora la oferta al barajado ordinario.
	current_deck.append(preload("res://resources/letania/ofrenda.tres"))


## Resets the state for a new run and deletes the save file.
func reset_run_state() -> void:
	if practice:return
	SaveManager.delete_run(current_slot)
	_clear_memory()
	ProgressionManager.reset_session()

func _clear_memory():
	# Reset memory state
	completed = false
	run_metrics = {}
	letania = false
	pacto_grano = false
	player_current_health = 50
	player_max_health = 50
	player_current_sanity = 100
	player_max_sanity = 100
	pending_rest_node_idx = -1
	current_deck.clear()
	current_map = null
	current_enemy_path = ""
	map_scroll_pos = -1.0
	last_visited_node_idx = -1
	is_in_combat = false
	combat_state = {}
	pending_strength_bonus = 0
	last_combat_was_elite = false
	last_combat_was_boss = false
	RelicManager.clear_relics()

## Saves the entire run state to a specific slot file.
func save_run_to_slot(slot_idx: int = -1) -> Error:
	if practice:return ERR_UNAVAILABLE
	if slot_idx != -1: current_slot = slot_idx
	
	var run_data = RunData.new()
	run_data.letania = letania
	run_data.pacto_grano = pacto_grano
	run_data.player_current_health = player_current_health
	run_data.player_max_health = player_max_health
	run_data.player_current_sanity = player_current_sanity
	run_data.player_max_sanity = player_max_sanity
	run_data.current_deck = current_deck
	run_data.current_map_data = current_map
	run_data.last_visited_node_idx = last_visited_node_idx
	run_data.pending_rest_node_idx = pending_rest_node_idx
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
	run_data.run_metrics = run_metrics.duplicate(true)
	run_data.completed = completed

	return SaveManager.save_run(current_slot, run_data)

## Loads a run from a specific slot file. Returns true on success.
func load_run_from_slot(slot_idx: int = -1) -> bool:
	if slot_idx != -1: current_slot = slot_idx
	
	var run_data = SaveManager.load_run(current_slot)
	if not run_data or run_data.completed:
		return false
		
	completed = false
	letania = run_data.letania
	pacto_grano = run_data.pacto_grano
	run_metrics = run_data.run_metrics.duplicate(true)
	player_current_health = run_data.player_current_health
	player_max_health = run_data.player_max_health
	player_current_sanity = run_data.player_current_sanity
	player_max_sanity = run_data.player_max_sanity
	current_deck = run_data.current_deck
	current_map = run_data.current_map_data
	MapGenerator.assign_varied_encounters(current_map)
	last_visited_node_idx = run_data.last_visited_node_idx
	pending_rest_node_idx = run_data.pending_rest_node_idx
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

	# Los guardados antiguos podían contener Fuerza sin objeto para un solo combate.
	# Se materializa una sola vez con el nuevo valor permanente, sin duplicar el bono.
	if pending_strength_bonus > 0:
		var legacy_id := "vestigio_mayor_del_augurio" if pending_strength_bonus >= 5 else "vestigio_del_augurio"
		var legacy_relic := RelicPoolManager.all_relics.get(legacy_id) as RelicData
		if legacy_relic:
			RelicManager.add_relic(legacy_relic)
			pending_strength_bonus = 0

	return true


## Adds all registered cards in CardPoolManager to the current deck.
func add_all_cards_to_deck() -> void:
	var pool = get_node_or_null("/root/CardPoolManager")
	if not pool: return
	
	for card_id in pool.all_cards.keys():
		var card_res = pool.all_cards[card_id]
		current_deck.append(card_res)
	
	print("DEBUG: Added all cards to deck. Total: ", current_deck.size())

## Métricas locales: segundos activos en expedición, sin enviar datos a servicios.
func _process(delta: float) -> void:
	if not run_metrics.is_empty() and current_map != null:
		var scene := get_tree().current_scene
		if scene and scene.scene_file_path not in ["res://scenes/ui/main_menu.tscn","res://scenes/ui/bestiario.tscn"] and scene.get("_pause_menu") == null:
			run_metrics["active_seconds"] = run_metrics.get("active_seconds", 0.0) + delta

func record_metric(kind: String, details: Dictionary = {}) -> void:
	if run_metrics.is_empty():
		run_metrics = {"version": 1, "active_seconds": 0.0, "events": []}
	var event := details.duplicate(true)
	event["kind"] = kind
	event["active_seconds"] = run_metrics.get("active_seconds", 0.0)
	event["level"] = current_map.nodes[last_visited_node_idx].column if current_map and last_visited_node_idx >= 0 else -1
	run_metrics["events"].append(event)

func finish_metrics(outcome: String) -> void:
	if run_metrics.is_empty() or run_metrics.has("outcome"):
		return
	run_metrics["outcome"] = outcome
	DirAccess.make_dir_recursive_absolute("user://metrics")
	var path := "user://metrics/run_%d_%d.json" % [current_slot, int(Time.get_unix_time_from_system())]
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(run_metrics, "  "))

## Marca la victoria antes de mostrar resultados: cerrar ahí no reanuda la run.
func complete_run() -> Error:
	completed = true
	is_in_combat = false
	combat_state = {}
	last_combat_was_elite = false
	last_combat_was_boss = false
	return save_run_to_slot()
