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

const Green=preload("res://scripts/map/verde.gd")
var shell: MapRitualShell
var paths: MapRitualPaths
var _rest_ui: RefugeUI
var _focused_node: MapNodeData
var _transitioning := false
var _scroll_tween: Tween
var _transition_title: Label
var _entry_tween: Tween
var _node_visuals: Array[Control] = []
var codex_ui: CodexUI = null
var _event_ui: EventUI = null
var _relic_selection_ui: CanvasLayer = null
var _health_bar = null
var _sanity_bar = null

const RELIC_SELECTION_UI_SCRIPT = preload("res://scripts/ui/relic_selection_ui.gd")

# --- Lifecycle Methods ---

var loading
func _ready() -> void:
	preload("res://scripts/ui/mando.gd").attach(self,"map")
	_transitioning = true
	_cache_codex_ui()
	_setup_dev_menu()
	var stagger := Green.green() and has_meta(&"preparar_salas")
	if stagger:
		# El mínimo original de 1920 no debe ensanchar el mapa durante el relevo.
		map_content.custom_minimum_size.x = 800
		await get_tree().process_frame
		if not is_inside_tree(): return
		await RenderingServer.frame_post_draw
		if not is_inside_tree(): return
	_build_ritual_map()
	_spawn_relic_bar()
	_spawn_status_hud()
	
	# BackToMenuButton has no scene-level connection, wire it here.
	back_to_menu_button.pressed.connect(_on_back_to_menu_pressed)
	
	AudioManager.set_context("verde_mapa" if RunState.letania else "map")
	# Ensure we have a map to display
	if RunState.current_map == null:
		_generate_expedition_map()
	
	if RunState.run_metrics.is_empty():
		RunState.record_metric("expedition_started")
	MapGenerator.ensure_open_routes(RunState.current_map)
	# Esperar a completar las salas antes de abrir el mapa o su recompensa.
	if stagger:
		await RenderingServer.frame_post_draw
		if not is_inside_tree(): return
	await render_map(stagger)
	if not is_inside_tree(): return
	if RunState.letania and DisplayServer.get_name()!="headless":
		loading=preload("res://scripts/map/encounter_cache.gd").new()
		RunState.add_child(loading)
		loading.prepare()
		tree_exiting.connect(loading.finish,CONNECT_DEFERRED | CONNECT_ONE_SHOT)
	_position_scroll_auto()
	if has_meta(&"preparar_salas"):
		remove_meta(&"preparar_salas")
		if not is_equal_approx(map_content.custom_minimum_size.x, maxf(800,scroll_container.size.x-12)):
			render_map()

	# Fade in from black on start
	fade_rect.modulate.a = 0. if RunState.letania else 1.0
	fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var start_fade = create_tween()
	start_fade.tween_property(fade_rect, "modulate:a", 0.0, .02 if RunState.letania else 0.4)
	start_fade.tween_callback(_unlock_map)
	start_fade.tween_callback(func(): if RestRules.has_pending_visit(): _show_refuge())

	# Check if we just won an elite/boss fight and need to show relic modal
	if RunState.last_combat_was_elite or RunState.last_combat_was_boss:
		var source = "elite" if RunState.last_combat_was_elite else "boss"
		# La oferta sigue pendiente hasta confirmar una elección o rechazarla.
		# Show modal after fade completes
		start_fade.tween_callback(func(): _show_relic_selection_modal(source))

func _setup_dev_menu() -> void:
	var debug_menu = get_node_or_null("DebugMenu")
	if debug_menu:
		debug_menu.toggle_btn.theme = RitualDesign.get_theme()
		debug_menu.toggle_btn.theme_type_variation = "RitualSecondary"
		debug_menu.toggle_btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		debug_menu.instalar_duelos(_ensayar_enemigo)
		debug_menu.toggle_btn.text = "DEV · Combates   L3"
		debug_menu.panel.visibility_changed.connect(func():
			if not debug_menu.panel.visible: _select_next.call_deferred()
		)
		debug_menu.toggle_btn.add_theme_color_override("font_color", Color("edca85"))
		debug_menu.toggle_btn.offset_left = -246
		debug_menu.toggle_btn.offset_right = -36
		debug_menu.toggle_btn.offset_top = -74;debug_menu.toggle_btn.offset_bottom = -30
		debug_menu.add_all_cards_requested.connect(func():
			RunState.add_all_cards_to_deck()
			print("DEBUG: All cards added to deck from Map")
		)
		debug_menu.force_event_requested.connect(func(event_id: String):
			_show_event_modal(event_id)
		)

func _ensayar_enemigo(clave: String) -> void:
	if _transitioning or RunState.practice or shell.modal.visible or RestRules.has_pending_visit(): return
	for overlay in [deck_viewer, codex_ui, _event_ui, _rest_ui, _relic_selection_ui]:
		if is_instance_valid(overlay) and overlay.visible: return
	var path := "res://resources/enemies/la_congregacion.tres"
	if clave == "pesador":
		path = Green.PESADOR
	elif clave in Green.FOES.values():
		path = "res://resources/umbral/" + clave + ".tres"
	elif clave not in ["coro", "clasica"]:
		return
	_transitioning = true
	RunState.begin_dev_duel(path, clave == "coro")
	if get_tree().change_scene_to_file("res://scenes/combat/combat_prototype.tscn") != OK:
		RunState.end_practice()
		_transitioning = false
		push_error("No se pudo abrir el duelo de prueba.")

func _build_ritual_map() -> void:
	$Background.color = RitualDesign.INK
	$Background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$UILayer/TopRightUI.hide()
	shell = MapRitualShell.new()
	shell.name = "RitualShell"
	$UILayer.add_child(shell)
	$UILayer.move_child(shell,0)
	shell.deck_requested.connect(_on_deck_button_pressed)
	shell.codex_requested.connect(_on_codex_button_pressed)
	shell.exit_requested.connect(_on_back_to_menu_pressed)
	shell.center_requested.connect(_center_on_position)
	shell.destination_requested.connect(func(): if _focused_node: _on_node_selected(_focused_node))
	shell.motion_changed.connect(func(enabled): paths.motion_enabled = enabled;paths.queue_redraw())
	scroll_container.theme = RitualDesign.get_theme()
	scroll_container.offset_left = 372
	scroll_container.offset_top = 202
	scroll_container.offset_right = -24
	scroll_container.offset_bottom = -92
	scroll_container.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll_container.follow_focus = true
	scroll_container.get_v_scroll_bar().value_changed.connect(func(value): if not _transitioning: RunState.map_scroll_pos = value)
	scroll_container.resized.connect(func():
		if not has_meta(&"preparar_salas"): render_map.call_deferred()
	)
	_transition_title = RitualDesign.label("Anillo Verde" if RunState.letania else "Las ruinas de Valdris",36,RitualDesign.GOLD,true)
	fade_rect.add_child(_transition_title)
	_transition_title.visible=not RunState.letania
	_transition_title.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_transition_title.offset_left = -400;_transition_title.offset_right = 400
	_transition_title.offset_top = -40;_transition_title.offset_bottom = 40
	_transition_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	connections_layer.hide()
	paths = MapRitualPaths.new()
	paths.name = "RitualPaths"
	paths.motion_enabled = shell.motion_enabled
	map_content.add_child(paths)
	map_content.move_child(paths,0)

func _spawn_status_hud() -> void:
	_health_bar = HEALTH_BAR_SCENE.instantiate()
	shell.status_stack.add_child(RitualDesign.label("VIDA",12,RitualDesign.MUTED))
	shell.status_stack.add_child(_health_bar)
	_health_bar.background.color = Color("#2D2420")
	_health_bar.health_bar.color = Color("#9B5148")
	_health_bar.health_text.add_theme_font_size_override("font_size",17)
	_sanity_bar = SANITY_BAR_SCENE.instantiate()
	shell.status_stack.add_child(_sanity_bar)
	_sanity_bar.custom_minimum_size.y=54
	_sanity_bar.background.hide()
	_sanity_bar.sanity_label.hide()
	preload("res://scripts/ui/ritual/astro41.gd").mount(_sanity_bar,"map_mind")

func _update_status_hud() -> void:
	if _health_bar:
		_health_bar.setup(RunState.player_current_health, RunState.player_max_health)
	if _sanity_bar:
		_sanity_bar.setup(RunState.player_current_sanity, RunState.player_max_sanity)

# --- Public Methods ---

func render_map(stagger: bool = false, reuse: bool = false) -> void:
	_update_status_hud()
	var map = RunState.current_map
	if not map or not is_instance_valid(paths): return
	if _entry_tween: _entry_tween.kill()
	# Una elección puede revelar u ocultar una sola ruta. Conservar los
	# controles supervivientes (incluido su foco) y reconciliar por nodo.
	var previous := {}
	for visual in _node_visuals:
		if reuse and _is_node_visible(visual.node_data) and map.nodes.has(visual.node_data):
			previous[visual.node_data] = visual
		else:
			map_content.remove_child(visual)
			visual.queue_free()
	_node_visuals.clear()
	var max_y := 0.0
	for node in map.nodes: max_y = maxf(max_y,node.position.y)
	map_content.custom_minimum_size = Vector2(maxf(800,scroll_container.size.x-12),max_y+180)
	map_content.size = map_content.custom_minimum_size
	paths.size = map_content.size
	_update_node_availability()
	paths.routes.clear();paths.levels.clear()
	var columns := {}
	for node in map.nodes:
		if not _is_node_visible(node): continue
		if stagger and not _node_visuals.is_empty() and _node_visuals.size() % 14 == 0:
			await RenderingServer.frame_post_draw
			if not is_inside_tree(): return
		if not columns.has(node.column):
			columns[node.column] = true
			paths.levels.append({"column":node.column,"y":node.position.y})
		for target_idx in node.connections:
			if target_idx < 0 or target_idx >= map.nodes.size(): continue
			var target = map.nodes[target_idx]
			if not _is_node_visible(target): continue
			paths.routes.append({"from":node,"to":target,"points":MapRitualPaths.curve(_map_position(node),_map_position(target)),"offset":float(node.column)*.13})
		if previous.has(node):
			var kept = previous[node]
			kept.modulate.a = 1.0
			var active: bool = node.is_available and not node.is_visited
			if active != (kept.button.focus_mode == Control.FOCUS_ALL):
				kept.update_visuals()
			_node_visuals.append(kept)
			continue
		var visual = node_visual_scene.instantiate()
		map_content.add_child(visual)
		visual.position = _map_position(node)-Vector2(60,48)
		visual.selected = map.nodes.find(node) == RunState.last_visited_node_idx
		visual.controller=get_node_or_null("Mando")
		visual.setup(node)
		if Green.green():
			var z:=Green.mark(node.visual_symbol)
			visual.glyph.texture=Green.icon(z)
			visual.caption.text=Green.SHORT.get(z,Green.ROOMS[z][0])
			visual.button.accessibility_name=Green.ROOMS[z][0]
		visual.node_selected.connect(_on_node_selected)
		visual.node_focused.connect(_inspect_node)
		visual.node_unfocused.connect(func(_data): paths.hover_node = _focused_node;paths.queue_redraw())
		_node_visuals.append(visual)
	paths.queue_redraw()
	if shell.motion_enabled and not reuse:
		_entry_tween = create_tween().set_parallel(true)
		for i in _node_visuals.size():
			var visual := _node_visuals[i]
			visual.modulate.a = 0
			_entry_tween.tween_property(visual,"modulate:a",1,.24).set_delay(minf(.18,float(i)*.006))
	_update_route_header(columns.size())
	_select_next.call_deferred()

func _update_route_header(column_count: int) -> void:
	var map = RunState.current_map
	var column := 0
	if RunState.last_visited_node_idx >= 0 and RunState.last_visited_node_idx < map.nodes.size(): column = map.nodes[RunState.last_visited_node_idx].column+1
	shell.route_progress.text = "TRAMO %02d / %02d" % [mini(column+1,column_count),column_count]
	shell.enter_button.disabled = _transitioning or _focused_node == null or not _focused_node.is_available or _focused_node.is_visited
	if Green.green():
		shell.map_title.text="Anillo Verde   ·   %s   ·   %d oro"%[["Las afueras","El diezmo","El umbral"][mini(2,column/5)],Green.gold()]
		if RunState.pacto_grano: shell.map_title.text+="   ·   Deuda"

func _select_next():
	if _transitioning or not is_inside_tree() or shell.modal.visible:return
	if RunState.last_combat_was_elite or RunState.last_combat_was_boss:return
	if $DebugMenu.panel.visible:return
	if get_viewport().gui_get_focus_owner() is LineEdit:return
	for overlay in [deck_viewer,codex_ui,_event_ui,_rest_ui,_relic_selection_ui]:
		if is_instance_valid(overlay) and overlay.visible:return
	var next_room:Control
	for visual in _node_visuals:
		if visual.is_visible_in_tree() and visual.node_data.is_available and not visual.node_data.is_visited:
			if not next_room:next_room=visual
			if visual.node_data==_focused_node:
				next_room=visual
				break
	if not next_room:
		_focused_node=null
		shell.enter_button.disabled=true
		return
	next_room.button.grab_focus()
	_inspect_node(next_room.node_data)
	_scroll_to_node(next_room.node_data,false)

func _map_position(node: MapNodeData) -> Vector2:
	return Vector2(92 + clampf(node.position.x/1920.0,0,1)*(map_content.custom_minimum_size.x-184),node.position.y)

func _inspect_node(node: MapNodeData) -> void:
	_focused_node = node
	if is_instance_valid(loading) and node.is_available:
		# Anticipar el relevo de la ruta sin escribir el destino en el mapa.
		loading.focus(Green.rival_for(node) if Green.green() else node.target_enemy)
	paths.hover_node = node;paths.queue_redraw()
	shell.detail_kicker.text = "DESTINO"
	shell.detail_icon.texture = MapRitualDesign.ICONS[node.type]
	shell.detail_icon.self_modulate = MapRitualDesign.accent(node.type)
	shell.detail_title.text = MapRitualDesign.title(node.type)
	shell.detail_body.text = MapRitualDesign.description(node.type)
	shell.detail_state.text = "RECORRIDO" if node.is_visited else ("RUTA DISPONIBLE" if node.is_available else "MÁS ADELANTE")
	shell.detail_gate.text = ""
	if node.sanity_requirement_min > 0: shell.detail_gate.text = "Requiere cordura ≥ %d" % node.sanity_requirement_min
	elif node.sanity_requirement_max < 100: shell.detail_gate.text = "Requiere cordura ≤ %d" % node.sanity_requirement_max
	if Green.green():
		var mark:=Green.mark(node.visual_symbol)
		var info:Array=Green.ROOMS[mark]
		shell.detail_icon.texture=Green.icon(mark)
		shell.detail_icon.self_modulate=Color("f4d392")
		shell.detail_title.text=info[0]
		shell.detail_kicker.text=info[1].to_upper()
		shell.detail_body.text=info[2]
		match Green.route(node):
			"Sello": shell.detail_gate.text="Sello · %d bloqueo · 2 cartas"%[12 if RunState.player_current_sanity>=75 else (4 if RunState.player_current_sanity>=50 else 0)]
			"Eco": shell.detail_gate.text="Eco · 4ª carta por 8 de cordura"
	elif node.type == MapNodeData.NodeType.REST and not node.is_visited:
		shell.detail_body.text += "\nCurar aquí: +%d de vida. También puedes elegir cordura o retirar una carta." % RestRules.healing()
	shell.enter_button.disabled = _transitioning or not node.is_available or node.is_visited

func _unlock_map() -> void:
	_transitioning = false
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_select_next.call_deferred()

func _center_on_position() -> void:
	var index := RunState.last_visited_node_idx
	var node: MapNodeData
	if index >= 0 and index < RunState.current_map.nodes.size(): node = RunState.current_map.nodes[index]
	else:
		for candidate in RunState.current_map.nodes:
			if candidate.is_available and _is_node_visible(candidate): node = candidate;break
	if node:
		_scroll_to_node(node,true)
		for visual in _node_visuals:
			if visual.node_data.is_available and not visual.node_data.is_visited:
				visual.button.grab_focus();break

func _scroll_to_node(node: MapNodeData,animated: bool) -> void:
	var target := clampf(node.position.y-scroll_container.size.y*(.55 if Green.green() else .68),0,maxf(0,map_content.custom_minimum_size.y-scroll_container.size.y))
	RunState.map_scroll_pos = target
	if _scroll_tween: _scroll_tween.kill()
	if animated and shell.motion_enabled:
		_scroll_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_scroll_tween.tween_property(scroll_container,"scroll_vertical",int(target),.4)
	else: scroll_container.scroll_vertical = int(target)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		_unhandled_key_input(event)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel") or _transitioning: return
	if $DebugMenu.panel.visible:
		$DebugMenu.panel.hide()
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(_rest_ui) and _rest_ui.visible: return
	if is_instance_valid(_relic_selection_ui) and _relic_selection_ui.visible: return
	if deck_viewer.visible or (is_instance_valid(codex_ui) and codex_ui.visible) or (is_instance_valid(_event_ui) and _event_ui.visible): return
	if shell.modal.visible: shell.close_modal()
	else: shell.open_menu()
	get_viewport().set_input_as_handled()

func _is_node_visible(node: MapNodeData) -> bool:
	if Green.green() and node.row==3:
		if node.is_visited: return true
		if RunState.last_visited_node_idx>=0 and node.column<=RunState.current_map.nodes[RunState.last_visited_node_idx].column: return false
	return RunState.player_current_sanity >= node.sanity_requirement_min \
		and RunState.player_current_sanity <= node.sanity_requirement_max

# --- Private Methods ---

func _position_scroll_auto() -> void:
	await get_tree().process_frame
	# Una posición de lectura antigua no debe desplazar la nueva ruta.
	if not is_inside_tree():return
	if Green.green():
		_select_next()
		return
	if RunState.map_scroll_pos >= 0:
		scroll_container.scroll_vertical = RunState.map_scroll_pos
	else:
		_position_scroll_at_start()

func _position_scroll_at_start() -> void:
	var start_nodes = RunState.current_map.nodes.filter(func(n): return n.column == 0)
	if not start_nodes.is_empty():
		var first_node = start_nodes[0]
		var viewport_h = scroll_container.size.y
		var target_scroll = first_node.position.y - (viewport_h * 0.75)
		var max_scroll = map_content.custom_minimum_size.y - viewport_h
		scroll_container.scroll_vertical = clamp(target_scroll, 0, max_scroll)
		RunState.map_scroll_pos = scroll_container.scroll_vertical
	else:
		scroll_container.scroll_vertical = map_content.custom_minimum_size.y

func _generate_expedition_map() -> void:
	if RunState.letania:
		if not RunState.run_metrics.has("green_seed"): RunState.run_metrics.green_seed=RandomNumberGenerator.new().randi()
		RunState.current_map=Green.generate(RunState.run_metrics.green_seed)
	else: RunState.current_map = MapGenerator.generate_map()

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

func _apply_auto_scroll() -> void:
	if RunState.map_scroll_pos < 0: return
	if _scroll_tween: _scroll_tween.kill()
	_scroll_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_scroll_tween.tween_property(scroll_container,"scroll_vertical",int(RunState.map_scroll_pos),.4 if shell.motion_enabled else .01)

# --- Signal Handlers ---

const Omens=preload("res://scripts/map/augurios.gd")

func _on_node_selected(node_data: MapNodeData) -> void:
	if RestRules.has_pending_visit() or (is_instance_valid(_rest_ui) and _rest_ui.visible): return
	if _transitioning or node_data == null or not RunState.current_map.nodes.has(node_data): return
	if shell.modal.visible or deck_viewer.visible or (is_instance_valid(codex_ui) and codex_ui.visible): return
	if is_instance_valid(_event_ui) and _event_ui.visible: return
	if is_instance_valid(_relic_selection_ui) and _relic_selection_ui.visible: return
	_update_node_availability()
	if node_data.is_visited or not node_data.is_available or not _is_node_visible(node_data): return
	_transitioning = true
	fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	shell.enter_button.disabled = true
	if not (Green.green() and node_data.column==8 and node_data.visual_symbol=="A"):AudioManager.cue_162("papel")
	_transition_title.text = Green.ROOMS[Green.mark(node_data.visual_symbol)][0] if Green.green() else MapRitualDesign.title(node_data.type)
	var omen:Omens
	var decision:Dictionary
	if Green.green() and node_data.target_enemy.is_empty():
		fade_rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
		AudioManager.set_context("verde_augurio")
		var accepted:=false
		if node_data.visual_symbol=="A" and Omens.ROOMS.has(node_data.column):
			omen=Omens.new()
			add_child(omen)
			var key:String=Omens.ROOMS[node_data.column]
			if key=="barca":key=Omens.Shore.next_chapter()
			omen.show_chapter(key,shell.motion_enabled)
			decision=await omen.chosen
			accepted=Omens.apply(key,decision)
		else:
			var choice:Array=await _green_choice("A" if node_data.visual_symbol=="?" else node_data.visual_symbol)
			accepted=not choice.is_empty() and Green.apply(choice)
		if not accepted:
			if omen:omen.queue_free()
			AudioManager.set_context("verde_mapa")
			_unlock_map()
			return
	var viewport_h = scroll_container.size.y
	var target_scroll = node_data.position.y - (viewport_h * 0.75)
	var max_scroll = map_content.custom_minimum_size.y - viewport_h
	RunState.map_scroll_pos = clamp(target_scroll, 0, max_scroll)
	RunState.last_visited_node_idx = RunState.current_map.nodes.find(node_data)
	if Green.green():node_data.target_enemy=Green.rival_for(node_data)
	node_data.is_visited = true
	for visual in _node_visuals:
		var was_selected: bool = visual.selected
		visual.selected = visual.node_data == node_data
		if was_selected or visual.selected: visual.update_visuals()
	paths.queue_redraw()
	RunState.record_metric("node_entered", {"type": MapNodeData.NodeType.keys()[node_data.type]})
	
	_update_node_availability()
	if Green.green() and node_data.target_enemy.is_empty():
		if RunState.save_run_to_slot(progression_manager.current_slot)!=OK: push_warning("No se guardó el tramo.")
		if omen:
			await omen.conclude(decision)
			omen.queue_free()
		# Confirmar el guardado antes de devolver el foco. Separar del mismo
		# fotograma el relevo de música y el redibujado de las rutas.
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			if not is_inside_tree(): return
		AudioManager.set_context("verde_mapa")
		render_map(false, true)
		_unlock_map()
		return
	
	if Green.green() and is_instance_valid(loading) and not node_data.target_enemy.is_empty():
		await loading.preparar_entrada(node_data.target_enemy)
		if not is_inside_tree():return
	var fade_tween = create_tween()
	fade_tween.tween_property(fade_rect, "modulate:a", 1.0, .16 if Green.green() else 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	
	match node_data.type:
		MapNodeData.NodeType.COMBAT, MapNodeData.NodeType.BOSS, MapNodeData.NodeType.ELITE:
			RunState.current_enemy_path = node_data.target_enemy
			if node_data.target_enemy == "res://resources/umbral/testigo.tres":
				RunState.record_metric("witness_enter")
				RunState.run_metrics["witness_id"] = Crypto.new().generate_random_bytes(16).hex_encode()
			RunState.is_in_combat = true
			RunState.combat_state = {}
			RunState.save_run_to_slot(progression_manager.current_slot)
			fade_tween.tween_callback(func(): preload("res://scripts/ui/ritual/umbral.gd").cross(get_tree(),"res://scenes/combat/combat_prototype.tscn"))
		MapNodeData.NodeType.REST:
			RunState.pending_rest_node_idx = RunState.current_map.nodes.find(node_data)
			RunState.save_run_to_slot(progression_manager.current_slot)
			fade_tween.tween_callback(_apply_auto_scroll)
			fade_tween.tween_callback(render_map)
			fade_tween.tween_callback(_show_refuge)
			fade_tween.tween_property(fade_rect,"modulate:a",0.0,.4)
			fade_tween.tween_callback(_unlock_map)
		MapNodeData.NodeType.EVENT:
			RunState.save_run_to_slot(progression_manager.current_slot)
			AudioManager.play("lore_reveal")
			fade_tween.tween_callback(_apply_auto_scroll)
			fade_tween.tween_callback(render_map)
			fade_tween.tween_property(fade_rect, "modulate:a", 0.0, .02 if RunState.letania else 0.4)
			fade_tween.tween_callback(func():
				_unlock_map()
				_show_event_modal()
			)

signal green_picked(option:Array)
func _green_choice(z:String)->Array:
	var layer:=CanvasLayer.new()
	layer.layer=85
	add_child(layer)
	var shade:=ColorRect.new()
	shade.color=Color("#09060bcc")
	layer.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel:=PanelContainer.new()
	shade.add_child(panel)
	panel.add_theme_stylebox_override("panel",RitualDesign.panel_style())
	var illustrated:=z in ["A","P"]
	if illustrated:
		var grain:=preload("res://scripts/combat/mies.gd").new()
		grain.omen=true
		shade.add_child(grain)
		shade.move_child(grain,0)
	panel.custom_minimum_size.x=1280 if illustrated else 900
	preload("res://scripts/ui/ritual/journal.gd").frame(panel,42)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal=Control.GROW_DIRECTION_BOTH
	panel.grow_vertical=Control.GROW_DIRECTION_BOTH
	var stack:=VBoxContainer.new()
	stack.theme=RitualDesign.get_theme()
	stack.add_theme_constant_override("separation",18)
	var row:=HBoxContainer.new()
	panel.add_child(row)
	row.add_theme_constant_override("separation",40)
	if illustrated:
		var picture:=TextureRect.new()
		picture.texture=preload("res://art/events/umbral_deuda.png") if z=="P" else preload("res://art/events/umbral_diezmo.png")
		picture.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		picture.custom_minimum_size=Vector2(404,560)
		picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
		row.add_child(picture)
		picture.modulate.a=0.15
		picture.create_tween().tween_property(picture,"modulate:a",1.0,0.38)
	row.add_child(stack)
	stack.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	stack.alignment=BoxContainer.ALIGNMENT_CENTER
	var info:Array=Green.ROOMS[z]
	stack.add_child(RitualDesign.label("ANILLO VERDE     ·     %d ORO     ·     %d VIDA     ·     %d CORDURA"%[Green.gold(),RunState.player_current_health,RunState.player_current_sanity],18,RitualDesign.GOLD))
	var titles:={"A":"El último diezmo","P":"La deuda del grano","T":"La botica del camino"}
	stack.add_child(RitualDesign.label(titles.get(z,info[0]),48,Color("ffdf9e"),true))
	var story:=RitualDesign.label(info[4] if info.size()>4 else info[2],22)
	if z=="A": story.text="Entre las espigas, un libro abierto registra los nombres de quienes aún no han nacido."
	if z=="P": story.text="Alguien ha llenado los sacos con dientes de oro. Una voz promete devolverle a Clea todo lo que entregue."
	story.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(story)
	var scroll:=ScrollContainer.new()
	stack.add_child(scroll)
	var list:=VBoxContainer.new()
	scroll.add_child(list)
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",8)
	scroll.follow_focus=true
	var opts:=Green.choices(z)
	scroll.custom_minimum_size.y=mini(470,opts.size()*94)
	var first:Button
	for option in opts:
		var btn:=Button.new()
		var parts:=str(option[0]).split(" · ",true,1)
		btn.text=parts[0]+("\n"+parts[1] if parts.size()>1 else "")
		btn.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		btn.custom_minimum_size.y=78
		btn.theme_type_variation="RitualChoice"
		btn.add_theme_font_override("font",RitualDesign.heading_font())
		btn.add_theme_font_size_override("font_size",20)
		btn.add_theme_stylebox_override("normal",RitualDesign.box(Color("241815"),Color("805e39"),1,10))
		btn.add_theme_stylebox_override("hover",RitualDesign.box(Color("48261d"),Color("ffdb91"),2,10))
		btn.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		btn.disabled=Green.gold()+option[3]<0 or (option[4]=="pact" and RunState.pacto_grano)
		preload("res://scripts/ui/ritual/journal.gd").choice(btn,parts[0],parts[1] if parts.size()>1 else "")
		btn.text=""
		if option[4]=="remove":btn.pressed.connect(_pick_removal.bind(option,layer))
		else:btn.pressed.connect(green_picked.emit.bind(option))
		list.add_child(btn)
		if not first and not btn.disabled: first=btn
	var back:=Button.new()
	back.text="Volver al mapa"
	back.theme_type_variation="RitualSecondary"
	back.add_theme_font_override("font",RitualDesign.heading_font())
	preload("res://scripts/ui/ritual/journal.gd").link(back)
	back.custom_minimum_size.y=46
	back.pressed.connect(green_picked.emit.bind([]))
	stack.add_child(back)
	(first if first else back).grab_focus()
	var picked:Array=await green_picked
	AudioManager.cue_162("papel")
	layer.queue_free()
	return picked

## Elige y confirma la carta que se olvida. Cancelar devuelve al menú de la botica.
var _removal_open:=false
func _pick_removal(option:Array,menu:CanvasLayer) -> void:
	if _removal_open:return
	_removal_open=true
	while is_instance_valid(menu):
		var card:CardData=await _choose_deck_card(Green.removable_cards())
		if card==null or not is_instance_valid(menu):break
		var answer:int=await _confirm_removal(card,menu)
		if answer==1:
			_removal_open=false
			green_picked.emit(option+[card])
			return
		if answer==-1:break
	_removal_open=false

var removal_picker:DeckViewer
func _choose_deck_card(cards:Array[CardData]) -> CardData:
	var picker:DeckViewer=preload("res://scenes/ui/deck_viewer.tscn").instantiate()
	picker.name="BoticaRemovalPicker"
	removal_picker=picker
	add_child(picker)
	var selection:Array[CardData]=[]
	picker.card_selected.connect(func(card:CardData):selection.append(card))
	var sanity:=RunState.player_current_sanity
	var threshold:=0 if sanity>=75 else (1 if sanity>=50 else (2 if sanity>=25 else 3))
	picker.open(cards,sanity,threshold,0,"Elige la carta que olvidarás","selection")
	await picker.closed
	picker.queue_free()
	return selection[0] if not selection.is_empty() else null

signal removal_answer(value:int)
## 1 confirma, 0 vuelve a elegir, -1 cancela.
func _confirm_removal(card:CardData,menu:CanvasLayer) -> int:
	var overlay:=CanvasLayer.new()
	overlay.layer=menu.layer+20
	add_child(overlay)
	var shade:=ColorRect.new()
	shade.color=Color("#08060aee")
	overlay.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center:=CenterContainer.new()
	shade.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel:=PanelContainer.new()
	center.add_child(panel)
	preload("res://scripts/ui/ritual/journal.gd").frame(panel,42)
	var box:=VBoxContainer.new()
	box.theme=RitualDesign.get_theme()
	box.alignment=BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation",18)
	panel.add_child(box)
	box.add_child(RitualDesign.label("LA BOTICA DEL CAMINO   ·   40 ORO",16,RitualDesign.MUTED))
	box.add_child(RitualDesign.label("Olvidar «%s»"%card.card_name,36,RitualDesign.GOLD,true))
	var preview:CardVisual=preload("res://scenes/cards/card_visual.tscn").instantiate()
	var holder:=CenterContainer.new()
	box.add_child(holder)
	holder.add_child(preview)
	preview.card_data=card
	preview.view_mode=CardVisual.ViewMode.REWARD
	preview.update_sanity_values(RunState.player_current_sanity,0)
	preview.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var note:=RitualDesign.label("Se retira una copia de tu mazo. No podrás recuperarla en esta expedición.",20)
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.x=520
	note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(note)
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",18)
	box.add_child(row)
	var buttons:=[]
	for entry in [["Confirmar",1,"RitualDanger"],["Elegir otra",0,"RitualSecondary"],["Cancelar",-1,"RitualSecondary"]]:
		var b:=Button.new()
		b.text=entry[0]
		b.theme_type_variation=entry[2]
		b.custom_minimum_size=Vector2(180,52)
		b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		b.pressed.connect(removal_answer.emit.bind(entry[1]))
		row.add_child(b)
		buttons.append(b)
	buttons[0].grab_focus()
	var answer:int=await removal_answer
	overlay.queue_free()
	return answer

func _on_regen_button_pressed() -> void:
	if Green.green(): return
	RunState.map_scroll_pos = -1.0
	RunState.last_visited_node_idx = -1
	_generate_expedition_map()
	render_map()
	_position_scroll_at_start()

func _on_deck_button_pressed() -> void:
	if _transitioning or shell.modal.visible: return
	if deck_viewer:
		deck_viewer.open_all_piles(RunState.current_deck, [], [], RunState.player_current_sanity, 0, 0, "info")

func _on_codex_button_pressed() -> void:
	if _transitioning or shell.modal.visible: return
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
	if _transitioning: return
	_transitioning = true
	_transition_title.text = "La ciudad espera"
	RunState.save_run_to_slot(progression_manager.current_slot)
	ProgressionManager.save_progression()
	
	var fade_tween = create_tween()
	fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	fade_tween.tween_property(fade_rect, "modulate:a", 1.0, .16 if Green.green() else 0.6)
	fade_tween.tween_callback(func(): get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn"))


# === Relic Bar ===

func _spawn_relic_bar() -> void:
	_render_relics()
	RelicManager.relic_added.connect(func(_relic): _render_relics.call_deferred())
	RelicManager.relic_removed.connect(func(_id): _render_relics.call_deferred())

func _render_relics() -> void:
	for child in shell.relic_stack.get_children():
		shell.relic_stack.remove_child(child);child.queue_free()
	if RelicManager.active_relics.is_empty():
		shell.relic_stack.add_child(RitualDesign.label("Ninguna todavía",15,RitualDesign.MUTED))
		return
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation",7)
	grid.add_theme_constant_override("v_separation",7)
	shell.relic_stack.add_child(grid)
	for relic in RelicManager.active_relics:
		var button := MapRitualDesign.button("",relic.icon if relic.icon else preload("res://art/ui/map/relic.svg"))
		button.custom_minimum_size = Vector2(46,46)
		button.add_theme_stylebox_override("normal",RitualDesign.box(RitualDesign.STONE,RitualDesign.BRONZE,1,5))
		button.add_theme_stylebox_override("hover",RitualDesign.box(RitualDesign.STONE,RitualDesign.GOLD,1,5))
		button.add_theme_stylebox_override("pressed",RitualDesign.box(RitualDesign.INK,RitualDesign.GOLD,1,5))
		button.accessibility_name = relic.relic_name
		grid.add_child(button)
		button.mouse_entered.connect(_inspect_relic.bind(relic))
		button.focus_entered.connect(_inspect_relic.bind(relic))
		button.pressed.connect(_inspect_relic.bind(relic))

func _inspect_relic(relic: RelicData) -> void:
	_focused_node = null
	paths.hover_node = _focused_node;paths.queue_redraw()
	shell.detail_kicker.text = "RELIQUIA"
	shell.detail_icon.texture = relic.icon if relic.icon else preload("res://art/ui/map/relic.svg")
	shell.detail_icon.self_modulate = RitualDesign.IVORY
	shell.detail_title.text = relic.relic_name
	shell.detail_state.text = "MALDITA · TODA LA EXPEDICIÓN" if relic.is_cursed else "TODA LA EXPEDICIÓN"
	shell.detail_body.text = relic.description
	shell.detail_gate.text = relic.flavor_text
	shell.enter_button.disabled = true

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
		_relic_selection_ui.visibility_changed.connect(_on_relic_visibility_changed)
	
	_relic_selection_ui.show_modal(source)

func _on_relic_selected_from_modal(relic: RelicData) -> void:
	RelicManager.add_relic(relic)
	_save_relic_decision()
	print("Reliquia obtenida: " + relic.relic_name)
	# La barra de reliquias se actualiza sola mediante señales del RelicManager.

func _on_relic_modal_skip() -> void:
	_save_relic_decision()
	print("Pasaste la oferta de reliquia.")

func _save_relic_decision() -> void:
	RunState.last_combat_was_elite = false
	RunState.last_combat_was_boss = false
	if not RunState.practice and RunState.current_slot >= 0:
		if RunState.save_run_to_slot(RunState.current_slot) != OK:
			push_warning("No se pudo guardar la decisión de reliquia. Se reintentará al avanzar.")

func _on_relic_visibility_changed() -> void:
	if is_inside_tree() and not _relic_selection_ui.visible:
		_select_next.call_deferred()

# === Modal de Evento Narrativo ===

func _show_event_modal(event_id: String = "") -> void:
	if not is_instance_valid(_event_ui):
		_event_ui = event_ui_scene.instantiate()
		$UILayer.add_child(_event_ui)
		_event_ui.event_finished.connect(func():
			render_map()
			_update_status_hud()
		)

	var event: EventData
	if event_id == "":
		event = EventPoolManager.get_random_event()
	else:
		event = EventPoolManager.get_event_by_id(event_id)
		if not event:
			event = EventPoolManager.get_random_event()

	if event:
		_event_ui.show_event(event)
	else:
		push_error("MapUI: No se encontraron eventos en EventPoolManager!")

func _show_refuge() -> void:
	if not RestRules.has_pending_visit() or is_instance_valid(_rest_ui): return
	_rest_ui = RefugeUI.new()
	_rest_ui.name = "Refuge"
	$UILayer.add_child(_rest_ui)
	_rest_ui.finished.connect(func(): render_map();_update_status_hud())
	_rest_ui.save_exit_requested.connect(_on_back_to_menu_pressed)
