extends RefCounted
const E = preload("res://scripts/cards/escuela.gd")
const Laton = preload("res://scripts/ui/laton_carta.gd")
const ORO = Color("b68b51")
const SOMBRA = Color("684832")

static func montar(frame: Control):
	var piso := ColorRect.new()
	piso.material = ShaderMaterial.new()
	piso.material.shader = preload("res://scripts/ui/ritual/mesa_mazo.gdshader")
	frame.add_child(piso)
	frame.move_child(piso,0)
	piso.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	piso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var orla := Control.new()
	orla.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(orla)
	orla.draw.connect(_dibujar.bind(orla))
	frame.move_child(orla,1)

static func _dibujar(n:Control):
	for y in [110,945]:
		n.draw_line(Vector2(46,y),Vector2(1786,y),SOMBRA,1.)
		for x in [47,946,1785]: Laton.rombo(n,Vector2(x,y),Vector2(5,7),ORO)
	for x in [942,949]:
		n.draw_line(Vector2(x,138),Vector2(x,914),SOMBRA,1.)
	for y in [138,914,526]:
		Laton.rombo(n,Vector2(945.5,y),Vector2(6,14),ORO)
		Laton.rombo(n,Vector2(945.5,y),Vector2(3,9),SOMBRA)
	for y in [188,844]: n.draw_line(Vector2(50,y),Vector2(923,y),ORO,1.)
	for x in [32,1800]:
		for y in [32,950]:
			n.draw_set_transform(Vector2(x,y),0,Vector2(signf(916.-x),signf(491.-y)))
			n.draw_polyline(PackedVector2Array([Vector2(0,60),Vector2(0,18),Vector2(18,0),Vector2(60,0)]),ORO,1.6,true)
			Laton.rombo(n,Vector2(5,5),Vector2(5,7),ORO)

static func filtro(i: int, activo: bool, elegir: Callable, cantidad := -1) -> Button:
	var b := Button.new()
	var color: Color = E.INK[i] if i >= 0 else RitualDesign.GOLD
	var nombre: String = E.NAMES[i] if i >= 0 else "Todas"
	var grande := cantidad >= 0
	b.name = "Filtro" + nombre
	b.accessibility_name = nombre + (" · %d cartas" % cantidad if grande else "")
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.toggle_mode = true
	b.button_pressed = activo
	b.pressed.connect(elegir.bind(i))
	var ancho: int = (426 if grande else (73 if i < 0 else [67,115,106,118,109][i]))
	b.custom_minimum_size = Vector2(ancho,61 if grande else 40)
	for estado in ["normal","hover","pressed","hover_pressed","focus"]:
		var seleccionado: bool = estado.contains("pressed")
		var luz: bool = estado!="normal"
		var fondo := Color(color,.14 if seleccionado else .06 if luz else 0.)
		if estado=="focus": fondo = Color.TRANSPARENT
		var borde := Color(color,.83 if luz else 0.)
		var caja := RitualDesign.box(fondo,borde,1,0)
		caja.set_corner_radius_all(4)
		b.add_theme_stylebox_override(estado,caja)
	b.draw.connect(func():
		var centro := b.size.y*.5
		var x := 68 if grande else 34 if i>=0 else 0
		var font := RitualDesign.heading_font()
		b.draw_string(font,Vector2(x,centro+(8 if grande else 6)),nombre,HORIZONTAL_ALIGNMENT_LEFT if i>=0 else HORIZONTAL_ALIGNMENT_CENTER,ancho-x,24 if grande else 17,color)
		if grande:
			b.draw_string(font,Vector2(0,centro+8),str(cantidad),HORIZONTAL_ALIGNMENT_RIGHT,ancho-14,24,RitualDesign.IVORY)
		if i >= 0: E.pintar(b,Vector2(27 if grande else 17,centro),19 if grande else 12,i,false,not grande)
	)
	return b

static func resumen(caja:VBoxContainer, cartas:Array, pila:String, elegida:int, elegir:Callable):
	var total := [0,0,0,0,0]
	for carta in cartas: total[E.grupo(carta.id)] += 1
	var margen := Control.new()
	margen.custom_minimum_size.y = 54
	caja.add_child(margen)
	caja.add_child(RitualDesign.label("COMPOSICIÓN   ·   "+pila,16,ORO))
	caja.add_child(RitualDesign.label("Escuelas",36,RitualDesign.IVORY,true))
	for i in total.size():
		var fila := filtro(i,i == elegida,elegir,total[i])
		fila.modulate.a = 1. if total[i] or i == elegida else .56
		caja.add_child(fila)
		var linea := ColorRect.new()
		linea.color = SOMBRA
		linea.custom_minimum_size.y = 1
		caja.add_child(linea)
	var ayuda := RitualDesign.label("Elige una escuela para filtrar la pila. Vuelve a pulsarla para ver todas las cartas.",20,Color("c2aa89"),true)
	ayuda.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caja.add_child(ayuda)

static func reversos() -> Control:
	var pila := Control.new()
	pila.custom_minimum_size = Vector2(350,515)
	pila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 3:
		var dorso := preload("res://scripts/ui/tapa_visor.gd").new()
		dorso.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dorso.size = Vector2(1220,846)
		dorso.pivot_offset = Vector2(915,423)
		dorso.position = pila.custom_minimum_size*.5-dorso.pivot_offset + Vector2((i-1)*9.,(1-i)*5.)
		dorso.rotation = [-.119,-.049,.035][i]
		dorso.scale = Vector2.ONE*.5
		dorso.modulate = Color.WHITE * (.62+i*.19)
		dorso.modulate.a = 1.
		pila.add_child(dorso)
	return pila
