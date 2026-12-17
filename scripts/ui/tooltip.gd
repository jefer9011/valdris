class_name Tooltip
extends PanelContainer

const SCALE_FACTOR := 0.55

@onready var title_label: Label = $Margin/HBox/VBox/Title
@onready var content_label: RichTextLabel = $Margin/HBox/VBox/Content
@onready var icon_label: Label = $Margin/HBox/Icon

var _display_tween: Tween

enum Style { LORE, MECHANIC, STATE, BLOCK }

func _ready() -> void:
	theme = RitualDesign.get_theme()
	preload("res://scripts/ui/ritual/firmamento.gd").mount(self,28.)
	mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	mouse_filter = MouseFilter.MOUSE_FILTER_IGNORE
	hide()
	
	# Escalar dimensiones base
	custom_minimum_size = Vector2(342, 0)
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
	
func _apply_style(style: Style, _is_anchored_left: bool) -> void:
	var accent := RitualDesign.GOLD
	if style == Style.STATE: accent = RitualDesign.BLOOD
	elif style == Style.BLOCK: accent = Color("#9CB8C6")
	elif style == Style.LORE: accent = RitualDesign.MUTED
	var box := RitualDesign.reading_panel(accent,13)
	add_theme_stylebox_override("panel",box)
	icon_label.label_settings = icon_label.label_settings.duplicate()
	title_label.label_settings = title_label.label_settings.duplicate()
	icon_label.visible=not title_label.text.is_empty()
	icon_label.text = "✦"
	title_label.label_settings.font=RitualDesign.heading_font()
	
	icon_label.label_settings.font_color = accent
	icon_label.label_settings.font_size = 16
	title_label.label_settings.font_color = accent.lightened(.25)
	title_label.label_settings.font_size = 23
	RitualDesign.reading_text(content_label)

func settle_position(point: Vector2) -> void:
	if _display_tween and _display_tween.is_valid(): _display_tween.kill()
	global_position = point
	_display_tween = create_tween()
	_display_tween.tween_property(self, "modulate:a", 1.0, 0.10)
