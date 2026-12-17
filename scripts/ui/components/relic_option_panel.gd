class_name RelicOptionPanel
extends PanelContainer

## Panel que muestra una reliquia individual en el modal de selección.
## Emite 'selected' cuando el jugador hace clic en el botón de recooger.

signal selected

var _relic_data: RelicData = null
var _icon_rect: TextureRect
var _name_lbl: RichTextLabel
var _rarity_lbl: Label
var _desc_lbl: Label
var _flavor_lbl: RichTextLabel
var _select_btn: Button
var _bg_style: StyleBoxFlat

func _ready() -> void:
	# Crear estilo de fondo (Altar de Piedra)
	_bg_style = RitualDesign.box(RitualDesign.STONE, RitualDesign.BRONZE, 1, 20)
	_bg_style.bg_color = Color(0.08, 0.08, 0.08, 0.9)
	_bg_style.border_width_left = 2
	_bg_style.border_width_right = 2
	_bg_style.border_width_top = 2
	_bg_style.border_width_bottom = 2
	_bg_style.border_color = Color("#C8A84B", 0.3) # Dorado pálido tenue por defecto
	_bg_style.corner_radius_top_left = 4
	_bg_style.corner_radius_top_right = 4
	_bg_style.corner_radius_bottom_left = 4
	_bg_style.corner_radius_bottom_right = 4
	_bg_style.content_margin_left = 16
	_bg_style.content_margin_right = 16
	_bg_style.content_margin_top = 16
	_bg_style.content_margin_bottom = 16
	add_theme_stylebox_override("panel", _bg_style)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	add_child(vbox)
	
	_icon_rect = TextureRect.new()
	_icon_rect.custom_minimum_size = Vector2(140, 140)
	_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	vbox.add_child(_icon_rect)
	
	var sep1 = HSeparator.new()
	vbox.add_child(sep1)
	
	_name_lbl = RichTextLabel.new()
	_name_lbl.bbcode_enabled = true
	_name_lbl.fit_content = true
	_name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name_lbl.add_theme_font_size_override("normal_font_size", 24)
	_name_lbl.add_theme_font_override("normal_font", RitualDesign.heading_font())
	vbox.add_child(_name_lbl)
	
	_rarity_lbl = Label.new()
	_rarity_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rarity_lbl.add_theme_font_size_override("font_size", 12)
	vbox.add_child(_rarity_lbl)
	
	_desc_lbl = Label.new()
	_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc_lbl.add_theme_font_size_override("font_size", 18)
	_desc_lbl.custom_minimum_size = Vector2(270, 105)
	vbox.add_child(_desc_lbl)
	
	_flavor_lbl = RichTextLabel.new()
	_flavor_lbl.bbcode_enabled = true
	_flavor_lbl.fit_content = true
	_flavor_lbl.add_theme_font_size_override("normal_font_size", 15)
	_flavor_lbl.add_theme_color_override("default_color", RitualDesign.MUTED)
	vbox.add_child(_flavor_lbl)
	
	# Espaciador para empujar el botón al fondo
	var spacer = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(spacer)
	
	_select_btn = Button.new()
	_select_btn.custom_minimum_size = Vector2(0, 44)
	_select_btn.text = "RECOGER"
	_select_btn.theme_type_variation = "RitualPrimary"
	_select_btn.pressed.connect(func():
		_select_btn.disabled = true
		_select_btn.text = "RECOGIDA"
		selected.emit()
	)
	vbox.add_child(_select_btn)
	if RunState.letania:
		_select_btn.text="Recoger"
		preload("res://scripts/ui/ritual/metal.gd").button(_select_btn,true)
		_select_btn.custom_minimum_size.y=50

	# Asegurar que el panel se expanda verticalmente para que el spacer funcione
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(320, 520) # Altura mínima consistente

	# Hover effects
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)

func _on_mouse_entered() -> void:
	var tween = create_tween()
	tween.tween_property(_bg_style, "border_color:a", 1.0, 0.2)
	tween.parallel().tween_property(_bg_style, "bg_color", Color(0.12, 0.12, 0.12, 0.95), 0.2)

func _on_mouse_exited() -> void:
	var tween = create_tween()
	tween.tween_property(_bg_style, "border_color:a", 0.3, 0.2)
	tween.parallel().tween_property(_bg_style, "bg_color", Color(0.08, 0.08, 0.08, 0.9), 0.2)

## Configura el panel con los datos de una reliquia.
func setup(relic: RelicData) -> void:
	_relic_data = relic
	
	# Detectar estado de locura para efectos visuales
	var is_madness = RunState.player_current_sanity < 25
	
	var name_text = relic.relic_name.to_upper()
	if is_madness or relic.is_cursed:
		name_text = "[center]%s[/center]" % name_text
	else:
		name_text = "[center]%s[/center]" % name_text
		
	_name_lbl.text = name_text
	_rarity_lbl.text = _rarity_text(relic.rarity) + (" — MALDITA" if relic.is_cursed else "")
	_rarity_lbl.add_theme_color_override("font_color", _rarity_color(relic.rarity))
	_desc_lbl.text = relic.description
	
	var flavor = relic.flavor_text
	if flavor != "":
		_flavor_lbl.text = "[center][i]%s[/i][/center]" % flavor
		_flavor_lbl.visible = true
	else:
		_flavor_lbl.visible = false
	
	# Bordes especiales para reliquias malditas o locura
	if relic.is_cursed:
		_bg_style.border_color = Color("#A53D3D", 0.6) # Rojo oscuro para malditas
	elif is_madness:
		_bg_style.border_color = Color("#A53D3D", 0.4)
	else:
		_bg_style.border_color = Color("#C8A84B", 0.3)
	
	if relic.icon:
		_icon_rect.texture = relic.icon
		_icon_rect.visible = true
	else:
		_icon_rect.visible = false

## Devuelve true si este panel muestra la reliquia dada.
func is_selected(relic: RelicData) -> bool:
	return _relic_data == relic

func _rarity_text(rarity: int) -> String:
	match rarity:
		RelicData.Rarity.COMUN:      return "Común"
		RelicData.Rarity.POCO_COMUN: return "Poco Común"
		RelicData.Rarity.RARA:       return "Rara"
		RelicData.Rarity.JEFE:       return "Jefe"
		RelicData.Rarity.TIENDA:     return "Tienda"
	return ""

func _rarity_color(rarity: int) -> Color:
	match rarity:
		RelicData.Rarity.COMUN:      return RitualDesign.MUTED
		RelicData.Rarity.POCO_COMUN: return Color("#9CBB94")
		RelicData.Rarity.RARA:       return Color("#A3BDD1")
		RelicData.Rarity.JEFE:       return Color("#BEA6C7")
		RelicData.Rarity.TIENDA:     return Color(0.70, 0.60, 0.10)
	return Color(0.3, 0.3, 0.3)
