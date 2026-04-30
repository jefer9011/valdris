extends Node2D

@onready var enemy: EnemyVisual = $EnemyContainer/EnemyVisual
@onready var player_visual: Control = $PlayerVisual
@onready var hand_container: Control = $PlayerUI/Hand
@onready var energy_label: Label = $PlayerUI/EnergyContainer/EnergyLabel
@onready var player_health_label: Label = $PlayerUI/PlayerStats/HealthLabel
@onready var player_block_label: Label = $PlayerUI/PlayerStats/BlockLabel
@onready var turn_button: Button = $PlayerUI/EndTurnButton
@onready var status_label: Label = $PlayerUI/StatusLabel
@onready var tooltip_layer: Control = $PlayerUI/TooltipLayer
@onready var detail_overlay: Control = $PlayerUI/DetailOverlay

var card_scene = preload("res://scenes/cards/card_visual.tscn")
var targeting_line_scene = preload("res://scenes/ui/targeting_line.tscn")
var tooltip_scene = preload("res://scenes/ui/tooltip.tscn")

var targeting_line: TargetingLine
var current_target: Node = null
var active_tooltips: Array[Tooltip] = []
var active_powers: Array[Dictionary] = [] # [{ "data": CardData, "duration": int }]

var starting_deck = [
	preload("res://resources/cards/golpe_consagrado.tres"),
	preload("res://resources/cards/escudo_de_la_fe.tres"),
	preload("res://resources/cards/doctrina_palida.tres"),
	preload("res://resources/cards/plegaria_menor.tres"),
	preload("res://resources/cards/avanzar.tres"),
	preload("res://resources/cards/viento_sagrado.tres")
]

var energy: int = 3
var player_max_health: int = 50
var player_current_health: int = 50
var player_block: int = 0
var player_sanity: int = 100
var is_player_turn: bool = true
var cards_played_this_turn: int = 0

func _ready() -> void:
	_update_energy_ui()
	_update_player_health_ui()
	_update_player_block_ui()
	status_label.text = "TU TURNO"
	
	# Instanciar línea de targeting
	targeting_line = targeting_line_scene.instantiate()
	add_child(targeting_line)
	
	# Inicializar mazo/mano
	_draw_hand()
	
	# Conexiones
	turn_button.pressed.connect(_on_end_turn_pressed)
	enemy.intent_tooltip_requested.connect(_on_enemy_intent_tooltip)
	enemy.tooltip_dismissed.connect(_on_card_tooltip_dismissed)
	
	# Click en el overlay para cerrarlo
	detail_overlay.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.pressed:
			_hide_card_detail()
	)

func _draw_hand() -> void:
	# Limpiar mano actual
	for child in hand_container.get_children():
		child.queue_free()
	
	# Barajar el mazo para esta mano
	var current_draw = starting_deck.duplicate()
	current_draw.shuffle()
	
	# Instanciar las cartas barajadas
	for card_data in current_draw:
		var card_inst = card_scene.instantiate()
		hand_container.add_child(card_inst)
		card_inst.card_data = card_data
		
		# Conectar señales de targeting
		card_inst.targeting_started.connect(_on_card_targeting_started)
		card_inst.targeting_ended.connect(_on_card_targeting_ended)
		
		# Conectar señales de tooltip
		card_inst.flavor_tooltip_requested.connect(_on_card_tooltip_requested.bind(card_inst))
		card_inst.tooltip_dismissed.connect(_on_card_tooltip_dismissed)
		
		# Conectar señal de detalle
		card_inst.inspection_requested.connect(_show_card_detail)

func _show_card_detail(card_node: CardVisual) -> void:
	# Mostrar el overlay
	detail_overlay.visible = true
	
	# Limpiar hijos previos del contenedor de detalle
	var container = detail_overlay.get_node("CenterContainer")
	for child in container.get_children():
		child.queue_free()
	
	# Instanciar copia en modo detalle
	var detail_card = card_scene.instantiate()
	container.add_child(detail_card)
	detail_card.card_data = card_node.card_data
	detail_card.view_mode = CardVisual.ViewMode.DETAIL
	
	# Animación de entrada
	detail_overlay.modulate.a = 0
	var tween = create_tween()
	tween.tween_property(detail_overlay, "modulate:a", 1.0, 0.2)

func _hide_card_detail() -> void:
	var tween = create_tween()
	tween.tween_property(detail_overlay, "modulate:a", 0.0, 0.2)
	tween.tween_callback(func(): detail_overlay.visible = false)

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
	
	if is_left:
		# Lado izquierdo: cerca de la carta
		target_pos = Vector2(anchor_pos.x - 220, base_y + offset_y)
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

func _update_player_health_ui() -> void:
	player_health_label.text = "Clea: " + str(player_current_health) + " / " + str(player_max_health)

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
		start_enemy_turn()

func play_card(card_node: CardVisual, target: Node = null) -> void:
	var data = card_node.card_data
	
	if energy >= data.energy_cost:
		energy -= data.energy_cost
		_update_energy_ui()
		
		# Efectos según tipo y modo de selección
		match data.targeting_mode:
			CardData.TargetingMode.SINGLE_ENEMY:
				if target is EnemyVisual:
					_apply_card_effects(data, target)
				else:
					# Error de objetivo: devolver energía
					energy += data.energy_cost
					_update_energy_ui()
					return
					
			CardData.TargetingMode.ALL_ENEMIES:
				# Aplicar a todos los enemigos en el contenedor
				for enemy_node in $EnemyContainer.get_children():
					if enemy_node is EnemyVisual:
						_apply_card_effects(data, enemy_node)
				# Habilidades/Poderes globales
				_apply_card_effects(data, player_visual)
				
			CardData.TargetingMode.SELF:
				_apply_card_effects(data, player_visual)
				
			CardData.TargetingMode.AREA_OR_NONE:
				_apply_card_effects(data, player_visual) # Generalmente afecta al jugador o al estado global
		
		cards_played_this_turn += 1
		
		# Animación de jugar carta
		var tween = create_tween()
		tween.tween_property(card_node, "modulate:a", 0.0, 0.2)
		tween.parallel().tween_property(card_node, "scale", Vector2(1.2, 1.2), 0.2)
		tween.tween_callback(func(): card_node.queue_free())
	else:
		_flash_status("¡SIN ENERGÍA!")

func _apply_card_effects(data: CardData, target: Node) -> void:
	match data.card_type:
		CardData.CardType.ATTACK:
			if target is EnemyVisual:
				var final_damage = data.damage
				if cards_played_this_turn == 0 and data.bonus_damage_first_card > 0:
					final_damage += data.bonus_damage_first_card
					_flash_status("¡GOLPE POTENCIADO!")
				target.take_damage(final_damage)
				
		CardData.CardType.SKILL:
			if target == player_visual:
				var final_block = data.block
				if player_sanity > 75:
					final_block += data.bonus_block_high_sanity
				player_block += final_block
				_update_player_block_ui()
				_flash_status("ESCUDO DE FE: +" + str(final_block))
				
		CardData.CardType.SANITY:
			if target == player_visual:
				player_sanity = min(100, player_sanity + data.sanity_restore)
				_flash_status("CORDURA RESTAURADA")
				
		CardData.CardType.POWER:
			if target == player_visual:
				_flash_status("PODER ACTIVO: " + data.card_name.to_upper())
				active_powers.append({
					"data": data,
					"duration": data.duration
				})

func start_enemy_turn() -> void:
	is_player_turn = false
	turn_button.disabled = true
	status_label.text = "TURNO DEL COSECHADOR..."
	
	# Pausa táctica
	await get_tree().create_timer(1.0).timeout
	execute_enemy_action()

func execute_enemy_action() -> void:
	var intent = enemy.enemy_data.get_intention(enemy.current_intention_index)
	
	match intent.type:
		"ATTACK":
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
			_flash_status("¡EL COSECHADOR ATACA!")
			
		"DEBUFF":
			_flash_status("¡ESTÁS VULNERABLE!")
		"BUFF":
			_flash_status("EL COSECHADOR SE FORTALECE")
	
	await get_tree().create_timer(1.5).timeout
	enemy.advance_turn()
	start_player_turn()

func start_player_turn() -> void:
	is_player_turn = true
	energy = 3
	cards_played_this_turn = 0
	# El bloqueo se pierde al inicio del turno (regla estándar)
	player_block = 0
	_update_player_block_ui()
	_update_energy_ui()
	
	_draw_hand() # Volvemos a robar para el prototipo
	_apply_powers() # Aplicar efectos de poderes activos
	
	turn_button.disabled = false
	status_label.text = "TU TURNO"

func _flash_status(msg: String) -> void:
	status_label.text = msg
	var tween = create_tween()
	tween.tween_interval(1.0)
	tween.tween_callback(func(): if is_player_turn: status_label.text = "TU TURNO")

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
		
		# Decrementar duración
		power.duration -= 1
		if power.duration > 0:
			powers_to_keep.append(power)
		else:
			_flash_status("PODER EXPIRADO: " + data.card_name.to_upper())
			
	active_powers = powers_to_keep
