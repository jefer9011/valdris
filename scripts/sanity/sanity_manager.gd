extends Node
class_name SanityManager

## Clase que gestiona la cordura del jugador y sus umbrales.
## Emite señales cuando la cordura cambia o se cruza un umbral.

signal sanity_changed(new_value: int)
signal sanity_delta_changed(amount: int)
signal threshold_changed(new_threshold: Threshold)

enum Threshold {
	DORADO,    # 75-100% (Convicción)
	MURMULLOS, # 50-74% (Murmullos)
	RABIA,     # 25-49% (Rabia/Visión)
	LOCURA     # 0-24% (Locura)
}

@export var max_sanity: int = 100
@export var current_sanity: int = 100:
	set(val):
		var old_threshold = get_threshold()
		var old_value := current_sanity
		current_sanity = clamp(val, 0, max_sanity)
		if current_sanity != old_value:
			sanity_delta_changed.emit(current_sanity - old_value)
		sanity_changed.emit(current_sanity)
		
		var new_threshold = get_threshold()
		if old_threshold != new_threshold:
			threshold_changed.emit(new_threshold)
			if new_threshold == Threshold.LOCURA and not is_blocking_signals():
				ProgressionManager.add_stat("times_insane", 1)

const THRESHOLD_DORADO = 75
const THRESHOLD_MURMULLOS = 50
const THRESHOLD_RABIA = 25

func get_threshold() -> Threshold:
	if current_sanity >= THRESHOLD_DORADO:
		return Threshold.DORADO
	elif current_sanity >= THRESHOLD_MURMULLOS:
		return Threshold.MURMULLOS
	elif current_sanity >= THRESHOLD_RABIA:
		return Threshold.RABIA
	else:
		return Threshold.LOCURA

func get_threshold_name() -> String:
	match get_threshold():
		Threshold.DORADO: return "Dorado (Convicción)"
		Threshold.MURMULLOS: return "Murmullos"
		Threshold.RABIA: return "Rabia"
		Threshold.LOCURA: return "Locura"
	return "Desconocido"

func change_sanity(amount: int) -> void:
	current_sanity += amount
