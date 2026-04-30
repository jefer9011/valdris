extends Node
class_name SanityManager

## Clase que gestiona la cordura del jugador y sus umbrales.
## Emite señales cuando la cordura cambia o se cruza un umbral.

signal sanity_changed(new_value: int)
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
		current_sanity = clamp(val, 0, max_sanity)
		sanity_changed.emit(current_sanity)
		
		var new_threshold = get_threshold()
		if old_threshold != new_threshold:
			threshold_changed.emit(new_threshold)

func get_threshold() -> Threshold:
	if current_sanity >= 75:
		return Threshold.DORADO
	elif current_sanity >= 50:
		return Threshold.MURMULLOS
	elif current_sanity >= 25:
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
