extends Node2D

@onready var enemy: EnemyVisual = $EnemyContainer/EnemyVisual
@onready var player_visual: PlayerVisual = $PlayerVisual
@onready var hand_container: Control = $UILayer/PlayerUI/Hand
@onready var energy_container: Panel = $DistortedUILayer/DistortedUI/EnergyContainer
@onready var energy_label: Label = $DistortedUILayer/DistortedUI/EnergyContainer/EnergyLabel
@onready var turn_button: Button = $DistortedUILayer/DistortedUI/EndTurnButton
@onready var status_label: Label = $DistortedUILayer/DistortedUI/StatusLabel
@onready var tooltip_layer: Control = $UILayer/PlayerUI/TooltipLayer
@onready var detail_overlay: ColorRect = %DetailOverlay
@onready var detail_prev_btn: Button = %DetailOverlay/PrevButton
@onready var detail_next_btn: Button = %DetailOverlay/NextButton
@onready var draw_count_label: Label = $DistortedUILayer/DistortedUI/DrawPileContainer/DrawCountLabel
@onready var discard_count_label: Label = $DistortedUILayer/DistortedUI/DiscardPileContainer/DiscardCountLabel
@onready var deck_viewer_button: Button = %DeckViewerButton
@onready var toggle_log_btn: Button = %ToggleLogBtn
@onready var log_panel: Panel = %LogPanel
@onready var clear_log_btn: Button = %ClearLogBtn
@onready var deck_viewer: DeckViewer = %DeckViewer
@onready var results_ui: CombatResultsUI = %CombatResultsUI
@onready var debug_menu: DebugMenuUI = $DebugMenu
@onready var combat_log: VBoxContainer = %CombatLog

var card_scene = preload("res://scenes/cards/card_visual.tscn")
var targeting_line_scene = preload("res://scenes/ui/targeting_line.tscn")
var tooltip_scene = preload("res://scenes/ui/tooltip.tscn")
const PopupType = preload("res://scripts/ui/components/damage_popup.gd").Type

const MAX_HAND_SIZE: int = 10

var targeting_line: TargetingLine
var current_target: Node = null
var active_tooltips: Array[Tooltip] = []
var active_powers: Array[Dictionary] = [] # [{ "data": CardData, "duration": int }]
var current_inspection_index: int = -1
var current_inspection_list: Array[CardData] = []
var madness_card_blocked_this_turn: bool = false
var _skip_intro_callable: Callable

var starting_deck: Array[CardData] = [
	preload("res://resources/cards/golpe_consagrado.tres"),
	preload("res://resources/cards/escudo_de_la_fe.tres"),
	preload("res://resources/cards/doctrina_palida.tres"),
	preload("res://resources/cards/plegaria_menor.tres"),
	preload("res://resources/cards/avanzar.tres"),
	preload("res://resources/cards/viento_sagrado.tres"),
	preload("res://resources/cards/cenizas_de_ur.tres"),
	preload("res://resources/cards/ojo_del_zigurat.tres"),
	preload("res://resources/cards/sigila_de_barro.tres"),
	preload("res://resources/cards/susurros_de_casilda.tres"),
	preload("res://resources/cards/velo_del_desierto.tres"),
	preload("res://resources/cards/sentencia_de_bronce.tres"),
	preload("res://resources/cards/cosecha_de_giramecia.tres"),
	preload("res://resources/cards/extasis_del_luciente.tres"),
	preload("res://resources/cards/azote_de_cadenas.tres"),
	preload("res://resources/cards/mantra_del_sol.tres"),
	preload("res://resources/cards/ofrenda_de_sangre_dorada.tres"),
	preload("res://resources/cards/pilar_de_los_caidos.tres"),
	preload("res://resources/cards/susurros_de_la_mascara.tres"),
	preload("res://resources/cards/relicario_de_ur.tres"),
	preload("res://resources/cards/ultima_plegaria.tres"),
	preload("res://resources/cards/inquisicion_de_oro.tres"),
	preload("res://resources/cards/hoz_de_la_sacerdotisa.tres"),
	preload("res://resources/cards/vaticinio_de_hali.tres"),
	preload("res://resources/cards/tablilla_de_la_verdad_blanca.tres"),
	preload("res://resources/cards/cadenas_de_giramecia.tres"),
	preload("res://resources/cards/ofrenda_al_sol_palido.tres"),
	preload("res://resources/cards/egida_del_rey_traicionado.tres"),
	preload("res://resources/cards/voz_de_la_cripta.tres"),
	preload("res://resources/cards/caliz_de_los_palidos.tres"),
	preload("res://resources/cards/despertar_de_la_cosecha.tres"),
	preload("res://resources/cards/silencio_de_los_palidos.tres"),
	preload("res://resources/cards/martirio_de_bronce.tres"),
	preload("res://resources/cards/eclipse_de_valdris.tres"),
	preload("res://resources/cards/tablilla_del_olvido.tres"),
	preload("res://resources/cards/mirada_del_rey.tres"),
	preload("res://resources/cards/cosecha_roja.tres"),
	preload("res://resources/cards/aliento_de_hali.tres"),
	preload("res://resources/cards/sello_de_karuun.tres"),
	preload("res://resources/cards/voces_del_ziggurat.tres"),
	preload("res://resources/cards/cera_de_los_palidos.tres"),
	preload("res://resources/cards/signo_amarillo.tres"),
	preload("res://resources/cards/fragmento_de_carcosa.tres"),
	preload("res://resources/cards/cuneiforme_de_sangre.tres"),
	preload("res://resources/cards/ritual_de_la_mascara.tres"),
	preload("res://resources/cards/mazo_de_karuun.tres"),
	preload("res://resources/cards/vision_de_los_dos_soles.tres"),
	preload("res://resources/cards/cenizas_de_giramecia.tres"),
	preload("res://resources/cards/guardia_de_zigurats.tres"),
	preload("res://resources/cards/murmullos_del_trono.tres"),
	preload("res://resources/cards/trascendencia_amarilla.tres"),
	preload("res://resources/cards/mascara_fracturada.tres"),
	preload("res://resources/cards/cosecha_del_atardecer.tres"),
	preload("res://resources/cards/unguento_del_olvido.tres"),
	preload("res://resources/cards/ecos_de_giramecia.tres"),
	preload("res://resources/cards/pilares_de_la_cordura.tres"),
	preload("res://resources/cards/ofrenda_del_luciente.tres"),
	preload("res://resources/cards/tablilla_del_destino_ciego.tres"),
	preload("res://resources/cards/reliquia_sangrante.tres")
]

var draw_pile: Array[CardData] = []
var discard_pile: Array[CardData] = []
var exhaust_pile: Array[CardData] = []

var energy: int = 3
var player_max_health: int = 50
var player_current_health: int = 50
var player_block: int = 0
var player_strength: int = 0
var player_vulnerable_turns: int = 0
var player_weak_turns: int = 0
var turn_count: int = 1
var cards_played_this_turn: int = 0
var sanity_manager: SanityManager
var is_player_turn: bool = true
var is_conviccion_active: bool = false

var status_descriptions: Dictionary = {
	"strength": {
		"title": "FUERZA",
		"desc": "Aumenta el daño de los ataques en %d.",
		"style": Tooltip.Style.MECHANIC
	},
	"vulnerable": {
		"title": "VULNERABLE",
		"desc": "Recibe un 50%% más de daño de los ataques durante %d turnos.",
		"style": Tooltip.Style.STATE
	},
	"weak": {
		"title": "DÉBIL",
		"desc": "Hace un 25%% menos de daño con ataques durante %d turnos.",
		"style": Tooltip.Style.STATE
	},
	"block": {
		"title": "BLOQUEO",
		"desc": "Absorbe %d de daño. Se pierde al inicio del turno.",
		"style": Tooltip.Style.BLOCK
	}
}


@onready var sanity_rect: ColorRect = %SanityEffectRect
@onready var murmur_container: Control = %MurmurContainer

var sanity_material: ShaderMaterial
var murmur_timer: Timer

func _ready() -> void:
	# 1. Resolver el enemigo de inmediato para tener sus datos
	var enemy_res = null
	if not RunState.current_enemy_path.is_empty():
		enemy_res = load(RunState.current_enemy_path)
	
	if not enemy_res:
		var enemies_pool = [
			"res://resources/enemies/el_cosechador.tres",
			"res://resources/enemies/heraldo_menor.tres",
			"res://resources/enemies/susurro_del_rey.tres"
		]
		enemy_res = load(enemies_pool.pick_random())
		
	var e_name = enemy_res.enemy_name if enemy_res else "Ente Desconocido"

	# 2. Intro Cinematográfica (Rápida e Interrumpible)
	is_player_turn = true # PERMITIR INTERACCIÓN DE INMEDIATO
	
	var intro_layer = CanvasLayer.new()
	intro_layer.layer = 100
	add_child(intro_layer)
	
	# Contenedor raíz para que las anclas funcionen correctamente
	var intro_root = Control.new()
	intro_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	intro_root.mouse_filter = Control.MOUSE_FILTER_PASS # Dejar pasar clics a las cartas
	intro_layer.add_child(intro_root)
	
	var fade_overlay = ColorRect.new()
	fade_overlay.color = Color.BLACK
	fade_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade_overlay.mouse_filter = Control.MOUSE_FILTER_PASS # Dejar pasar clics a las cartas
	intro_root.add_child(fade_overlay)
	
	# Panel de Título (Perfectamente Centrado)
	var title_panel = PanelContainer.new()
	title_panel.custom_minimum_size = Vector2(500, 80)
	intro_root.add_child(title_panel)
	# Centrar ahora que tiene un padre Control
	title_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 80)
	title_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	
	var title_style = StyleBoxFlat.new()
	title_style.bg_color = Color(0.02, 0.02, 0.02, 0.9)
	title_style.border_width_bottom = 2
	title_style.border_color = Color("#C8A84B")
	title_style.shadow_color = Color(0, 0, 0, 0.5)
	title_style.shadow_size = 15
	title_style.content_margin_left = 30
	title_style.content_margin_right = 30
	title_panel.add_theme_stylebox_override("panel", title_style)
	
	var title_label = Label.new()
	title_label.text = "𒀭  PRUEBA DE SANGRE  𒀭"
	title_label.add_theme_font_size_override("font_size", 32)
	title_label.add_theme_color_override("font_color", Color("#C8A84B"))
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_panel.add_child(title_label)
	
	title_panel.modulate.a = 0
	
	# Diálogos sutiles
	var dialogues = {
		"El Cosechador": ["La luz no caerá ante una falsa cosecha.", "...tu sangre... abonará la tierra amarilla..."],
		"Heraldo Menor": ["¡No escucharé las mentiras de Carcosa!", "Las estrellas negras ya han sido trazadas..."],
		"Susurro del Rey": ["¡Mi fe arderá donde tu rey no puede mirar!", "El manto pálido te cubrirá... tarde o temprano..."]
	}
	var current_dialogue = dialogues.get(e_name, ["La luz no temerá a la oscuridad.", "..."])
	
	var diag_style = StyleBoxFlat.new()
	diag_style.bg_color = Color(0, 0, 0, 0.6)
	diag_style.border_width_bottom = 1
	diag_style.border_color = Color("#C8A84B", 0.3)
	diag_style.content_margin_left = 12
	diag_style.content_margin_right = 12
	diag_style.content_margin_top = 6
	diag_style.content_margin_bottom = 6
	diag_style.corner_radius_top_left = 8
	diag_style.corner_radius_bottom_right = 8

	# Contenedor Clea (Posición relativa al viewport)
	var clea_cont = PanelContainer.new()
	clea_cont.add_theme_stylebox_override("panel", diag_style)
	var clea_lbl = RichTextLabel.new()
	clea_lbl.bbcode_enabled = true
	clea_lbl.text = "[center][i][font_size=16]%s[/font_size][/i][/center]" % current_dialogue[0]
	clea_lbl.fit_content = true
	clea_lbl.custom_minimum_size = Vector2(280, 0)
	clea_lbl.add_theme_color_override("default_color", Color("#EBC259"))
	clea_cont.add_child(clea_lbl)
	intro_root.add_child(clea_cont)
	clea_cont.position = Vector2(350, 500)
	clea_cont.modulate.a = 0
	
	# Contenedor Enemigo
	var enemy_cont = PanelContainer.new()
	enemy_cont.add_theme_stylebox_override("panel", diag_style)
	var enemy_lbl = RichTextLabel.new()
	enemy_lbl.bbcode_enabled = true
	enemy_lbl.text = "[center][i][font_size=16]%s[/font_size][/i][/center]" % current_dialogue[1]
	enemy_lbl.fit_content = true
	enemy_lbl.custom_minimum_size = Vector2(280, 0)
	enemy_lbl.add_theme_color_override("default_color", Color("#A53D3D"))
	enemy_cont.add_child(enemy_lbl)
	intro_root.add_child(enemy_cont)
	enemy_cont.position = Vector2(1250, 450)
	enemy_cont.modulate.a = 0

	# Animación y Funcionalidad de Salto (Skip)
	var main_tween = create_tween()
	var ui_tween = create_tween()
	
	_skip_intro_callable = func():
		if main_tween: main_tween.kill()
		if ui_tween: ui_tween.kill()
		intro_layer.queue_free()
		_skip_intro_callable = Callable() # Limpiar para evitar llamadas dobles

	# Detectar clic directo para interrumpir (si no es sobre una carta)
	intro_root.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.pressed:
			_skip_intro_callable.call()
	)

	# Coreografía Acelerada
	main_tween.tween_property(fade_overlay, "modulate:a", 0.0, 0.8).set_trans(Tween.TRANS_SINE)
	
	ui_tween.tween_interval(0.4)
	ui_tween.tween_property(title_panel, "modulate:a", 1.0, 0.4)
	ui_tween.tween_interval(0.8)
	# Título desaparece RÁPIDO para dejar paso a diálogos
	ui_tween.tween_property(title_panel, "modulate:a", 0.0, 0.3)
	
	ui_tween.tween_property(clea_cont, "modulate:a", 1.0, 0.3)
	ui_tween.tween_interval(1.2)
	ui_tween.tween_property(clea_cont, "modulate:a", 0.0, 0.3)
	
	ui_tween.tween_property(enemy_cont, "modulate:a", 1.0, 0.3)
	ui_tween.tween_interval(1.2)
	ui_tween.tween_property(enemy_cont, "modulate:a", 0.0, 0.3)
	
	ui_tween.tween_callback(func(): if _skip_intro_callable.is_valid(): _skip_intro_callable.call())

	# Inicializar material de shader
	sanity_material = ShaderMaterial.new()
	sanity_material.shader = preload("res://shaders/sanity_effects.gdshader")
	sanity_rect.material = sanity_material
	
	# Inicializar timer de murmullos
	murmur_timer = Timer.new()
	murmur_timer.wait_time = 3.0
	murmur_timer.timeout.connect(_spawn_random_murmur)
	add_child(murmur_timer)
	murmur_timer.start()

	# Load from RunState if it has data
	if not RunState.current_deck.is_empty():
		starting_deck = RunState.current_deck.duplicate()
	else:
		# If it's a fresh start, initialize RunState with our starting deck
		RunState.current_deck = starting_deck.duplicate()
	
	player_max_health = RunState.player_max_health
	player_current_health = RunState.player_current_health
	
	if enemy_res:
		enemy.enemy_data = enemy_res
	
	# Inicializar sistema de cordura
	sanity_manager = SanityManager.new()
	sanity_manager.max_sanity = RunState.player_max_sanity
	sanity_manager.current_sanity = RunState.player_current_sanity
	add_child(sanity_manager)
	
	sanity_manager.sanity_changed.connect(func(val): 
		_update_sanity_visuals()
		_update_player_sanity_ui()
		_update_player_status_ui()
		
		# Lógica para poderes que reaccionan a pérdida de cordura (Fragmento de Carcosa)
		if val < 0:
			for power in active_powers:
				var p_data = power.data
				if p_data.strength_on_sanity_loss > 0:
					player_strength += p_data.strength_on_sanity_loss
					_flash_status("PODER: +" + str(p_data.strength_on_sanity_loss) + " FUERZA")
					_update_player_status_ui()
	)
	sanity_manager.threshold_changed.connect(func(threshold): 
		_update_sanity_visuals()
		player_visual.update_passive_icon(threshold)
	)
	
	_update_energy_ui()
	player_visual.setup(player_max_health, player_current_health, sanity_manager.max_sanity, sanity_manager.current_sanity)
	player_visual.update_passive_icon(sanity_manager.get_threshold())
	player_visual.passive_tooltip_requested.connect(_on_passive_tooltip_requested)
	_update_player_sanity_ui()
	_update_piles_ui()
	_update_turn_ui()
	_update_sanity_visuals()
	status_label.text = "TU TURNO"
	
	deck_viewer_button.pressed.connect(_on_deck_viewer_button_pressed)
	toggle_log_btn.pressed.connect(_on_toggle_log_pressed)
	clear_log_btn.pressed.connect(_on_clear_log_pressed)
	
	# Instanciar línea de targeting
	targeting_line = targeting_line_scene.instantiate()
	add_child(targeting_line)
	
	# Inicializar mazo y robar mano inicial
	draw_pile = starting_deck.duplicate()
	print("DECK INICIAL: ", draw_pile.map(func(c): return c.card_name))
	draw_pile.shuffle()
	draw_cards(5)
	
	# Conexiones
	turn_button.pressed.connect(_on_end_turn_pressed)
	enemy.intent_tooltip_requested.connect(_on_enemy_intent_tooltip)
	enemy.tooltip_dismissed.connect(_on_card_tooltip_dismissed)
	enemy.status_tooltip_requested.connect(_on_status_tooltip_requested)
	enemy.death.connect(_on_victory)
	
	player_visual.status_tooltip_requested.connect(_on_status_tooltip_requested)
	player_visual.tooltip_dismissed.connect(_on_card_tooltip_dismissed)
	
	# Click en el overlay para cerrarlo
	detail_overlay.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.pressed:
			if event.button_index == MOUSE_BUTTON_LEFT:
				_hide_card_detail()
	)
	
	detail_prev_btn.pressed.connect(_on_detail_prev_pressed)
	detail_next_btn.pressed.connect(_on_detail_next_pressed)

	# Resultados
	results_ui.continue_pressed.connect(_on_victory_continue)
	results_ui.restart_pressed.connect(_on_defeat_restart)
	results_ui.reward_selected.connect(_on_reward_selected)
	results_ui.skip_pressed.connect(_on_victory_continue)
	
	# Herramientas de Desarrollo
	debug_menu.set_sanity_requested.connect(func(v):
		sanity_manager.current_sanity = v
		# Gatillear cambios visuales manualmente
		_update_sanity_visuals()
		_update_player_sanity_ui()
		_update_player_status_ui()
		_flash_status("DEBUG: Cordura fijada al " + str(v) + "%")
	)
	
	debug_menu.add_energy_requested.connect(func(v):
		energy += v
		_update_energy_ui()
		_flash_status("DEBUG: +" + str(v) + " Energía")
	)
	
	debug_menu.kill_enemy_requested.connect(func():
		_flash_status("DEBUG: Eliminando enemigo...")
		enemy.take_damage(999)
	)

	debug_menu.force_transformations_requested.connect(func():
		_flash_status("DEBUG: Forzando mano de transformaciones...")
		# Limpiar mano actual
		for child in hand_container.get_children():
			child.queue_free()
		
		# Esperar un frame para que se limpie el container
		await get_tree().process_frame
		
		var cards_to_add = [
			"res://resources/cards/golpe_consagrado.tres",
			"res://resources/cards/escudo_de_la_fe.tres",
			"res://resources/cards/doctrina_palida.tres",
			"res://resources/cards/plegaria_menor.tres",
			"res://resources/cards/avanzar.tres"
		]
		
		for path in cards_to_add:
			var data = load(path)
			if data:
				_add_card_to_hand(data)
	)

func _on_deck_viewer_button_pressed() -> void:
	deck_viewer.open_all_piles(draw_pile, discard_pile, exhaust_pile, sanity_manager.current_sanity, sanity_manager.get_threshold(), player_strength, "info")

func _unhandled_input(event: InputEvent) -> void:
	if not detail_overlay.visible: return
	
	if event.is_action_pressed("ui_left"):
		_on_detail_prev_pressed()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_right"):
		_on_detail_next_pressed()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"): # Habitualmente ESC
		_hide_card_detail()
		get_viewport().set_input_as_handled()

func _on_detail_prev_pressed() -> void:
	if current_inspection_list.is_empty(): return
	current_inspection_index = (current_inspection_index - 1 + current_inspection_list.size()) % current_inspection_list.size()
	_update_detail_card(current_inspection_list[current_inspection_index])

func _on_detail_next_pressed() -> void:
	if current_inspection_list.is_empty(): return
	current_inspection_index = (current_inspection_index + 1) % current_inspection_list.size()
	_update_detail_card(current_inspection_list[current_inspection_index])

func _get_current_hand_data() -> Array[CardData]:
	var data_list: Array[CardData] = []
	for child in hand_container.get_children():
		if child is CardVisual and not child.is_queued_for_deletion():
			data_list.append(child.card_data)
	return data_list

func _show_card_detail(card_node: CardVisual) -> void:
	# Determinar la lista de inspección (Mano o Recompensas)
	if results_ui.visible:
		current_inspection_list = []
		for child in results_ui.cards_container.get_children():
			if child is CardVisual: current_inspection_list.append(child.card_data)
	else:
		current_inspection_list = _get_current_hand_data()

	current_inspection_index = current_inspection_list.find(card_node.card_data)

	# Mostrar el overlay
	detail_overlay.visible = true
	_update_detail_card(card_node.card_data, card_node.is_madness_blocked)

	# Animación de entrada
	detail_overlay.modulate.a = 0
	var tween = create_tween()
	tween.tween_property(detail_overlay, "modulate:a", 1.0, 0.2)

func _update_detail_card(data: CardData, is_blocked: bool = false) -> void:
	# Limpiar hijos previos del contenedor de detalle
	var container = detail_overlay.get_node("CenterContainer")
	for child in container.get_children():
		child.queue_free()

	# Instanciar copia en modo detalle
	var detail_card = card_scene.instantiate()
	container.add_child(detail_card)
	detail_card.card_data = data
	detail_card.view_mode = CardVisual.ViewMode.DETAIL
	# Sincronizar todos los valores dinámicos para que el zoom coincida con la mano
	detail_card.current_strength = player_strength
	detail_card.update_sanity_values(sanity_manager.current_sanity, sanity_manager.get_threshold())
	detail_card.is_madness_blocked = is_blocked

	# Actualizar visibilidad de flechas según el tamaño de la lista actual
	var list_size = current_inspection_list.size()
	detail_prev_btn.visible = list_size > 1
	detail_next_btn.visible = list_size > 1

func _hide_card_detail() -> void:
	var tween = create_tween()
	tween.tween_property(detail_overlay, "modulate:a", 0.0, 0.2)
	tween.tween_callback(func(): 
		detail_overlay.visible = false
		# Limpiar la carta de detalle para detener audio
		var container = detail_overlay.get_node("CenterContainer")
		for child in container.get_children():
			child.queue_free()
	)

## Muestra la pantalla de victoria con recompensas.
func _on_victory() -> void:
	is_player_turn = false
	
	# Pausa dramática tras la muerte del enemigo
	await get_tree().create_timer(0.5).timeout
	
	# Generar 3 recompensas aleatorias
	var reward_cards: Array[CardData] = []
	var pool = starting_deck.duplicate()
	pool.shuffle()
	for i in range(min(3, pool.size())):
		reward_cards.append(pool[i])
		
	results_ui.show_victory(reward_cards, sanity_manager.current_sanity, sanity_manager.get_threshold(), player_strength, "Has derrotado al enemigo. Tu cordura aún resiste.")
	
	# Conectar las cartas de recompensa al sistema de inspección
	# Esperamos un frame para que las cartas se instancien en el contenedor
	await get_tree().process_frame
	for card_inst in results_ui.cards_container.get_children():
		if card_inst is CardVisual:
			card_inst.inspection_requested.connect(_show_card_detail)

func _on_reward_selected(card: CardData) -> void:
	# Añadir la carta elegida al mazo persistente
	RunState.current_deck.append(card)
	_flash_status("CARTA AÑADIDA: " + card.card_name.to_upper())

func _on_victory_continue() -> void:
	# Guardar salud y cordura antes de salir
	RunState.player_current_health = player_current_health
	RunState.player_current_sanity = sanity_manager.current_sanity
	# Transition to Map
	get_tree().change_scene_to_file("res://scenes/map/map.tscn")

func _on_defeat() -> void:
	is_player_turn = false
	results_ui.show_defeat("Tu sangre fertiliza las tierras de Valdris.")

func _on_defeat_restart() -> void:
	# Reiniciar el combate (o volver al menu)
	get_tree().reload_current_scene()
func draw_cards(count: int) -> void:
	var threshold = sanity_manager.get_threshold()
	# Decidir qué carta bloquear por locura antes de empezar a robar
	# Solo bloqueamos 1 CARTA POR TURNO (no por cada acción de robar)
	var blocked_idx = -1
	if threshold == SanityManager.Threshold.LOCURA and not madness_card_blocked_this_turn:
		blocked_idx = randi() % count
		madness_card_blocked_this_turn = true
		_flash_status("LOCURA: UNA CARTA HA SIDO BLOQUEADA")

	for i in range(count):
		if hand_container.get_child_count() >= MAX_HAND_SIZE:
			break
			
		if draw_pile.is_empty():
			if discard_pile.is_empty():
				break
			
			# Barajar descarte en el mazo con animación visual
			await _animate_shuffle()
			
			draw_pile = discard_pile.duplicate()
			discard_pile.clear()
			draw_pile.shuffle()
			_update_piles_ui()
			
		var card_data = draw_pile.pop_back()
		var card_inst = _add_card_to_hand(card_data, i)
		
		# Aplicar bloqueo si es el índice elegido
		if i == blocked_idx:
			card_inst.is_madness_blocked = true
			
		# Pequeña pausa entre robos para que se vea la secuencia
		await get_tree().create_timer(0.15).timeout
	
	_update_piles_ui()
	_update_hand_playability()

func _animate_shuffle() -> void:
	var discard_pos = $DistortedUILayer/DistortedUI/DiscardPileContainer.global_position + $DistortedUILayer/DistortedUI/DiscardPileContainer.size / 2
	var draw_pos = $DistortedUILayer/DistortedUI/DrawPileContainer.global_position + $DistortedUILayer/DistortedUI/DrawPileContainer.size / 2
	
	# Crear cartas temporales volando del descarte al mazo
	# Representamos el mazo volando con unas pocas cartas visuales
	for i in range(min(discard_pile.size(), 8)):
		var temp_card = ColorRect.new()
		temp_card.size = Vector2(40, 60) # Cartas pequeñas
		temp_card.color = Color(0.784, 0.659, 0.294, 0.8) # Dorado Clea
		$DistortedUILayer/DistortedUI.add_child(temp_card)
		temp_card.global_position = discard_pos - temp_card.size / 2
		
		var tween = create_tween().set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_QUAD)
		tween.tween_interval(i * 0.05)
		# Trayectoria curva (subiendo un poco)
		var mid_point = (discard_pos + draw_pos) / 2 + Vector2(0, -150)
		tween.tween_property(temp_card, "global_position", mid_point, 0.2)
		tween.tween_property(temp_card, "global_position", draw_pos - temp_card.size / 2, 0.2)
		tween.parallel().tween_property(temp_card, "rotation", PI * 2, 0.4)
		tween.tween_callback(func(): temp_card.queue_free())
	
	await get_tree().create_timer(0.6).timeout

@warning_ignore("unused_parameter")
func _add_card_to_hand(card_data: CardData, index: int = 0) -> CardVisual:
	var card_inst = card_scene.instantiate()
	hand_container.add_child(card_inst)
	card_inst.card_data = card_data

	# Inicializar valores dinámicos y transformaciones
	card_inst.current_strength = player_strength
	card_inst.update_sanity_values(sanity_manager.current_sanity, sanity_manager.get_threshold())
	card_inst._update_visuals()
	# Posición inicial: el mazo de robo
	var draw_pos = $DistortedUILayer/DistortedUI/DrawPileContainer.global_position + $DistortedUILayer/DistortedUI/DrawPileContainer.size / 2
	card_inst.global_position = draw_pos - card_inst.size / 2
	card_inst.scale = Vector2.ZERO
	card_inst.modulate.a = 0.0
	
	# Conectar señales
	card_inst.targeting_started.connect(_on_card_targeting_started)
	card_inst.targeting_ended.connect(_on_card_targeting_ended)
	card_inst.flavor_tooltip_requested.connect(_on_card_tooltip_requested.bind(card_inst))
	card_inst.tooltip_dismissed.connect(_on_card_tooltip_dismissed)
	card_inst.inspection_requested.connect(_show_card_detail)
	card_inst.blocked_interaction_requested.connect(_on_blocked_card_interacted)
	
	return card_inst

func _on_blocked_card_interacted() -> void:
	_flash_status(madness_quotes.pick_random())
	
	# La animación real a la mano la hace HandManager via reorganize_hand, 
	# pero aquí forzamos la animación inicial desde el mazo
	# HandManager reorganiza cuando se añade un hijo. 
	# Para que se vea bien el "vuelo", HandManager debería ser notificado después o dejar que reorganice.
	# Actualmente HandManager reorganiza en child_order_changed.

func discard_hand() -> void:
	# Mover todas las cartas de la mano al descarte con animación secuencial
	var cards = hand_container.get_children().filter(func(c): return c is CardVisual and not c.is_queued_for_deletion())
	# Invertir el orden para que salgan de derecha a izquierda
	cards.reverse()
	
	var discard_pos = $DistortedUILayer/DistortedUI/DiscardPileContainer.global_position + $DistortedUILayer/DistortedUI/DiscardPileContainer.size / 2
	
	for i in range(cards.size()):
		var card = cards[i]
		card.is_leaving = true
		discard_pile.append(card.card_data)
		
		# Animación de salida secuencial mejorada: desplazamiento X + rotación + desvanecimiento simultáneos
		var tween = create_tween().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		
		# Destino: El centro del mazo de descarte
		var target_global_pos = discard_pos - card.size / 2
		
		# Todo ocurre al mismo tiempo para un movimiento fluido
		tween.parallel().tween_property(card, "global_position", target_global_pos, 0.4)
		tween.parallel().tween_property(card, "rotation", card.rotation + PI * 0.5, 0.4)
		tween.parallel().tween_property(card, "scale", Vector2.ZERO, 0.4)
		tween.parallel().tween_property(card, "modulate:a", 0.0, 0.3)
		
		tween.tween_callback(func(): card.queue_free())
		
		# Pequeña pausa entre cada carta para el efecto de barrido
		await get_tree().create_timer(0.08).timeout
	
	# Esperar un momento final para que la última carta termine su vuelo
	if not cards.is_empty():
		await get_tree().create_timer(0.3).timeout
	
	_update_piles_ui()

func _on_card_tooltip_requested(text: String, _source: String, _width: float, card_node: CardVisual) -> void:
	_clear_tooltips()
	
	# 1. Añadimos Keywords y Mecánicas PRIMERO
	var data = card_node.card_data
	
	if data.block > 0:
		_add_tooltip("BLOQUEO", "Absorbe el daño recibido. Se pierde al inicio de tu siguiente turno.", Tooltip.Style.BLOCK, card_node)
		
	if data.is_sacred():
		_add_tooltip("SAGRADO", "Esta carta resuena con la fe de Clea. Activa sinergias sagradas.", Tooltip.Style.MECHANIC, card_node)
		
	if data.has_tag("exhaust"):
		_add_tooltip("EXHAUST", "Esta carta se elimina del mazo tras usarse en este combate.", Tooltip.Style.MECHANIC, card_node)

	if data.rarity == CardData.Rarity.LEGENDARY:
		_add_tooltip("LEGENDARIA", "Carta de poder absoluto. Marcada por el Signo Amarillo.", Tooltip.Style.STATE, card_node)
	
	# 2. Añadimos el Tooltip de Lore AL FINAL
	_add_tooltip("LORE", text, Tooltip.Style.LORE, card_node)

func _on_enemy_intent_tooltip(text: String) -> void:
	_clear_tooltips()
	var parts = text.split(": ")
	if parts.size() >= 2:
		# Si la intención hace daño o aplica vulnerable, podrías añadir tooltips extra aquí
		_add_tooltip(parts[0], parts[1], Tooltip.Style.STATE, enemy)

func _on_status_tooltip_requested(type: String, value: int, pos: Vector2) -> void:
	if not status_descriptions.has(type): return
	_clear_tooltips()
	
	var data = status_descriptions[type]
	var content = data.desc % value
	
	# Usamos un tooltip temporal con posición absoluta
	var tt = tooltip_scene.instantiate()
	tooltip_layer.add_child(tt)
	tt.display(data.title, content, pos, data.style, false)
	active_tooltips.append(tt)

func _add_tooltip(title: String, content: String, style: Tooltip.Style, anchor_node: Control) -> void:
	var tt = tooltip_scene.instantiate()
	tooltip_layer.add_child(tt)
	
	var anchor_pos = anchor_node.global_position
	var anchor_size = anchor_node.size
	var y_offset_anim = 0.0
	
	if anchor_node is CardVisual and anchor_node.has_node("VisualRoot"):
		y_offset_anim = anchor_node.get_node("VisualRoot").position.y
	
	var is_left = anchor_pos.x > get_viewport_rect().size.x / 2
	
	# Offset vertical acumulado para múltiples tooltips
	var offset_y = 0
	for prev_tt in active_tooltips:
		offset_y += prev_tt.get_combined_minimum_size().y + 6
	
	var target_pos = Vector2.ZERO
	var base_y = anchor_pos.y + y_offset_anim
	
	var tooltip_width = tt.custom_minimum_size.x
	if is_left:
		# Lado izquierdo: cerca de la carta
		target_pos = Vector2(anchor_pos.x - tooltip_width - 10, base_y + offset_y)
	else:
		# Lado derecho: cerca de la carta
		target_pos = Vector2(anchor_pos.x + anchor_size.x + 10, base_y + offset_y)
	
	active_tooltips.append(tt)
	tt.display(title, content, target_pos, style, is_left)

func _on_card_tooltip_dismissed() -> void:
	_clear_tooltips()

func _clear_tooltips() -> void:
	for tt in active_tooltips:
		tt.queue_free()
	active_tooltips.clear()

func _process(_delta: float) -> void:
	pass # Ya no seguimos al ratón

func _update_energy_ui() -> void:
	energy_label.text = "Energía: " + str(energy) + " / 3"
	_update_hand_playability()

func _update_hand_playability() -> void:
	for child in hand_container.get_children():
		if child is CardVisual and not child.is_queued_for_deletion():
			var data = child.card_data
			var actual_cost = data.energy_cost
			
			# Tener en cuenta el descuento de Convicción para la primera carta del turno
			if cards_played_this_turn == 0 and is_conviccion_active:
				actual_cost = max(0, actual_cost - 1)
			
			child.set_playable(energy >= actual_cost)

func _update_piles_ui() -> void:
	draw_count_label.text = "Mazo: " + str(draw_pile.size())
	discard_count_label.text = "Descarte: " + str(discard_pile.size())

func _update_turn_ui() -> void:
	if turn_button:
		turn_button.text = "TERMINAR TURNO (" + str(turn_count) + ")"

func _update_player_status_ui() -> void:
	if player_visual.has_method("update_statuses"):
		player_visual.update_statuses(player_strength, player_vulnerable_turns, player_weak_turns)

	# Actualizar todas las cartas en mano con los nuevos valores
	for card in hand_container.get_children():
		if card is CardVisual:
			card.current_strength = player_strength
			card.update_sanity_values(sanity_manager.current_sanity, sanity_manager.get_threshold())
			card._update_visuals()

func _update_player_sanity_ui() -> void:
	player_visual.update_sanity(sanity_manager.current_sanity)

func _on_card_targeting_started(card_node: CardVisual) -> void:

	if not is_player_turn: return
	
	# El punto de origen es el centro visual de la carta
	var origin = card_node.global_position + card_node.size / 2
	if card_node.has_node("VisualRoot"):
		origin += card_node.get_node("VisualRoot").position
		
	targeting_line.start_targeting(origin)

func _on_card_targeting_ended(card_node: CardVisual) -> void:
	var data = card_node.card_data
	var target = targeting_line.stop_targeting()
	
	# Si la carta es AUTO-TARGET (SELF), y no hay objetivo seleccionado, 
	# o el objetivo es el campo, la jugamos igual sobre Clea.
	if data.targeting_mode == CardData.TargetingMode.SELF:
		play_card(card_node, player_visual)
		return

	# Si es ALL_ENEMIES, la jugamos si se soltó en la zona de juego (mitad superior)
	if data.targeting_mode == CardData.TargetingMode.ALL_ENEMIES:
		if get_global_mouse_position().y < 700: # Umbral aproximado para el "campo"
			play_card(card_node, null) # null significa "todos" o "global"
		return

	if target:
		play_card(card_node, target)
	else:
		# Cancelar: la carta vuelve a su posición original (ya manejado por HandManager)
		pass

func _on_end_turn_pressed() -> void:
	if is_player_turn:
		turn_button.disabled = true
		await discard_hand()
		start_enemy_turn()

func play_card(card_node: CardVisual, target: Node = null, is_free: bool = false) -> void:
	# Interrumpir intro si sigue activa
	if _skip_intro_callable.is_valid():
		_skip_intro_callable.call()

	var data = card_node.card_data
	log_event("Jugada: " + data.card_name, "PLAY")
	
	# Aplicar descuento de Convicción si es la primera carta
	var actual_cost = data.energy_cost
	if not is_free:
		if cards_played_this_turn == 0 and is_conviccion_active:
			actual_cost = max(0, actual_cost - 1)
			if actual_cost < data.energy_cost:
				_flash_status("¡CONVICCIÓN: -1 ENERGÍA!")
		
		if energy < actual_cost:
			_flash_status("¡SIN ENERGÍA!")
			return
			
		energy -= actual_cost
	else:
		actual_cost = 0
	
	_update_energy_ui()
	
	# 1. Aplicar efectos a enemigos (Daño principalmente)
	if data.is_aoe or data.targeting_mode == CardData.TargetingMode.ALL_ENEMIES:
		for enemy_node in $EnemyContainer.get_children():
			if enemy_node is EnemyVisual:
				_apply_card_effects(data, enemy_node)
	elif data.targeting_mode == CardData.TargetingMode.SINGLE_ENEMY:
		var final_target = target
		# Si es un juego automático por Locura y no hay target, elegimos el primero disponible
		if is_free and final_target == null:
			var enemies = $EnemyContainer.get_children().filter(func(node): return node is EnemyVisual)
			if not enemies.is_empty():
				final_target = enemies[0]

		if final_target is EnemyVisual:
			_apply_card_effects(data, final_target)
		elif not is_free:
			# Solo devolvemos energía si no era un juego gratuito
			energy += actual_cost
			_update_energy_ui()
			return

			
	# 2. Aplicar efectos al jugador (Bloqueo, Robo, Cordura, Poderes)
	# Siempre llamamos con player_visual para los efectos de 'self'
	_apply_card_effects(data, player_visual)
	
	cards_played_this_turn += 1
	
	# Gestión de pilas
	if data.is_exhaust():
		exhaust_pile.append(data)
	else:
		discard_pile.append(data)
	
	_update_piles_ui()
	
	# Animación de jugar carta
	card_node.is_leaving = true
	var tween = create_tween()
	tween.tween_property(card_node, "modulate:a", 0.0, 0.2)
	tween.parallel().tween_property(card_node, "scale", Vector2(1.2, 1.2), 0.2)
	tween.tween_callback(func(): card_node.queue_free())

func _apply_card_effects(data: CardData, target: Node) -> void:
	# 1. Daño (Específico de enemigos)
	if data.damage > 0 and target is EnemyVisual:
		# Animación del jugador
		player_visual.play_attack()
		await get_tree().create_timer(0.15).timeout

		var final_damage = data.damage + player_strength
		if player_weak_turns > 0:
			final_damage = int(final_damage * 0.75)
		if cards_played_this_turn == 0 and data.bonus_damage_first_card > 0:
			final_damage += data.bonus_damage_first_card

		var blocked = min(target.block, final_damage)
		var actual_damage = final_damage - blocked

		target.take_damage(final_damage) # take_damage ya maneja la resta interna y señal

		if blocked > 0:
			target.spawn_popup(blocked, PopupType.BLOCK)
			log_event("Enemigo bloqueó %d de daño" % blocked, "ENEMY")
		if actual_damage > 0:
			target.play_hurt()
			target.spawn_popup(actual_damage, PopupType.DAMAGE)
			log_event("Enemigo recibió %d de daño" % actual_damage, "DAMAGE")
		elif final_damage > 0 and actual_damage <= 0:
			log_event("Ataque totalmente bloqueado", "ENEMY")

	# 2. Aplicar Vulnerable
	if data.vulnerable_apply > 0 and target is EnemyVisual:
		target.apply_vulnerable(data.vulnerable_apply)
		target.spawn_popup(data.vulnerable_apply, PopupType.BUFF)
		_flash_status("¡OBJETIVO VULNERABLE!")
		log_event("Enemigo ahora es VULNERABLE (%d turnos)" % data.vulnerable_apply, "INFO")

	# 3. Bloqueo (Específico de Clea)
	if data.block > 0 and target == player_visual:
		var final_block = data.block
		if sanity_manager.current_sanity > 75:
			final_block += data.bonus_block_high_sanity
		elif sanity_manager.current_sanity < 50:
			final_block += data.bonus_block_low_sanity

		player_block += final_block
		player_visual.update_block(player_block)
		player_visual.play_buff()
		player_visual.spawn_popup(final_block, PopupType.BLOCK)
		log_event("Ganaste %d de BLOQUEO" % final_block, "INFO")

	# 4. Cordura y Vida (Específico de Clea)
	if (data.sanity_restore != 0 or data.sanity_loss != 0 or data.self_damage != 0) and target == player_visual:
		var change = data.sanity_restore - data.sanity_loss
		if change != 0:
			sanity_manager.change_sanity(change)
			player_visual.spawn_popup(abs(change), PopupType.SANITY)
			var s_type = "recuperada" if change > 0 else "perdida"
			log_event("Cordura %s: %d" % [s_type, abs(change)], "SANITY")

		if data.self_damage > 0:
			player_current_health = max(0, player_current_health - data.self_damage)
			player_visual.update_health(player_current_health)
			player_visual.play_hurt()
			player_visual.spawn_popup(data.self_damage, PopupType.DAMAGE)
			log_event("Sufriste %d de daño por sacrificio" % data.self_damage, "DAMAGE")
			if player_current_health <= 0:
				_on_defeat()

	# 5. Fuerza y otros buffs
	if data.strength_gain > 0 and target == player_visual:
		player_strength += data.strength_gain
		player_visual.play_buff()
		player_visual.spawn_popup(data.strength_gain, PopupType.BUFF)
		_update_player_status_ui()
		log_event("Ganas %d de FUERZA" % data.strength_gain, "INFO")
	
	# 5. Robo de cartas (Específico de Clea)
	if data.draw_count > 0 and target == player_visual:
		log_event("Robas %d cartas" % data.draw_count, "INFO")
		draw_cards(data.draw_count)

	# 6. Ganancia de Energía
	if data.energy_gain > 0 and target == player_visual:
		energy += data.energy_gain
		_update_energy_ui()
		_flash_status("ENERGÍA: +" + str(data.energy_gain))
		log_event("Ganas %d de ENERGÍA" % data.energy_gain, "INFO")

	# 7. Poderes (Específico de Clea)
	if data.card_type == CardData.CardType.POWER and target == player_visual:
		_flash_status("PODER ACTIVO: " + data.card_name.to_upper())
		log_event("Poder activado: " + data.card_name, "MADNESS")
		active_powers.append({
			"data": data,
			"duration": data.duration
		})
func start_enemy_turn() -> void:
	is_player_turn = false
	turn_button.disabled = true
	status_label.text = "TURNO DE " + enemy.enemy_data.enemy_name.to_upper() + "..."
	
	# Efectos de fin de turno del jugador (Rabia)
	if sanity_manager.get_threshold() <= SanityManager.Threshold.RABIA:
		player_strength += 1
		_flash_status("¡RABIA: +1 FUERZA!")
	
	# Pausa táctica
	await get_tree().create_timer(1.0).timeout
	execute_enemy_action()

func execute_enemy_action() -> void:
	var intent = enemy.enemy_data.get_intention(enemy.current_intention_index)
	var e_name = enemy.enemy_data.enemy_name.to_upper()
	log_event("Enemigo intenta: " + intent.name.to_upper(), "ENEMY")

	match intent.type:
		"ATTACK", "ATTACK_DEBUFF":
			# 1. Animación de ataque (envestida)
			enemy.play_attack()
			await get_tree().create_timer(0.15).timeout # Punto de impacto

			var base_damage = intent.value
			if intent.name == "Cosechar" and player_vulnerable_turns > 0:
				base_damage = 20

			var incoming_damage = base_damage + enemy.strength
			if enemy.weak_turns > 0:
				incoming_damage = int(incoming_damage * 0.75)
			if player_vulnerable_turns > 0:
				incoming_damage = int(incoming_damage * 1.5)

			var blocked = min(player_block, incoming_damage)
			var actual_damage = incoming_damage - blocked

			player_block -= blocked
			player_current_health = max(0, player_current_health - actual_damage)

			# 2. Feedback visual en el jugador
			player_visual.update_health(player_current_health)
			player_visual.update_block(player_block)

			if blocked > 0:
				player_visual.spawn_popup(blocked, PopupType.BLOCK)
				log_event("Bloqueaste %d de daño" % blocked, "INFO")
			if actual_damage > 0:
				player_visual.play_hurt()
				player_visual.spawn_popup(actual_damage, PopupType.DAMAGE)
				log_event("Recibiste %d de DAÑO" % actual_damage, "DAMAGE")
			elif incoming_damage > 0 and actual_damage <= 0:
				log_event("Ataque enemigo bloqueado por completo", "INFO")

			_flash_status("¡" + e_name + " ATACA!")

			if player_current_health <= 0:
				_on_defeat()
				return

		"SANITY_ATTACK", "SANITY_DAMAGE":
			enemy.play_attack()
			await get_tree().create_timer(0.2).timeout
			var sanity_damage = intent.value
			sanity_manager.change_sanity(-sanity_damage)
			player_visual.spawn_popup(sanity_damage, PopupType.SANITY)
			_flash_status("¡MURMULLOS DE " + e_name + "!")
			log_event("Perdiste %d de CORDURA por murmullos" % sanity_damage, "SANITY")

		"DEBUFF":
			enemy.play_attack()
			await get_tree().create_timer(0.2).timeout
			if intent.name == "Atar":
				player_vulnerable_turns += intent.value
				_flash_status("¡VULNERABLE!")
				log_event("¡Eres VULNERABLE! (%d turnos)" % intent.value, "DAMAGE")
			player_visual.spawn_popup(intent.value, PopupType.BUFF)
			_update_player_status_ui()

		"DEBUFF_WEAK":
			enemy.play_attack()
			await get_tree().create_timer(0.2).timeout
			player_weak_turns += intent.value
			_flash_status("¡DÉBIL!")
			log_event("¡Eres DÉBIL! (%d turnos)" % intent.value, "DAMAGE")
			player_visual.spawn_popup(intent.value, PopupType.BUFF)
			_update_player_status_ui()

		"BUFF":
			enemy.play_buff()
			enemy.apply_strength(intent.value)
			enemy.spawn_popup(intent.value, PopupType.BUFF)
			_flash_status(e_name + " SE FORTALECE")
			log_event("Enemigo ganó %d de FUERZA" % intent.value, "ENEMY")

		"BLOCK":
			enemy.play_buff()
			enemy.set_block(intent.value)
			enemy.spawn_popup(intent.value, PopupType.BLOCK)
			_flash_status(e_name + " SE DEFIENDE")
			log_event("Enemigo ganó %d de BLOQUEO" % intent.value, "ENEMY")

	await get_tree().create_timer(1.2).timeout
	enemy.advance_turn()
	start_player_turn()

func start_player_turn() -> void:
	is_player_turn = true
	turn_count += 1
	log_event("--- TURNO %d (JUGADOR) ---" % turn_count, "INFO")
	_update_turn_ui()

	energy = 3
	madness_card_blocked_this_turn = false

	# Procesar poderes al inicio del turno
	var draw_bonus = 0
	for power in active_powers:
		var p_data = power.data
		if p_data.draw_per_turn > 0:
			draw_bonus += p_data.draw_per_turn

	if draw_bonus > 0:
		_flash_status("PODER: +" + str(draw_bonus) + " CARTAS")

	if player_vulnerable_turns > 0:
		player_vulnerable_turns -= 1
	
	if player_weak_turns > 0:
		player_weak_turns -= 1

	# El bloqueo se pierde al inicio del turno
	player_block = 0
	player_visual.update_block(player_block)
	_update_player_status_ui()
	cards_played_this_turn = 0

	_update_energy_ui()
	draw_cards(5 + draw_bonus)

	# Determinar si Convicción está activa para este turno
	var threshold = sanity_manager.get_threshold()
	if threshold == SanityManager.Threshold.DORADO:
		is_conviccion_active = true
	elif threshold == SanityManager.Threshold.MURMULLOS:
		is_conviccion_active = randf() > 0.4 # 40% de fallo
		if not is_conviccion_active:
			_flash_status("¡MURMULLOS: CONVICCIÓN FALLA!")
	else:
		is_conviccion_active = false

	_apply_powers() # Aplicar efectos de poderes activos

	# Efectos de Locura
	if threshold == SanityManager.Threshold.LOCURA:
		await get_tree().create_timer(0.6).timeout # Esperar a que las cartas se posicionen
		# La carta bloqueada ya se decidió en draw_cards() para que vuele boca abajo
		
		# 1. Primera carta obligatoria al azar (Efecto existente)
		_play_random_card_free()

	turn_button.disabled = false
	status_label.text = "TU TURNO"
func _flash_status(msg: String) -> void:
	status_label.text = msg
	log_event(msg, "MADNESS")
	var tween = create_tween()
	tween.tween_interval(1.5)
	tween.tween_callback(func(): if is_player_turn: status_label.text = "TU TURNO")

func log_event(text: String, type: String = "INFO") -> void:
	var label = RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	var color = "#FFFFFF" # INFO
	match type:
		"PLAY": color = "#C8A84B" # Dorado
		"DAMAGE": color = "#FF5555" # Rojo
		"SANITY": color = "#55FF55" # Verde/Sanity
		"MADNESS": color = "#AA55FF" # Púrpura
		"ENEMY": color = "#FF9955" # Naranja
		
	label.text = "[color=%s][font_size=12]• %s[/color]" % [color, text]
	combat_log.add_child(label)
	
	# Auto-scroll al final
	await get_tree().process_frame
	var scroll = combat_log.get_parent()
	if scroll is ScrollContainer:
		scroll.scroll_vertical = int(combat_log.size.y)

func _on_passive_tooltip_requested(title: String, desc: String, pos: Vector2) -> void:
	_on_card_tooltip_dismissed() # Limpiar previos
	var tt = tooltip_scene.instantiate()
	tooltip_layer.add_child(tt)
	tt.display(title, desc, pos - Vector2(105 * 1.25, 50)) # Ajustar offset base
	active_tooltips.append(tt)

func _on_toggle_log_pressed() -> void:
	log_panel.visible = !log_panel.visible

func _on_clear_log_pressed() -> void:
	for child in combat_log.get_children():
		child.queue_free()

func _play_random_card_free() -> void:
	var hand = hand_container.get_children()
	if hand.is_empty(): return
	
	var random_card = hand.pick_random()
	if random_card is CardVisual:
		_flash_status("¡LOCURA: IMPULSO CIEGO!")
		play_card(random_card, null, true)

func _update_sanity_visuals() -> void:
	if not sanity_manager or not player_visual: return
	
	var threshold = sanity_manager.get_threshold()
	var color = Color("#C8A84B") # Dorado base
	
	# Valores por defecto del shader
	var ca = 0.0
	var vig = 0.0
	var dist = 0.0
	var tint = 0.0
	
	match threshold:
		SanityManager.Threshold.DORADO:
			color = Color("#C8A84B")
		SanityManager.Threshold.MURMULLOS:
			color = Color.YELLOW
			ca = 0.001 # Antes 0.003
			vig = 0.2  # Antes 0.3
		SanityManager.Threshold.RABIA:
			color = Color.ORANGE_RED
			ca = 0.003 # Antes 0.008
			vig = 0.35 # Antes 0.5
			dist = 0.005 # Antes 0.02 (Mucho más legible)
		SanityManager.Threshold.LOCURA:
			color = Color.DARK_RED
			ca = 0.006 # Antes 0.015
			vig = 0.5  # Antes 0.7
			dist = 0.012 # Antes 0.05 (Sigue siendo caótico pero legible)
			tint = 0.15 # Antes 0.2
			
	player_visual.update_sanity_color(color)
	
	# Aplicar al shader con un tween para transición suave
	var tween = create_tween().set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	
	var current_ca = sanity_material.get_shader_parameter("chromatic_aberration")
	if current_ca == null: current_ca = 0.0
	var current_vig = sanity_material.get_shader_parameter("vignette_intensity")
	if current_vig == null: current_vig = 0.0
	var current_dist = sanity_material.get_shader_parameter("distortion_intensity")
	if current_dist == null: current_dist = 0.0
	var current_murmur = sanity_material.get_shader_parameter("murmur_intensity")
	if current_murmur == null: current_murmur = 0.0
	
	tween.tween_method(func(v): sanity_material.set_shader_parameter("chromatic_aberration", v), 
		current_ca, ca, 1.0)
	tween.tween_method(func(v): sanity_material.set_shader_parameter("vignette_intensity", v), 
		current_vig, vig, 1.0)
	tween.tween_method(func(v): sanity_material.set_shader_parameter("distortion_intensity", v), 
		current_dist, dist, 1.0)
	tween.tween_method(func(v): sanity_material.set_shader_parameter("murmur_intensity", v), 
		current_murmur, tint, 1.0)

var murmur_texts: Array[String] = [
	"¿Habéis visto el Signo Amarillo?",
	"La máscara no oculta nada.",
	"Carcosa... sus agujas de pálido oro.",
	"El Rey ya ha llegado.",
	"Las hialades cantan para él.",
	"Hijas de Cassilda...",
	"No mires al lago de Hali.",
	"La canción... es tan hermosa.",
	"Valdris es solo el principio.",
	"Uoht... el devorador de fe."
]

var madness_quotes: Array[String] = [
	"Esa carta... ya no me pertenece.",
	"Las sombras me prohíben tocarla.",
	"El Rey ha reclamado este pensamiento.",
	"Mis dedos... no obedecen.",
	"Hay ojos en el dorso... me miran.",
	"No... todavía no es el momento.",
	"Los hilos están rotos.",
	"Esa no es mi mano... es la suya.",
	"¿Por qué susurra cuando la toco?",
	"Está manchada de oro pálido."
]

func _spawn_random_murmur() -> void:
	var threshold = sanity_manager.get_threshold()
	if threshold < SanityManager.Threshold.MURMULLOS: return
	
	# En Murmullos hay poca probabilidad, en Locura mucha
	var chance = 0.2 if threshold == SanityManager.Threshold.MURMULLOS else (0.5 if threshold == SanityManager.Threshold.RABIA else 0.9)
	if randf() > chance: return
	
	var murmur = Label.new()
	murmur.text = murmur_texts.pick_random()
	murmur.add_theme_font_size_override("font_size", randi_range(16, 28))
	murmur.modulate.a = 0.0
	
	# Color según intensidad
	var color = Color.WHITE
	if threshold == SanityManager.Threshold.RABIA: color = Color(0.8, 0.7, 1.0) # Violeta pálido
	if threshold == SanityManager.Threshold.LOCURA: color = Color(1.0, 0.5, 0.5) # Rojo pálido
	murmur.modulate = color
	murmur.modulate.a = 0.0
	
	murmur_container.add_child(murmur)
	
	# Posición aleatoria
	var screen_size = get_viewport().get_visible_rect().size
	murmur.global_position = Vector2(
		randf_range(100, screen_size.x - 400),
		randf_range(100, screen_size.y - 100)
	)
	
	# Animación
	var tween = create_tween()
	var duration = randf_range(2.0, 4.0)
	tween.tween_property(murmur, "modulate:a", randf_range(0.1, 0.4), duration * 0.3)
	tween.parallel().tween_property(murmur, "position:y", murmur.position.y - 50, duration)
	tween.tween_property(murmur, "modulate:a", 0.0, duration * 0.3)
	tween.tween_callback(murmur.queue_free)

func _apply_powers() -> void:
	var powers_to_keep: Array[Dictionary] = []
	
	# Contar cartas sagradas actualmente en la mano (ignorando las que se están borrando)
	var sacred_count = 0
	for child in hand_container.get_children():
		if child is CardVisual and not child.is_queued_for_deletion():
			if child.card_data.is_sacred():
				sacred_count += 1
			
	for power in active_powers:
		var data = power.data
		
		# Efecto específico: Doctrina Pálida
		if data.block_per_sacred_card > 0:
			var block_gain = sacred_count * data.block_per_sacred_card
			if block_gain > 0:
				player_block += block_gain
				player_visual.update_block(player_block)
				_flash_status("DOCTRINA: +" + str(block_gain) + " BLOQUEO")
		
		# Efecto específico: Regeneración de Cordura (Éxtasis del Luciente)
		if data.sanity_regen_per_turn > 0:
			sanity_manager.change_sanity(data.sanity_regen_per_turn)
			_flash_status("ÉXTASIS: +" + str(data.sanity_regen_per_turn) + " CORDURA")
		
		# Decrementar duración
		power.duration -= 1
		if power.duration > 0:
			powers_to_keep.append(power)
		else:
			_flash_status("PODER EXPIRADO: " + data.card_name.to_upper())
			
	active_powers = powers_to_keep
