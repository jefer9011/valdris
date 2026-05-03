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
	status_type = type
	current_value = value
	icon_label.text = icon
	value_label.text = str(value)
	icon_label.add_theme_color_override("font_color", color)

func _on_mouse_entered() -> void:
	# Calculamos la posición para el tooltip (arriba del icono)
	var pos = global_position + Vector2(size.x / 2, -10)
	tooltip_requested.emit(status_type, current_value, pos)

func _on_mouse_exited() -> void:
	tooltip_dismissed.emit()
