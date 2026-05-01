extends Control

## UI controller for the Expedition Map.
## Handles rendering nodes, drawing connections, and managing scene transitions.

@export var node_visual_scene: PackedScene = preload("res://scenes/map/map_node_visual.tscn")

@onready var map_content: Control = $ScrollContainer/MapContent
@onready var connections_layer: Control = $ScrollContainer/MapContent/Connections

func _ready() -> void:
	# Ensure we have a map to display
	if RunState.current_map == null:
		_generate_simple_test_map()
	
	render_map()

## Generates a 3-node sequence: Combat -> Rest -> Boss
func _generate_simple_test_map() -> void:
	var map = MapData.new()
	
	# Node 1: Combat (Start)
	var n1 = MapNodeData.new()
	n1.type = MapNodeData.NodeType.COMBAT
	n1.position = Vector2(300, 540)
	n1.is_available = true # First node is available
	
	# Node 2: Rest
	var n2 = MapNodeData.new()
	n2.type = MapNodeData.NodeType.REST
	n2.position = Vector2(800, 540)
	
	# Node 3: Boss
	var n3 = MapNodeData.new()
	n3.type = MapNodeData.NodeType.BOSS
	n3.position = Vector2(1300, 540)
	
	# Linear connections
ual es func	n1.connections = [1]
	n2.connections = [2]
	
	map.nodes = [n1, n2, n3]
	RunState.current_map = map

## Renders the current map state.
func render_map() -> void:
	# Clean up previous instances
	for child in map_content.get_children():
		if child != connections_layer:
			child.queue_free()
	
	for child in connections_layer.get_children():
		child.queue_free()
	
	var map = RunState.current_map
	if not map: return
	
	# 1. Draw connections behind nodes
	for i in range(map.nodes.size()):
		var node = map.nodes[i]
		for target_idx in node.connections:
			if target_idx < map.nodes.size():
				var target_node = map.nodes[target_idx]
				_draw_connection(node.position, target_node.position)
	
	# 2. Instantiate visual nodes
	for node in map.nodes:
		var visual = node_visual_scene.instantiate()
		map_content.add_child(visual)
		
		# Center the 64x64 button on the node coordinate
		visual.position = node.position - Vector2(32, 32)
		visual.setup(node)
		visual.node_selected.connect(_on_node_selected)

func _draw_connection(from: Vector2, to: Vector2) -> void:
	var line = Line2D.new()
	line.add_point(from)
	line.add_point(to)
	line.width = 4.0
	line.default_color = Color("#EBC259", 0.3) # Burned Gold (Transparent)
	line.antialiased = true
	connections_layer.add_child(line)

func _on_node_selected(node_data: MapNodeData) -> void:
	# Logical Update: Current node is visited
	node_data.is_visited = true
	node_data.is_available = false
	
	# Unlock next nodes
	for target_idx in node_data.connections:
		if target_idx < RunState.current_map.nodes.size():
			RunState.current_map.nodes[target_idx].is_available = true
	
	# Scene transition based on type
	match node_data.type:
		MapNodeData.NodeType.COMBAT, MapNodeData.NodeType.BOSS:
			get_tree().change_scene_to_file("res://scenes/combat/combat_prototype.tscn")
		MapNodeData.NodeType.REST:
			# If we don't have a rest scene yet, just refresh the map
			# In a real game, change to a campfire scene
			render_map()
		MapNodeData.NodeType.EVENT:
			render_map()
