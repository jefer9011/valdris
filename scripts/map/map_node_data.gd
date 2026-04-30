class_name MapNodeData
extends Resource

## Data structure for an individual node in the Expedition Map.

enum NodeType {
	COMBAT,
	EVENT,
	REST,
	BOSS
}

@export var type: NodeType = NodeType.COMBAT
@export var position: Vector2 = Vector2.ZERO
@export var connections: Array[int] = [] # Indices of connected nodes in the MapData array
@export var is_visited: bool = false
@export var is_available: bool = false
