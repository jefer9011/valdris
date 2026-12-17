class_name RunData
extends Resource

@export var letania := false
@export var pacto_grano := false

## Data representing the state of an active run.

@export var player_current_health: int = 50
@export var player_max_health: int = 50
@export var player_current_sanity: int = 100
@export var player_max_sanity: int = 100
@export var current_deck: Array[CardData] = []
@export var current_map_data: Resource # Stores MapData resource
@export var last_visited_node_idx: int = -1
@export var pending_rest_node_idx: int = -1
@export var map_scroll_pos: float = -1.0
@export var is_in_combat: bool = false
@export var combat_state: Dictionary = {}
@export var current_enemy_path: String = ""
@export var last_combat_was_elite: bool = false
@export var last_combat_was_boss: bool = false
@export var pending_strength_bonus: int = 0

# New for relics
@export var current_relics: Array[String] = []
@export var run_metrics: Dictionary = {}

@export var completed: bool = false
