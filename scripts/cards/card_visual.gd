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
const CLEA_GOLD := Color(0.784, 0.659, 0.294, 1)  # #C8A84B
const CLEA_BG   := Color(0.102, 0.078, 0.031, 1)  # #1A1408

# Placeholder de arte: tono oscuro teñido según tipo
const ART_COLORS: Dictionary = {
	CardData.CardType.ATTACK: Color(0.18, 0.06, 0.04, 1),
	CardData.CardType.SKILL:  Color(0.05, 0.10, 0.22, 1),
	CardData.CardType.POWER:  Color(0.12, 0.05, 0.20, 1),
	CardData.CardType.SANITY: Color(0.04, 0.14, 0.09, 1),
}

const TYPE_NAMES: Dictionary = {
	CardData.CardType.ATTACK: "ATAQUE",
	CardData.CardType.SKILL:  "HABILIDAD",
	CardData.CardType.POWER:  "PODER",
	CardData.CardType.SANITY: "CORDURA",
}

# Colores de borde dinámicos según tipo
const BORDER_COLORS: Dictionary = {
	CardData.CardType.ATTACK: CLEA_GOLD,
	CardData.CardType.SKILL:  Color("#4080E0"),     # Azul
	CardData.CardType.POWER:  Color("#A040E0"),     # Púrpura
	CardData.CardType.SANITY: Color("#3C3489"),     # Azul profundo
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

func _gui_input(event: InputEvent) -> void:
	if view_mode != ViewMode.HAND: return
	if not card_data: return
	
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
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

func _on_mouse_entered() -> void:
	if view_mode == ViewMode.DETAIL: return
	is_hovered = true
	z_index = 10
	_animate_hover()
	
	# Activar brillo de borde
	if glow_node:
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

	# Header
	cost_label.text = str(card_data.energy_cost)
	name_label.text = card_data.card_name

	# Variable local para legibilidad
	var c_type = card_data.card_type

	# Borde dinámico según tipo
	var style: StyleBoxFlat = border_panel.get_theme_stylebox("panel").duplicate()
	var border_color = BORDER_COLORS.get(c_type, CLEA_GOLD)
	style.border_color = border_color
	border_panel.add_theme_stylebox_override("panel", style)

	# Actualizar color del brillo (shadow glow)
	if glow_node:
		var glow_style: StyleBoxFlat = glow_node.get_theme_stylebox("panel").duplicate()
		glow_style.shadow_color = border_color
		glow_style.shadow_color.a = 0.8 # Más opaco para resaltar el borde concentrado
		glow_node.add_theme_stylebox_override("panel", glow_style)
		glow_node.modulate.a = 0.0 # Empezar invisible

	# Badge de categoría
	var badge_text: String = TYPE_NAMES.get(c_type, "CARTA")
	if card_data.has_tag("sagrado"):
		badge_text += " · SAGRADO"
	badge_text += " · CLEA" 
	type_label.text = badge_text

	# Arte
	if card_data.art_texture:
		art_texture_node.texture = card_data.art_texture
		art_texture_node.self_modulate = Color.WHITE
		crosshair_deco.visible = false 
	else:
		art_texture_node.texture = null
		art_texture_node.self_modulate = ART_COLORS.get(c_type, Color(0.1, 0.1, 0.1))
		crosshair_deco.visible = true

	# Efecto mecánico
	description_label.text = card_data.description

	# Flavor text
	if card_data.flavor_text.is_empty():
		flavor_label.visible = false
	else:
		flavor_label.visible = true
		var f_size = "10" if view_mode == ViewMode.HAND else "14"
		flavor_label.text = "[center][font_size=" + f_size + "][color=#B09060][i]" + card_data.flavor_text + "[/i][/color][/font_size][/center]"

	footer_label.text = "COMÚN · CLEA · MAZO INICIAL"

func _on_tooltip_dismissed() -> void:
	tooltip_dismissed.emit()
