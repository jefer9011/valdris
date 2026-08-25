extends CanvasLayer

## Modal para elegir entre 3 reliquias aleatorias.
## Aparece al vencer élites, eventos o jefes (fuera del combate).
## Señales:
signal relic_selected(relic: RelicData)
signal skip_pressed

var _background: ColorRect
var _main_layout: MarginContainer
var _title_lbl: RichTextLabel
var _relic_container: HBoxContainer
var _skip_btn: Button
var _skip_tip: Label

var _relics_offered: Array[RelicData] = []
var _selected_relic: RelicData = null

const CLEA_GOLD := Color(0.92, 0.76, 0.35, 1)

func _ready() -> void:
	layer = 110 # Por encima del DeckViewer si fuera necesario
	visible = false
	
	# Fondo Oscuro (Pantalla Completa)
	_background = ColorRect.new()
	_background.set_anchors_preset(Control.PRESET_FULL_RECT)
	_background.color = Color(0.05, 0.04, 0.03, 0.94)
	_background.modulate.a = 0
	add_child(_background)
	
	# Main Layout (Margins)
	_main_layout = MarginContainer.new()
	_main_layout.set_anchors_preset(Control.PRESET_FULL_RECT)
	_main_layout.add_theme_constant_override("margin_left", 80)
	_main_layout.add_theme_constant_override("margin_top", 80)
	_main_layout.add_theme_constant_override("margin_right", 80)
	_main_layout.add_theme_constant_override("margin_bottom", 80)
	_main_layout.modulate.a = 0
	add_child(_main_layout)
	
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 40)
	_main_layout.add_child(vbox)
	
	# Header
	var header = VBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	vbox.add_child(header)
	
	_title_lbl = RichTextLabel.new()
	_title_lbl.bbcode_enabled = true
	_title_lbl.fit_content = true
	_title_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	_title_lbl.add_theme_font_size_override("normal_font_size", 42)
	_title_lbl.add_theme_color_override("default_color", CLEA_GOLD)
	header.add_child(_title_lbl)
	
	var sep_style = StyleBoxLine.new()
	sep_style.color = CLEA_GOLD
	sep_style.color.a = 0.3
	sep_style.thickness = 2
	
	var sep = HSeparator.new()
	sep.add_theme_stylebox_override("separator", sep_style)
	header.add_child(sep)
	
	# RelicContainer (Content)
	var content_center = CenterContainer.new()
	content_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(content_center)
	
	_relic_container = HBoxContainer.new()
	_relic_container.add_theme_constant_override("separation", 40)
	content_center.add_child(_relic_container)
	
	# Footer
	var footer = VBoxContainer.new()
	footer.add_theme_constant_override("separation", 15)
	vbox.add_child(footer)
	
	var sep2 = HSeparator.new()
	sep2.add_theme_stylebox_override("separator", sep_style)
	footer.add_child(sep2)
	
	_skip_btn = Button.new()
	_skip_btn.custom_minimum_size = Vector2(350, 56)
	_skip_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_skip_btn.text = "RECHAZAR LA OFERTA"
	_skip_btn.pressed.connect(func():
		skip_pressed.emit()
		hide_modal()
	)
	footer.add_child(_skip_btn)
	
	_skip_tip = Label.new()
	_skip_tip.add_theme_font_size_override("font_size", 13)
	_skip_tip.add_theme_color_override("font_color", Color(0.6, 0.55, 0.45))
	_skip_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_skip_tip.text = "El silencio del desierto es el único testigo."
	footer.add_child(_skip_tip)

## Muestra el modal con 3 reliquias aleatorias.
func show_modal(source: String = "elite") -> void:
	# Limpiar ofertas previas
	for child in _relic_container.get_children():
		child.queue_free()
	_relics_offered.clear()
	_selected_relic = null
	
	var is_madness = RunState.player_current_sanity < 25
	var title_text = ""
	
	match source:
		"boss":
			title_text = "EL TRIUNFO DEL MARTIRIO" if is_madness else "RECOMPENSA DEL JEFE"
		"elite":
			title_text = "DESPOJOS DE LA BATALLA" if not is_madness else "DESPOJOS DE LA CARNICERÍA"
		"event":
			title_text = "UNA TENTACIÓN INESPERADA" if not is_madness else "UN REGALO DEL ABISMO"
		_:
			title_text = "ELIGE TU CARGA"

	if is_madness:
		_title_lbl.text = "[center][shake rate=30.0 level=8]%s[/shake][/center]" % title_text
		_title_lbl.add_theme_color_override("default_color", Color("#A53D3D"))
		_skip_btn.text = "HUIR DE LA TENTACIÓN"
	else:
		_title_lbl.text = "[center]%s[/center]" % title_text
		_title_lbl.add_theme_color_override("default_color", CLEA_GOLD)
		_skip_btn.text = "RECHAZAR LA OFERTA"
	
	# Pool — 'offered' evita repetir la misma reliquia dentro de este modal
	var pool = RelicPoolManager
	var offered: Array = []
	for i in range(3):
		var relic = pool.get_random_relic(offered)
		if relic == null: break
		offered.append(relic)
		_relics_offered.append(relic)
		_add_relic_option(relic)
	
	visible = true
	var tween = create_tween().set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUINT)
	tween.tween_property(_background, "modulate:a", 1.0, 0.4)
	tween.tween_property(_main_layout, "modulate:a", 1.0, 0.4)
	
	_main_layout.scale = Vector2(0.98, 0.98)
	_main_layout.pivot_offset = get_viewport().get_visible_rect().size / 2
	tween.tween_property(_main_layout, "scale", Vector2.ONE, 0.5)

func _add_relic_option(relic: RelicData) -> void:
	var panel = PanelContainer.new()
	panel.set_script(preload("res://scripts/ui/components/relic_option_panel.gd"))
	_relic_container.add_child(panel)
	panel.setup(relic)
	panel.selected.connect(_on_relic_selected.bind(relic))

func _on_relic_selected(relic: RelicData) -> void:
	if _selected_relic != null: return
	_selected_relic = relic
	relic_selected.emit(relic)
	
	for child in _relic_container.get_children():
		if child.has_method("is_selected") and not child.is_selected(relic):
			create_tween().tween_property(child, "modulate:a", 0.05, 0.3)
			child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	await get_tree().create_timer(0.6).timeout
	hide_modal()

func hide_modal() -> void:
	var tween = create_tween().set_parallel(true).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_background, "modulate:a", 0.0, 0.3)
	tween.tween_property(_main_layout, "modulate:a", 0.0, 0.3)
	await tween.finished
	visible = false
