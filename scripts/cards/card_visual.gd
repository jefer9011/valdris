class_name CardVisual
extends Panel

# --- Señales para el sistema de tooltips e interacción ---
signal flavor_tooltip_requested(text: String, source_ref: String, card_width: float)
signal transforms_tooltip_requested(transforms: Array, card_width: float)
signal tooltip_dismissed
signal inspection_requested(card_node: CardVisual)
signal targeting_started(card_node: CardVisual)
signal targeting_ended(card_node: CardVisual)
signal blocked_interaction_requested

# En card_data.gd
enum CardType { ATTACK, SKILL, POWER, SANITY }
enum ViewMode { HAND, DETAIL, GRID, BACK, REWARD }

# --- Paleta de Clea ---
const CLEA_GOLD := Color(0.92, 0.76, 0.35, 1)    # #EBC259 - Oro más brillante y vibrante
const CLEA_BG   := Color(0.047, 0.039, 0.031, 1) # #0C0A08 - Casi negro
const DAMAGE_COLOR := "#FF6666"
const BLOCK_COLOR := "#66AAFF"
const SANITY_COLOR := "#B36DFF"
const ENERGY_COLOR := "#EBC259"

# Radios de esquina uniformes (limpios y consistentes)
const SCALE_FACTOR := 1.25
const CARD_RADIUS := 12 * SCALE_FACTOR

# Colores de tipo (ahora usados solo para el fondo del badge de categoría)
const TYPE_COLORS: Dictionary = {
	CardData.CardType.ATTACK: Color(0.6, 0.2, 0.15, 0.8), # Rojo quemado más saturado
	CardData.CardType.SKILL:  Color(0.2, 0.35, 0.6, 0.8), # Azul acero
	CardData.CardType.POWER:  Color(0.45, 0.2, 0.6, 0.8), # Púrpura
	CardData.CardType.SANITY: Color(0.2, 0.6, 0.4, 0.8), # Verde oscuro
}

const TYPE_NAMES: Dictionary = {
	CardData.CardType.ATTACK: "ATAQUE",
	CardData.CardType.SKILL:  "HABILIDAD",
	CardData.CardType.POWER:  "PODER",
	CardData.CardType.SANITY: "CORDURA",
}

const RARITY_NAMES: Dictionary = {
	CardData.Rarity.COMMON: "COMÚN",
	CardData.Rarity.UNCOMMON: "POCO COMÚN",
	CardData.Rarity.RARE: "RARA",
	CardData.Rarity.LEGENDARY: "LEGENDARIA",
}

# Placeholder de arte
const ART_COLORS: Dictionary = {
	CardData.CardType.ATTACK: Color(0.15, 0.08, 0.07, 1),
	CardData.CardType.SKILL:  Color(0.07, 0.08, 0.15, 1),
	CardData.CardType.POWER:  Color(0.1, 0.07, 0.15, 1),
	CardData.CardType.SANITY: Color(0.07, 0.15, 0.1, 1),
}

# Runas de transformación: doradas en Murmullos/Rabia, blancas en Locura
const RUNE_COLOR_GOLD := Color("#C8A84B")
const RUNE_COLOR_LOCURA := Color("#F5F0E8")

# --- Animación y Estado ---
var base_card_data: CardData # Almacena la referencia original para transformaciones
var _rune_label: Label # Overlay de runas para versiones transformadas
var target_pos: Vector2 = Vector2.ZERO
var target_rot: float = 0.0
var current_strength: int = 0
var current_sanity: int = 100
var current_threshold: int = 0
var is_hovered: bool = false
var is_leaving: bool = false # Flag para ignorar esta carta en la reorganización de la mano
var is_locked: bool = false   # Por defecto NO bloqueado
var _tween: Tween
var _tooltip_timer: SceneTreeTimer

# --- Referencias a nodos ---
@onready var visual_root: Control        = $VisualRoot
@onready var glow_node: Panel            = $Glow
@onready var content_layer: MarginContainer = $VisualRoot/ContentLayer
@onready var name_label: Label           = $VisualRoot/ContentLayer/MainVBox/HeaderHBox/NameLabel
@onready var cost_badge: Container       = $VisualRoot/ContentLayer/MainVBox/HeaderHBox/CostBadge
@onready var cost_label: Label           = $VisualRoot/ContentLayer/MainVBox/HeaderHBox/CostBadge/CostLabel
@onready var conviction_discount_label: Label = $VisualRoot/ContentLayer/MainVBox/HeaderHBox/ConvictionDiscountLabel
@onready var type_label: Label           = $VisualRoot/ContentLayer/MainVBox/TypeBadge/TypeLabel
@onready var art_texture_node: TextureRect = $VisualRoot/BackgroundLayer/ArtTexture
@onready var art_madness_overlay: ColorRect = %ArtMadnessOverlay
@onready var video_container: Control     = %VideoContainer
@onready var video_player: VideoStreamPlayer = %VideoPlayer
@onready var crosshair_deco: Label       = $VisualRoot/BackgroundLayer/CrosshairDeco
@onready var description_label: RichTextLabel = %DescriptionLabel
@onready var flavor_label: RichTextLabel = $VisualRoot/ContentLayer/MainVBox/MechanicsVBox/FlavorLabel
@onready var footer_label: Label         = $VisualRoot/ContentLayer/MainVBox/MechanicsVBox/FooterLabel
@onready var transforms_vbox: Container  = $VisualRoot/ContentLayer/MainVBox/MechanicsVBox/TransformsVBox
@onready var transforms_area: Control    = $VisualRoot/TransformsArea
@onready var border_panel: Panel         = $VisualRoot/Border
@onready var unplayable_x: Label         = $VisualRoot/UnplayableX
@onready var back_layer: Control         = %BackLayer

# Array provisional para las entradas de transforms hardcodeadas
var _transforms_provisional: Array = [
	{"name": "Golpe Crítico", "desc": "Inflige 2x de daño si el enemigo tiene Vulnerable."},
	{"name": "Santidad", "desc": "Al jugar una carta sagrada, recuperas 2 de Cordura."}
]

var _twitch_timer: float = 0.0
var _twitch_tween: Tween

# Nuevo estado para la mecánica de bloqueo por locura
var is_madness_blocked: bool = false:
	set(value):
		is_madness_blocked = value
		if is_node_ready():
			# Si está bloqueada por locura, aplicamos el tinte visual
			if is_madness_blocked:
				visual_root.self_modulate = Color(0.6, 0.4, 0.8) # Tinte púrpura de locura
			else:
				visual_root.self_modulate = Color.WHITE
			_apply_view_mode()
			_update_visuals()

@export var view_mode: ViewMode = ViewMode.HAND:
	set(value):
		view_mode = value
		if is_node_ready():
			_apply_view_mode()

# @export permite asignar el recurso desde el editor o desde otra escena (.tscn)
@export var card_data: CardData:
	set(value):
		if not value:
			card_data = null
			return
		
		# Si la carta que estamos poniendo NO es una versión de la actual,
		# entonces es una asignación nueva (ej: al crear la carta)
		# y debemos actualizar la base.
		if not card_data or (value != base_card_data and not _is_transformation_of_base(value)):
			base_card_data = value
		
		card_data = value
		
		if is_node_ready():
			_update_visuals()

# Verifica si una carta es una de las versiones de transformación de la base
func _is_transformation_of_base(other: CardData) -> bool:
	if not base_card_data: return false
	return other == base_card_data.version_murmullos or \
		   other == base_card_data.version_rabia or \
		   other == base_card_data.version_locura

func _ready() -> void:
	# Asegurar que el pivot esté en el centro para rotaciones y escalado
	pivot_offset = custom_minimum_size / 2
	if visual_root:
		visual_root.pivot_offset = custom_minimum_size / 2
	
	if card_data:
		_update_visuals()
	_apply_view_mode()
	_setup_hover_events()
	
	# Ponemos los labels en MOUSE_FILTER_PASS para que el CardVisual (padre) 
	# reciba los eventos de mouse sin interrupciones
	flavor_label.mouse_filter = Control.MOUSE_FILTER_PASS
	if transforms_area:
		transforms_area.mouse_filter = Control.MOUSE_FILTER_PASS

func _process(delta: float) -> void:
	if view_mode == ViewMode.BACK and not is_madness_blocked: return
	if is_locked: return
	
	# Prioridad absoluta al Hover
	if is_hovered: return
	
	# Efectos de Locura (Solo Twitches)
	if current_threshold >= 2:
		_twitch_timer -= delta
		
		if _twitch_timer <= 0:
			var intensity = 3.0 if current_threshold == 2 else 6.0
			var chance = 0.05 if current_threshold == 2 else 0.15
			
			if randf() < chance:
				var twitch_offset = Vector2(randf_range(-intensity, intensity), randf_range(-intensity, intensity))
				visual_root.position += twitch_offset
				
				if _twitch_tween:
					_twitch_tween.kill()
				_twitch_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
				_twitch_tween.tween_property(visual_root, "position", Vector2.ZERO, 0.15)
			
			_twitch_timer = randf_range(0.2, 1.2)

func update_sanity_values(sanity: int, threshold_index: int) -> void:
	current_sanity = sanity
	current_threshold = threshold_index
	
	if base_card_data:
		var new_data = base_card_data.get_version_for_sanity(threshold_index)
		# Las transformaciones SIEMPRE se aplican al cruzar umbrales.
		# El flag is_initially_locked de las versiones solo existe para
		# excluirlas del pool de recompensas (CardPoolManager), nunca fue
		# una puerta de logros para esta mecánica.
		if new_data != card_data:
			card_data = new_data  # El setter repinta la carta (runas incluidas)
			shake()
		else:
			if is_node_ready():
				_update_visuals()

func _apply_view_mode() -> void:
	# Por defecto, el contenido es visible y el dorso no
	content_layer.visible = not is_madness_blocked
	if back_layer: back_layer.visible = is_madness_blocked
	
	if _twitch_tween:
		_twitch_tween.kill()
	# Reset scale and position just in case
	visual_root.scale = Vector2.ONE
	visual_root.position = Vector2.ZERO

	# Controlar audio del video según el modo
	if video_player.is_playing():
		video_player.volume_db = 0 if view_mode == ViewMode.DETAIL else -80

	match view_mode:
		ViewMode.HAND:
			custom_minimum_size = Vector2(220, 308) * SCALE_FACTOR
			size = custom_minimum_size
			name_label.add_theme_font_size_override("font_size", int(14 * SCALE_FACTOR))
			transforms_vbox.visible = false
			transforms_area.visible = true 
			mouse_filter = Control.MOUSE_FILTER_STOP
			# Ajustar dorso para mano
			if back_layer and is_madness_blocked:
				back_layer.get_node("RuneDeco").add_theme_font_size_override("font_size", int(100 * SCALE_FACTOR))
				back_layer.get_node("Title").add_theme_font_size_override("font_size", int(14 * SCALE_FACTOR))

		ViewMode.REWARD:
			custom_minimum_size = Vector2(220, 308) * SCALE_FACTOR
			size = custom_minimum_size
			name_label.add_theme_font_size_override("font_size", int(14 * SCALE_FACTOR))
			description_label.visible = true
			flavor_label.visible = false 
			transforms_vbox.visible = false
			transforms_area.visible = false
			mouse_filter = Control.MOUSE_FILTER_STOP

		ViewMode.DETAIL:
			custom_minimum_size = Vector2(400, 560) * SCALE_FACTOR
			size = custom_minimum_size
			name_label.add_theme_font_size_override("font_size", int(24 * SCALE_FACTOR))
			transforms_vbox.visible = true
			transforms_area.visible = true
			mouse_filter = Control.MOUSE_FILTER_IGNORE
			# Ajustar dorso para detalle
			if back_layer and is_madness_blocked:
				back_layer.get_node("RuneDeco").add_theme_font_size_override("font_size", int(200 * SCALE_FACTOR))
				back_layer.get_node("Title").add_theme_font_size_override("font_size", int(28 * SCALE_FACTOR))

		ViewMode.GRID:
			custom_minimum_size = Vector2(220, 308) * SCALE_FACTOR * 0.7
			size = custom_minimum_size
			name_label.add_theme_font_size_override("font_size", int(12 * SCALE_FACTOR * 0.7))
			description_label.visible = false
			flavor_label.visible = false
			transforms_vbox.visible = false
			transforms_area.visible = false
			mouse_filter = Control.MOUSE_FILTER_STOP

		ViewMode.BACK:
			# Modo forzado para Lore o mazo (Dorso gigante por defecto)
			custom_minimum_size = Vector2(400, 560) * SCALE_FACTOR
			size = custom_minimum_size
			content_layer.visible = false
			art_texture_node.visible = false
			if back_layer:
				back_layer.visible = true
				back_layer.get_node("RuneDeco").add_theme_font_size_override("font_size", int(200 * SCALE_FACTOR))
				back_layer.get_node("Title").add_theme_font_size_override("font_size", int(28 * SCALE_FACTOR))
			mouse_filter = Control.MOUSE_FILTER_IGNORE

	pivot_offset = size / 2
	if visual_root: visual_root.pivot_offset = size / 2
	if glow_node: glow_node.pivot_offset = size / 2
	
	# Asegurar que los márgenes se actualizan según el modo
	var margin_val = 14 * SCALE_FACTOR
	if view_mode == ViewMode.DETAIL: margin_val = 28 * SCALE_FACTOR
	elif view_mode == ViewMode.GRID: margin_val = 10 * SCALE_FACTOR * 0.7
	
	content_layer.add_theme_constant_override("margin_left", int(margin_val))
	content_layer.add_theme_constant_override("margin_right", int(margin_val))
	content_layer.add_theme_constant_override("margin_bottom", int(margin_val * 0.85))
	content_layer.add_theme_constant_override("margin_top", int(margin_val * 0.7))

	_update_visuals()

func _setup_hover_events() -> void:
	if view_mode == ViewMode.DETAIL: return
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)

var is_dragging: bool = false
var is_targeting_active: bool = false

func shake() -> void:
	var shake_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var original_pos = visual_root.position
	# Sacudida más intensa: mayor amplitud (20px) y más repeticiones rápidas
	for i in range(6):
		var offset = 20 if i % 2 == 0 else -20
		shake_tween.tween_property(visual_root, "position", original_pos + Vector2(offset, 0), 0.04)
	shake_tween.tween_property(visual_root, "position", original_pos, 0.04)

func _gui_input(event: InputEvent) -> void:
	if is_locked: return
	if not card_data: return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		inspection_requested.emit(self)
		get_viewport().set_input_as_handled()
		return

	if view_mode != ViewMode.HAND and not is_madness_blocked: return
	
	if is_madness_blocked:
		if event is InputEventMouseButton and event.pressed:
			if event.button_index == MOUSE_BUTTON_LEFT:
				shake()
				blocked_interaction_requested.emit()
			elif event.button_index == MOUSE_BUTTON_RIGHT:
				inspection_requested.emit(self)
				get_viewport().set_input_as_handled()
		return
	
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				if not is_playable:
					shake()
					return
				
				is_dragging = true
				# Solo iniciamos la flecha si el modo lo requiere
				if card_data.targeting_mode == CardData.TargetingMode.SINGLE_ENEMY or \
				   card_data.targeting_mode == CardData.TargetingMode.SELF:
					targeting_started.emit(self)
			else:
				if is_dragging:
					is_dragging = false
					targeting_ended.emit(self)

func get_targeting_origin() -> Vector2:
	if is_instance_valid(visual_root):
		return visual_root.get_global_rect().get_center()
	return get_global_rect().get_center()

func set_targeting_active(active: bool) -> void:
	is_targeting_active = active
	if not is_node_ready():
		return
	if active:
		is_hovered = true
		z_index = 30
		_tooltip_timer = null
		tooltip_dismissed.emit()
		if view_mode == ViewMode.HAND and get_parent() and get_parent().has_method("update_tree_order"):
			get_parent().update_tree_order()
			get_parent().reorganize_hand(false)
		else:
			_animate_hover()
		_apply_targeting_visuals(true)
	else:
		is_hovered = get_global_rect().has_point(get_global_mouse_position())
		z_index = 10 if is_hovered else 0
		if view_mode == ViewMode.HAND and get_parent() and get_parent().has_method("update_tree_order"):
			get_parent().update_tree_order()
			get_parent().reorganize_hand(false)
		else:
			_animate_hover()
		_apply_targeting_visuals(false)
		
	# --- Estado de Jugabilidad ---
var is_playable: bool = true
var _conviction_discount_active: bool = false
var _conviction_discount_cost: int = 0
	
func set_playable(value: bool) -> void:
	is_playable = value
	if not is_node_ready(): return

	if is_playable:
		# Restaurar visual normal
		visual_root.self_modulate = Color.WHITE
		unplayable_x.visible = false
		cost_label.add_theme_color_override("font_color", Color(0.1, 0.1, 0.1)) # Color oscuro del circulo
		cost_badge.modulate = Color.WHITE
	else:
		# Visual de "Desactivado" (Mucho más oscuro + X central)
		visual_root.self_modulate = Color(0.2, 0.2, 0.2) # Oscurecimiento profundo
		unplayable_x.visible = true
		cost_label.add_theme_color_override("font_color", Color.RED) # Coste en rojo
		cost_badge.modulate = Color(2.0, 0.3, 0.3) # Círculo rojo vibrante

	_apply_conviction_discount_visuals()

func set_conviction_discount(active: bool, discounted_cost: int = 0) -> void:
	_conviction_discount_active = active
	_conviction_discount_cost = max(0, discounted_cost)
	if is_node_ready():
		_apply_conviction_discount_visuals()

static var _currently_hovered_card: CardVisual = null

func _on_mouse_entered() -> void:
	if view_mode == ViewMode.DETAIL: return
	
	is_hovered = true
	
	if _currently_hovered_card and _currently_hovered_card != self:
		_currently_hovered_card._on_mouse_exited()
	_currently_hovered_card = self
	
	if view_mode == ViewMode.GRID:
		_animate_grid_hover(true)
		return

	if view_mode == ViewMode.REWARD:
		z_index = 10
		if glow_node and is_playable:
			var reward_g_tween = create_tween()
			reward_g_tween.tween_property(glow_node, "modulate:a", 1.0, 0.2)
		return

	if is_locked: return

	z_index = 10
	
	# Si estamos en la mano, avisar al HandManager para que reordene los nodos
	# en el árbol (Z-index/draw order) y actualice las posiciones (desplazamiento lateral)
	if view_mode == ViewMode.HAND and get_parent() and get_parent().has_method("update_tree_order"):
		get_parent().update_tree_order()
		get_parent().reorganize_hand(false)
	else:
		_animate_hover()

	# Solo activar brillo de borde si es jugable
	if glow_node and is_playable:
		var g_tween = create_tween()
		g_tween.tween_property(glow_node, "modulate:a", 1.0, 0.2)
	
	# Cancelar cualquier temporizador previo
	_tooltip_timer = null
	
	# Creamos un temporizador para mostrar los tooltips tras un breve retraso (0.9s)
	var current_timer = get_tree().create_timer(0.9)
	_tooltip_timer = current_timer
	
	await current_timer.timeout
	
	# Solo disparamos si el ratón sigue aquí y el temporizador es el actual
	if is_hovered and _tooltip_timer == current_timer:
		_request_tooltips()

func _request_tooltips() -> void:
	if not card_data: return
	
	var visual_width = size.x * 1.2
	if not card_data.flavor_text.is_empty():
		flavor_tooltip_requested.emit(card_data.flavor_text, "CLEA", visual_width)
	
	if not _transforms_provisional.is_empty():
		transforms_tooltip_requested.emit(_transforms_provisional, visual_width)

func _on_mouse_exited() -> void:
	if view_mode == ViewMode.DETAIL: return
	if is_targeting_active:
		_tooltip_timer = null
		tooltip_dismissed.emit()
		return
	
	# Hover "pegajoso": si el cursor sigue sobre el visual levantado
	# (aunque haya salido del rectángulo base), no soltar el hover.
	if view_mode == ViewMode.HAND and not is_dragging:
		var m = get_global_mouse_position()
		var still_over_visual = is_instance_valid(visual_root) and visual_root.get_global_rect().has_point(m)
		if still_over_visual:
			return

	is_hovered = false
	if _currently_hovered_card == self:
		_currently_hovered_card = null
	
	if view_mode == ViewMode.GRID:
		_animate_grid_hover(false)
		return

	if view_mode == ViewMode.REWARD:
		z_index = 0
		if glow_node:
			var reward_g_tween = create_tween()
			reward_g_tween.tween_property(glow_node, "modulate:a", 0.0, 0.2)
		_tooltip_timer = null
		tooltip_dismissed.emit()
		return

	if is_locked: return

	z_index = 0
	
	# Si estamos en la mano, restaurar el orden de árbol original y quitar desplazamientos
	if view_mode == ViewMode.HAND and get_parent() and get_parent().has_method("update_tree_order"):
		get_parent().update_tree_order()
		get_parent().reorganize_hand(false)
	else:
		_animate_hover()
	
	# Desactivar brillo con desvanecimiento
	if glow_node:
		var g_tween = create_tween()
		g_tween.tween_property(glow_node, "modulate:a", 0.0, 0.2)
	
	# Limpiar temporizador y ocultar tooltips inmediatamente
	_tooltip_timer = null
	tooltip_dismissed.emit()

func _animate_grid_hover(hover: bool) -> void:
	var t = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	if hover:
		t.tween_property(self, "rotation_degrees", 2.0, 0.1)
		t.tween_property(self, "rotation_degrees", 0.0, 0.1)
	else:
		t.tween_property(self, "rotation_degrees", 0.0, 0.2)

func animate_to_position(pos: Vector2, rot: float, delay: float = 0.0, duration: float = 0.15) -> void:
	animate_to_position_enhanced(pos, rot, delay, duration)

func animate_to_position_enhanced(
	pos: Vector2,
	rot: float,
	delay: float = 0.0,
	duration: float = 0.15,
	non_hover_scale: Vector2 = Vector2.ONE,
	non_hover_modulate: Color = Color.WHITE
) -> void:
	if not is_node_ready():
		await ready
	target_pos = pos
	target_rot = rot
	
	if _twitch_tween:
		_twitch_tween.kill()
	if _tween: _tween.kill()
	
	_tween = create_tween().set_parallel(true)
	if delay > 0:
		_tween.tween_interval(delay)
	
	# El contenedor padre (self / Control) se mantiene en la posición exacta del mazo,
	# sin desplazarse verticalmente. Esto asegura que el área de detección del ratón jamás se mueva.
	_tween.tween_property(self, "position", target_pos, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "rotation", 0.0 if is_hovered else rot, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "scale", non_hover_scale, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "modulate", non_hover_modulate, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	
	# La elevación visual y el zoom dinámico (1.18x) se aplican a los nodos de renderizado (visual_root y glow_node)
	var hover_offset = Vector2(0, -70.0 * SCALE_FACTOR) if is_hovered else Vector2.ZERO
	var hover_content_scale = Vector2(1.18, 1.18) if is_hovered else Vector2.ONE

	_tween.tween_property(visual_root, "position", hover_offset, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(visual_root, "scale", hover_content_scale, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(glow_node, "position", hover_offset, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(glow_node, "scale", hover_content_scale, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		
	_tween.chain().tween_callback(_unlock_after_motion)

func _unlock_after_motion() -> void:
	is_locked = false
	if view_mode == ViewMode.HAND:
		var mouse_pos = get_global_mouse_position()
		var in_self_rect = get_global_rect().has_point(mouse_pos)
		var in_visual_rect = visual_root.get_global_rect().has_point(mouse_pos) if is_instance_valid(visual_root) else false
		var mouse_over = in_self_rect or in_visual_rect

		# Solo corregimos hovers "colgados": si el ratón ya no está encima,
		# soltar. NUNCA forzar hover (evita cartas pre-zoomeadas tras el reparto).
		if not mouse_over and is_hovered and not is_targeting_active and not is_dragging:
			_on_mouse_exited()

func _animate_hover() -> void:
	if _twitch_tween:
		_twitch_tween.kill()
	if _tween: _tween.kill()
	_tween = create_tween().set_parallel(true)
	
	_tween.tween_property(self, "position", target_pos, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "rotation", 0.0 if is_hovered else target_rot, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "modulate", Color.WHITE, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	
	var hover_offset = Vector2(0, -70.0 * SCALE_FACTOR) if is_hovered else Vector2.ZERO
	var hover_content_scale = Vector2(1.18, 1.18) if is_hovered else Vector2.ONE

	_tween.tween_property(visual_root, "position", hover_offset, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(visual_root, "scale", hover_content_scale, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(glow_node, "position", hover_offset, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(glow_node, "scale", hover_content_scale, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _apply_targeting_visuals(active: bool) -> void:
	if not is_instance_valid(border_panel):
		return

	if active:
		var style: StyleBoxFlat = border_panel.get_theme_stylebox("panel").duplicate()
		style.border_color = Color("#FFD76A")
		style.border_width_left = 4
		style.border_width_top = 4
		style.border_width_right = 4
		style.border_width_bottom = 4
		style.shadow_color = Color("#FFD76A", 0.75)
		style.shadow_size = 18
		border_panel.add_theme_stylebox_override("panel", style)

		if is_instance_valid(glow_node):
			var glow_style: StyleBoxFlat = glow_node.get_theme_stylebox("panel").duplicate()
			glow_style.shadow_color = Color("#FFD76A", 0.9)
			glow_style.shadow_size = 18
			glow_node.add_theme_stylebox_override("panel", glow_style)
			glow_node.modulate.a = 1.0
	else:
		_update_visuals()
		if is_instance_valid(glow_node):
			glow_node.modulate.a = 1.0 if is_hovered else 0.0

func _update_visuals() -> void:
	if not card_data: return
	if not _can_update_visuals(): return

	# Ratio de escalado interno relativo al modo de vista
	var internal_scale = SCALE_FACTOR
	if view_mode == ViewMode.DETAIL:
		internal_scale = SCALE_FACTOR * 1.8 # Ajuste proporcional para la carta grande
	elif view_mode == ViewMode.GRID:
		internal_scale = SCALE_FACTOR * 0.7

	# Colores base
	var c_type = card_data.card_type
	var type_color = TYPE_COLORS.get(c_type, CLEA_GOLD)

	# Header y Textos base (Dorado brillante)
	var corrupted_cost = _get_safe_cost_text(card_data)
	cost_label.text = corrupted_cost

	# La carta SIEMPRE conserva la identidad de su versión base: la
	# transformación se comunica con runas + cambio de efectos, nunca
	# mostrando el nombre de una carta que el jugador no posee.
	var identity: CardData = base_card_data if base_card_data else card_data
	var corrupted_name = _corrupt_text(identity.card_name, current_threshold)
	name_label.text = corrupted_name
	name_label.add_theme_color_override("font_color", CLEA_GOLD)
	
	# Escalar dinámicamente el badge de coste
	cost_badge.custom_minimum_size = Vector2(24, 24) * internal_scale
	cost_label.add_theme_font_size_override("font_size", int(13 * internal_scale))

	# 1. Borde DORADO UNIFORME para todas las cartas (Brillante)
	var style: StyleBoxFlat = border_panel.get_theme_stylebox("panel").duplicate()
	
	if card_data.rarity == CardData.Rarity.LEGENDARY:
		style.border_color = Color("#FFD700") # Oro Sol
		style.border_width_left = int(4 * internal_scale)
		style.border_width_top = int(4 * internal_scale)
		style.border_width_right = int(4 * internal_scale)
		style.border_width_bottom = int(4 * internal_scale)
		style.shadow_color = Color("#FFD700", 0.4)
		style.shadow_size = int(12 * internal_scale)
	else:
		style.border_color = CLEA_GOLD
		style.border_color.a = 0.9
		style.border_width_left = int(2 * internal_scale)
		style.border_width_top = int(2 * internal_scale)
		style.border_width_right = int(2 * internal_scale)
		style.border_width_bottom = int(2 * internal_scale)
		style.shadow_size = 0

	style.corner_radius_top_left = int(12 * internal_scale)
	style.corner_radius_top_right = int(12 * internal_scale)
	style.corner_radius_bottom_right = int(12 * internal_scale)
	style.corner_radius_bottom_left = int(12 * internal_scale)
	border_panel.add_theme_stylebox_override("panel", style)

	# Fondo uniforme
	var bg_style: StyleBoxFlat = visual_root.get_theme_stylebox("panel").duplicate()
	bg_style.corner_radius_top_left = int(12 * internal_scale)
	bg_style.corner_radius_top_right = int(12 * internal_scale)
	bg_style.corner_radius_bottom_right = int(12 * internal_scale)
	bg_style.corner_radius_bottom_left = int(12 * internal_scale)
	visual_root.add_theme_stylebox_override("panel", bg_style)

	# 2. Brillo basado en el personaje (Dorado unificado)
	if glow_node:
		var glow_style: StyleBoxFlat = glow_node.get_theme_stylebox("panel").duplicate()
		if current_threshold >= 3: glow_style.shadow_color = Color(0.8, 0.0, 0.0, 0.8)
		elif current_threshold >= 2: glow_style.shadow_color = Color(0.5, 0.0, 0.5, 0.7)
		else:
			glow_style.shadow_color = CLEA_GOLD
			glow_style.shadow_color.a = 0.8

		glow_style.shadow_size = int(12 * internal_scale)
		glow_style.corner_radius_top_left = int(12 * internal_scale)
		glow_style.corner_radius_top_right = int(12 * internal_scale)
		glow_style.corner_radius_bottom_right = int(12 * internal_scale)
		glow_style.corner_radius_bottom_left = int(12 * internal_scale)
		glow_node.add_theme_stylebox_override("panel", glow_style)
		if not is_hovered: glow_node.modulate.a = 0.0

	# 3. Badge de categoría
	var badge_container = type_label.get_parent()
	var badge_style: StyleBoxFlat = badge_container.get_theme_stylebox("panel").duplicate()
	badge_style.bg_color = type_color
	badge_style.border_width_left = int(1 * internal_scale)
	badge_style.border_width_right = int(1 * internal_scale)
	badge_style.border_width_top = int(1 * internal_scale)
	badge_style.border_width_bottom = int(1 * internal_scale)
	badge_style.border_color = CLEA_GOLD
	badge_style.border_color.a = 0.5
	badge_container.add_theme_stylebox_override("panel", badge_style)
	
	var badge_text: String = TYPE_NAMES.get(c_type, "CARTA")
	if card_data.has_tag("sagrado"): badge_text += " · SAGRADO"
	badge_text += " · CLEA" 
	type_label.text = badge_text
	type_label.add_theme_color_override("font_color", Color.WHITE)
	type_label.add_theme_font_size_override("font_size", int(8 * internal_scale))

	# Arte y Glifo
	if not card_data.video_path.is_empty():
		_setup_video_art(card_data.video_path)
		art_texture_node.visible = false
		video_container.visible = true
		crosshair_deco.visible = false
	elif card_data.art_texture:
		art_texture_node.texture = card_data.art_texture
		art_texture_node.self_modulate = Color.WHITE
		art_texture_node.visible = true
		video_container.visible = false
		crosshair_deco.visible = false 
	else:
		art_texture_node.texture = null
		art_texture_node.self_modulate = ART_COLORS.get(c_type, Color(0.1, 0.1, 0.1))
		art_texture_node.visible = true
		video_container.visible = false
		crosshair_deco.text = "⚔" if c_type == CardData.CardType.ATTACK else "┼"
		crosshair_deco.add_theme_font_size_override("font_size", int(120 * internal_scale))
		crosshair_deco.visible = true

	# Runas de transformación por cordura (sobre la zona de arte)
	_update_transformation_runes(internal_scale)

	# 4. Descripción
	var effective_damage = card_data.damage
	if effective_damage > 0: effective_damage += current_strength
	var effective_block = card_data.block
	if current_sanity > 75: effective_block += card_data.bonus_block_high_sanity
	elif current_sanity < 50: effective_block += card_data.bonus_block_low_sanity

	var display_desc = card_data.description
	var damage_str = str(effective_damage)
	var block_str = str(effective_block)
	
	if current_threshold >= 2:
		damage_str = _corrupt_text(damage_str, current_threshold, true)
		block_str = _corrupt_text(block_str, current_threshold, true)

	if effective_damage != card_data.damage or current_threshold >= 2:
		damage_str = _wrap_metric(damage_str, DAMAGE_COLOR)
	if effective_block != card_data.block or current_threshold >= 2:
		block_str = _wrap_metric(block_str, BLOCK_COLOR)

	if card_data.damage > 0: display_desc = display_desc.replace(str(card_data.damage), damage_str)
	if card_data.block > 0: display_desc = display_desc.replace(str(card_data.block), block_str)
	if card_data.sanity_restore > 0:
		display_desc = _highlight_metric_value(display_desc, card_data.sanity_restore, SANITY_COLOR, current_threshold)
	if card_data.sanity_loss > 0:
		display_desc = _highlight_metric_value(display_desc, card_data.sanity_loss, SANITY_COLOR, current_threshold)
	if card_data.self_damage > 0:
		display_desc = _highlight_metric_value(display_desc, card_data.self_damage, DAMAGE_COLOR, current_threshold)
	if card_data.energy_gain > 0:
		display_desc = _highlight_metric_value(display_desc, card_data.energy_gain, ENERGY_COLOR, current_threshold)
	if card_data.draw_count > 0:
		display_desc = _highlight_metric_value(display_desc, card_data.draw_count, "#C8E76A", current_threshold)

	display_desc = _highlight_metric_keywords(display_desc)

	description_label.text = "[center]" + display_desc + "[/center]"
	description_label.add_theme_color_override("default_color", Color("#E8E8E0")) 

	var desc_size = 13 if view_mode != ViewMode.DETAIL else 11
	var f_size_val = 11 if view_mode != ViewMode.DETAIL else 9
	if view_mode == ViewMode.GRID: desc_size = 8
	
	description_label.add_theme_font_size_override("normal_font_size", int(desc_size * internal_scale))
	
	if view_mode == ViewMode.GRID:
		description_label.visible = false
		flavor_label.visible = not card_data.flavor_text.is_empty()
	else:
		description_label.visible = true
		flavor_label.visible = not card_data.flavor_text.is_empty()
	
	if flavor_label.visible:
		var f_size_str = str(int(f_size_val * internal_scale))
		var corrupted_flavor = _corrupt_text(card_data.flavor_text, current_threshold, true)
		flavor_label.text = "[center][font_size=" + f_size_str + "][color=#D4AF37][i]" + corrupted_flavor + "[/i][/color][/font_size][/center]"

	var rarity_text = RARITY_NAMES.get(identity.rarity, "COMÚN")
	footer_label.text = rarity_text + " · CLEA"
	footer_label.add_theme_font_size_override("font_size", int(7 * internal_scale))
	_apply_conviction_discount_visuals()

# Dibuja runas acumulativas sobre el arte según el nivel de transformación
# de la versión actual (sanity_tier: 1=Murmullos, 2=Rabia, 3=Locura)
func _update_transformation_runes(scale_factor: float) -> void:
	# Limpia las runas de la transformación anterior si existían
	if _rune_label and is_instance_valid(_rune_label):
		_rune_label.queue_free()
	_rune_label = null

	if not card_data or card_data.sanity_tier <= 0:
		return

	# Una runa (ᛟ) por nivel de transformación
	var glyphs := ""
	for i in range(card_data.sanity_tier):
		glyphs += "ᛟ "

	_rune_label = Label.new()
	_rune_label.text = glyphs.strip_edges()

	# Dorado en Murmullos/Rabia; blanco hueso en Locura
	var rune_color := RUNE_COLOR_LOCURA if card_data.sanity_tier >= 3 else RUNE_COLOR_GOLD
	_rune_label.add_theme_color_override("font_color", rune_color)
	_rune_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_rune_label.add_theme_constant_override("outline_size", int(4 * scale_factor))
	_rune_label.add_theme_font_size_override("font_size", int(18 * scale_factor))
	_rune_label.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Hija de visual_root (se dibuja encima de todo). OJO: no usar
	# art_texture_node como padre — ese TextureRect cubre TODA la carta,
	# así que anclar las runas a su borde superior las dejaba ocultas
	# detrás del badge de energía. Anclamos al ancho completo de la carta,
	# alineadas a la derecha; la altura exacta (justo debajo del badge de
	# tipo) se calcula diferido porque depende del layout del frame.
	visual_root.add_child(_rune_label)
	_rune_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_rune_label.offset_left = 0
	_rune_label.offset_right = -int(8 * scale_factor)
	_rune_label.offset_top = int(60 * scale_factor)   # fallback antes del layout real
	_rune_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_place_transformation_runes.call_deferred()


func _place_transformation_runes() -> void:
	# Coloca las runas justo debajo del badge de tipo ("ATAQUE · CLEA"),
	# sea cual sea el tamaño actual de la carta (mano, detalle, mazo).
	if _rune_label == null or not is_instance_valid(_rune_label):
		return
	if not is_inside_tree() or not _can_update_visuals():
		return
	var badge := type_label.get_parent() as Control
	if badge == null or not badge.is_inside_tree():
		return
	# Si el badge cambia de tamaño (fuente escalada, cambio de vista),
	# reposicionamos sin esperar a otro repintado completo.
	if not badge.resized.is_connected(_place_transformation_runes):
		badge.resized.connect(_place_transformation_runes)
	var card_top_y: float = visual_root.get_global_rect().position.y
	var badge_bottom_rel: float = badge.get_global_rect().end.y - card_top_y
	# Ignorar medidas basura: si los contenedores aún no hicieron layout,
	# el fallback del offset_top (fijado al crear la runa) sigue en pie.
	if badge_bottom_rel > 10.0:
		_rune_label.offset_top = int(badge_bottom_rel + 2.0)

func _can_update_visuals() -> bool:
	return is_node_ready() and \
		is_instance_valid(cost_label) and \
		is_instance_valid(name_label) and \
		is_instance_valid(cost_badge) and \
		is_instance_valid(border_panel)

func _get_safe_cost_text(data: CardData) -> String:
	if not is_instance_valid(data):
		push_warning("CardVisual recibió CardData inválido al pintar el coste.")
		return "?"

	if data.energy_cost < 0:
		push_warning("CardData '%s' tiene coste negativo: %d" % [data.resource_path, data.energy_cost])
		return "?"

	return _corrupt_text(str(data.energy_cost), current_threshold)

func _apply_conviction_discount_visuals() -> void:
	if not is_node_ready(): return
	if not is_instance_valid(conviction_discount_label): return

	conviction_discount_label.visible = _conviction_discount_active
	if not _conviction_discount_active:
		if is_instance_valid(cost_label) and is_instance_valid(card_data):
			cost_label.text = _get_safe_cost_text(card_data)
		return

	conviction_discount_label.text = "-1"
	cost_label.text = _corrupt_text(str(_conviction_discount_cost), current_threshold)
	cost_label.add_theme_color_override("font_color", Color("#0C0A08"))
	cost_badge.modulate = Color(1.35, 1.2, 0.65)

func _wrap_metric(text: String, color_hex: String) -> String:
	return "[color=%s]%s[/color]" % [color_hex, text]

func _highlight_metric_value(text: String, value: int, color_hex: String, threshold: int) -> String:
	if value <= 0:
		return text
	var raw_value = str(value)
	var display_value = raw_value
	if threshold >= 2:
		display_value = _corrupt_text(display_value, threshold, true)
	return text.replace(raw_value, _wrap_metric(display_value, color_hex))

func _highlight_metric_keywords(text: String) -> String:
	var result = text
	for keyword in ["daño", "Daño"]:
		result = result.replace(keyword, _wrap_metric(keyword, DAMAGE_COLOR))
	for keyword in ["bloqueo", "Bloqueo"]:
		result = result.replace(keyword, _wrap_metric(keyword, BLOCK_COLOR))
	for keyword in ["cordura", "Cordura"]:
		result = result.replace(keyword, _wrap_metric(keyword, SANITY_COLOR))
	for keyword in ["energía", "Energía", "energia", "Energia"]:
		result = result.replace(keyword, _wrap_metric(keyword, ENERGY_COLOR))
	return result

func _corrupt_text(text: String, threshold: int, allow_bbcode: bool = false) -> String:
	if threshold < 2: return text
	
	var runes = ["ᚠ", "ᚢ", "ᚦ", "ᚨ", "ᚱ", "ᚲ", "ᚷ", "ᚹ", "ᚺ", "ᚾ", "ᛁ", "ᛃ", "ᛇ", "ᛈ", "ᛉ", "ᛊ", "ᛏ", "ᛒ", "ᛖ", "ᛗ", "ᛚ", "ᛜ", "ᛞ", "ᛟ"]
	var kanjis = ["死", "狂", "闇", "王", "夢", "兆", "無", "虚"]
	var result = ""
	
	var chance = 0.25 if threshold == 2 else 0.85
	var is_locura = threshold == 3
	
	for i in range(text.length()):
		var char = text[i]
		if char == " ":
			result += " "
			continue
			
		if randf() < chance:
			var replacement = ""
			if randf() < 0.1: # 10% de probabilidad de Kanji místico
				replacement = kanjis.pick_random()
			else:
				replacement = runes.pick_random()
			
			if is_locura and allow_bbcode:
				result += "[color=#FFD700]%s[/color]" % replacement
			else:
				result += replacement
		else:
			result += char
	
	return result

func _setup_video_art(path: String) -> void:
	if video_player.stream and video_player.stream.resource_path == path:
		if not video_player.is_playing():
			video_player.play()
		return
		
	var stream = load(path)
	if stream:
		video_player.stream = stream
		
		# Lógica de escalado para video horizontal en marco vertical (Zoom Center)
		var video_native_size = Vector2(1920, 1080) 
		var container_size = size 
		var scale_factor = container_size.y / video_native_size.y
		
		video_player.size = video_native_size * scale_factor
		video_player.position.x = (container_size.x - video_player.size.x) / 2
		video_player.position.y = 0
		
		# Iniciar muteado a menos que sea modo detalle
		video_player.volume_db = 0 if view_mode == ViewMode.DETAIL else -80
		video_player.play()


func stop_video() -> void:
	if video_player:
		video_player.stop()
		video_player.stream = null
		video_player.volume_db = -80

func _on_tooltip_dismissed() -> void:
	tooltip_dismissed.emit()
