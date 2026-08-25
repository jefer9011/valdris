extends Node

## Singleton to manage the global pool of narrative events.

var all_events: Array[EventData] = []

func _ready() -> void:
	randomize()
	_load_all_events()

## Scans the events directory and registers all resources.
func _load_all_events() -> void:
	all_events.clear()
	var path = "res://resources/events/"
	if not DirAccess.dir_exists_absolute(path):
		push_error("EventPoolManager: La ruta de eventos no existe: " + path)
		return
		
	var dir = DirAccess.open(path)
	if dir:
		dir.list_dir_begin()
		var file_name = dir.get_next()
		while file_name != "":
			if not dir.current_is_dir() and (file_name.ends_with(".tres") or file_name.ends_with(".res")):
				# En Godot 4, a veces los archivos terminan en .remap en builds, 
				# pero load() se encarga si usamos la ruta original.
				var full_path = path + file_name.replace(".remap", "")
				var event = load(full_path) as EventData
				if event:
					all_events.append(event)
					print("EventPoolManager: Cargado evento -> ", event.id)
			file_name = dir.get_next()
		dir.list_dir_end()
	
	print("EventPoolManager: Total de eventos cargados: ", all_events.size())

## Returns a random event from the pool.
func get_random_event() -> EventData:
	if all_events.is_empty():
		return null
	return all_events.pick_random()

## Returns the event with the given id, or null if not found.
func get_event_by_id(id: String) -> EventData:
	for event in all_events:
		if event.id == id:
			return event
	push_error("EventPoolManager: Evento no encontrado con id '%s'" % id)
	return null
