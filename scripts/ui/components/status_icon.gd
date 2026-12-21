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
	# La cordura usa el color de su tramo; el resto, la paleta común de estados.
	if type != "sanity": color = CombatPalette.state(type,color)
	status_type = type
	current_value = value
	icon_label.text = {"strength":"FUE", "weak":"DÉB", "vulnerable":"VUL", "block":"ESC", "stun":"ATU"}.get(type,icon)
	if RunState.letania:
		_setup_medallion(type, value, color)
		return
	custom_minimum_size = Vector2(66,30)
	icon_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon_label.offset_left = 5
	icon_label.offset_right = -22
	icon_label.add_theme_font_size_override("font_size",11)
	value_label.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	value_label.offset_left = -23
	value_label.offset_right = -3
	value_label.add_theme_font_size_override("font_size",15)
	var rim:=RitualDesign.reading_panel(color,0)
	rim.set_corner_radius_all(14)
	rim.shadow_size=6
	rim.bg_color=Color("0c0a13a9")
	rim.border_width_top=1
	bg.add_theme_stylebox_override("panel",rim)
	value_label.add_theme_font_override("font",ThemeDB.fallback_font)
	value_label.add_theme_font_size_override("font_size",18)
	value_label.text = str(value)
	icon_label.add_theme_color_override("font_color", color)
	value_label.add_theme_color_override("font_color",color)

const MEDALLION := 46.0
const BADGE := 22.0

## Estilo Slay the Spire: medallón con el glifo y el número de turnos en la esquina.
func _setup_medallion(type: String, value: int, color: Color) -> void:
	custom_minimum_size = Vector2(MEDALLION + 6, MEDALLION + 4)
	icon_label.hide()
	var rim := RitualDesign.reading_panel(color, 0)
	rim.set_corner_radius_all(int(MEDALLION * .5))
	rim.set_border_width_all(2)
	rim.border_color = color
	rim.bg_color = Color("0c0a13e6")
	rim.shadow_size = 6
	bg.add_theme_stylebox_override("panel", rim)
	bg.set_anchors_preset(Control.PRESET_TOP_LEFT)
	bg.position = Vector2.ZERO
	bg.size = Vector2.ONE * MEDALLION
	var stamp := preload("res://scripts/ui/ritual/sigil.gd").new()
	stamp.kind = type
	stamp.tint = color
	add_child(stamp)
	stamp.position = Vector2.ONE * 6
	stamp.size = Vector2.ONE * (MEDALLION - 12)
	var badge := RitualDesign.box(Color("140d10f2"), color, 1, 0)
	badge.set_corner_radius_all(int(BADGE * .5))
	value_label.add_theme_stylebox_override("normal", badge)
	value_label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	value_label.size = Vector2.ONE * BADGE
	value_label.position = Vector2(MEDALLION - BADGE * .55, MEDALLION - BADGE * .75)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value_label.add_theme_font_override("font", ThemeDB.fallback_font)
	value_label.add_theme_font_size_override("font_size", 14)
	value_label.add_theme_color_override("font_color", Color("fff2d7"))
	value_label.text = str(value)
	value_label.size.x = BADGE + 8 * maxi(0, value_label.text.length() - 2)
	value_label.visible = value >= 0
	move_child(value_label, -1)

func _highlight(on:bool):
	var edge:=bg.get_theme_stylebox("panel") as StyleBoxFlat
	if edge:
		edge.shadow_color=Color(value_label.get_theme_color("font_color"),.38) if on else Color("08051189")
		edge.bg_color=Color("241c29ed" if on else "0c0a13a9")

func _on_mouse_entered() -> void:
	_highlight(true)
	# Calculamos la posición para el tooltip (arriba del icono)
	var pos = global_position + Vector2(size.x / 2, -10)
	tooltip_requested.emit(status_type, current_value, pos)

func _on_mouse_exited() -> void:
	_highlight(false)
	tooltip_dismissed.emit()
