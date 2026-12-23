class_name RelicBar
extends VBoxContainer
## Columna de reliquias (parte superior izquierda). Muestra un icono 48×48
## por cada reliquia activa, apiladas verticalmente.
const _ICON_SIZE := Vector2(48, 48)
const _SEPARATION := 6

var horizontal_icons:=false
var rack:GridContainer
var _icon_nodes: Dictionary = {}   # relic_id → Panel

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

func _on_relic_added(relic: RelicData) -> void:
	_build_icon(relic)

func _on_relic_removed(relic_id: String) -> void:
	if _icon_nodes.has(relic_id):
		_icon_nodes[relic_id].queue_free()
		_icon_nodes.erase(relic_id)

func _build_icon(relic: RelicData) -> void:
	var panel := Panel.new()
	panel.custom_minimum_size = _ICON_SIZE
	panel.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	var circle := ShaderMaterial.new()
	circle.shader = preload("res://shaders/ui/relic_circle.gdshader")

	if relic.icon:
		var tex := TextureRect.new()
		tex.texture = relic.icon
		tex.material = circle
		tex.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex.set_anchors_preset(Control.PRESET_FULL_RECT)
		tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(tex)
	else:
		var ph := ColorRect.new()
		ph.material = circle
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
	var body := relic.description
	var tone := UITokens.CAT_FAITH
	for word in ["Fuerza","Bloqueo","Vulnerable","Cordura","daño"]:
		if body.findn(word)>=0:
			tone = KeywordRegistry.accent_color(word)
			break
	var info := TooltipData.new(relic.relic_name,body,tone,"relic")
	info.lore = relic.flavor_text
	if body.findn("Fuerza")>=0: info.define("Fuerza")
	TooltipManager.request(panel,info)

func _on_hover_exit(panel: Panel) -> void:
	TooltipManager.dismiss(panel)

func _rarity_color(rarity: int) -> Color:
	match rarity:
		RelicData.Rarity.COMUN:       return Color(0.70, 0.68, 0.65)
		RelicData.Rarity.POCO_COMUN:  return Color(0.15, 0.75, 0.30)
		RelicData.Rarity.RARA:        return Color(0.35, 0.55, 1.00)
		RelicData.Rarity.JEFE:        return Color(0.80, 0.10, 0.90)
		RelicData.Rarity.TIENDA:      return Color(0.90, 0.75, 0.15)
	return Color(0.4, 0.4, 0.4)
