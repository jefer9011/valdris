extends Control

## UI controller for the Expedition Map.
## Handles rendering nodes, drawing connections, and managing scene transitions.

@export var node_visual_scene: PackedScene = preload("res://scenes/map/map_node_visual.tscn")

@onready var map_content: Control = $ScrollContainer/MapContent
@onready var connections_layer: Control = $ScrollContainer/MapContent/Connections
@onready var scroll_container: ScrollContainer = $ScrollContainer
@onready var fade_rect: ColorRect = $TransitionLayer/FadeRect
@onready var deck_viewer: DeckViewer = %DeckViewer

func _ready() -> void:
	# Fade in from black on start
	fade_rect.modulate.a = 1.0
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var start_fade = create_tween()
	start_fade.tween_property(fade_rect, "modulate:a", 0.0, 0.4)
	
	# Ensure we have a map to display
	if RunState.current_map == null:
		_generate_expedition_map()
	
	render_map()
	
	# Small delay to allow layout calculation before scrolling to bottom
	await get_tree().process_frame
	scroll_container.scroll_vertical = map_content.custom_minimum_size.y

## Generates a procedurally generated map using MapGenerator.
func _generate_expedition_map() -> void:
	RunState.current_map = MapGenerator.generate_map()

## Renders the current map state.
func render_map() -> void:
	var map = RunState.current_map
	if not map: return
	
	# 0. Calculate Bounds for Scroll
	var max_y = 0.0
	for node in map.nodes:
		max_y = max(max_y, node.position.y)
	map_content.custom_minimum_size = Vector2(1920, max_y + 200)

	# 1. Clean up previous instances
	for child in map_content.get_children():
		if child != connections_layer and not child is CanvasLayer:
			child.queue_free()
	
	for child in connections_layer.get_children():
		child.queue_free()
	
	# 2. Draw connections behind nodes
	for i in range(map.nodes.size()):
		var node = map.nodes[i]
		for target_idx in node.connections:
			if target_idx < map.nodes.size():
				var target_node = map.nodes[target_idx]
				_draw_connection(node, target_node)
	
	# 3. Instantiate visual nodes
	for node in map.nodes:
		var visual = node_visual_scene.instantiate()
		map_content.add_child(visual)
		
		# Center the 80x80 node on the node coordinate
		visual.position = node.position - Vector2(40, 40)
		visual.setup(node)
		visual.node_selected.connect(_on_node_selected)

func _draw_connection(from_node: MapNodeData, to_node: MapNodeData) -> void:
	var is_active_path = from_node.is_visited and (to_node.is_visited or to_node.is_available)
	var points = _generate_jagged_path(from_node.position, to_node.position)
	
	if is_active_path:
		var line = Line2D.new()
		for p in points:
			line.add_point(p)
		line.width = 5.0 # Grosor reducido según solicitud
		line.default_color = Color("#C8A84B") # Dorado opaco/quemado coherente
		line.antialiased = true
		line.joint_mode = Line2D.LINE_JOINT_ROUND
		line.begin_cap_mode = Line2D.LINE_CAP_ROUND
		line.end_cap_mode = Line2D.LINE_CAP_ROUND
		connections_layer.add_child(line)
	else:
		# Simulated dotted/dashed line for locked paths
		var dash_len = 8.0
		var gap_len = 12.0
		
		for i in range(points.size() - 1):
			var segment_start = points[i]
			var segment_end = points[i+1]
			var dist = segment_start.distance_to(segment_end)
			var dir = (segment_end - segment_start).normalized()
			
			var current_dist = 0.0
			while current_dist < dist:
				var dash_start = segment_start + dir * current_dist
				current_dist = min(current_dist + dash_len, dist)
				var dash_end = segment_start + dir * current_dist
				
				var dash_line = Line2D.new()
				dash_line.add_point(dash_start)
				dash_line.add_point(dash_end)
				dash_line.width = 2.5
				dash_line.default_color = Color("#C8A84B", 0.1) # Muy tenue
				dash_line.antialiased = true
				connections_layer.add_child(dash_line)
				
				current_dist += gap_len

func _generate_jagged_path(start: Vector2, end: Vector2) -> Array[Vector2]:
	var points: Array[Vector2] = [start]
	var dist = start.distance_to(end)
	var dir = (end - start).normalized()
	var normal = Vector2(-dir.y, dir.x)
	
	var num_segments = randi_range(4, 6)
	var seg_len = dist / num_segments
	
	for i in range(1, num_segments):
		var base_p = start + dir * (seg_len * i)
		# ATENUACIÓN POR SENO: 
		# El jitter es 0 en los extremos (0 y num_segments) y máximo al centro (PI/2).
		# Esto garantiza que las líneas conecten exactamente al centro de las salas.
		var factor = sin((float(i) / num_segments) * PI)
		var jitter = randf_range(-50.0, 50.0) * factor
		points.append(base_p + normal * jitter)
	
	points.append(end)
	return points

func _on_node_selected(node_data: MapNodeData) -> void:
	# Logical Update: Current node is visited
	node_data.is_visited = true
	node_data.is_available = false
	
	# Unlock next nodes
	for target_idx in node_data.connections:
		if target_idx < RunState.current_map.nodes.size():
			RunState.current_map.nodes[target_idx].is_available = true
	
	# Professional Transition
	var fade_tween = create_tween()
	fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	fade_tween.tween_property(fade_rect, "modulate:a", 1.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	
	match node_data.type:
		MapNodeData.NodeType.COMBAT, MapNodeData.NodeType.BOSS:
			RunState.current_enemy_path = node_data.target_enemy
			fade_tween.tween_callback(func(): get_tree().change_scene_to_file("res://scenes/combat/combat_prototype.tscn"))
		MapNodeData.NodeType.REST:
			RunState.player_current_health = min(RunState.player_max_health, RunState.player_current_health + 20)
			fade_tween.tween_callback(render_map)
			fade_tween.tween_property(fade_rect, "modulate:a", 0.0, 0.4)
			fade_tween.tween_callback(func(): fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE)
		MapNodeData.NodeType.EVENT:
			fade_tween.tween_callback(render_map)
			fade_tween.tween_property(fade_rect, "modulate:a", 0.0, 0.4)
			fade_tween.tween_callback(func(): fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE)

func _on_regen_button_pressed() -> void:
	_generate_expedition_map()
	render_map()
	scroll_container.scroll_vertical = map_content.custom_minimum_size.y

func _on_deck_button_pressed() -> void:
	if deck_viewer:
		# Arguments: draw, discard, exhaust, sanity, threshold, strength, mode
		deck_viewer.open_all_piles(RunState.current_deck, [], [], RunState.player_current_sanity, 0, 0, "info")
