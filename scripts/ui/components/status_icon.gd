class_name StatusIconUI
extends Control

## Componente para representar un estado (buff/debuff) con icono y valor.
## Emite señales al pasar el ratón para mostrar tooltips informativos.

signal tooltip_requested(type: String, value: int, pos: Vector2)
signal tooltip_dismissed

@onready var icon_label: Label = $Icon
@onready var value_label: Label = $Value
@onready var bg: PanelContainer = $BG

var status_type: String = ""
var current_value: int = 0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)

## Configura el icono, el valor y el tipo de estado.
func setup(type: String, icon: String, value: int, color: Color) -> void:
	color = CombatPalette.state(type,color)
	status_type = type
	current_value = value
	icon_label.text = {"strength":"FUE", "weak":"DÉB", "vulnerable":"VUL", "block":"ESC", "stun":"ATU"}.get(type,icon)
	custom_minimum_size = Vector2(66,30)
	icon_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if RunState.letania:
		icon_label.hide()
		var stamp:=preload("res://scripts/ui/ritual/sigil.gd").new()
		stamp.kind=type
		stamp.tint=color
		add_child(stamp)
		stamp.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon_label.offset_left = 5
	icon_label.offset_right = -22
	icon_label.add_theme_font_size_override("font_size",11)
	value_label.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	value_label.offset_left = -23
	value_label.offset_right = -3
	value_label.add_theme_font_size_override("font_size",15)
	var rim:=RitualDesign.box(Color("140f10ef"),color.darkened(.25),1,0)
	rim.set_corner_radius_all(12)
	bg.add_theme_stylebox_override("panel",rim)
	value_label.add_theme_font_override("font",RitualDesign.heading_font())
	value_label.add_theme_font_size_override("font_size",18)
	value_label.text = str(value)
	icon_label.add_theme_color_override("font_color", color)
	value_label.add_theme_color_override("font_color",color)

func _on_mouse_entered() -> void:
	# Calculamos la posición para el tooltip (arriba del icono)
	var pos = global_position + Vector2(size.x / 2, -10)
	tooltip_requested.emit(status_type, current_value, pos)

func _on_mouse_exited() -> void:
	tooltip_dismissed.emit()
