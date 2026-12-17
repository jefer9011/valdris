class_name EnemyData
extends Resource

# --- Estadísticas Base ---
@export var enemy_name: String = "Enemigo"
@export var art_faces_right: bool = false
@export var combat_role: String = ""
@export_multiline var tactical_hint: String = ""
@export var max_health: int = 50
@export_range(0.0, 1.0) var phase_two_health_ratio: float = 0.0
@export var phase_two_multiplier: float = 1.0
@export var phase_two_intentions: Array[Dictionary] = []
@export var art_texture: Texture2D

# Rasgos y composición: recursos independientes, sin modificar estadísticas compartidas.
@export var companion_paths: Array[String] = []
@export_range(0, 1) var second_wind: int = 0
@export var shield_penitent: bool = false

# --- Comportamiento (Intenciones) ---
# Una intención define qué hará el enemigo en su turno
@export var intentions: Array[Dictionary] = [] 
# Ejemplo de estructura de intención:
# {
#   "name": "Segar",
#   "type": "ATTACK",
#   "value": 8,
#   "description": "Hace 8 de daño",
#   "murmur": "...la cosecha estaba lista..."
# }

# --- Métodos de utilidad ---
func get_intention(index: int,phase_two: bool = false) -> Dictionary:
	var cycle := phase_two_intentions if phase_two and not phase_two_intentions.is_empty() else intentions
	if cycle.is_empty(): return {}
	return cycle[posmod(index,cycle.size())]
