class_name RelicBar
extends VBoxContainer
## Columna de reliquias (parte superior izquierda). Muestra un icono 48×48
## por cada reliquia activa, apiladas verticalmente.
## Hover: aplica ui_blur.gdshader al icono y muestra un tooltip personalizado.
## El tooltip se añade al padre (CanvasLayer) para que no interfiera con el
## layout vertical del VBoxContainer.

const _ICON_SIZE := Vector2(48, 48)
const _SEPARATION := 6

var _blur_shader: Shader = preload("res://shaders/ui_blur.gdshader")
var horizontal_icons:=false
var rack:GridContainer
var _icon_nodes: Dictionary = {}   # relic_id → Panel
var _tooltip_panel: PanelContainer = null

func _ready() -> void:
	add_theme_constant_override("separation", _SEPARATION)
	if horizontal_icons:
		rack=GridContainer.new()
		rack.columns=4
		rack.add_theme_constant_override("h_separation",9)
		add_child(rack)
	RelicManager.relic_added.connect(_on_relic_added)
	RelicManager.relic_removed.connect(_on_relic_removed)
	for relic in RelicManager.active_relics:
		_build_icon(relic)
	# Construir el tooltip después de que el padre termine de configurarse.
	call_deferred("_build_tooltip_panel")

func _exit_tree() -> void:
	# Limpiar el tooltip cuando la barra se elimina de la escena.
	if is_instance_valid(_tooltip_panel):
		_tooltip_panel.queue_free()

# === Señales del RelicManager ===

func _on_relic_added(relic: RelicData) -> void:
	_build_icon(relic)

func _on_relic_removed(relic_id: String) -> void:
	if _icon_nodes.has(relic_id):
		_icon_nodes[relic_id].queue_free()
		_icon_nodes.erase(relic_id)
	if is_instance_valid(_tooltip_panel):
		_tooltip_panel.hide()

# === Tooltip personalizado ===

func _build_tooltip_panel() -> void:
	if _tooltip_panel != null:
		return
	_tooltip_panel = PanelContainer.new()
	_tooltip_panel.theme = RitualDesign.get_theme()
	_tooltip_panel.top_level = true
	_tooltip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip_panel.z_index = 200
	_tooltip_panel.visible = false
	_tooltip_panel.custom_minimum_size = Vector2(240, 0)
	
	var parent = get_parent()
	while parent is Control: parent = parent.get_parent()
	if parent and is_inside_tree():
		parent.add_child(_tooltip_panel)

func _show_tooltip(relic: RelicData, icon_panel: Panel) -> void:
	if not is_instance_valid(_tooltip_panel):
		return

	for child in _tooltip_panel.get_children():
		child.queue_free()

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	_tooltip_panel.add_child(vbox)

	var name_lbl := Label.new()
	name_lbl.text = relic.relic_name + (" [MALDITA]" if relic.is_cursed else "")
	name_lbl.add_theme_font_size_override("font_size", 18)
	name_lbl.add_theme_color_override("font_color", _rarity_color(relic.rarity))
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(name_lbl)

	var desc_lbl := Label.new()
	desc_lbl.text = relic.description
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.custom_minimum_size = Vector2(220, 0)
	desc_lbl.add_theme_font_size_override("font_size", 16)
	desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(desc_lbl)

	if relic.flavor_text != "":
		var flavor_lbl := Label.new()
		flavor_lbl.text = relic.flavor_text
		flavor_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		flavor_lbl.custom_minimum_size = Vector2(220, 0)
		flavor_lbl.add_theme_font_size_override("font_size", 11)
		flavor_lbl.add_theme_color_override("font_color", Color(0.65, 0.60, 0.50))
		flavor_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(flavor_lbl)

	await get_tree().process_frame
	if not is_instance_valid(_tooltip_panel):
		return

	# Con top_level=true, la posición es relativa al viewport.
	# get_global_rect() nos da la posición del icono en el viewport.
	var icon_rect := icon_panel.get_global_rect()
	_tooltip_panel.position = Vector2(icon_rect.position.x, icon_rect.end.y + 6)
	_tooltip_panel.show()

# === Construcción de iconos ===

func _build_icon(relic: RelicData) -> void:
	var panel := Panel.new()
	panel.custom_minimum_size = _ICON_SIZE

	if relic.icon:
		var tex := TextureRect.new()
		tex.texture = relic.icon
		tex.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex.set_anchors_preset(Control.PRESET_FULL_RECT)
		tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(tex)
	else:
		var ph := ColorRect.new()
		ph.color = _rarity_color(relic.rarity)
		ph.set_anchors_preset(Control.PRESET_FULL_RECT)
		ph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(ph)

		var abbr := Label.new()
		abbr.text = relic.relic_name.left(3).to_upper()
		abbr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		abbr.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		abbr.set_anchors_preset(Control.PRESET_FULL_RECT)
		abbr.add_theme_font_size_override("font_size", 9)
		abbr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(abbr)

	if relic.is_cursed:
		var dot := ColorRect.new()
		dot.color = Color(0.8, 0.0, 0.8)
		dot.size = Vector2(8, 8)
		dot.position = Vector2(_ICON_SIZE.x - 10, 2)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(dot)

	panel.mouse_entered.connect(_on_hover_enter.bind(panel, relic))
	panel.mouse_exited.connect(_on_hover_exit.bind(panel))

	if rack: rack.add_child(panel)
	else: add_child(panel)
	_icon_nodes[relic.id] = panel

# === Hover ===

func _on_hover_enter(panel: Panel, relic: RelicData) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = _blur_shader
	panel.material = mat
	_show_tooltip(relic, panel)

func _on_hover_exit(panel: Panel) -> void:
	panel.material = null
	if is_instance_valid(_tooltip_panel):
		_tooltip_panel.hide()

# === Utilidades ===

func _rarity_color(rarity: int) -> Color:
	match rarity:
		RelicData.Rarity.COMUN:       return Color(0.70, 0.68, 0.65)
		RelicData.Rarity.POCO_COMUN:  return Color(0.15, 0.75, 0.30)
		RelicData.Rarity.RARA:        return Color(0.35, 0.55, 1.00)
		RelicData.Rarity.JEFE:        return Color(0.80, 0.10, 0.90)
		RelicData.Rarity.TIENDA:      return Color(0.90, 0.75, 0.15)
	return Color(0.4, 0.4, 0.4)
