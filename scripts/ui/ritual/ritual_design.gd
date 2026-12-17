class_name RitualDesign
extends RefCounted
## Tema compartido del piloto. Se puede extender al resto de Valdris sin duplicar estilos.
const INK := Color("#101211")
const STONE := Color("#191C19")
const IVORY := Color("#E6DFCC")
const MUTED := Color("#B6B19F")
const BRONZE := Color("#746447")
const GOLD := Color("#C8AC69")
const BLOOD := Color("#D39182")
static var _theme: Theme
static var _serif: SystemFont

static func heading_font() -> Font:
	if not _serif:
		_serif = SystemFont.new()
		_serif.font_names = PackedStringArray(["Georgia", "Liberation Serif", "DejaVu Serif"])
	return _serif

static func box(fill: Color, edge: Color, width: int = 1, padding: int = 18) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(width)
	style.set_content_margin_all(padding)
	return style

static func panel_style() -> StyleBoxFlat:
	var style := box(INK, BRONZE)
	style.shadow_color = Color(0, 0, 0, 0.55)
	style.shadow_size = 24
	return style

static func get_theme() -> Theme:
	if _theme: return _theme
	_theme = Theme.new()
	_theme.default_font_size = 18
	_theme.set_color("font_color", "Label", IVORY)
	_theme.set_color("default_color", "RichTextLabel", IVORY)
	_theme.set_constant("line_separation", "RichTextLabel", 8)
	_theme.set_stylebox("panel", "PanelContainer", panel_style())
	for variant in ["RitualChoice", "RitualPrimary", "RitualDanger", "RitualSecondary"]:
		_theme.set_type_variation(variant, "Button")
		var edge := BLOOD.darkened(0.4) if variant == "RitualDanger" else BRONZE
		var fill := Color("#24271F") if variant == "RitualPrimary" else STONE
		_theme.set_stylebox("normal", variant, box(fill, edge))
		var hover := box(Color("#2C3026"), BLOOD if variant == "RitualDanger" else GOLD)
		hover.border_width_left = 3
		_theme.set_stylebox("hover", variant, hover)
		_theme.set_stylebox("pressed", variant, box(Color("#0C100E"), GOLD))
		_theme.set_stylebox("disabled", variant, box(Color("#141714"), Color("#373B32")))
		var focus := box(Color(0,0,0,0), GOLD, 2)
		focus.draw_center = false
		_theme.set_stylebox("focus", variant, focus)
		_theme.set_color("font_color", variant, IVORY)
		_theme.set_color("font_hover_color", variant, Color("#FFF2C9"))
		_theme.set_color("font_pressed_color", variant, GOLD)
		_theme.set_color("font_disabled_color", variant, Color("#777B70"))
		_theme.set_font_size("font_size", variant, 18)
	_theme.set_stylebox("grabber", "VScrollBar", box(BRONZE, BRONZE, 0, 3))
	_theme.set_stylebox("grabber_highlight", "VScrollBar", box(GOLD, GOLD, 0, 3))
	_theme.set_stylebox("scroll", "VScrollBar", box(INK, INK, 0, 3))
	_theme.set_stylebox("normal", "LineEdit", box(INK, BRONZE, 1, 14))
	_theme.set_stylebox("focus", "LineEdit", box(Color(0,0,0,0), GOLD, 2, 14))
	_theme.set_color("font_color", "LineEdit", IVORY)
	_theme.set_color("font_placeholder_color", "LineEdit", MUTED)
	return _theme

static func label(text: String, font_size: int, color: Color = IVORY, ceremonial: bool = false) -> Label:
	var item := Label.new()
	item.text = text
	item.add_theme_font_size_override("font_size", font_size)
	item.add_theme_color_override("font_color", color)
	if ceremonial: item.add_theme_font_override("font", heading_font())
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return item

static func reading_panel(accent:Color, padding:int) -> StyleBoxFlat:
	var panel:=box(Color("100e18db"),Color(accent,.39),1,padding)
	panel.set_corner_radius_all(9)
	panel.shadow_size=18
	panel.shadow_color=Color("08051189")
	panel.shadow_offset=Vector2(0,3)
	panel.border_width_top=2
	return panel

static func tooltip_panel(accent:Color)->StyleBoxFlat:
	var panel:=reading_panel(accent,10)
	panel.bg_color=Color("0d0b15b8")
	panel.set_border_width_all(0)
	panel.border_width_left=2
	panel.shadow_size=8
	return panel

static func reading_text(label:RichTextLabel) -> void:
	label.add_theme_font_override("normal_font",ThemeDB.fallback_font)
	label.add_theme_font_size_override("normal_font_size",22)
	label.add_theme_constant_override("line_spacing",4)
	label.add_theme_color_override("default_color",Color("fff4e3"))
