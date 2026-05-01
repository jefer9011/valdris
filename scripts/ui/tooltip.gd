class_name Tooltip
extends PanelContainer

const SCALE_FACTOR := 1.25

@onready var title_label: Label = $Margin/HBox/VBox/Title
@onready var content_label: RichTextLabel = $Margin/HBox/VBox/Content
@onready var icon_label: Label = $Margin/HBox/Icon

enum Style { LORE, MECHANIC, STATE, BLOCK }

func _ready() -> void:
	mouse_filter = MouseFilter.MOUSE_FILTER_IGNORE
	hide()
	
	# Escalar dimensiones base
	custom_minimum_size = Vector2(210, 0) * SCALE_FACTOR
	var margin_node = $Margin
	margin_node.add_theme_constant_override("margin_left", 8 * SCALE_FACTOR)
	margin_node.add_theme_constant_override("margin_top", 2 * SCALE_FACTOR)
	margin_node.add_theme_constant_override("margin_right", 8 * SCALE_FACTOR)
	margin_node.add_theme_constant_override("margin_bottom", 6 * SCALE_FACTOR)
	$Margin/HBox.add_theme_constant_override("separation", 8 * SCALE_FACTOR)
	$Margin/HBox/VBox.add_theme_constant_override("separation", 1 * SCALE_FACTOR)

func display(title: String, content: String, target_pos: Vector2, style: Style = Style.MECHANIC, is_anchored_left: bool = false) -> void:
	title_label.text = title
	
	# Quitamos la cursiva automática para que el lore se vea más limpio/pequeño
	content_label.text = content
	
	title_label.visible = not title.is_empty()
	
	_apply_style(style, is_anchored_left)
	
	# Forzar colapso total de la caja antes de mostrarla
	reset_size()
	
	# Animación
	modulate.a = 0
	global_position = target_pos
	show()
	
	var tween = create_tween()
	var slide_offset = (-10 if is_anchored_left else 10) * SCALE_FACTOR
	global_position.x += slide_offset
	tween.tween_property(self, "global_position:x", target_pos.x, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(self, "modulate:a", 1.0, 0.15)

func _apply_style(style: Style, is_anchored_left: bool) -> void:
	var sb: StyleBoxFlat = get_theme_stylebox("panel").duplicate()
	var radius = 8 * SCALE_FACTOR
	
	if is_anchored_left:
		sb.border_width_left = 0
		sb.border_width_right = 2 * SCALE_FACTOR
		sb.corner_radius_top_left = radius
		sb.corner_radius_bottom_left = radius
		sb.corner_radius_top_right = 0
		sb.corner_radius_bottom_right = 0
	else:
		sb.border_width_left = 2 * SCALE_FACTOR
		sb.border_width_right = 0
		sb.corner_radius_top_left = 0
		sb.corner_radius_bottom_left = 0
		sb.corner_radius_top_right = radius
		sb.corner_radius_bottom_right = radius
	
	# Clonar LabelSettings para el icono y título
	icon_label.label_settings = icon_label.label_settings.duplicate()
	title_label.label_settings = title_label.label_settings.duplicate()
	
	icon_label.label_settings.font_size = 12 * SCALE_FACTOR
	title_label.label_settings.font_size = 12 * SCALE_FACTOR

	match style:
		Style.LORE:
			sb.border_color = Color(0.7, 0.6, 0.4, 0.3)
			icon_label.text = "📖"
			icon_label.label_settings.font_color = Color(0.7, 0.6, 0.4, 0.8)
			title_label.label_settings.font_color = Color(0.7, 0.6, 0.4, 0.9)
			content_label.add_theme_font_size_override("normal_font_size", 11 * SCALE_FACTOR)
			content_label.add_theme_color_override("default_color", Color(0.7, 0.65, 0.55, 0.8))
		Style.MECHANIC:
			sb.border_color = Color(0.784, 0.659, 0.294, 0.8)
			icon_label.text = "📜"
			icon_label.label_settings.font_color = Color(0.78, 0.66, 0.29, 1)
			title_label.label_settings.font_color = Color(0.784, 0.659, 0.294, 1)
			content_label.add_theme_font_size_override("normal_font_size", 12 * SCALE_FACTOR)
			content_label.add_theme_color_override("default_color", Color(0.86, 0.83, 0.75, 1))
		Style.STATE:
			sb.border_color = Color(0.8, 0.3, 0.3, 0.8)
			icon_label.text = "💢"
			icon_label.label_settings.font_color = Color(0.8, 0.3, 0.3, 1)
			title_label.label_settings.font_color = Color(0.8, 0.3, 0.3, 1)
			content_label.add_theme_font_size_override("normal_font_size", 12 * SCALE_FACTOR)
			content_label.add_theme_color_override("default_color", Color(0.9, 0.8, 0.8, 1))
		Style.BLOCK:
			sb.border_color = Color(0.25, 0.5, 0.88, 0.8) # Azul
			icon_label.text = "🛡️"
			icon_label.label_settings.font_color = Color(0.25, 0.5, 0.88, 1)
			title_label.label_settings.font_color = Color(0.25, 0.5, 0.88, 1)
			content_label.add_theme_font_size_override("normal_font_size", 12 * SCALE_FACTOR)
			content_label.add_theme_color_override("default_color", Color(0.8, 0.9, 1.0, 1))

	add_theme_stylebox_override("panel", sb)
