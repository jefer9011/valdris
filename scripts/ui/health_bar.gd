class_name HealthBarUI
extends Control

## Componente reutilizable para la barra de vida de cualquier entidad.
## Soporta animación de daño (sangrado residual), bloqueo (escudo azul) y feedback visual.

@onready var background: ColorRect = $Background
@onready var catchup_bar: ColorRect = $Background/CatchupBar # Muestra el daño reciente (amarillo/blanco)
@onready var health_bar: ColorRect = $Background/HealthBar   # Vida actual (roja)
@onready var block_bar: ColorRect = $Background/BlockBar     # Escudo (azul)
@onready var health_text: Label = $Background/HealthText     # Texto "X / Y"
@onready var block_icon: Label = $BlockIconContainer/Icon     # Usaremos un emoji por ahora
@onready var block_text: Label = $BlockIconContainer/BlockText
@onready var block_container: Control = $BlockIconContainer

var mark:Control
var shield_label: Label
var ritual_style: bool = false
var max_health: int = 1
var current_health: int = 1
var current_block: int = 0

var _block_tween: Tween
var _catchup_tween: Tween

func _ready() -> void:
	for child in find_children("*", "Control", true, false):
		if child != self:
			child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Asegurarnos de que el pivot esté bien para la animación de escala del escudo
	block_container.pivot_offset = block_container.size / 2
	var capa=preload("res://scripts/ui/ritual/pulso.gd").montar(background,"barra")
	background.move_child(capa,health_text.get_index())
	_update_visuals(true) # Forzar actualización inmediata al inicio

## Inicializa la barra con valores máximos y actuales.
func setup(p_current: int, p_max: int, p_block: int = 0) -> void:
	max_health = max(1, p_max)
	current_health = clamp(p_current, 0, max_health)
	current_block = p_block
	_update_visuals(true)

## Actualiza la vida con animación de reducción.
func update_health(new_health: int) -> void:
	var old_health = current_health
	current_health = clamp(new_health, 0, max_health)
	
	if current_health < old_health:
		# Si recibimos daño, actualizamos la barra roja al instante
		# y animamos la barra de "catchup" (sangrado) para que baje lentamente
		_update_health_instantly()
		_animate_catchup()
		_shake_bar()
	else:
		# Si nos curamos, ambas suben juntas
		_update_visuals(true)

## Actualiza el valor del escudo (bloqueo).
func update_block(new_block: int) -> void:
	var old_block = current_block
	current_block = new_block
	
	if _block_tween: _block_tween.kill()
	block_container.scale = Vector2.ONE
	block_bar.self_modulate = Color.WHITE
	if current_block > old_block:
		_block_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		if ritual_style:
			block_bar.self_modulate = Color(1.2,1.35,1.45)
			_block_tween.tween_property(block_bar,"self_modulate",Color.WHITE,.25)
		else:
			block_container.scale = Vector2(1.5,1.5)
			_block_tween.tween_property(block_container,"scale",Vector2.ONE,.3)

	_update_visuals(false)

func _update_visuals(instant_catchup: bool = false) -> void:
	_update_health_instantly()
	if instant_catchup:
		if _catchup_tween: _catchup_tween.kill()
		_update_bar_width(catchup_bar, current_health, max_health)
		
	_update_block_visuals()

func _update_health_instantly() -> void:
	_update_bar_width(health_bar, current_health, max_health)
	health_text.text = str(current_health) + " / " + str(max_health)

func _update_block_visuals() -> void:
	if ritual_style:
		var has_shield := current_block > 0
		block_container.visible = false
		block_bar.visible = has_shield
		shield_label.visible = has_shield
		shield_label.text = "ESC %d" % current_block if has_shield else ""
		block_text.text = str(current_block) if has_shield else ""
		var width := maxf(1,background.size.x)
		var ratio := clampf(float(current_block)/max_health,0,1)
		var text_width := shield_label.get_theme_font("font").get_string_size(shield_label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x+12
		if mark:
			mark.count=block_text.text
			mark.queue_redraw()
			text_width+=16
		var shield_width := minf(width,maxf(width*ratio,text_width)) if has_shield else 0.0
		var life_width := maxf(80,health_text.get_minimum_size().x+12)
		var label_width := minf(shield_width,maxf(text_width,width-life_width))
		block_bar.anchor_right = ratio
		block_bar.offset_right = shield_width-width*ratio
		shield_label.offset_right = label_width-shield_width
		health_text.offset_left = minf(shield_width,maxf(0,width-life_width))
		health_text.offset_right = 0
		return
	if current_block > 0:
		block_container.visible = true
		block_text.text = str(current_block)
		block_bar.visible = true
		
		# La barra de bloqueo se dibuja "sobre" la vida. 
		# Su longitud depende de cuánto del máximo representa, limitando al 100% de la barra.
		_update_bar_width(block_bar, min(current_block, max_health), max_health)
	else:
		block_container.visible = false
		block_bar.visible = false

func _update_bar_width(bar: ColorRect, value: int, maximum: int) -> void:
	var ratio = float(value) / float(maximum)
	# Usamos anchors para redimensionar la barra proporcionalmente
	bar.anchor_right = clamp(ratio, 0.0, 1.0)

func _animate_catchup() -> void:
	if _catchup_tween: _catchup_tween.kill()
	_catchup_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	
	# Pausa pequeña antes de que la barra amarilla empiece a bajar
	_catchup_tween.tween_interval(0.4)
	
	var target_ratio = float(current_health) / float(max_health)
	_catchup_tween.tween_property(catchup_bar, "anchor_right", clamp(target_ratio, 0.0, 1.0), 0.5)

func _shake_bar() -> void:
	var t = create_tween()
	var orig_pos = position
	t.tween_property(self, "position", orig_pos + Vector2(3, 0), 0.05)
	t.tween_property(self, "position", orig_pos - Vector2(3, 0), 0.05)
	t.tween_property(self, "position", orig_pos, 0.05)

## Combate: el escudo se superpone a la sangre y solo aparece si tiene valor.
func apply_ritual_style() -> void:
	if ritual_style: return
	ritual_style = true
	theme = RitualDesign.get_theme()
	custom_minimum_size.y = 32
	background.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	background.offset_bottom = 32
	background.color = Color("#2D2420")
	health_bar.color = Color("#9B5148")
	catchup_bar.color = RitualDesign.GOLD
	block_bar.color = Color(.22,.62,.82,.72)
	var edge := Panel.new()
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var edge_style := RitualDesign.box(Color(0,0,0,0),Color("#8EC4D4"),1,0)
	edge_style.draw_center = false
	edge.add_theme_stylebox_override("panel",edge_style)
	block_bar.add_child(edge)
	shield_label = RitualDesign.label("",13,Color("#E0F4FB"))
	shield_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shield_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	shield_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shield_label.add_theme_color_override("font_outline_color",Color("#10242C"))
	shield_label.add_theme_constant_override("outline_size",2)
	block_bar.add_child(shield_label)
	if not mark:
		shield_label.self_modulate.a=0
		mark=preload("res://scripts/ui/ritual/sigil.gd").new()
		mark.kind="block"
		mark.tint=Color("6dc9f7")
		shield_label.add_child(mark)
		mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.resized.connect(_update_block_visuals)
	health_text.add_theme_font_size_override("font_size",17)
	health_text.add_theme_color_override("font_color",RitualDesign.IVORY)
	block_container.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	block_container.offset_left = -76
	block_container.offset_right = 0
	block_container.offset_top = 0
	block_container.offset_bottom = 32
	block_container.pivot_offset = Vector2(38,16)
	var badge: Panel = block_container.get_node("BadgeBG")
	badge.add_theme_stylebox_override("panel",RitualDesign.box(Color("#1B2930"),Color("#8EC4D4"),1,0))
	block_icon.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	block_icon.position = Vector2(5,0)
	block_icon.size = Vector2(25,32)
	block_icon.text = "ESC"
	block_icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	block_icon.add_theme_font_size_override("font_size",10)
	block_icon.add_theme_color_override("font_color",Color("#B6E0EB"))
	block_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	block_text.offset_left = 29
	block_text.offset_right = -4
	block_text.offset_top = 0
	block_text.offset_bottom = 0
	block_text.add_theme_font_size_override("font_size",16)
	block_text.add_theme_color_override("font_color",Color("#D3EDF3"))
	_update_visuals(true)
