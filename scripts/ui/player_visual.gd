extends Control

signal targeted
signal untargeted

@onready var detection_area: Area2D = $DetectionArea
@onready var panel: Panel = $VBox/Panel
@onready var status_container: HBoxContainer = %StatusContainer

func _ready() -> void:
	pass

func _highlight(enabled: bool) -> void:
	var tween = create_tween()
	if enabled:
		tween.tween_property(panel, "modulate", Color(1.5, 1.5, 1.5), 0.1)
		tween.parallel().tween_property(panel, "scale", Vector2(1.05, 1.05), 0.1)
	else:
		tween.tween_property(panel, "modulate", Color.WHITE, 0.1)
		tween.parallel().tween_property(panel, "scale", Vector2.ONE, 0.1)

func update_sanity_color(color: Color) -> void:
	var tween = create_tween()
	# Cambiamos el color del panel para reflejar el estado de cordura
	tween.tween_property(panel, "self_modulate", color, 0.5)

func update_statuses(strength: int, vulnerable: int) -> void:
	if not status_container: return
	
	# Limpiar iconos actuales
	for child in status_container.get_children():
		child.queue_free()
	
	if strength > 0:
		_add_status_icon("💪", strength, Color(1.0, 0.4, 0.4))
	
	if vulnerable > 0:
		_add_status_icon("💀", vulnerable, Color(0.9, 0.3, 0.3))

func _add_status_icon(icon: String, value: int, color: Color) -> void:
	var label = Label.new()
	label.text = icon + str(value)
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", 18)
	
	var panel_bg = PanelContainer.new()
	panel_bg.add_child(label)
	status_container.add_child(panel_bg)
