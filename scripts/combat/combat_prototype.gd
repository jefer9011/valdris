extends Node2D

@onready var enemy: EnemyVisual = $EnemyContainer/EnemyVisual
@onready var player_visual: Control = $PlayerVisual
@onready var hand_container: Control = $PlayerUI/Hand
@onready var energy_label: Label = $PlayerUI/EnergyContainer/EnergyLabel
@onready var player_health_label: Label = $PlayerUI/PlayerStats/HealthLabel
@onready var player_block_label: Label = $PlayerUI/PlayerStats/BlockLabel
@onready var player_sanity_label: Label = $PlayerUI/PlayerStats/SanityLabel
@onready var turn_button: Button = $PlayerUI/EndTurnButton
@onready var status_label: Label = $PlayerUI/StatusLabel
@onready var tooltip_layer: Control = $PlayerUI/TooltipLayer
@onready var detail_overlay: ColorRect = $PlayerUI/DetailOverlay
@onready var detail_prev_btn: Button = $PlayerUI/DetailOverlay/PrevButton
@onready var detail_next_btn: Button = $PlayerUI/DetailOverlay/NextButton
@onready var draw_count_label: Label = $PlayerUI/DrawPileContainer/DrawCountLabel
@onready var discard_count_label: Label = $PlayerUI/DiscardPileContainer/DiscardCountLabel
@onready var deck_viewer_button: Button = %DeckViewerButton
@onready var deck_viewer: DeckViewer = %DeckViewer

var card_scene = preload("res://scenes/cards/card_visual.tscn")
var targeting_line_scene = preload("res://scenes/ui/targeting_line.tscn")
var tooltip_scene = preload("res://scenes/ui/tooltip.tscn")

const MAX_HAND_SIZE: int = 10

var targeting_line: TargetingLine
var current_target: Node = null
var active_tooltips: Array[Tooltip] = []
var active_powers: Array[Dictionary] = [] # [{ "data": CardData, "duration": int }]
var current_inspection_index: int = -1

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
var turn_count: int = 1
var sanity_manager: SanityManager
var is_player_turn: bool = true
var cards_played_this_turn: int = 0
var is_conviccion_active: bool = false

func _ready() -> void:
	# Load from RunState if it has data
	if not RunState.current_deck.is_empty():
		starting_deck = RunState.current_deck.duplicate()
	else:
		# If it's a fresh start, initialize RunState with our starting deck
		RunState.current_deck = starting_deck.duplicate()
	
	player_max_health = RunState.player_max_health
	player_current_health = RunState.player_current_health
	
	# Para pruebas, asignamos el Heraldo Menor
	var heraldo_res = load("res://resources/enemies/heraldo_menor.tres")
	if heraldo_res:
		enemy.enemy_data = heraldo_res
	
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
	sanity_manager.threshold_changed.connect(func(_threshold): _update_sanity_visuals())
	
	_update_energy_ui()
	_update_player_health_ui()
	_update_player_sanity_ui()
	_update_player_block_ui()
	_update_piles_ui()
	_update_turn_ui()
	_update_sanity_visuals()
	status_label.text = "TU TURNO"
	
	deck_viewer_button.pressed.connect(_on_deck_viewer_button_pressed)
	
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
	enemy.death.connect(_on_victory)
	
	# Click en el overlay para cerrarlo
	detail_overlay.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.pressed:
			if event.button_index == MOUSE_BUTTON_LEFT:
				_hide_card_detail()
	)
	
	detail_prev_btn.pressed.connect(_on_detail_prev_pressed)
	detail_next_btn.pressed.connect(_on_detail_next_pressed)

func _on_deck_viewer_button_pressed() -> void:
	deck_viewer.open_all_piles(draw_pile, discard_pile, exhaust_pile, "info")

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
	var hand_cards = _get_current_hand_data()
	if hand_cards.is_empty(): return
	current_inspection_index = (current_inspection_index - 1 + hand_cards.size()) % hand_cards.size()
	_update_detail_card(hand_cards[current_inspection_index])

func _on_detail_next_pressed() -> void:
	var hand_cards = _get_current_hand_data()
	if hand_cards.is_empty(): return
	current_inspection_index = (current_inspection_index + 1) % hand_cards.size()
	_update_detail_card(hand_cards[current_inspection_index])

func _get_current_hand_data() -> Array[CardData]:
	var data_list: Array[CardData] = []
	for child in hand_container.get_children():
		if child is CardVisual and not child.is_queued_for_deletion():
			data_list.append(child.card_data)
	return data_list

func _show_card_detail(card_node: CardVisual) -> void:
	var hand_cards = _get_current_hand_data()
	current_inspection_index = hand_cards.find(card_node.card_data)
	
	# Mostrar el overlay
	detail_overlay.visible = true
	_update_detail_card(card_node.card_data)
	
	# Animación de entrada
	detail_overlay.modulate.a = 0
	var tween = create_tween()
	tween.tween_property(detail_overlay, "modulate:a", 1.0, 0.2)

func _update_detail_card(data: CardData) -> void:
	# Limpiar hijos previos del contenedor de detalle
	var container = detail_overlay.get_node("CenterContainer")
	for child in container.get_children():
		child.queue_free()
	
	# Instanciar copia en modo detalle
	var detail_card = card_scene.instantiate()
	container.add_child(detail_card)
	detail_card.card_data = data
	detail_card.view_mode = CardVisual.ViewMode.DETAIL
	
	# Actualizar visibilidad de flechas si solo hay una carta
	var hand_size = _get_current_hand_data().size()
	detail_prev_btn.visible = hand_size > 1
	detail_next_btn.visible = hand_size > 1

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

func _on_victory() -> void:
	status_label.text = "¡VICTORIA!"
	# Save state to RunState
	RunState.save_to_run_state(player_current_health, sanity_manager.current_sanity, starting_deck)
	
	# Transition to Map after a delay
	await get_tree().create_timer(2.0).timeout
	get_tree().change_scene_to_file("res://scenes/map/map.tscn")

func draw_cards(count: int) -> void:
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
		_add_card_to_hand(card_data, i)
		# Pequeña pausa entre robos para que se vea la secuencia
		await get_tree().create_timer(0.15).timeout
	
	_update_piles_ui()
	_update_hand_playability()

func _animate_shuffle() -> void:
	var discard_pos = $PlayerUI/DiscardPileContainer.global_position + $PlayerUI/DiscardPileContainer.size / 2
	var draw_pos = $PlayerUI/DrawPileContainer.global_position + $PlayerUI/DrawPileContainer.size / 2
	
	# Crear cartas temporales volando del descarte al mazo
	# Representamos el mazo volando con unas pocas cartas visuales
	for i in range(min(discard_pile.size(), 8)):
		var temp_card = ColorRect.new()
		temp_card.size = Vector2(40, 60) # Cartas pequeñas
		temp_card.color = Color(0.784, 0.659, 0.294, 0.8) # Dorado Clea
		$PlayerUI.add_child(temp_card)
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
func _add_card_to_hand(card_data: CardData, index: int = 0) -> void:
	var card_inst = card_scene.instantiate()
	hand_container.add_child(card_inst)
	card_inst.card_data = card_data
	
	# Inicializar valores dinámicos
	card_inst.current_strength = player_strength
	card_inst.current_sanity = sanity_manager.current_sanity
	card_inst._update_visuals()
	
	# Posición inicial: el mazo de robo
	var draw_pos = $PlayerUI/DrawPileContainer.global_position + $PlayerUI/DrawPileContainer.size / 2
	card_inst.global_position = draw_pos - card_inst.size / 2
	card_inst.scale = Vector2.ZERO
	card_inst.modulate.a = 0.0
	
	# Conectar señales
	card_inst.targeting_started.connect(_on_card_targeting_started)
	card_inst.targeting_ended.connect(_on_card_targeting_ended)
	card_inst.flavor_tooltip_requested.connect(_on_card_tooltip_requested.bind(card_inst))
	card_inst.tooltip_dismissed.connect(_on_card_tooltip_dismissed)
	card_inst.inspection_requested.connect(_show_card_detail)
	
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
	
	var discard_pos = $PlayerUI/DiscardPileContainer.global_position + $PlayerUI/DiscardPileContainer.size / 2
	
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

func _update_player_health_ui() -> void:
	player_health_label.text = "Clea: " + str(player_current_health) + " / " + str(player_max_health)
	_update_player_status_ui()

func _update_player_status_ui() -> void:
	if player_visual.has_method("update_statuses"):
		player_visual.update_statuses(player_strength, player_vulnerable_turns)
	
	# Actualizar todas las cartas en mano con los nuevos valores
	for card in hand_container.get_children():
		if card is CardVisual:
			card.current_strength = player_strength
			card.current_sanity = sanity_manager.current_sanity
			card._update_visuals()

func _update_player_sanity_ui() -> void:
	if player_sanity_label:
		player_sanity_label.text = "Cordura: " + str(sanity_manager.current_sanity) + "% (" + sanity_manager.get_threshold_name() + ")"

func _update_player_block_ui() -> void:
	if player_block > 0:
		player_block_label.text = "Bloqueo: " + str(player_block)
		player_block_label.visible = true
	else:
		player_block_label.visible = false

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
	var data = card_node.card_data
	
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
		var final_damage = data.damage + player_strength
		if cards_played_this_turn == 0 and data.bonus_damage_first_card > 0:
			final_damage += data.bonus_damage_first_card
			_flash_status("¡GOLPE POTENCIADO!")
		target.take_damage(final_damage)
	
	# 2. Aplicar Vulnerable
	if data.vulnerable_apply > 0 and target is EnemyVisual:
		target.apply_vulnerable(data.vulnerable_apply)
		_flash_status("¡OBJETIVO VULNERABLE!")
	
	# 3. Bloqueo (Específico de Clea)
	if data.block > 0 and target == player_visual:
		var final_block = data.block
		
		# Lógica especial: Relicario de Ur
		if data.card_name == "Relicario de Ur" and cards_played_this_turn == 0:
			final_block = 16
		
		if sanity_manager.current_sanity > 75:
			final_block += data.bonus_block_high_sanity
		elif sanity_manager.current_sanity < 50:
			final_block += data.bonus_block_low_sanity
			
		player_block += final_block
		_update_player_block_ui()
		_flash_status("BLOQUEO: +" + str(final_block))
		
	# 4. Cordura (Específico de Clea)
	if (data.sanity_restore != 0 or data.sanity_loss != 0) and target == player_visual:
		var change = data.sanity_restore - data.sanity_loss
		sanity_manager.change_sanity(change)
		if change > 0:
			_flash_status("CORDURA RESTAURADA")
		elif change < 0:
			_flash_status("CORDURA PERDIDA")
			
	# 5. Robo de cartas (Específico de Clea)
	if data.draw_count > 0 and target == player_visual:
		draw_cards(data.draw_count)
		
	# 6. Ganancia de Energía
	if data.energy_gain > 0 and target == player_visual:
		energy += data.energy_gain
		_update_energy_ui()
		_flash_status("ENERGÍA: +" + str(data.energy_gain))
		
	# 7. Ganancia de Fuerza
	if data.strength_gain > 0 and target == player_visual:
		player_strength += data.strength_gain
		_flash_status("FUERZA: +" + str(data.strength_gain))
		
	# 8. Poderes (Específico de Clea)
	if data.card_type == CardData.CardType.POWER and target == player_visual:
		_flash_status("PODER ACTIVO: " + data.card_name.to_upper())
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
	
	match intent.type:
		"ATTACK", "ATTACK_DEBUFF":
			var incoming_damage = intent.value
			# Lógica de Bloqueo
			if player_block >= incoming_damage:
				player_block -= incoming_damage
				incoming_damage = 0
			else:
				incoming_damage -= player_block
				player_block = 0
			
			player_current_health = max(0, player_current_health - incoming_damage)
			_update_player_health_ui()
			_update_player_block_ui()
			_flash_status("¡" + e_name + " ATACA!")
			
			if intent.type == "ATTACK_DEBUFF":
				# Aquí podrías añadir lógica de debuff específica si fuera necesario
				pass
		
		"SANITY_ATTACK", "SANITY_DAMAGE":
			var sanity_damage = intent.value
			sanity_manager.change_sanity(-sanity_damage)
			_flash_status("¡MURMULLOS DE " + e_name + "! (-" + str(sanity_damage) + " Cordura)")
			
		"DEBUFF":
			_flash_status("¡ESTÁS VULNERABLE!")
		"BUFF":
			_flash_status(e_name + " SE FORTALECE")
		"BLOCK":
			_flash_status(e_name + " SE DEFIENDE")
	
	await get_tree().create_timer(1.5).timeout
	enemy.advance_turn()
	start_player_turn()

func start_player_turn() -> void:
	is_player_turn = true
	turn_count += 1
	_update_turn_ui()
	energy = 3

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

	# El bloqueo se pierde al inicio del turno
	player_block = 0
	_update_player_block_ui()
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

	# Efecto de Locura: Primera carta obligatoria al azar
	if threshold == SanityManager.Threshold.LOCURA:
		await get_tree().create_timer(0.6).timeout # Esperar a que las cartas se posicionen
		_play_random_card_free()

	turn_button.disabled = false
	status_label.text = "TU TURNO"
func _flash_status(msg: String) -> void:
	status_label.text = msg
	var tween = create_tween()
	tween.tween_interval(1.5)
	tween.tween_callback(func(): if is_player_turn: status_label.text = "TU TURNO")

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
	
	match threshold:
		SanityManager.Threshold.DORADO:
			color = Color("#C8A84B") # Dorado Clea
		SanityManager.Threshold.MURMULLOS:
			color = Color.YELLOW
		SanityManager.Threshold.RABIA:
			color = Color.ORANGE_RED
		SanityManager.Threshold.LOCURA:
			color = Color.DARK_RED
			
	player_visual.update_sanity_color(color)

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
				_update_player_block_ui()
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
