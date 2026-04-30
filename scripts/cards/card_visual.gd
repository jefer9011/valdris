class_name CardVisual
extends Panel

# --- Señales para el sistema de tooltips e interacción ---
signal flavor_tooltip_requested(text: String, source_ref: String, card_width: float)
signal transforms_tooltip_requested(transforms: Array, card_width: float)
signal tooltip_dismissed
signal inspection_requested(card_node: CardVisual)
signal targeting_started(card_node: CardVisual)
signal targeting_ended(card_node: CardVisual)

# En card_data.gd
enum CardType { ATTACK, SKILL, POWER, SANITY }
enum ViewMode { HAND, DETAIL }

# --- Paleta de Clea ---
const CLEA_GOLD := Color(0.92, 0.76, 0.35, 1)    # #EBC259 - Oro más brillante y vibrante
const CLEA_BG   := Color(0.047, 0.039, 0.031, 1) # #0C0A08 - Casi negro

# Radios de esquina uniformes (limpios y consistentes)
const CARD_RADIUS := 12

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

# Placeholder de arte
const ART_COLORS: Dictionary = {
	CardData.CardType.ATTACK: Color(0.15, 0.08, 0.07, 1),
	CardData.CardType.SKILL:  Color(0.07, 0.08, 0.15, 1),
	CardData.CardType.POWER:  Color(0.1, 0.07, 0.15, 1),
	CardData.CardType.SANITY: Color(0.07, 0.15, 0.1, 1),
}

# --- Animación y Estado ---
var target_pos: Vector2 = Vector2.ZERO
var target_rot: float = 0.0
var is_hovered: bool = false
var _tween: Tween
var _tooltip_timer: SceneTreeTimer

# --- Referencias a nodos ---
@onready var visual_root: Control        = $VisualRoot
@onready var glow_node: Panel            = $Glow
@onready var content_layer: MarginContainer = $VisualRoot/ContentLayer
@onready var name_label: Label           = $VisualRoot/ContentLayer/MainVBox/HeaderHBox/NameLabel
@onready var cost_badge: Container       = $VisualRoot/ContentLayer/MainVBox/HeaderHBox/CostBadge
@onready var cost_label: Label           = $VisualRoot/ContentLayer/MainVBox/HeaderHBox/CostBadge/CostLabel
@onready var type_label: Label           = $VisualRoot/ContentLayer/MainVBox/TypeBadge/TypeLabel
@onready var art_texture_node: TextureRect = $VisualRoot/BackgroundLayer/ArtTexture
@onready var crosshair_deco: Label       = $VisualRoot/BackgroundLayer/CrosshairDeco
@onready var description_label: Label    = $VisualRoot/ContentLayer/MainVBox/MechanicsVBox/DescriptionLabel
@onready var flavor_label: RichTextLabel = $VisualRoot/ContentLayer/MainVBox/MechanicsVBox/FlavorLabel
@onready var footer_label: Label         = $VisualRoot/ContentLayer/MainVBox/MechanicsVBox/FooterLabel
@onready var transforms_vbox: Container  = $VisualRoot/ContentLayer/MainVBox/MechanicsVBox/TransformsVBox
@onready var transforms_area: Control    = $VisualRoot/TransformsArea
@onready var border_panel: Panel         = $VisualRoot/Border
@onready var unplayable_x: Label         = $VisualRoot/UnplayableX

# Array provisional para las entradas de transforms hardcodeadas
var _transforms_provisional: Array = [
	{"name": "Golpe Crítico", "desc": "Inflige 2x de daño si el enemigo tiene Vulnerable."},
	{"name": "Santidad", "desc": "Al jugar una carta sagrada, recuperas 2 de Cordura."}
]

@export var view_mode: ViewMode = ViewMode.HAND:
	set(value):
		view_mode = value
		if is_node_ready():
			_apply_view_mode()

# @export permite asignar el recurso desde el editor o desde otra escena (.tscn)
@export var card_data: CardData:
	set(value):
		card_data = value
		if is_node_ready():
			_update_visuals()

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

func _apply_view_mode() -> void:
	match view_mode:
		ViewMode.HAND:
			custom_minimum_size = Vector2(220, 308)
			size = Vector2(220, 308)
			content_layer.add_theme_constant_override("margin_left", 14)
			content_layer.add_theme_constant_override("margin_right", 14)
			content_layer.add_theme_constant_override("margin_bottom", 12)
			name_label.add_theme_font_size_override("font_size", 14)
			description_label.add_theme_font_size_override("font_size", 11)
			transforms_vbox.visible = false
			transforms_area.visible = true 
			mouse_filter = Control.MOUSE_FILTER_STOP
		ViewMode.DETAIL:
			custom_minimum_size = Vector2(400, 560)
			size = Vector2(400, 560)
			content_layer.add_theme_constant_override("margin_left", 28)
			content_layer.add_theme_constant_override("margin_right", 28)
			content_layer.add_theme_constant_override("margin_bottom", 20)
			name_label.add_theme_font_size_override("font_size", 24)
			description_label.add_theme_font_size_override("font_size", 18)
			transforms_vbox.visible = true
			transforms_area.visible = true
			mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	pivot_offset = size / 2
	if visual_root:
		visual_root.pivot_offset = size / 2
	if glow_node:
		glow_node.pivot_offset = size / 2
	_update_visuals()

func _setup_hover_events() -> void:
	if view_mode != ViewMode.HAND: return
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)

var is_dragging: bool = false

func shake() -> void:
	var shake_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var original_pos = visual_root.position
	# Sacudida más intensa: mayor amplitud (20px) y más repeticiones rápidas
	for i in range(6):
		var offset = 20 if i % 2 == 0 else -20
		shake_tween.tween_property(visual_root, "position", original_pos + Vector2(offset, 0), 0.04)
	shake_tween.tween_property(visual_root, "position", original_pos, 0.04)

func _gui_input(event: InputEvent) -> void:
	if view_mode != ViewMode.HAND: return
	if not card_data: return
	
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
		
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			inspection_requested.emit(self)
			get_viewport().set_input_as_handled()

# --- Estado de Jugabilidad ---
var is_playable: bool = true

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

func _on_mouse_entered() -> void:
	if view_mode == ViewMode.DETAIL: return
	is_hovered = true
	z_index = 10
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
	is_hovered = false
	z_index = 0
	_animate_hover()
	
	# Desactivar brillo con desvanecimiento
	if glow_node:
		var g_tween = create_tween()
		g_tween.tween_property(glow_node, "modulate:a", 0.0, 0.2)
	
	# Limpiar temporizador y ocultar tooltips inmediatamente
	_tooltip_timer = null
	tooltip_dismissed.emit()

func animate_to_position(pos: Vector2, rot: float, delay: float = 0.0) -> void:
	target_pos = pos
	target_rot = rot
	
	if _tween: _tween.kill()
	_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUINT)
	if delay > 0:
		_tween.tween_interval(delay)
	
	# El nodo raíz (self) siempre se mueve a la posición y rotación base del mazo
	_tween.parallel().tween_property(self, "position", target_pos, 0.4)
	_tween.parallel().tween_property(self, "rotation", target_rot, 0.4)
	_tween.parallel().tween_property(self, "scale", Vector2.ONE, 0.2)
	
	# Si NO está en hover, el VisualRoot y el brillo deben estar reseteados
	if not is_hovered:
		_tween.parallel().tween_property(visual_root, "position", Vector2.ZERO, 0.4)
		_tween.parallel().tween_property(visual_root, "rotation", 0.0, 0.4)
		_tween.parallel().tween_property(visual_root, "scale", Vector2.ONE, 0.4)
		_tween.parallel().tween_property(glow_node, "position", Vector2.ZERO, 0.4)
		_tween.parallel().tween_property(glow_node, "rotation", 0.0, 0.4)
		_tween.parallel().tween_property(glow_node, "scale", Vector2.ONE, 0.4)
	else:
		# Si está en hover, mantenemos el estado de hover del VisualRoot relativo a la nueva base
		var hover_y = -100
		_tween.parallel().tween_property(visual_root, "position", Vector2(0, hover_y), 0.4)
		_tween.parallel().tween_property(visual_root, "rotation", -target_rot, 0.4)
		_tween.parallel().tween_property(visual_root, "scale", Vector2(1.2, 1.2), 0.4)
		_tween.parallel().tween_property(glow_node, "position", Vector2(0, hover_y), 0.4)
		_tween.parallel().tween_property(glow_node, "rotation", -target_rot, 0.4)
		_tween.parallel().tween_property(glow_node, "scale", Vector2(1.2, 1.2), 0.4)

func _animate_hover() -> void:
	if _tween: _tween.kill()
	_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUINT)
	
	if is_hovered:
		var hover_y = -100
		_tween.parallel().tween_property(visual_root, "position", Vector2(0, hover_y), 0.15)
		_tween.parallel().tween_property(visual_root, "rotation", -target_rot, 0.15)
		_tween.parallel().tween_property(visual_root, "scale", Vector2(1.2, 1.2), 0.15)
		# Sincronizar brillo
		_tween.parallel().tween_property(glow_node, "position", Vector2(0, hover_y), 0.15)
		_tween.parallel().tween_property(glow_node, "rotation", -target_rot, 0.15)
		_tween.parallel().tween_property(glow_node, "scale", Vector2(1.2, 1.2), 0.15)
	else:
		_tween.parallel().tween_property(visual_root, "position", Vector2.ZERO, 0.2)
		_tween.parallel().tween_property(visual_root, "rotation", 0.0, 0.2)
		_tween.parallel().tween_property(visual_root, "scale", Vector2.ONE, 0.2)
		# Sincronizar brillo
		_tween.parallel().tween_property(glow_node, "position", Vector2.ZERO, 0.2)
		_tween.parallel().tween_property(glow_node, "rotation", 0.0, 0.2)
		_tween.parallel().tween_property(glow_node, "scale", Vector2.ONE, 0.2)

func _update_visuals() -> void:
	if not card_data: return

	# Colores base
	var c_type = card_data.card_type
	var type_color = TYPE_COLORS.get(c_type, CLEA_GOLD)

	# Header y Textos base (Dorado brillante)
	cost_label.text = str(card_data.energy_cost)
	name_label.text = card_data.card_name
	name_label.add_theme_color_override("font_color", CLEA_GOLD)

	# 1. Borde DORADO UNIFORME para todas las cartas (Brillante)
	var style: StyleBoxFlat = border_panel.get_theme_stylebox("panel").duplicate()
	style.border_color = CLEA_GOLD
	style.border_color.a = 0.9
	style.corner_radius_top_left = CARD_RADIUS
	style.corner_radius_top_right = CARD_RADIUS
	style.corner_radius_bottom_right = CARD_RADIUS
	style.corner_radius_bottom_left = CARD_RADIUS
	border_panel.add_theme_stylebox_override("panel", style)

	# Fondo uniforme
	var bg_style: StyleBoxFlat = visual_root.get_theme_stylebox("panel").duplicate()
	bg_style.corner_radius_top_left = CARD_RADIUS
	bg_style.corner_radius_top_right = CARD_RADIUS
	bg_style.corner_radius_bottom_right = CARD_RADIUS
	bg_style.corner_radius_bottom_left = CARD_RADIUS
	visual_root.add_theme_stylebox_override("panel", bg_style)

	# 2. Brillo basado en el personaje (Dorado unificado)
	if glow_node:
		var glow_style: StyleBoxFlat = glow_node.get_theme_stylebox("panel").duplicate()
		glow_style.shadow_color = CLEA_GOLD
		glow_style.shadow_color.a = 0.8 # Brillo más intenso
		glow_style.corner_radius_top_left = CARD_RADIUS
		glow_style.corner_radius_top_right = CARD_RADIUS
		glow_style.corner_radius_bottom_right = CARD_RADIUS
		glow_style.corner_radius_bottom_left = CARD_RADIUS
		glow_node.add_theme_stylebox_override("panel", glow_style)
		glow_node.modulate.a = 0.0

	# 3. Badge de categoría: Color según tipo con borde dorado sutil
	var badge_style: StyleBoxFlat = type_label.get_parent().get_theme_stylebox("panel").duplicate()
	badge_style.bg_color = type_color
	badge_style.border_width_left = 1
	badge_style.border_width_right = 1
	badge_style.border_width_top = 1
	badge_style.border_width_bottom = 1
	badge_style.border_color = CLEA_GOLD
	badge_style.border_color.a = 0.5
	type_label.get_parent().add_theme_stylebox_override("panel", badge_style)
	
	var badge_text: String = TYPE_NAMES.get(c_type, "CARTA")
	if card_data.has_tag("sagrado"):
		badge_text += " · SAGRADO"
	badge_text += " · CLEA" 
	type_label.text = badge_text
	type_label.add_theme_color_override("font_color", Color.WHITE)

	# Arte y Glifo
	if card_data.art_texture:
		art_texture_node.texture = card_data.art_texture
		art_texture_node.self_modulate = Color.WHITE
		crosshair_deco.visible = false 
	else:
		art_texture_node.texture = null
		art_texture_node.self_modulate = ART_COLORS.get(c_type, Color(0.1, 0.1, 0.1))
		crosshair_deco.text = "⚔" if c_type == CardData.CardType.ATTACK else "┼"
		crosshair_deco.visible = true

	# 4. Descripción: ALTA LEGIBILIDAD (Blanco crema/hueso)
	description_label.text = card_data.description
	description_label.add_theme_color_override("font_color", Color("#E8E8E0")) # Mucho más brillante
	description_label.add_theme_font_size_override("font_size", 11 if view_mode == ViewMode.HAND else 18)

	# Flavor text
	if card_data.flavor_text.is_empty():
		flavor_label.visible = false
	else:
		flavor_label.visible = true
		var f_size = "10" if view_mode == ViewMode.HAND else "14"
		flavor_label.text = "[center][font_size=" + f_size + "][color=#D4AF37][i]" + card_data.flavor_text + "[/i][/color][/font_size][/center]"

	footer_label.text = "COMÚN · CLEA · MAZO INICIAL"
	footer_label.add_theme_color_override("font_color", CLEA_GOLD.lerp(Color.BLACK, 0.3))

func _on_tooltip_dismissed() -> void:
	tooltip_dismissed.emit()
