class_name AchievementNotifier
extends CanvasLayer

## Manages achievement pop-up notifications.

@onready var container: VBoxContainer = $Control/VBoxContainer

func _ready() -> void:
	ProgressionManager.achievement_unlocked.connect(_on_achievement_unlocked)

func _on_achievement_unlocked(id: String, title: String) -> void:
	var popup = _create_popup(title)
	container.add_child(popup)
	_animate_popup(popup)

func _create_popup(title: String) -> PanelContainer:
	var panel = PanelContainer.new()
	var margin = MarginContainer.new()
	var label = Label.new()
	
	label.text = "¡LOGRO DESBLOQUEADO!\n" + title
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	
	panel.add_child(margin)
	margin.add_child(label)
	
	# Basic Styling (could be improved with a theme)
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.1, 0.1, 0.9)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = Color("#C8A84B")
	style.corner_radius_top_left = 5
	style.corner_radius_top_right = 5
	style.corner_radius_bottom_left = 5
	style.corner_radius_bottom_right = 5
	panel.add_theme_stylebox_override("panel", style)
	
	return panel

func _animate_popup(popup: Control) -> void:
	popup.modulate.a = 0
	popup.scale = Vector2(0.8, 0.8)
	popup.pivot_offset = popup.size / 2
	
	var tween = create_tween().set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_property(popup, "modulate:a", 1.0, 0.4)
	tween.tween_property(popup, "scale", Vector2.ONE, 0.4)
	
	await get_tree().create_timer(3.0).timeout
	
	var fade = create_tween().set_parallel(true).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	fade.tween_property(popup, "modulate:a", 0.0, 0.4)
	fade.tween_property(popup, "scale", Vector2(0.8, 0.8), 0.4)
	fade.tween_callback(func():
		if is_instance_valid(popup):
			popup.queue_free()
	)
