extends Control
class_name HandManager

@export var card_scene: PackedScene
@export var fan_radius: float = 1000.0 # Radio del abanico para el arco superior
@export var fan_angle_step: float = 7.0 # Paso angular entre cartas para una inclinación natural y suave
@export var vertical_offset: float = -285.0 # Bajamos un poco más para que queden cerca del borde inferior
@export var max_width: float = 1100.0 # Un poco más de espacio lateral

# Array estable de cartas en mano, independiente del orden en el árbol de escenas
var cards_in_hand: Array[CardVisual] = []

func _ready() -> void:
	child_entered_tree.connect(_on_child_entered_tree)
	child_exiting_tree.connect(_on_child_exiting_tree)
	resized.connect(func(): reorganize_hand(false))
	reorganize_hand()

func _on_child_entered_tree(node: Node) -> void:
	if node is CardVisual:
		if not node in cards_in_hand:
			cards_in_hand.append(node)
		reorganize_hand(true)

func _on_child_exiting_tree(node: Node) -> void:
	if node in cards_in_hand:
		cards_in_hand.erase(node)
		reorganize_hand(true)

func add_card(card_data: CardData) -> void:
	var new_card = card_scene.instantiate()
	new_card.card_data = card_data
	add_child(new_card)

# Reordena los nodos en el árbol de escenas para que la carta en hover
# se dibuje encima de todas y reciba los eventos del mouse primero.
func update_tree_order() -> void:
	_update_tree_order_impl.call_deferred()

func _update_tree_order_impl() -> void:
	if not is_inside_tree() or not is_node_ready(): return
	var hovered_card: CardVisual = null
	for card in cards_in_hand:
		if is_instance_valid(card) and card.is_hovered:
			hovered_card = card
			break
	
	var current_index = 0
	for card in cards_in_hand:
		if not is_instance_valid(card): continue
		if card == hovered_card: continue
		
		# Solo mover si no está en la posición correcta para evitar redundancias
		if card.get_index() != current_index:
			move_child(card, current_index)
		current_index += 1
		
	if hovered_card:
		var last_index = get_child_count() - 1
		if hovered_card.get_index() != last_index:
			move_child(hovered_card, last_index)

func reorganize_hand(use_delay: bool = false) -> void:
	var cards = cards_in_hand.filter(func(c): return is_instance_valid(c) and c is CardVisual and not c.is_leaving)
	var card_count = cards.size()
	if card_count == 0: return

	# Dimensiones fijas de la carta en mano para evitar desfases de inicialización (non-ready)
	var card_w = 220.0 * CardVisual.SCALE_FACTOR
	var card_h = 308.0 * CardVisual.SCALE_FACTOR

	# Encontrar si hay alguna carta en hover
	var hovered_index = -1
	for i in range(card_count):
		if cards[i].is_hovered:
			hovered_index = i
			break

	# Calcular el paso angular preciso para no exceder el ancho máximo de la mano
	var current_angle_step = fan_angle_step
	if card_count > 1:
		var max_angle_step = (max_width - card_w) / (fan_radius * (card_count - 1)) * (180.0 / PI)
		if max_angle_step < fan_angle_step:
			current_angle_step = max_angle_step

	var total_angle = (card_count - 1) * current_angle_step
	var start_angle = -total_angle / 2.0
	
	for i in range(card_count):
		var card = cards[i]
		
		# Calcular ángulo en radianes
		var angle_deg = start_angle + (i * current_angle_step)
		var angle_rad = deg_to_rad(angle_deg)
		
		# Usamos un radio corregido para que el borde superior (top-center) de todas las cartas
		# descanse exactamente sobre la circunferencia de radio fan_radius.
		# Como las cartas rotan alrededor de su centro (pivot_offset), la trayectoria
		# del centro de la carta debe tener un radio de (fan_radius - card_h / 2.0).
		var r_center = fan_radius - card_h / 2.0
		var x = sin(angle_rad) * r_center
		var y = -cos(angle_rad) * r_center + r_center
		
		# Efecto sutil de abanico (Parting the Waters): desplazamiento lateral leve.
		# Un empuje grande (antes 90px) hacía que la vecina "huera" del cursor
		# al barrer la mano de izquierda a derecha, dificultando el hover.
		var hover_shift = 0.0
		var hover_rot_tilt = 0.0
		
		if hovered_index != -1 and i != hovered_index:
			var diff = i - hovered_index
			var abs_diff = abs(diff)
			var dir = sign(diff)
			
			if abs_diff == 1:
				hover_shift = dir * 26.0
				hover_rot_tilt = dir * deg_to_rad(2.0)
			elif abs_diff == 2:
				hover_shift = dir * 14.0
				hover_rot_tilt = dir * deg_to_rad(1.0)
			else:
				hover_shift = dir * 7.0
				hover_rot_tilt = dir * deg_to_rad(0.5)
		
		var final_pos = Vector2(size.x / 2 + x - card_w / 2.0 + hover_shift, y + vertical_offset)
		var final_rot = angle_rad + hover_rot_tilt
		
		var delay = (i * 0.05) if use_delay else 0.0
		var duration = 0.35 if use_delay else 0.18
		
		# Atenuar ligeramente las cartas no seleccionadas cuando hay un hover activo
		var target_scale = Vector2.ONE
		var target_modulate = Color.WHITE
		if hovered_index != -1 and i != hovered_index:
			target_scale = Vector2(0.98, 0.98)
			target_modulate = Color(0.92, 0.92, 0.94, 1.0)
		
		card.animate_to_position_enhanced(final_pos, final_rot, delay, duration, target_scale, target_modulate)
