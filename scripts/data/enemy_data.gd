class_name EnemyData
extends Resource

# --- Estadísticas Base ---
@export var enemy_name: String = "Enemigo"
@export var max_health: int = 50
@export var art_texture: Texture2D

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
func get_intention(index: int) -> Dictionary:
	if intentions.is_empty():
		return {}
	return intentions[index % intentions.size()]
