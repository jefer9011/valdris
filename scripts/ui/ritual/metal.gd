extends RefCounted
## Paleta, botones y tipografía del combate del Anillo Verde.
const IVORY=Color("f6deb4")
const GOLD=Color("ca9b59")
const LINE=Color("967243")
const BLACK=Color("130f11ef")
const WINE=Color("531e1c")
const HEIGHT=42
const FONT=18
const TAG_WIDTH=230
static func button(node:Button,primary:bool=false):
	node.add_theme_font_override("font",RitualDesign.heading_font())
	preload("res://scripts/ui/ritual/firmamento.gd").mount(node,14.)
	node.get_node("Firmamento").strength=.45
	node.get_node("Firmamento").modulate.a=.20
	node.add_theme_font_size_override("font_size",20 if primary else FONT)
	node.custom_minimum_size=Vector2.ZERO
	node.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	for state in ["normal","hover","pressed","focus","disabled"]:
		var fill:=WINE if primary else Color("1c1514ed")
		if state=="hover":fill=fill.lightened(.105)
		if state=="pressed":fill=fill.darkened(.28)
		if state=="disabled":fill=Color("171417")
		if state=="focus":fill=Color.TRANSPARENT
		var edge:=IVORY if state in ["hover","focus"] else (GOLD if primary else LINE)
		var box:=RitualDesign.box(fill,edge,2 if state=="focus" else 1,4)
		box.set_corner_radius_all(2)
		node.add_theme_stylebox_override(state,box)
	for key in ["font_color","font_pressed_color","font_focus_color","font_hover_color"]:
		node.add_theme_color_override(key,IVORY)
	node.add_theme_color_override("font_disabled_color",Color("a69989"))
