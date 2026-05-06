extends Control

## UI controller for the Expedition Map.
## Handles rendering nodes, drawing connections, and managing scene transitions.

@export var node_visual_scene: PackedScene = preload("res://scenes/map/map_node_visual.tscn")
@export var event_ui_scene: PackedScene = preload("res://scenes/ui/event_ui.tscn")

const RELIC_BAR_SCENE = preload("res://scenes/ui/components/relic_bar.tscn")
const HEALTH_BAR_SCENE = preload("res://scenes/ui/health_bar.tscn")
const SANITY_BAR_SCENE = preload("res://scenes/ui/components/sanity_bar.tscn")

@onready var map_content: Control = $ScrollContainer/MapContent
@onready var connections_layer: Control = $ScrollContainer/MapContent/Connections
@onready var scroll_container: ScrollContainer = $ScrollContainer
@onready var fade_rect: ColorRect = $TransitionLayer/FadeRect
@onready var deck_viewer: DeckViewer = %DeckViewer
@onready var progression_manager: Node = get_node("/root/ProgressionManager")
@onready var back_to_menu_button: Button = $UILayer/TopRightUI/BackToMenuButton

var codex_ui: CodexUI = null
var _event_ui: EventUI = null
var _relic_selection_ui: CanvasLayer = null
var _health_bar = null
var _sanity_bar = null

const RELIC_SELECTION_UI_SCRIPT = preload("res://scripts/ui/relic_selection_ui.gd")

# --- Lifecycle Methods ---

func _ready() -> void:
	_cache_codex_ui()
	_spawn_relic_bar()
	_spawn_status_hud()
	
	# BackToMenuButton has no scene-level connection, wire it here.
	back_to_menu_button.pressed.connect(_on_back_to_menu_pressed)
	
	# Fade in from black on start
	fade_rect.modulate.a = 1.0
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var start_fade = create_tween()
	start_fade.tween_property(fade_rect, "modulate:a", 0.0, 0.4)
	
	# Ensure we have a map to display
	if RunState.current_map == null:
		_generate_expedition_map()
	
	render_map()
	_position_scroll_auto()
	_update_status_hud()
	
	# Check if we just won an elite/boss fight and need to show relic modal
	if RunState.last_combat_was_elite or RunState.last_combat_was_boss:
		var source = "elite" if RunState.last_combat_was_elite else "boss"
		# Reset flags
		RunState.last_combat_was_elite = false
		RunState.last_combat_was_boss = false
		# Show modal after fade completes
		start_fade.tween_callback(func(): _show_relic_selection_modal(source))
	
	var debug_menu = get_node_or_null("DebugMenu")
	if debug_menu:
		debug_menu.add_all_cards_requested.connect(func():
			RunState.add_all_cards_to_deck()
			# No visual flash in map currently, but we could add one if needed
			print("DEBUG: All cards added to deck from Map")
		)

func _spawn_status_hud() -> void:
	var container = HBoxContainer.new()
	container.name = "StatusHUD"
	container.add_theme_constant_override("separation", 20)
	# Position top-left, after relics
	container.position = Vector2(250, 20)
	$UILayer.add_child(container)
	
	_health_bar = HEALTH_BAR_SCENE.instantiate()
	container.add_child(_health_bar)
	
	_sanity_bar = SANITY_BAR_SCENE.instantiate()
	container.add_child(_sanity_bar)

func _update_status_hud() -> void:
	if _health_bar:
		_health_bar.setup(RunState.player_max_health, RunState.player_current_health)
	if _sanity_bar:
		_sanity_bar.update_sanity(RunState.player_current_sanity)

# --- Public Methods ---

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

	# 2. Set node availability based on RunState
	_update_node_availability()
	
	# 3. Draw connections behind nodes
	for i in range(map.nodes.size()):
		var node = map.nodes[i]
		for target_idx in node.connections:
			if target_idx < map.nodes.size():
				var target_node = map.nodes[target_idx]
				_draw_connection(node, target_node)
	
	# 4. Instantiate visual nodes
	for node in map.nodes:
		var visual = node_visual_scene.instantiate()
		map_content.add_child(visual)
		
		visual.position = node.position - Vector2(40, 40)
		visual.setup(node)
		visual.node_selected.connect(_on_node_selected)

# --- Private Methods ---

func _position_scroll_auto() -> void:
	await get_tree().process_frame
	if RunState.map_scroll_pos >= 0:
		scroll_container.scroll_vertical = RunState.map_scroll_pos
	else:
		_position_scroll_at_start()

func _position_scroll_at_start() -> void:
	var start_nodes = RunState.current_map.nodes.filter(func(n): return n.column == 0)
	if not start_nodes.is_empty():
		var first_node = start_nodes[0]
		var viewport_h = scroll_container.get_viewport_rect().size.y
		var target_scroll = first_node.position.y - (viewport_h * 0.75)
		var max_scroll = map_content.custom_minimum_size.y - viewport_h
		scroll_container.scroll_vertical = clamp(target_scroll, 0, max_scroll)
		RunState.map_scroll_pos = scroll_container.scroll_vertical
	else:
		scroll_container.scroll_vertical = map_content.custom_minimum_size.y

func _generate_expedition_map() -> void:
	RunState.current_map = MapGenerator.generate_map()

func _update_node_availability() -> void:
	var map = RunState.current_map
	if not map: return

	for node in map.nodes:
		node.is_available = false
	
	if RunState.last_visited_node_idx == -1:
		for node in map.nodes:
			if node.column == 0:
				node.is_available = true
	else:
		if RunState.last_visited_node_idx < map.nodes.size():
			var last_node = map.nodes[RunState.last_visited_node_idx]
			for target_idx in last_node.connections:
				if target_idx < map.nodes.size():
					map.nodes[target_idx].is_available = true

func _draw_connection(from_node: MapNodeData, to_node: MapNodeData) -> void:
	var is_active_path = from_node.is_visited and (to_node.is_visited or to_node.is_available)
	var points = _generate_jagged_path(from_node.position, to_node.position)
	var line = Line2D.new()
	for p in points:
		line.add_point(p)
	line.antialiased = true
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND

	if is_active_path:
		line.width = 5.0
		line.default_color = Color("#C8A84B")
	else:
		line.width = 2.5
		line.default_color = Color("#C8A84B", 0.1)
		var mat = ShaderMaterial.new()
		mat.shader = preload("res://shaders/dashed_line.gdshader")
		var total_dist = 0.0
		for i in range(points.size() - 1):
			total_dist += points[i].distance_to(points[i+1])
		mat.set_shader_parameter("dash_count", total_dist / 20.0)
		mat.set_shader_parameter("dash_ratio", 0.4)
		line.material = mat

	connections_layer.add_child(line)

func _generate_jagged_path(start: Vector2, end: Vector2) -> Array[Vector2]:
	var points: Array[Vector2] = [start]
	var dist = start.distance_to(end)
	var dir = (end - start).normalized()
	var normal = Vector2(-dir.y, dir.x)
	var rng = RandomNumberGenerator.new()
	rng.seed = int(start.x + start.y + end.x + end.y)
	var num_segments = rng.randi_range(4, 6)
	var seg_len = dist / num_segments
	
	for i in range(1, num_segments):
		var base_p = start + dir * (seg_len * i)
		var factor = sin((float(i) / num_segments) * PI)
		var jitter = rng.randf_range(-50.0, 50.0) * factor
		points.append(base_p + normal * jitter)
	
	points.append(end)
	return points

func _apply_auto_scroll() -> void:
	if RunState.map_scroll_pos < 0: return
	var tween = create_tween().set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(scroll_container, "scroll_vertical", RunState.map_scroll_pos, 0.8)

# --- Signal Handlers ---

func _on_node_selected(node_data: MapNodeData) -> void:
	var viewport_h = scroll_container.get_viewport_rect().size.y
	var target_scroll = node_data.position.y - (viewport_h * 0.75)
	var max_scroll = map_content.custom_minimum_size.y - viewport_h
	RunState.map_scroll_pos = clamp(target_scroll, 0, max_scroll)
	RunState.last_visited_node_idx = RunState.current_map.nodes.find(node_data)
	node_data.is_visited = true
	
	_update_node_availability()
	
	var fade_tween = create_tween()
	fade_tween.tween_property(fade_rect, "modulate:a", 1.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	
	RunState.save_run_to_slot(progression_manager.current_slot)
	
	match node_data.type:
		MapNodeData.NodeType.COMBAT, MapNodeData.NodeType.BOSS, MapNodeData.NodeType.ELITE:
			RunState.current_enemy_path = node_data.target_enemy
			fade_tween.tween_callback(func(): get_tree().change_scene_to_file("res://scenes/combat/combat_prototype.tscn"))
		MapNodeData.NodeType.REST:
			RunState.player_current_health = min(RunState.player_max_health, RunState.player_current_health + 20)
			fade_tween.tween_callback(_apply_auto_scroll)
			fade_tween.tween_callback(render_map)
			fade_tween.tween_property(fade_rect, "modulate:a", 0.0, 0.4)
			fade_tween.tween_callback(func(): fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE)
		MapNodeData.NodeType.EVENT:
			fade_tween.tween_callback(_apply_auto_scroll)
			fade_tween.tween_callback(render_map)
			fade_tween.tween_property(fade_rect, "modulate:a", 0.0, 0.4)
			fade_tween.tween_callback(func():
				fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
				_show_event_modal()
			)

func _on_regen_button_pressed() -> void:
	RunState.map_scroll_pos = -1.0
	RunState.last_visited_node_idx = -1
	_generate_expedition_map()
	render_map()
	_position_scroll_at_start()

func _on_deck_button_pressed() -> void:
	if deck_viewer:
		deck_viewer.open_all_piles(RunState.current_deck, [], [], RunState.player_current_sanity, 0, 0, "info")

func _on_codex_button_pressed() -> void:
	var ui := _get_codex_ui()
	if is_instance_valid(ui):
		ui.open()
	else:
		push_warning("CodexUI no encontrado en la escena del mapa.")

func _cache_codex_ui() -> void:
	codex_ui = get_node_or_null("%CodexUI") as CodexUI
	if not is_instance_valid(codex_ui):
		codex_ui = find_child("CodexUI", true, false) as CodexUI

func _get_codex_ui() -> CodexUI:
	if not is_instance_valid(codex_ui):
		_cache_codex_ui()
	return codex_ui

func _on_back_to_menu_pressed() -> void:
	RunState.save_run_to_slot(progression_manager.current_slot)
	ProgressionManager.save_progression()
	
	var fade_tween = create_tween()
	fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	fade_tween.tween_property(fade_rect, "modulate:a", 1.0, 0.6)
	fade_tween.tween_callback(func(): get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn"))


# === Relic Bar ===

func _spawn_relic_bar() -> void:
	var bar = RELIC_BAR_SCENE.instantiate()
	bar.name = "RelicBar"
	# Posicionada en esquina superior izquierda del UILayer.
	bar.position = Vector2(20, 20)
	$UILayer.add_child(bar)

# === Modal de Selección de Reliquias (Élite / Evento) ===

func _show_relic_selection_modal(source: String = "event") -> void:
	# Instanciar el modal si no existe (usar script directamente)
	if not is_instance_valid(_relic_selection_ui):
		_relic_selection_ui = CanvasLayer.new()
		_relic_selection_ui.set_script(RELIC_SELECTION_UI_SCRIPT)
		# No ocultamos el CanvasLayer directamente aquí para evitar conflictos con su lógica interna
		add_child(_relic_selection_ui)
		_relic_selection_ui.relic_selected.connect(_on_relic_selected_from_modal)
		_relic_selection_ui.skip_pressed.connect(_on_relic_modal_skip)
	
	_relic_selection_ui.show_modal(source)

func _on_relic_selected_from_modal(relic: RelicData) -> void:
	RelicManager.add_relic(relic)
	print("Reliquia obtenida: " + relic.relic_name)
	# La barra de reliquias se actualiza sola mediante señales del RelicManager.

func _on_relic_modal_skip() -> void:
	print("Pasaste la oferta de reliquia.")

# === Modal de Evento Narrativo ===

func _show_event_modal() -> void:
	if not is_instance_valid(_event_ui):
		_event_ui = event_ui_scene.instantiate()
		$UILayer.add_child(_event_ui)
		_event_ui.event_finished.connect(func(): 
			render_map()
			_update_status_hud()
		)
	
	# For now, load a sample event or create one dynamically
	var sample_event = _create_sample_event()
	_event_ui.show_event(sample_event)

func _create_sample_event() -> EventData:
	var event = EventData.new()
	event.title = "El Erudito de Ziguratt"
	event.description = "Un erudito herido te ofrece un pergamino manchado. Dice que contiene los planos del laberinto, pero sus ojos no dejan de mirar tu vitalidad con envidia."
	event.madness_description = "Las sombras te susurran que su sangre es oro líquido. El hombre frente a ti tiene un rostro que se derrite como cera pálida. El mapa grita."
	
	var opt1 = EventOptionData.new()
	opt1.option_text = "Ofrecer tu esencia y tomar el mapa"
	opt1.consequence_text = "-10 HP Máximo. Ganas una carta."
	opt1.hidden_twist = "El erudito absorbe tu vitalidad. Sus heridas cierran mientras tú sientes un frío eterno. Has ganado conocimiento, pero a un precio de sangre."
	opt1.effects = {
		"max_hp": -10, 
		"sanity": -10,
		"add_card": "res://resources/cards/cenizar_de_ur.tres"
	}
	
	var opt2 = EventOptionData.new()
	opt2.option_text = "Ignorarlo y seguir tu camino"
	opt2.consequence_text = "No pasa nada... por ahora."
	opt2.hidden_twist = "Dejas al hombre atrás. Sus lamentos se pierden en el viento del desierto, pero tu mente descansa tranquila por un momento."
	opt2.effects = {"sanity": 5}
	
	var opt3 = EventOptionData.new()
	opt3.option_text = "[LOCURA] Arrebatarle el mapa y su aliento"
	opt3.consequence_text = "+5 Fuerza para el próximo combate."
	opt3.hidden_twist = "No hay piedad en Valdris. Aplastas su cráneo y bebes su último suspiro. El mapa ahora te pertenece, bañado en una verdad carmesí."
	opt3.requirements = {"sanity_below": 25}
	opt3.effects = {"strength": 5, "sanity": -20}
	
	var options_list: Array[EventOptionData] = [opt1, opt2, opt3]
	event.options = options_list
	return event
