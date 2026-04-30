extends Button

signal node_selected(node_data: MapNodeData)

var node_data: MapNodeData

const COLOR_GOLD = Color("#EBC259")
const COLOR_VISITED = Color("#5C4B2B") # Darker, desaturated gold
const COLOR_LOCKED = Color("#2D2D2D") # Dark gray

func setup(data: MapNodeData) -> void:
	node_data = data
	
	# Set icon/text based on type
	match node_data.type:
		MapNodeData.NodeType.COMBAT:
			text = "⚔"
		MapNodeData.NodeType.REST:
			text = "⛺"
		MapNodeData.NodeType.EVENT:
			text = "?"
		MapNodeData.NodeType.BOSS:
			text = "💀"
	
	update_visuals()

func update_visuals() -> void:
	if node_data.is_visited:
		modulate = COLOR_VISITED
		disabled = true
	elif node_data.is_available:
		modulate = COLOR_GOLD
		disabled = false
	else:
		modulate = COLOR_LOCKED
		disabled = true

func _on_pressed() -> void:
	node_selected.emit(node_data)
