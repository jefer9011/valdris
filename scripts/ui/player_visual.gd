extends Control

signal targeted
signal untargeted

@onready var detection_area: Area2D = $DetectionArea
@onready var panel: Panel = $Panel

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
