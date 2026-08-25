extends Control

signal node_selected(node_data: MapNodeData)

var node_data: MapNodeData
var breath_tween: Tween

@onready var aura: TextureRect = $Aura
@onready var icon_label: Label = $Visuals/IconLabel
@onready var button: Button = $Button
@onready var background_panel: Panel = $BackgroundPanel
@onready var tooltip: PanelContainer = $Tooltip
@onready var tooltip_label: Label = $Tooltip/Margin/Label

const COLOR_GOLD = Color("#C8A84B") # Dorado quemado/opaco (Standard de cartas)
const COLOR_GOLD_BRIGHT = Color("#EBC259") # Dorado iluminado (sin HDR excesivo)
const COLOR_VISITED = Color("#5C4B2B")
const COLOR_LOCKED = Color("#1A1A1A") # Near black for background
const ICON_COLOR_DARK = Color("#1A1A1A")
const ICON_COLOR_LIGHT = Color("#C8A84B")

const OCCULT_SYMBOLS = ["𒀭", "𒆠", "𒈨", "𒈾", "𒃻", " машиналарын", "𒅒", "𒈙", "原始内容存档", "𒎕", "𒎙"]

func setup(data: MapNodeData) -> void:
	node_data = data
	
	# Set icon and tooltip based on type
	match node_data.type:
		MapNodeData.NodeType.COMBAT:
			icon_label.text = "⚔"
			tooltip_label.text = "Prueba de Sangre"
		MapNodeData.NodeType.REST:
			icon_label.text = "⛺"
			tooltip_label.text = "Refugio del Sol"
		MapNodeData.NodeType.EVENT:
			# 15% de probabilidad de La Sigila Amarilla (🜏) o runas mesopotámicas
			if randf() < 0.15:
				icon_label.text = "🜏"
				icon_label.add_theme_color_override("font_color", Color(1.4, 1.1, 0.2)) # Signo Amarillo brillante
				tooltip_label.text = "La Sigila de Carcosa"
			else:
				icon_label.text = OCCULT_SYMBOLS.pick_random()
				tooltip_label.text = "Augurio Desconocido"
		MapNodeData.NodeType.BOSS:
			icon_label.text = "💀"
			tooltip_label.text = "El Rey de Amarillo"
		MapNodeData.NodeType.ELITE:
			icon_label.text = "✦"
			tooltip_label.text = "Élite: Reliquia Garantizada"
	
	update_visuals()

func is_visible_for_sanity(sanity: int) -> bool:
	return sanity >= node_data.sanity_requirement_min and sanity <= node_data.sanity_requirement_max

func update_visuals() -> void:
	if breath_tween:
		breath_tween.kill()
	self.scale = Vector2.ONE
	tooltip.modulate.a = 0
	tooltip.position.y = -60
	
	# Carcosa Visual Logic
	var is_carcosa = node_data.sanity_requirement_max <= 25
	var is_conviction = node_data.sanity_requirement_min >= 75
	
	if is_carcosa:
		background_panel.self_modulate = Color(0.4, 0.1, 0.5) # Púrpura/Negro Carcosa
		icon_label.add_theme_color_override("font_color", Color(1.5, 1.2, 0.2)) # Amarillo brillante
	elif is_conviction:
		background_panel.self_modulate = Color(0.9, 0.8, 0.2) # Oro brillante
		icon_label.add_theme_color_override("font_color", Color(0.1, 0.1, 0.1))
	
	if node_data.is_visited:
		background_panel.self_modulate = COLOR_VISITED
		icon_label.add_theme_color_override("font_color", ICON_COLOR_DARK)
		button.disabled = true
		aura.modulate.a = 0
	elif node_data.is_available:
		background_panel.self_modulate = COLOR_GOLD
		icon_label.add_theme_color_override("font_color", ICON_COLOR_DARK)
		button.disabled = false
		aura.modulate.a = 0.6 # Aura más visible para salas elegibles
		_start_breathing()
	else:
		background_panel.self_modulate = COLOR_LOCKED
		icon_label.add_theme_color_override("font_color", COLOR_VISITED) # Faded icon
		button.disabled = true
		aura.modulate.a = 0

func _start_breathing() -> void:
	breath_tween = create_tween().set_loops()
	breath_tween.tween_property(self, "scale", Vector2(1.08, 1.05), 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	breath_tween.tween_property(self, "scale", Vector2(0.92, 0.95), 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _on_button_pressed() -> void:
	node_selected.emit(node_data)

func _on_button_mouse_entered() -> void:
	if not button.disabled:
		if breath_tween: breath_tween.pause()
		
		var hover_tween = create_tween().set_parallel(true)
		# 1. Glow illumination
		hover_tween.tween_property(background_panel, "self_modulate", COLOR_GOLD_BRIGHT, 0.1)
		hover_tween.tween_property(aura, "modulate:a", 0.9, 0.1)
		# 2. Scale
		hover_tween.tween_property(self, "scale", Vector2(1.25, 1.25), 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		# 3. Tooltip fade & slide
		hover_tween.tween_property(tooltip, "modulate:a", 1.0, 0.15)
		hover_tween.tween_property(tooltip, "position:y", -80, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_button_mouse_exited() -> void:
	if not button.disabled:
		var exit_tween = create_tween().set_parallel(true)
		# 1. Reset Glow
		exit_tween.tween_property(background_panel, "self_modulate", COLOR_GOLD, 0.1)
		exit_tween.tween_property(aura, "modulate:a", 0.6, 0.1)
		# 2. Scale
		exit_tween.tween_property(self, "scale", Vector2(1.0, 1.0), 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		# 3. Tooltip fade & reset position
		exit_tween.tween_property(tooltip, "modulate:a", 0.0, 0.1)
		exit_tween.tween_property(tooltip, "position:y", -60, 0.1)
		
		exit_tween.set_parallel(false)
		exit_tween.tween_callback(func(): if breath_tween: breath_tween.play())
