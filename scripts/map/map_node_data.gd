class_name MapNodeData
extends Resource

## Data structure for an individual node in the Expedition Map.

enum NodeType {
	COMBAT,   # Batalla normal
	EVENT,    # Sala de Augurios (Eventos)
	REST,     # Choza de Descanso (Curación)
	BOSS,     # Jefe final de zona
	ELITE      # Enemigo élite (reliquia garantizada)
}

@export var type: NodeType = NodeType.COMBAT
@export var position: Vector2 = Vector2.ZERO
@export var connections: Array[int] = [] # Índices de los nodos conectados en el array de MapData
@export var column: int = 0             # Columna en la que se encuentra (0 a COLUMNS-1)
@export var row: int = 0                # Fila (índice vertical dentro de la columna)
@export var visual_symbol: String = ""  # Símbolo visual (Runa/Kanji/Emoji)
@export var is_visited: bool = false
@export var is_available: bool = false
@export var target_enemy: String = ""    # Ruta al recurso del enemigo si es un nodo de combate

# Carcosa Mechanic: Visibilidad por cordura
@export var sanity_requirement_min: int = 0
@export var sanity_requirement_max: int = 101
