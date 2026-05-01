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
enum ViewMode { HAND, DETAIL, GRID, BACK }

# --- Paleta de Clea ---
const CLEA_GOLD := Color(0.92, 0.76, 0.35, 1)    # #EBC259 - Oro más brillante y vibrante
const CLEA_BG   := Color(0.047, 0.039, 0.031, 1) # #0C0A08 - Casi negro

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

# --- Animación y Estado ---
var target_pos: Vector2 = Vector2.ZERO
var target_rot: float = 0.0
var current_strength: int = 0
var current_sanity: int = 100
var is_hovered: bool = false
var is_leaving: bool = false # Flag para ignorar esta carta en la reorganización de la mano
var is_locked: bool = true   # Bloquea interacciones durante animaciones críticas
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
	content_layer.visible = true
	if back_layer: back_layer.visible = false

	# Controlar audio del video según el modo
	if video_player.is_playing():
		video_player.volume_db = 0 if view_mode == ViewMode.DETAIL else -80

	match view_mode:

		ViewMode.HAND:
			custom_minimum_size = Vector2(220, 308) * SCALE_FACTOR
			size = custom_minimum_size
			content_layer.add_theme_constant_override("margin_left", 14 * SCALE_FACTOR)
			content_layer.add_theme_constant_override("margin_right", 14 * SCALE_FACTOR)
			content_layer.add_theme_constant_override("margin_bottom", 12 * SCALE_FACTOR)
			name_label.add_theme_font_size_override("font_size", 14 * SCALE_FACTOR)
			transforms_vbox.visible = false
			transforms_area.visible = true 
			mouse_filter = Control.MOUSE_FILTER_STOP
		ViewMode.DETAIL:
			custom_minimum_size = Vector2(400, 560) * SCALE_FACTOR
			size = custom_minimum_size
			content_layer.add_theme_constant_override("margin_left", 28 * SCALE_FACTOR)
			content_layer.add_theme_constant_override("margin_right", 28 * SCALE_FACTOR)
			content_layer.add_theme_constant_override("margin_bottom", 20 * SCALE_FACTOR)
			name_label.add_theme_font_size_override("font_size", 24 * SCALE_FACTOR)
			transforms_vbox.visible = true
			transforms_area.visible = true
			mouse_filter = Control.MOUSE_FILTER_IGNORE
		ViewMode.GRID:
			custom_minimum_size = Vector2(220, 308) * SCALE_FACTOR * 0.7
			size = custom_minimum_size
			content_layer.add_theme_constant_override("margin_left", 10 * SCALE_FACTOR * 0.7)
			content_layer.add_theme_constant_override("margin_right", 10 * SCALE_FACTOR * 0.7)
			content_layer.add_theme_constant_override("margin_bottom", 8 * SCALE_FACTOR * 0.7)
			name_label.add_theme_font_size_override("font_size", 12 * SCALE_FACTOR * 0.7)
			description_label.visible = false
			flavor_label.visible = false
			transforms_vbox.visible = false
			transforms_area.visible = false
			mouse_filter = Control.MOUSE_FILTER_STOP
		ViewMode.BACK:
			custom_minimum_size = Vector2(400, 560) * SCALE_FACTOR
			size = custom_minimum_size
			content_layer.visible = false
			art_texture_node.visible = false
			if back_layer: back_layer.visible = true
			mouse_filter = Control.MOUSE_FILTER_IGNORE

	pivot_offset = size / 2

	if visual_root:
		visual_root.pivot_offset = size / 2
	if glow_node:
		glow_node.pivot_offset = size / 2
	_update_visuals()

func _setup_hover_events() -> void:
	if view_mode == ViewMode.DETAIL: return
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
	if is_locked or view_mode != ViewMode.HAND: return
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
	if is_locked or view_mode == ViewMode.DETAIL: return
	if view_mode == ViewMode.GRID: return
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
	if is_locked or view_mode == ViewMode.DETAIL: return
	if view_mode == ViewMode.GRID: return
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
	_tween.parallel().tween_property(self, "scale", Vector2.ONE, 0.4)
	_tween.parallel().tween_property(self, "modulate:a", 1.0, 0.2)
	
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
		var hover_y = (-100 * SCALE_FACTOR) + 30
		_tween.parallel().tween_property(visual_root, "position", Vector2(0, hover_y), 0.4)
		_tween.parallel().tween_property(visual_root, "rotation", -target_rot, 0.4)
		_tween.parallel().tween_property(visual_root, "scale", Vector2(1.1, 1.1), 0.4)
		_tween.parallel().tween_property(glow_node, "position", Vector2(0, hover_y), 0.4)
		_tween.parallel().tween_property(glow_node, "rotation", -target_rot, 0.4)
		_tween.parallel().tween_property(glow_node, "scale", Vector2(1.1, 1.1), 0.4)
	
	_tween.tween_callback(func(): is_locked = false)

func _animate_hover() -> void:
	if _tween: _tween.kill()
	_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUINT)
	
	if is_hovered:
		var hover_y = (-100 * SCALE_FACTOR) + 30
		_tween.parallel().tween_property(visual_root, "position", Vector2(0, hover_y), 0.15)
		_tween.parallel().tween_property(visual_root, "rotation", -target_rot, 0.15)
		_tween.parallel().tween_property(visual_root, "scale", Vector2(1.1, 1.1), 0.15)
		# Sincronizar brillo
		_tween.parallel().tween_property(glow_node, "position", Vector2(0, hover_y), 0.15)
		_tween.parallel().tween_property(glow_node, "rotation", -target_rot, 0.15)
		_tween.parallel().tween_property(glow_node, "scale", Vector2(1.1, 1.1), 0.15)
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
	
	# Escalar dinámicamente el badge de coste
	cost_badge.custom_minimum_size = Vector2(24, 24) * SCALE_FACTOR
	cost_label.add_theme_font_size_override("font_size", 13 * SCALE_FACTOR)

	# 1. Borde DORADO UNIFORME para todas las cartas (Brillante)
	var style: StyleBoxFlat = border_panel.get_theme_stylebox("panel").duplicate()
	
	if card_data.rarity == CardData.Rarity.LEGENDARY:
		style.border_color = Color("#FFD700") # Oro Sol
		style.border_width_left = 4 * SCALE_FACTOR
		style.border_width_top = 4 * SCALE_FACTOR
		style.border_width_right = 4 * SCALE_FACTOR
		style.border_width_bottom = 4 * SCALE_FACTOR
		# Añadir un brillo extra al marco vía sombra interna/externa si el estilo lo permite
		style.shadow_color = Color("#FFD700", 0.4)
		style.shadow_size = 12 * SCALE_FACTOR
	else:
		style.border_color = CLEA_GOLD
		style.border_color.a = 0.9
		style.border_width_left = 2 * SCALE_FACTOR
		style.border_width_top = 2 * SCALE_FACTOR
		style.border_width_right = 2 * SCALE_FACTOR
		style.border_width_bottom = 2 * SCALE_FACTOR
		style.shadow_size = 0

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
		glow_style.shadow_size = 12 * SCALE_FACTOR
		glow_style.corner_radius_top_left = CARD_RADIUS
		glow_style.corner_radius_top_right = CARD_RADIUS
		glow_style.corner_radius_bottom_right = CARD_RADIUS
		glow_style.corner_radius_bottom_left = CARD_RADIUS
		glow_node.add_theme_stylebox_override("panel", glow_style)
		glow_node.modulate.a = 0.0

	# 3. Badge de categoría: Color según tipo con borde dorado sutil
	var badge_container = type_label.get_parent()
	var badge_style: StyleBoxFlat = badge_container.get_theme_stylebox("panel").duplicate()
	badge_style.bg_color = type_color
	badge_style.border_width_left = 1 * SCALE_FACTOR
	badge_style.border_width_right = 1 * SCALE_FACTOR
	badge_style.border_width_top = 1 * SCALE_FACTOR
	badge_style.border_width_bottom = 1 * SCALE_FACTOR
	badge_style.border_color = CLEA_GOLD
	badge_style.border_color.a = 0.5
	badge_container.add_theme_stylebox_override("panel", badge_style)
	
	var badge_text: String = TYPE_NAMES.get(c_type, "CARTA")
	if card_data.has_tag("sagrado"):
		badge_text += " · SAGRADO"
	badge_text += " · CLEA" 
	type_label.text = badge_text
	type_label.add_theme_color_override("font_color", Color.WHITE)
	type_label.add_theme_font_size_override("font_size", 8 * SCALE_FACTOR)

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
		crosshair_deco.add_theme_font_size_override("font_size", 120 * SCALE_FACTOR)
		crosshair_deco.visible = true

	# 4. Descripción: ALTA LEGIBILIDAD (Blanco crema/hueso)
	var effective_damage = card_data.damage
	if effective_damage > 0:
		effective_damage += current_strength

	var effective_block = card_data.block
	if current_sanity > 75:
		effective_block += card_data.bonus_block_high_sanity
	elif current_sanity < 50:
		effective_block += card_data.bonus_block_low_sanity

	var display_desc = card_data.description

	# Aplicar resaltado si los valores han cambiado
	var damage_str = str(effective_damage)
	if effective_damage != card_data.damage:
		damage_str = "[b][color=#FF6666]" + damage_str + "[/color][/b]"

	var block_str = str(effective_block)
	if effective_block != card_data.block:
		block_str = "[b][color=#66AAFF]" + block_str + "[/color][/b]"

	if card_data.damage > 0:
		display_desc = display_desc.replace(str(card_data.damage), damage_str)
	if card_data.block > 0:
		display_desc = display_desc.replace(str(card_data.block), block_str)

	description_label.text = "[center]" + display_desc + "[/center]"
	description_label.add_theme_color_override("default_color", Color("#E8E8E0")) 

	# Ajustar tamaños según el modo de vista
	var desc_size = 13 # HAND
	var f_size_val = 11 # HAND
	
	if view_mode == ViewMode.DETAIL:
		desc_size = 22
		f_size_val = 14
	elif view_mode == ViewMode.GRID:
		desc_size = 8 # Oculto
		f_size_val = 10 # Pequeño para los tabs
	
	description_label.add_theme_font_size_override("normal_font_size", desc_size * SCALE_FACTOR)
	
	# Control de visibilidad según el modo solicitado
	if view_mode == ViewMode.GRID:
		description_label.visible = false
		flavor_label.visible = not card_data.flavor_text.is_empty()
	else:
		description_label.visible = true
		flavor_label.visible = not card_data.flavor_text.is_empty()
	
	# Actualizar texto del flavor si es visible
	if flavor_label.visible:
		var f_size_str = str(int(f_size_val * SCALE_FACTOR))
		flavor_label.text = "[center][font_size=" + f_size_str + "][color=#D4AF37][i]" + card_data.flavor_text + "[/i][/color][/font_size][/center]"


	var rarity_text = RARITY_NAMES.get(card_data.rarity, "COMÚN")
	footer_label.text = rarity_text + " · CLEA"
	if card_data.rarity == CardData.Rarity.LEGENDARY:
		footer_label.add_theme_color_override("font_color", Color("#FFD700")) # Oro Sol
	else:
		footer_label.add_theme_color_override("font_color", CLEA_GOLD.lerp(Color.BLACK, 0.3))
	footer_label.add_theme_font_size_override("font_size", 7 * SCALE_FACTOR)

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
