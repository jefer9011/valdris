class_name SanityBarUI
extends Control

## Componente para el medidor de Cordura de Clea.
## Muestra los umbrales de transformación (75%, 50%, 25%) y cambia de color según el estado mental.

@onready var background: ColorRect = $Background
@onready var bar: ColorRect = $Background/Bar
@onready var threshold_markers: Control = $Background/Markers
@onready var sanity_label: Label = $SanityLabel

const COLOR_DORADO   := Color("#C8A84B")
const COLOR_MURMULLOS := Color("#C0B38F")
const COLOR_RABIA    := CombatPalette.STRENGTH
const COLOR_LOCURA   := CombatPalette.MADNESS

var current_sanity: int = 100
var max_sanity: int = 100

var transicion:Tween
func _ready() -> void:
	var llama=preload("res://scripts/ui/ritual/pulso.gd").montar(sanity_label,"cordura",23.)
	llama.position=Vector2(1,0)
	_update_visuals()

func setup(p_current: int, p_max: int) -> void:
	if transicion:transicion.kill()
	max_sanity = maxi(1,p_max)
	current_sanity = p_current
	_update_visuals()

func update_sanity(new_value: int) -> void:
	current_sanity = clamp(new_value, 0, max_sanity)
	_animate_change()

func _update_visuals() -> void:
	var ratio = float(current_sanity) / float(max_sanity)
	bar.anchor_right = ratio
	
	# Color según umbrales
	var color = COLOR_DORADO
	var text = "DORADO"
	
	if current_sanity < 25:
		color = COLOR_LOCURA
		text = "LOCURA"
	elif current_sanity < 50:
		color = COLOR_RABIA
		text = "RABIA"
	elif current_sanity < 75:
		color = COLOR_MURMULLOS
		text = "MURMULLOS"
		
	bar.color = Color("a65cda")
	sanity_label.text = "CORDURA  %d/%d · %s" % [current_sanity,max_sanity,text]
	sanity_label.add_theme_font_size_override("font_size",14)
	sanity_label.add_theme_color_override("font_color", color)

func _animate_change() -> void:
	if transicion:transicion.kill()
	var inicio:=bar.anchor_right
	_update_visuals()
	var final:=bar.anchor_right
	bar.anchor_right=inicio
	transicion=create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	transicion.tween_property(bar,"anchor_right",final,.45)
