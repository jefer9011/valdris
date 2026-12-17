extends Control
class_name HandManager

@export var card_scene: PackedScene
@export var max_hand_width: float = 1100.0
@export var max_card_spacing: float = 160.0
@export var vertical_offset: float = -285.0
@export var arc_curvature: float = 22.0 # Curvatura parabólica sutil
@export var max_rotation_deg: float = 4.0 # Inclinación máxima en extremos

# Array estable de cartas en mano
# La tanda conoce su tamaño antes del primer vuelo. Los huecos reservados
# solo afectan a la geometría, nunca al recuento lógico ni al descarte.
var plazas_reparto:=0
var pending:=false
func schedule():
	if pending:return
	pending=true
	reorganize_hand.call_deferred(false)

var cards_in_hand: Array[CardVisual] = []

func _ready() -> void:
	child_entered_tree.connect(_on_child_entered_tree)
	child_exiting_tree.connect(_on_child_exiting_tree)
	resized.connect(func(): reorganize_hand(false))
	reorganize_hand(false)

func _on_child_entered_tree(node: Node) -> void:
	if node is CardVisual:
		if not node in cards_in_hand:
			cards_in_hand.append(node)
		schedule()

func _on_child_exiting_tree(node: Node) -> void:
	if node is CardVisual:
		if node in cards_in_hand:
			cards_in_hand.erase(node)
		schedule()

func add_card(card_data: CardData) -> void:
	if not card_scene: return
	var new_card = card_scene.instantiate()
	new_card.card_data = card_data
	add_child(new_card)

## Reorganiza todas las cartas en mano con una distribución limpia y estable estilo Menace from the Deep
func reorganize_hand(use_delay: bool = false) -> void:
	pending=false
	var valid_cards = cards_in_hand.filter(
		func(c): return is_instance_valid(c) and c is CardVisual and not c.is_leaving and not c.is_queued_for_deletion()
	)
	var card_count = maxi(valid_cards.size(),plazas_reparto)
	if card_count == 0:
		return

	var card_w = 220.0 * CardVisual.SCALE_FACTOR
	var center_x = size.x / 2.0

	# Calcular espaciado adaptativo
	var spacing = max_card_spacing
	if card_count > 1:
		var available_space = max_hand_width - card_w
		var needed_spacing = available_space / float(card_count - 1)
		spacing = min(max_card_spacing, needed_spacing)

	var total_span = (card_count - 1) * spacing
	var start_x = center_x - (total_span / 2.0) - (card_w / 2.0)

	for i in range(valid_cards.size()):
		var card: CardVisual = valid_cards[i]
		card.hand_index = i
		var half_gap:float=minf(spacing,card_w)*.5
		card.pick_left=0. if i==0 else card_w*.5-half_gap
		card.pick_right=card_w if i==card_count-1 else card_w*.5+half_gap

		# Factor normalizado de -1.0 (izquierda) a 1.0 (derecha)
		var t = 0.0
		if card_count > 1:
			var half = float(card_count - 1) / 2.0
			t = (float(i) - half) / half

		# Cálculo de posición y rotación limpia
		var slot_x = start_x + (i * spacing)
		var arc_y = (t * t) * arc_curvature
		var slot_y = vertical_offset + arc_y
		var slot_rot = deg_to_rad(t * max_rotation_deg)

		var target_pos = Vector2(slot_x, slot_y)
		var target_rot = slot_rot

		var delay = (i * 0.06) if use_delay else 0.0
		var duration = 0.32 if use_delay else (.14 if RunState.letania else .22)

		if not RunState.letania or card.target_pos!=target_pos or card.target_rot!=target_rot or card.scale==Vector2.ZERO:
			card.animate_to_position_enhanced(target_pos, target_rot, delay, duration)

		# Asignar z_index base sin alterar el árbol de escenas
		if not card.is_hovered and not card.is_dragging and not card.is_targeting_active:
			card.z_index = i
