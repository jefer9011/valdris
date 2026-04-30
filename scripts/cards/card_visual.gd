class_name CardVisual
extends Panel

# --- Señales para el sistema de tooltips ---
signal flavor_tooltip_requested(text: String, source_ref: String, card_width: float)
signal transforms_tooltip_requested(transforms: Array, card_width: float)
signal tooltip_dismissed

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
	CardData.CardType.ATTACK: CLEA_GOLD,           # Cambiado de rojo a Dorado Clea
	CardData.CardType.SKILL:  Color("#4080E0"),     # Azul
	CardData.CardType.POWER:  Color("#A040E0"),     # Púrpura
	CardData.CardType.SANITY: Color("#3C3489"),     # Azul profundo (según biblia)
}

# --- Referencias a nodos (actualizadas para contenedores) ---
@onready var content_layer: MarginContainer = $ContentLayer
@onready var name_label: Label           = $ContentLayer/MainVBox/HeaderHBox/NameLabel
@onready var cost_badge: Container       = $ContentLayer/MainVBox/HeaderHBox/CostBadge
@onready var cost_label: Label           = $ContentLayer/MainVBox/HeaderHBox/CostBadge/CostLabel
@onready var type_label: Label           = $ContentLayer/MainVBox/TypeBadge/TypeLabel
@onready var art_texture_node: TextureRect = $BackgroundLayer/ArtTexture
@onready var crosshair_deco: Label       = $BackgroundLayer/CrosshairDeco
@onready var description_label: Label    = $ContentLayer/MainVBox/MechanicsVBox/DescriptionLabel
@onready var flavor_label: RichTextLabel = $ContentLayer/MainVBox/MechanicsVBox/FlavorLabel
@onready var footer_label: Label         = $ContentLayer/MainVBox/MechanicsVBox/FooterLabel
@onready var transforms_vbox: Container  = $ContentLayer/MainVBox/MechanicsVBox/TransformsVBox
@onready var transforms_area: Control    = $TransformsArea
@onready var border_panel: Panel         = $Border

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
	if card_data:
		_update_visuals()
	_apply_view_mode()
	_setup_tooltip_hover()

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
	# Forzar actualización de flavor text con el nuevo tamaño
	_update_visuals()

func _setup_tooltip_hover() -> void:
	# Conectar señales de mouse para el flavor text
	flavor_label.mouse_entered.connect(_on_flavor_mouse_entered)
	flavor_label.mouse_exited.connect(_on_tooltip_dismissed)
	
	# Conectar señales para el área de transforms (runas/divisor)
	if transforms_area:
		transforms_area.mouse_entered.connect(_on_transforms_mouse_entered)
		transforms_area.mouse_exited.connect(_on_tooltip_dismissed)

func _on_flavor_mouse_entered() -> void:
	if card_data and not card_data.flavor_text.is_empty():
		flavor_tooltip_requested.emit(card_data.flavor_text, "CLEA", size.x)

func _on_transforms_mouse_entered() -> void:
	transforms_tooltip_requested.emit(_transforms_provisional, size.x)

func _on_tooltip_dismissed() -> void:
	tooltip_dismissed.emit()

func _update_visuals() -> void:
	if not card_data: return

	# Header
	cost_label.text = str(card_data.energy_cost)
	name_label.text = card_data.card_name

	# Variable local para legibilidad
	var c_type = card_data.card_type

	# Borde dinámico según tipo (aplicado al nodo Border que está encima de todo)
	var style: StyleBoxFlat = border_panel.get_theme_stylebox("panel").duplicate()
	style.border_color = BORDER_COLORS.get(c_type, CLEA_GOLD)
	border_panel.add_theme_stylebox_override("panel", style)

	# Badge de categoría: nombre del tipo + tags activos (sagrado, etc.) + personaje
	var badge_text: String = TYPE_NAMES.get(c_type, "CARTA")
	if card_data.has_tag("sagrado"):
		badge_text += " · SAGRADO"
	badge_text += " · CLEA" # Personaje fijo por ahora
	type_label.text = badge_text

	# Arte: Usamos la textura si existe, si no, color placeholder
	if card_data.art_texture:
		art_texture_node.texture = card_data.art_texture
		art_texture_node.self_modulate = Color.WHITE
		crosshair_deco.visible = false # Ocultar decoración si hay arte real
	else:
		art_texture_node.texture = null
		# Usamos self_modulate para simular el color placeholder si no hay textura
		# Pero mejor usamos un color sólido en el fondo si es necesario
		# Por ahora, un fallback visual simple:
		art_texture_node.self_modulate = ART_COLORS.get(c_type, Color(0.1, 0.1, 0.1))
		crosshair_deco.visible = true

	# Efecto mecánico
	description_label.text = card_data.description

	# Flavor text - Aumentamos tamaño base y suavizamos color
	if card_data.flavor_text.is_empty():
		flavor_label.visible = false
	else:
		flavor_label.visible = true
		var f_size = "10" if view_mode == ViewMode.HAND else "14"
		flavor_label.text = "[center][font_size=" + f_size + "][color=#B09060][i]" + card_data.flavor_text + "[/i][/color][/font_size][/center]"

	footer_label.text = "COMÚN · CLEA · MAZO INICIAL"
