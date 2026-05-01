extends Control
class_name HandManager

@export var card_scene: PackedScene
@export var fan_radius: float = 1350.0 # Un arco un poco más amplio para las cartas grandes
@export var fan_angle_step: float = 5.0 # Grados entre cartas
@export var vertical_offset: float = -285.0 # Bajamos un poco más para que queden cerca del borde inferior
@export var max_width: float = 1100.0 # Un poco más de espacio lateral

func _ready() -> void:
	# Asegurarnos de que las cartas existentes se organicen
	reorganize_hand()
	child_order_changed.connect(reorganize_hand)

func add_card(card_data: CardData) -> void:
	var new_card = card_scene.instantiate()
	new_card.card_data = card_data
	add_child(new_card)

func reorganize_hand() -> void:
	var cards = get_children().filter(func(c): return c is CardVisual and not c.is_leaving)
	var card_count = cards.size()
	if card_count == 0: return

	# Ajustar ángulo dinámicamente si hay muchas cartas
	var current_angle_step = fan_angle_step
	if card_count * 50 > max_width: 
		current_angle_step = max_width / card_count / 10.0

	var total_angle = (card_count - 1) * current_angle_step
	var start_angle = -total_angle / 2.0
	
	for i in range(card_count):
		var card = cards[i]
		
		# Calcular ángulo en radianes
		var angle_deg = start_angle + (i * current_angle_step)
		var angle_rad = deg_to_rad(angle_deg)
		
		# Posicionamiento en arco
		var x = sin(angle_rad) * fan_radius
		var y = -cos(angle_rad) * fan_radius + fan_radius
		
		# Ajustar al centro del contenedor
		var final_pos = Vector2(size.x / 2 + x - card.size.x / 2, y + vertical_offset)
		var final_rot = angle_rad
		
		card.animate_to_position(final_pos, final_rot, i * 0.05)
