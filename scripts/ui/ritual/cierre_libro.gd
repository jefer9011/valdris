extends Control
## El área de pulsación se conserva al iluminar la hebilla.
var boton: Button
var rotulo: String
static func montar(b: Button, texto := "Cerrar"):
	var pieza = load("res://scripts/ui/ritual/cierre_libro.gd").new()
	pieza.boton = b
	pieza.rotulo = texto
	b.add_child(pieza)
	pieza.mouse_filter = MOUSE_FILTER_IGNORE
	pieza.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	b.accessibility_name = texto + " · Esc"
	b.text = ""
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	for estado in ["normal","hover","pressed","focus","disabled"]:
		b.add_theme_stylebox_override(estado,StyleBoxEmpty.new())
	for s in [b.mouse_entered,b.mouse_exited,b.focus_entered,b.focus_exited,b.button_down,b.button_up]:
		s.connect(pieza.queue_redraw)

func _draw():
	var sobre := boton.is_hovered() or boton.has_focus()
	var oro := Color("ffe2a0") if sobre else Color("c29558")
	var y := 2. if boton.is_pressed() else 0.
	draw_set_transform(Vector2(0,y))
	var base := Rect2(3,3,size.x-6,size.y-7)
	var caja := RitualDesign.box(Color("492619") if sobre else Color("281914"),oro,1,0)
	caja.set_corner_radius_all(5)
	draw_style_box(caja,base)
	draw_rect(base.grow(-4),Color(oro,.4),false,1.)
	var centro := Vector2(29,size.y*.5)
	draw_arc(centro,13,0,TAU,36,Color(oro,.65),1.4,true)
	for s in [-1,1]:
		draw_line(centro-Vector2(6,s*6),centro+Vector2(6,s*6),oro,2.,true)
	draw_string(RitualDesign.heading_font(),Vector2(49,centro.y+7),rotulo,HORIZONTAL_ALIGNMENT_CENTER,size.x-115,22,Color("efdabc"))
	var tecla := Rect2(size.x-58,centro.y-13,41,26)
	draw_style_box(RitualDesign.box(Color("130e0c"),Color(oro,.6),1,0),tecla)
	draw_string(RitualDesign.heading_font(),tecla.position+Vector2(0,19),"Esc",HORIZONTAL_ALIGNMENT_CENTER,41,16,oro)
