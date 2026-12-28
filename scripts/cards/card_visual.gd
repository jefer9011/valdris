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
var hand_index: int = 0
var current_strength: int = 0
var combat_preview: Dictionary = {}
var current_sanity: int = 100
var current_threshold: int = 0
var is_hovered: bool = false
var is_leaving: bool = false # Flag para ignorar esta carta en la reorganización de la mano
var is_locked: bool = false   # Por defecto NO bloqueado
var _tween: Tween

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
var eye_forced: bool = false
var _eye_mark: Label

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
			_sync_eye_mark()

@export var view_mode: ViewMode = ViewMode.HAND:
	set(value):
		view_mode = value
		if is_node_ready():
			_apply_view_mode()

# @export permite asignar el recurso desde el editor o desde otra escena (.tscn)
@export var card_data: CardData:
	set(value):
		base_card_data = value
		if is_node_ready():
			_update_visuals()
	get:
		return base_card_data.get_version_for_sanity(current_threshold) if base_card_data else null


func _ready() -> void:
	CardHoverStyle.apply(glow_node)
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

var hand_face: TextureRect

func _sync_hand_face() -> void:
	var suspend := view_mode != ViewMode.HAND or dealing or is_locked or is_leaving or is_dragging or is_targeting_active or is_madness_blocked or not is_visible_in_tree() or not folio or not folio.visible
	if not hand_face and not suspend and is_hovered and pick_right > pick_left and DisplayServer.get_name() != "headless":
		hand_face = preload("res://scripts/ui/relic_hover.gd").new()
		hand_face.mount(self, true)
		if get_viewport().gui_get_hovered_control() == self:
			hand_face.point(get_local_mouse_position())
	if hand_face:
		hand_face.sync_hand(is_hovered, suspend)

func _process(delta: float) -> void:
	if hand_face or (is_hovered and view_mode == ViewMode.HAND):
		_sync_hand_face()
	if view_mode == ViewMode.BACK and not is_madness_blocked: return
	if is_locked: return
	
	# Prioridad absoluta al Hover
	if is_hovered:
		return
	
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

func set_eye_forced(active: bool) -> void:
	eye_forced = active
	_sync_eye_mark()

func _sync_eye_mark() -> void:
	if not is_node_ready(): return
	if not is_instance_valid(_eye_mark):
		_eye_mark = Label.new()
		_eye_mark.name = "EyeClaim"
		_eye_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_eye_mark.z_index = 20
		_eye_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_eye_mark.add_theme_font_size_override("font_size", 15)
		_eye_mark.add_theme_color_override("font_color", Color(1.0,0.68,0.42))
		_eye_mark.add_theme_color_override("font_outline_color",Color(0.02,0.01,0.01))
		_eye_mark.add_theme_constant_override("outline_size",6)
		add_child(_eye_mark)
		_eye_mark.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		_eye_mark.offset_top = 6
		_eye_mark.offset_bottom = 32
	_eye_mark.text = "SELLADA POR EL OJO" if is_madness_blocked else "EL OJO LA JUEGA"
	_eye_mark.visible = is_madness_blocked or eye_forced
	if is_madness_blocked and back_layer:
		back_layer.get_node("Title").text = "NO PUEDES JUGARLA\nVuelve a 25 de cordura"
		back_layer.get_node("Title").add_theme_color_override("font_color",Color(0.92,0.72,0.54))
		back_layer.get_node("RuneDeco").text = "◈"
		back_layer.get_node("RuneDeco").offset_top = -140
		back_layer.get_node("RuneDeco").offset_bottom = 0
		back_layer.get_node("Title").offset_top = 45
		back_layer.get_node("Title").offset_bottom = 110
		back_layer.get_node("RuneDeco").add_theme_color_override("font_color",Color(0.8,0.26,0.12,0.7))

func set_combat_preview(context: Dictionary) -> void:
	if combat_preview==context: return
	combat_preview = context.duplicate()
	if not is_node_ready():return
	# Al apuntar cambia el cálculo, pero se mantienen ilustración, runas y estilo.
	if folio and folio.visible and view_mode==ViewMode.HAND and base_card_data and base_card_data.uses_folio():
		var texto=CardFaceRules.compact(self)
		if description_label.text!=texto:
			description_label.text=texto
			folio.queue_redraw()
		return
	_update_visuals()

## Texto mecánico legible; no se alteran cifras mediante corrupción de texto.
func get_effect_description() -> String:
	if not card_data: return ""
	var context := combat_preview.duplicate()
	if context.is_empty():
		context = {"strength": current_strength, "sanity": current_sanity}
	var prefixes: Array[String] = []
	if card_data.damage > 0:
		var targeted := context.has("target_vulnerable")
		var damage := DamageRules.card_damage(card_data, context, context.get("target_vulnerable", false))
		var line := "Daño: %d" % (0 if context.get("target_immune",false) else damage)
		if context.get("target_immune",false):
			line += " · INMUNE · Atacarlo: +1 Fuerza"
		elif targeted:
			var result := DamageRules.hit(damage, context.get("target_block", 0), context.get("target_health", 0), context.get("ignore_block", false))
			line += " · %d a vida / %d bloqueado" % [result.lost, result.blocked]
		if context.get("ignore_block", false): line += " · IGNORA BLOQUEO"
		prefixes.append(line)
	var block := DamageRules.card_block(card_data, context)
	if block > 0: prefixes.append("Bloqueo: %d" % block)
	var description := card_data.description
	if not prefixes.is_empty(): description = "[b]" + "\n".join(prefixes) + "[/b]\n" + description
	return description

func update_sanity_values(sanity: int, threshold_index: int) -> void:
	if current_sanity==sanity and current_threshold==threshold_index: return
	current_sanity = sanity
	current_threshold = threshold_index

	# La identidad base se conserva; los efectos y el coste siguen el umbral actual.
	# Solo se le asigna una runa visual según el umbral de cordura actual:
	#   threshold 0 (Dorado  75-100%) → sin runa
	#   threshold 1 (Murmullos 50-74%) → ᛟ  (1 runa dorada)
	#   threshold 2 (Rabia   25-49%) → ᛟ ᛟ (2 runas doradas)
	#   threshold 3 (Locura   0-24%) → ᛟ ᛟ ᛟ (3 runas blancas)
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
		video_player.volume_db = -80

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
			custom_minimum_size = Vector2(316,438) if base_card_data and base_card_data.uses_folio() else Vector2(220, 308) * SCALE_FACTOR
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

var pick_left:=0.
var pick_right:=0.
func _has_point(point:Vector2)->bool:
	if view_mode!=ViewMode.HAND or pick_right<=0 or not RunState.letania or is_dragging or is_targeting_active:
		return Rect2(Vector2.ZERO,size).has_point(point)
	if dealing or is_leaving:return false
	# Slot bounds stay still while the art lifts and rotates.
	var slot:=get_transform()*point-target_pos
	var top:=minf(0.,visual_root.position.y) if is_hovered else 0.
	return slot.x>=pick_left and slot.x<pick_right and slot.y>=top and slot.y<size.y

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

const INSPECT_HOLD := 0.385
const DRAG_SLOP := 10.0
var _hold_timer: SceneTreeTimer
var _press_position: Vector2

func copy_for_inspection(detail: CardVisual) -> void:
	detail.view_mode = ViewMode.DETAIL
	detail.card_data = base_card_data
	detail.current_strength = current_strength
	detail.set_combat_preview(combat_preview.duplicate())
	detail.update_sanity_values(current_sanity, current_threshold)
	detail.is_madness_blocked = is_madness_blocked
	detail.set_eye_forced(eye_forced)
	detail.set_conviction_discount(_conviction_discount_active, _conviction_discount_cost)

var _drag_moved := false

func cancel_drag() -> void:
	if is_dragging and _drag_moved and not is_leaving: AudioManager.folio("volver")
	_drag_moved = false
	_hold_timer = null
	is_dragging = false
	set_targeting_active(false)

func _wait_for_inspection(origin: Vector2) -> void:
	_press_position = origin
	var timer := get_tree().create_timer(INSPECT_HOLD, false, false, true)
	_hold_timer = timer
	timer.timeout.connect(_finish_inspection_hold.bind(timer.get_instance_id()), CONNECT_ONE_SHOT)

func _finish_inspection_hold(timer_id: int) -> void:
	if not _hold_timer or _hold_timer.get_instance_id() != timer_id: return
	_hold_timer = null
	if not is_dragging or is_leaving or not is_visible_in_tree(): return
	inspection_requested.emit(self)

var quick_play:=false
var release_point:=Vector2.INF

func _gui_input(event: InputEvent) -> void:
	if is_locked or is_leaving or not card_data or view_mode == ViewMode.DETAIL: return
	if event is InputEventMouseMotion and is_hovered and view_mode == ViewMode.HAND and not event.relative.is_zero_approx():
		if not hand_face: _sync_hand_face()
		if hand_face and not is_dragging and not is_targeting_active:
			hand_face.point(event.position)
	if event is InputEventMouseMotion and is_dragging:
		if not _drag_moved and _press_position.distance_to(event.global_position) > DRAG_SLOP:
			_drag_moved = true
			_hold_timer = null
			var speed := clampf(event.velocity.length() / 1700., 0., 1.)
			AudioManager.folio("arrastre", lerpf(.89, 1.12, speed))
		return
	if not event is InputEventMouseButton: return
	if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		inspection_requested.emit(self)
		accept_event()
		return
	if view_mode != ViewMode.HAND or event.button_index != MOUSE_BUTTON_LEFT: return
	if not event.pressed:
		_hold_timer = null
		if is_dragging:
			is_dragging = false
			release_point=event.global_position
			targeting_ended.emit(self)
			release_point=Vector2.INF
		return
	if is_madness_blocked:
		shake()
		blocked_interaction_requested.emit()
		return
	if not is_playable:
		shake()
		return
	is_dragging = true
	_drag_moved = false
	_press_position = event.global_position
	if card_data.targeting_mode == CardData.TargetingMode.ALL_ENEMIES:
		AudioManager.folio("alzar")
	quick_play=event.double_click
	tooltip_dismissed.emit()
	if not inspection_requested.get_connections().is_empty():
		_wait_for_inspection(event.global_position)
	if card_data.targeting_mode in [CardData.TargetingMode.SINGLE_ENEMY, CardData.TargetingMode.SELF]:
		targeting_started.emit(self)

func get_targeting_origin() -> Vector2:
	if is_instance_valid(visual_root):
		return visual_root.get_global_transform()*Vector2(visual_root.size.x/2,14)
	return get_global_rect().get_center()

func set_targeting_active(active: bool) -> void:
	is_targeting_active = active
	if not is_node_ready():
		return
	if active:
		is_hovered = true
		z_index = 100
		tooltip_dismissed.emit()
		_apply_targeting_visuals(true)
		_animate_hover()
	else:
		var mouse_pos = get_global_mouse_position()
		var in_self = get_global_rect().has_point(mouse_pos)
		var in_visual = is_instance_valid(visual_root) and visual_root.get_global_rect().has_point(mouse_pos)
		is_hovered = in_self or in_visual
		z_index = UITokens.CARD_HOVER_Z if is_hovered else hand_index
		_apply_targeting_visuals(false)
		_animate_hover()
		
	# --- Estado de Jugabilidad ---
var is_playable: bool = true
var _conviction_discount_active: bool = false
var _conviction_discount_cost: int = 0
	
var _ultimo_estado_folio:Variant=null
func set_playable(value: bool) -> void:
	if folio and folio.visible and view_mode==ViewMode.HAND and not is_madness_blocked:
		if _ultimo_estado_folio==value and is_playable==value:return
		_ultimo_estado_folio=value
	else:_ultimo_estado_folio=null
	is_playable = value
	if not is_node_ready(): return

	if view_mode == ViewMode.HAND and glow_node:
		if not value:
			if hover_light: hover_light.kill()
			glow_node.modulate.a = 0.
		elif is_hovered and not is_locked:
			_hover_light(1.)
	if is_playable:
		# Restaurar visual normal
		visual_root.self_modulate = Color.WHITE
		unplayable_x.visible = false
		cost_label.add_theme_color_override("font_color", Color(0.1, 0.1, 0.1)) # Color oscuro del circulo
		cost_badge.modulate = Color.WHITE
	else:
		# Visual de "Desactivado" sutil y elegante estilo Menace from the Deep
		visual_root.self_modulate = Color(0.55, 0.55, 0.58, 0.9)
		unplayable_x.visible = false
		cost_label.add_theme_color_override("font_color", Color(0.9, 0.25, 0.25))
		cost_badge.modulate = Color(1.8, 0.5, 0.5)
		if is_instance_valid(glow_node):
			glow_node.modulate.a = 0.0

	_apply_conviction_discount_visuals()

func set_conviction_discount(active: bool, discounted_cost: int = 0) -> void:
	if folio and folio.visible and view_mode==ViewMode.HAND and active==_conviction_discount_active and discounted_cost==_conviction_discount_cost:return
	_conviction_discount_active = active
	_conviction_discount_cost = max(0, discounted_cost)
	if is_node_ready():
		_apply_conviction_discount_visuals()

static var _currently_hovered_card: CardVisual = null

var hover_light:Tween
var _halo_plano:=false
func _hover_light(alpha:float):
	var plano:=view_mode==ViewMode.HAND and base_card_data!=null and (not base_card_data.uses_folio() or pick_right<=pick_left)
	if plano!=_halo_plano:
		_halo_plano=plano
		CardHoverStyle.apply(glow_node,plano)
	if hover_light:hover_light.kill()
	if view_mode == ViewMode.HAND and not is_playable:
		glow_node.modulate.a = 0.
		return
	hover_light=create_tween()
	hover_light.tween_property(glow_node,"modulate:a",alpha,UITokens.CARD_HOVER_TWEEN)

func _on_mouse_entered() -> void:
	if is_hovered and _currently_hovered_card==self and z_index==UITokens.CARD_HOVER_Z and not is_locked:return
	if view_mode == ViewMode.DETAIL: return
	if is_leaving:return
	if not is_locked and not is_dragging and not is_targeting_active and not has_node("GalleryHover") and not has_meta("reward_audio"):
		AudioManager.folio("roce")
	
	is_hovered = true
	
	if is_instance_valid(_currently_hovered_card) and _currently_hovered_card != self:
		_currently_hovered_card._on_mouse_exited()
	_currently_hovered_card = self
	
	if view_mode == ViewMode.GRID:
		_animate_grid_hover(true)
		return

	if view_mode == ViewMode.REWARD:
		z_index = 10
		if glow_node:
			var reward_g_tween = create_tween()
			reward_g_tween.tween_property(glow_node, "modulate:a", 1.0, 0.2)
		return

	if is_locked: return

	z_index = UITokens.CARD_HOVER_Z
	_animate_hover()

	# Sombra de elevación
	if glow_node:
		_hover_light(1.0)
	
	if is_visible_in_tree() and not is_dragging: _request_tooltips()

func _request_tooltips() -> void:
	if not card_data: return
	
	var visual_width = size.x * 1.2
	flavor_tooltip_requested.emit(card_data.flavor_text, "CLEA", visual_width)
	
	if not _transforms_provisional.is_empty():
		transforms_tooltip_requested.emit(_transforms_provisional, visual_width)

func _on_mouse_exited() -> void:
	if view_mode == ViewMode.DETAIL: return
	if is_targeting_active or is_dragging:
		tooltip_dismissed.emit()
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
		tooltip_dismissed.emit()
		return

	if is_locked: return

	z_index = hand_index
	_animate_hover()
	
	# Desactivar brillo con desvanecimiento
	if glow_node:
		_hover_light(0.0)
	
	# Limpiar temporizador y ocultar tooltips inmediatamente
	tooltip_dismissed.emit()

func _animate_grid_hover(hover: bool) -> void:
	if has_node("GalleryHover") and folio and folio.visible: return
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
	duration: float = 0.22,
	non_hover_scale: Vector2 = Vector2.ONE,
	non_hover_modulate: Color = Color.WHITE
) -> void:
	if not is_node_ready():
		await ready
	target_pos = pos
	target_rot = rot
	if dealing: return
	if RunState.letania and is_locked and (preparar_frente or scale==Vector2.ZERO):
		_deal()
		return
	
	if _twitch_tween:
		_twitch_tween.kill()
	if _tween: _tween.kill()
	
	_tween = create_tween().set_parallel(true)
	if delay > 0:
		_tween.tween_interval(delay)
	
	_tween.tween_property(self, "position", target_pos, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "rotation", 0.0 if is_hovered else rot, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "scale", non_hover_scale, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "modulate:a", 1.0, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	
	var hover_offset = Vector2(0, UITokens.CARD_HOVER_LIFT_Y) if is_hovered else (Vector2(0,-35) if tutorial_hover else Vector2.ZERO)
	var hover_content_scale = UITokens.CARD_HOVER_SCALE if is_hovered else Vector2.ONE

	_tween.tween_property(visual_root, "position", hover_offset, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(visual_root, "scale", hover_content_scale, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if is_instance_valid(glow_node):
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

		if mouse_over and is_hovered and not is_dragging and z_index!=UITokens.CARD_HOVER_Z:_on_mouse_entered()
		if not mouse_over and is_hovered and not is_targeting_active and not is_dragging:
			_on_mouse_exited()

var tutorial_hover:=false
func _animate_hover() -> void:
	if sello_escuela:sello_escuela.actualizar()
	if dealing or is_leaving:return
	if _twitch_tween:
		_twitch_tween.kill()
	if _tween: _tween.kill()
	var seconds:=UITokens.CARD_HOVER_TWEEN
	_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if not position.is_equal_approx(target_pos):
		_tween.tween_property(self,"position",target_pos,seconds)
	if not scale.is_equal_approx(Vector2.ONE):
		_tween.tween_property(self,"scale",Vector2.ONE,seconds)
	
	_tween.tween_property(self, "rotation", 0.0 if is_hovered else target_rot, seconds)
	
	var hover_offset = Vector2(0, UITokens.CARD_HOVER_LIFT_Y) if is_hovered else Vector2.ZERO
	var hover_content_scale = UITokens.CARD_HOVER_SCALE if is_hovered else (Vector2.ONE*1.045 if tutorial_hover else Vector2.ONE)

	_tween.tween_property(visual_root, "position", hover_offset, seconds)
	_tween.tween_property(visual_root, "scale", hover_content_scale, seconds)
	if is_instance_valid(glow_node):
		_tween.tween_property(glow_node, "position", hover_offset, seconds)
		_tween.tween_property(glow_node, "scale", hover_content_scale, seconds)

func _apply_targeting_visuals(active: bool) -> void:
	if is_instance_valid(glow_node):
		_hover_light(1.0 if active or is_hovered else 0.0)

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
	var corrupted_name = identity.card_name if RunState.letania else _corrupt_text(identity.card_name, current_threshold)
	# FolioFace escribe el nombre del original. Evitar que la etiqueta
	# oculta cargue fuentes de sustitución para runas y kanji aleatorios.
	# Se conservan las llamadas aleatorias de _corrupt_text.
	if view_mode!=ViewMode.HAND or not identity.uses_folio():
		name_label.text = corrupted_name
		name_label.add_theme_color_override("font_color", CLEA_GOLD)
	
	# Escalar dinámicamente el badge de coste
	cost_badge.custom_minimum_size = Vector2(24, 24) * internal_scale
	cost_label.add_theme_font_size_override("font_size", int(13 * internal_scale))

	# Un único marco, independiente de rareza y cordura.
	var style:StyleBoxFlat = border_panel.get_theme_stylebox("panel").duplicate()
	style.border_color = UITokens.BORDER_SUBTLE
	style.set_border_width_all(1)
	style.shadow_size = 0
	style.corner_radius_top_left = int(12 * internal_scale)
	style.corner_radius_top_right = int(12 * internal_scale)
	style.corner_radius_bottom_right = int(12 * internal_scale)
	style.corner_radius_bottom_left = int(12 * internal_scale)
	border_panel.add_theme_stylebox_override("panel", style)

	# Fondo uniforme
	var bg_style: StyleBoxFlat = visual_root.get_theme_stylebox("panel").duplicate()
	bg_style.set_border_width_all(0)
	bg_style.anti_aliasing = true
	bg_style.corner_radius_top_left = int(12 * internal_scale)
	bg_style.corner_radius_top_right = int(12 * internal_scale)
	bg_style.corner_radius_bottom_right = int(12 * internal_scale)
	bg_style.corner_radius_bottom_left = int(12 * internal_scale)
	visual_root.add_theme_stylebox_override("panel", bg_style)

	# La sombra de foco se configura una vez en _ready.
	if glow_node:
		if not is_hovered: glow_node.modulate.a = 0.0

	# FolioFace pinta directamente el arte, las runas y el coste. Se mantienen
	# el contorno y el resplandor, sin maquetar el panel clásico oculto.
	if view_mode==ViewMode.HAND and identity.uses_folio() and identity.video_path.is_empty() and not is_madness_blocked:
		description_label.text=CardFaceRules.compact(self)
		_apply_ritual_face()
		_apply_conviction_discount_visuals()
		return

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
	if card_data.is_sacred(): badge_text += " · SAGRADA"
	type_label.text = badge_text
	type_label.add_theme_color_override("font_color", Color.WHITE)
	type_label.add_theme_font_size_override("font_size", int(8 * internal_scale))

	# Arte y Glifo
	if not identity.video_path.is_empty():
		_setup_video_art(identity.video_path)
		art_texture_node.visible = false
		video_container.visible = true
		crosshair_deco.visible = false
	elif identity.art_texture:
		art_texture_node.texture = identity.art_texture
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

	description_label.text = CardFaceRules.compact(self)
	description_label.add_theme_color_override("default_color",RitualDesign.IVORY)
	var size_text := 16 if view_mode != ViewMode.DETAIL else 20
	if view_mode == ViewMode.GRID: size_text = 12
	description_label.add_theme_font_size_override("normal_font_size",size_text)
	description_label.add_theme_constant_override("line_separation",6)
	description_label.add_theme_font_override("bold_font",RitualDesign.heading_font())
	description_label.add_theme_font_override("italics_font",CombatPalette.secondary_font())
	description_label.visible = true
	flavor_label.visible = false
	transforms_vbox.visible = false
	footer_label.text = RARITY_NAMES.get(identity.rarity,"COMÚN")
	footer_label.visible = view_mode == ViewMode.DETAIL
	footer_label.add_theme_font_size_override("font_size",12)
	_apply_ritual_face()
	_apply_conviction_discount_visuals()

var folio:Control
func preparar_folio():
	if folio:return
	folio=preload("res://scripts/cards/folio_face.gd").new()
	folio.card=self
	visual_root.add_child(folio)
	folio.z_index=5
	folio.visible=false

var sello_escuela
func _apply_ritual_face() -> void:
	if not sello_escuela:
		sello_escuela=preload("res://scripts/cards/sello_carta.gd").new()
		sello_escuela.montar(self)
	sello_escuela.actualizar()
	var use_folio:=base_card_data.uses_folio()
	if use_folio or folio:
		preparar_folio()
		visual_root.clip_children=CanvasItem.CLIP_CHILDREN_DISABLED if use_folio and view_mode==ViewMode.HAND else CanvasItem.CLIP_CHILDREN_AND_DRAW
		folio.visible=use_folio and not is_madness_blocked and view_mode!=ViewMode.BACK
		content_layer.visible=not use_folio and not is_madness_blocked
		visual_root.get_node("BackgroundLayer").visible=not use_folio
		if visual_root.has_node("RitualTrim"):visual_root.get_node("RitualTrim").visible=not use_folio
		if use_folio:
			folio.queue_redraw()
			return
	var bg: Control = visual_root.get_node("BackgroundLayer")
	for node in ["GradientTop","GradientMid","GradientOverlay"]: bg.get_node(node).hide()
	if not bg.has_node("ReadingShade"):
		var shade := ColorRect.new();shade.name = "ReadingShade"
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bg.add_child(shade);shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var mat := ShaderMaterial.new();mat.shader = preload("res://shaders/card_readability.gdshader");shade.material = mat
	if not visual_root.has_node("RitualTrim"):
		var trim := RitualCardFrame.new();trim.name = "RitualTrim"
		visual_root.add_child(trim);trim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var edge: StyleBoxFlat = border_panel.get_theme_stylebox("panel").duplicate()
	edge.set_corner_radius_all(0);edge.set_border_width_all(0);edge.shadow_size = 0
	edge.anti_aliasing = true
	edge.border_color = Color(RitualDesign.GOLD,.7);border_panel.add_theme_stylebox_override("panel",edge)
	var badge: PanelContainer = type_label.get_parent()
	badge.add_theme_stylebox_override("panel",RitualDesign.box(Color(0,0,0,0),Color(0,0,0,0),0,0))
	badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	type_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	type_label.add_theme_color_override("font_color",CombatPalette.intention("ATTACK" if card_data.card_type == CardData.CardType.ATTACK else ("BLOCK" if card_data.card_type == CardData.CardType.SKILL else ("SANITY_ATTACK" if card_data.card_type == CardData.CardType.SANITY else "BUFF"))))
	type_label.add_theme_font_size_override("font_size",11 if view_mode != ViewMode.GRID else 9)
	name_label.add_theme_font_override("font",RitualDesign.heading_font())
	name_label.add_theme_font_size_override("font_size",18 if view_mode != ViewMode.DETAIL else 28)
	if view_mode == ViewMode.GRID: name_label.add_theme_font_size_override("font_size",13)
	name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	name_label.max_lines_visible = 1
	name_label.visible = true
	var header: HBoxContainer = name_label.get_parent()
	header.add_theme_constant_override("separation",8)
	if cost_badge.get_parent()!=header:
		cost_badge.reparent(header,false)
		cost_badge.remove_theme_stylebox_override("panel")
	if view_mode == ViewMode.HAND:
		header.move_child(cost_badge,0)
	else:
		header.move_child(name_label,0);header.move_child(cost_badge,1)
	name_label.custom_minimum_size.y = 28 if view_mode != ViewMode.DETAIL else 44
	var mechanics: VBoxContainer = description_label.get_parent()
	mechanics.get_node("StateIconsHBox").hide()
	mechanics.get_node("Divider").hide()
	mechanics.add_theme_constant_override("separation",8)
	for side in ["left","right"]: content_layer.add_theme_constant_override("margin_"+side,16 if view_mode != ViewMode.GRID else 12)
	content_layer.add_theme_constant_override("margin_top",14)
	content_layer.add_theme_constant_override("margin_bottom",20)
	var folio:=view_mode==ViewMode.HAND and RunState.letania and card_data.uses_folio()
	var column:=header.get_parent()
	column.move_child(header,2 if folio else 0)
	if folio:
		name_label.add_theme_font_size_override("font_size",20)
		description_label.add_theme_font_size_override("normal_font_size",18)
		description_label.add_theme_constant_override("line_separation",3)
		content_layer.add_theme_constant_override("margin_bottom",14)
		header.add_theme_constant_override("separation",4)
		for side in ["left","right"]: content_layer.add_theme_constant_override("margin_"+side,11)
		type_label.add_theme_font_size_override("font_size",14)
		cost_badge.reparent(visual_root,false)
		cost_badge.set_anchors_preset(Control.PRESET_TOP_LEFT)
		cost_badge.position=Vector2(9,10)
		cost_badge.size=Vector2(38,38)
		badge.add_theme_constant_override("separation",0)
		badge.size_flags_horizontal=Control.SIZE_SHRINK_END
		content_layer.add_theme_constant_override("margin_top",16)
		var badge_style:=RitualDesign.box(Color("091316e8"),Color("c49c52"),2,0)
		badge_style.set_corner_radius_all(18)
		cost_badge.add_theme_stylebox_override("panel",badge_style)
		cost_label.add_theme_font_size_override("font_size",21)
		cost_label.add_theme_color_override("font_color",Color("ffe4ad"))
		name_label.add_theme_color_override("font_color",Color("ffda8f"))

# Dibuja runas acumulativas sobre el arte según el umbral de cordura actual.
# threshold 0 → sin runa
# threshold 1 → ᛟ          (1 runa dorada — Murmullos)
# threshold 2 → ᛟ ᛟ        (2 runas doradas — Rabia)
# threshold 3 → ᛟ ᛟ ᛟ      (3 runas blancas — Locura)
func _update_transformation_runes(scale_factor: float) -> void:
	# Limpiar runas anteriores
	if _rune_label and is_instance_valid(_rune_label):
		_rune_label.queue_free()
	_rune_label = null

	# Sin runa en Dorado (threshold 0)
	if base_card_data.uses_folio() or current_threshold <= 0:
		return

	# Una runa (ᛟ) por umbral cruzado
	var glyphs := ""
	for i in range(current_threshold):
		glyphs += "ᛟ "

	_rune_label = Label.new()
	_rune_label.text = glyphs.strip_edges()

	# Dorado en Murmullos/Rabia; blanco hueso en Locura
	var rune_color := RUNE_COLOR_LOCURA if current_threshold >= 3 else RUNE_COLOR_GOLD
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
	var badge_bottom_rel: float = (visual_root.get_global_transform().affine_inverse()*badge.get_global_transform()*badge.size).y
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

	return str(data.energy_cost)

func _apply_conviction_discount_visuals() -> void:
	if folio:folio.queue_redraw()
	if not is_node_ready(): return
	if not is_instance_valid(conviction_discount_label): return

	conviction_discount_label.visible = false
	var in_folio:=cost_badge.get_parent()==visual_root
	if in_folio:
		cost_label.add_theme_color_override("font_color",Color("ffe4ad") if is_playable else Color("ffafa0"))
		cost_badge.modulate=Color.WHITE
	if not _conviction_discount_active:
		if is_instance_valid(cost_label) and is_instance_valid(card_data):
			cost_label.text = _get_safe_cost_text(card_data)
		return

	conviction_discount_label.text = "-1"
	cost_label.text = str(_conviction_discount_cost)
	if in_folio:
		cost_label.add_theme_color_override("font_color", Color("89f8de"))
		return
	cost_label.add_theme_color_override("font_color", Color("#0C0A08"))
	cost_badge.modulate = Color(1.35, 1.2, 0.65)

func _wrap_metric(text: String, color_hex: String) -> String:
	return "[color=%s]%s[/color]" % [color_hex, text]

func _highlight_metric_value(text: String, value: int, color_hex: String, threshold: int) -> String:
	if value <= 0:
		return text
	var raw_value = str(value)
	var display_value = raw_value
	if threshold >= 2 and not RunState.letania:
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
		video_player.volume_db = -80
		video_player.play()


func stop_video() -> void:
	if video_player:
		video_player.stop()
		video_player.stream = null
		video_player.volume_db = -80

func _on_tooltip_dismissed() -> void:
	tooltip_dismissed.emit()

var dealing:=false
var preparar_frente:=false
var cover:Control
const DEAL_TIME:=.52
func _deal():
	AudioManager.folio("sacar")
	dealing=true
	var origin:=position
	cover=preload("res://scripts/ui/ritual/folio_motion.gd").back(self)
	pivot_offset=size/2
	_tween=create_tween()
	preload("res://scripts/ui/ritual/folio_motion.gd").trace(self,false,DEAL_TIME)
	_tween.tween_method(func(p:float):
		var phase := 1. - pow(1. - p, 2.8) * (1. + 2.8*p)
		var arc := sin(PI * phase)
		var flip := smoothstep(.34, .91, p)
		var settle := sin(PI * smoothstep(.68, 1., p))
		var rise := clampf(absf(target_pos.x - origin.x) * .16, 85., 175.)
		var y := lerpf(.27, 1., phase) + .105 * arc + .018 * settle
		if preparar_frente and p >= .12:
			preparar_frente = false
			folio.queue_redraw()
		cover.visible = flip < .5
		scale = Vector2(y * maxf(.023, absf(cos(PI * flip))), y)
		position = origin.lerp(target_pos, phase) + Vector2.UP * (arc * rise - 7. * settle)
		rotation = lerpf(-.08, target_rot, phase) - .24 * arc + .026 * settle
		modulate.a = smoothstep(0., .07, p)
	,0.0,1.0,DEAL_TIME)
	_tween.parallel().tween_callback(AudioManager.folio.bind("giro")).set_delay(DEAL_TIME*.52)
	_tween.tween_callback(func():
		position = target_pos
		rotation = target_rot
		scale = Vector2.ONE
		cover.queue_free()
		dealing=false
		_unlock_after_motion()
	)
