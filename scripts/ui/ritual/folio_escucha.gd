extends CanvasLayer
## La misma lámina en la expedición y en el ensayo. No administra la partida.
signal elegido(indice: int)
const ORO := Color("e0bc7d")
const PAPEL := Color("f6ead7")
const TINTA := Color("0c0b12")
const SECCIONES := ["Recuerdos", "Vínculo", "Testimonio", "El último nudo", "El revés", "Rescate"]
const INICIOS := [0, 5, 6, 9, 10, 11]
const ROMANOS := ["I","II","III","IV","V"]
const ROSTROS := ["La Custodia","La Acreedora","La Confidente"]
const Velo = preload("res://scripts/combat/velo_reves.gd")
var hojas: Array = []
var pagina := 0
var volver: Button
var fondo: ColorRect
var lienzo: Control
var texto: VBoxContainer
var opciones: Array[Button] = []
var accesos: Array[Button] = []
var velo
var clea
var tiempo := 0.
var rescatada := false
var cerrado := false
var mostrando_pago := false

func ensayar(datos: Array, origen: Button) -> void:
	hojas = datos
	volver = origen
	_ir(0)

func _ir(indice: int) -> void:
	pagina = indice
	mostrando_pago = false
	var h: Array = hojas[indice]
	abrir(h[0], h[1], h[2], {"deuda":3,"nueva":false}, 0, indice if indice < 5 else -1)

func abrir(titulo: String, relato: String, respuestas: Array, deuda: Dictionary, tipo: int, memoria: int) -> void:
	layer = 200
	if fondo:
		fondo.hide()
		fondo.queue_free()
	opciones.clear()
	accesos.clear()
	velo = null
	clea = null
	tiempo = 0.
	rescatada = false
	fondo = ColorRect.new()
	fondo.color = TINTA
	add_child(fondo)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lienzo = Control.new()
	fondo.add_child(lienzo)
	lienzo.size = Vector2(1920,1080)
	fondo.resized.connect(_encajar)
	_encajar()
	var rostro := ROSTROS.find(titulo)
	var seccion := 0 if memoria >= 0 else (2 if rostro >= 0 else SECCIONES.find(titulo))
	if seccion < 0: seccion = 5 if titulo == "Un hilo de vida" else 1
	var arte: String = ["campana","barca","grajo","velo","campana"][memoria] if memoria >= 0 else "velo"
	if rostro >= 0: arte = ["barca","grajo","campana"][rostro]
	if seccion == 3: arte = "campana"
	_ilustrar(arte, seccion, deuda, tipo)
	_rotulo("V A L D R I S", 29, ORO, Vector2(78,52), true)
	_rotulo("ANILLO VERDE     /     LA ESCUCHA", 18, Color("c6b9a6"), Vector2(78,998))
	if not hojas.is_empty():
		var fila := HBoxContainer.new()
		lienzo.add_child(fila)
		fila.position = Vector2(535,40)
		fila.size.x = 1308
		fila.alignment = BoxContainer.ALIGNMENT_END
		fila.add_theme_constant_override("separation",12)
		for i in SECCIONES.size():
			_acceso(fila, SECCIONES[i], _ir.bind(INICIOS[i]), i == seccion)
		_acceso(fila, "Volver", _salir, false)
		_rotulo("ENSAYO    /    SIN GUARDAR",18,ORO,Vector2(1550,998))
	else:
		_rotulo("L A   E S C U C H A",18,ORO,Vector2(1630,55))
	texto = VBoxContainer.new()
	lienzo.add_child(texto)
	texto.add_theme_constant_override("separation",17)
	texto.position = Vector2(935,116)
	texto.size = Vector2(875,848)
	texto.alignment = BoxContainer.ALIGNMENT_CENTER
	var clave: String = ["RECUERDO","VÍNCULO","TESTIMONIO","LA CAMPANA PEQUEÑA","EL COBRO","EL RESCATE"][seccion]
	if memoria >= 0: clave += "   " + ROMANOS[memoria]
	texto.add_child(RitualDesign.label("G I R A M E C I A      /      " + clave,19,ORO))
	texto.add_child(RitualDesign.label(titulo,66,PAPEL,true))
	var linea := Control.new()
	linea.custom_minimum_size.y = 13
	texto.add_child(linea)
	linea.draw.connect(func():
		linea.draw_line(Vector2(0,6),Vector2(290,6),Color("b89153"),1.3)
		_estrella(linea, Vector2(305,6), 8., ORO))
	if not hojas.is_empty() and seccion in [0,2]:
		var fila := HBoxContainer.new()
		texto.add_child(fila)
		for i in (5 if seccion == 0 else 3):
			var n: int = INICIOS[seccion] + i
			_acceso(fila, ROMANOS[i] if seccion == 0 else ROSTROS[i].get_slice(" ",1), _ir.bind(n), pagina == n)
	var cuerpo := RitualDesign.label(relato, 34 if memoria >= 0 else 29, Color("e1d4c4"), true)
	cuerpo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cuerpo.add_theme_constant_override("line_spacing",9)
	texto.add_child(cuerpo)
	var aire := Control.new()
	aire.custom_minimum_size.y = 6
	texto.add_child(aire)
	for i in respuestas.size():
		_opcion(respuestas[i],i)
	_enlazar()
	preload("res://scripts/ui/ritual/foco_eleccion.gd").preparar(opciones[0])
	lienzo.modulate.a = .35
	create_tween().tween_property(lienzo,"modulate:a",1.,.24)
	set_process(true)

func _encajar() -> void:
	var k := minf(fondo.size.x/1920., fondo.size.y/1080.)
	lienzo.scale = Vector2.ONE * k
	lienzo.position = (fondo.size - lienzo.size*k)*.5

func _rotulo(s: String, px: int, tinta: Color, pos: Vector2, serif := false) -> void:
	var l := RitualDesign.label(s,px,tinta,serif)
	lienzo.add_child(l)
	l.position = pos

func _ilustrar(arte: String, seccion: int, deuda: Dictionary, tipo: int) -> void:
	var imagen := TextureRect.new()
	lienzo.add_child(imagen)
	imagen.texture = load("res://art/events/" + arte + ".png")
	imagen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	imagen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	imagen.size = Vector2(1100,1080)
	imagen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if seccion >= 4: imagen.modulate = Color("88828d")
	_degradado(Vector2(1,0),[0.,.29,.55,1.],[Color(TINTA,0), Color(TINTA,0), TINTA, Color("15121c")])
	_degradado(Vector2(0,1),[0.,.24,.74,1.],[Color("040408e5"), Color(TINTA,0), Color(TINTA,0), Color("050509fa")])
	var polvo := Control.new()
	lienzo.add_child(polvo)
	polvo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	polvo.draw.connect(_luces.bind(polvo))
	polvo.name = "Rescoldo"
	if seccion < 4: return
	velo = Velo.new()
	lienzo.add_child(velo)
	velo.iniciar(deuda if seccion == 4 else {"deuda":1,"nueva":false}, tipo)
	velo.atlas.assign([load("res://art/escucha/b%didle_0.png"%tipo),load("res://art/escucha/b%didle_1.png"%tipo)])
	velo.set_process(true)
	velo.position = Vector2(450,549) if seccion == 4 else Vector2(640,514)
	velo.scale = Vector2.ONE * (2.42 if seccion == 4 else 1.83)
	if seccion == 5:
		clea = preload("res://scripts/ui/clea_v162.gd").new()
		lienzo.add_child(clea)
		clea.position = Vector2(305,852)
		clea.scale = Vector2.ONE * 1.67

func _degradado(fin: Vector2, puntos: Array, colores: Array) -> void:
	var t := GradientTexture2D.new()
	t.gradient = Gradient.new()
	t.gradient.offsets = PackedFloat32Array(puntos)
	t.gradient.colors = PackedColorArray(colores)
	t.fill_to = fin
	t.width = 512
	t.height = 256
	var papel := TextureRect.new()
	lienzo.add_child(papel)
	papel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	papel.texture = t
	papel.size = lienzo.size

func _estrella(c: Control, p: Vector2, r: float, color: Color) -> void:
	var puntos := PackedVector2Array()
	for i in 8: puntos.append(p + Vector2.UP.rotated(i*PI/4.)*r*(1. if i%2 == 0 else .25))
	c.draw_colored_polygon(puntos,color)

func _luces(c: Control) -> void:
	for i in 41:
		var p := Vector2(45 + i*131%835, 130 + i*307%787 - sin(tiempo*.41+i)*11.)
		_estrella(c,p,1.7+i%4*.55,Color(ORO,.28+.2*sin(i+tiempo*.9)))

func _process(delta: float) -> void:
	tiempo += delta
	lienzo.get_node("Rescoldo").queue_redraw()
	if clea and not rescatada and tiempo > .54:
		rescatada = true
		velo.cambiar({"deuda":2,"nueva":true})
		clea.rescate(velo)

func _boton(b: Button, activo: bool) -> void:
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font",RitualDesign.heading_font())
	b.add_theme_font_size_override("font_size",23)
	for key in ["font_color","font_hover_color","font_focus_color","font_pressed_color"]:
		b.add_theme_color_override(key,ORO if activo or key != "font_color" else PAPEL)
	for estado in ["normal","hover","pressed","focus"]:
		var sobre: bool = estado != "normal"
		var caja := RitualDesign.box(Color("50372670") if sobre or activo else Color.TRANSPARENT,ORO,0,10)
		caja.content_margin_left = 19
		caja.content_margin_right = 19
		if sobre or activo: caja.border_width_bottom = 2
		if estado == "focus":
			caja.draw_center = false
			caja.set_border_width_all(2)
		b.add_theme_stylebox_override(estado,caja)

func _acceso(fila: HBoxContainer, nombre: String, accion: Callable, activo: bool) -> void:
	var b := Button.new()
	fila.add_child(b)
	_boton(b,activo)
	b.text = nombre
	b.custom_minimum_size = Vector2(58,53)
	b.pressed.connect(accion)
	accesos.append(b)

func _opcion(cadena: String, i: int) -> void:
	var b := Button.new()
	texto.add_child(b)
	_boton(b,false)
	b.accessibility_name = cadena
	var partes := cadena.split("·",true,1)
	var v := VBoxContainer.new()
	v.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	b.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 24
	v.offset_right = -15
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(RitualDesign.label(partes[0].strip_edges(),28,Color("f7deb1"),true))
	if partes.size() > 1:
		var detalle := RitualDesign.label(partes[1].strip_edges(),21,Color("d6cbc0"))
		detalle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(detalle)
	b.custom_minimum_size.y = 99 if partes.size() > 1 else 67
	var normal := RitualDesign.box(Color("271f2899"),Color("80664099"),1,0)
	normal.border_width_left = 3
	b.add_theme_stylebox_override("normal",normal)
	b.pressed.connect(_responder.bind(i))
	opciones.append(b)

func _enlazar() -> void:
	var todos := opciones + accesos
	for i in todos.size():
		var b: Button = todos[i]
		var antes: NodePath = b.get_path_to(todos[i-1])
		var despues: NodePath = b.get_path_to(todos[(i+1)%todos.size()])
		b.focus_previous = antes
		b.focus_next = despues
		b.focus_neighbor_top = antes
		b.focus_neighbor_bottom = despues
		b.focus_neighbor_left = antes
		b.focus_neighbor_right = despues

func _responder(i: int) -> void:
	if cerrado: return
	if hojas.is_empty():
		cerrado = true
		elegido.emit(i)
	elif pagina == 11:
		tiempo = .35
		rescatada = false
		velo.cambiar({"deuda":1,"nueva":false})
	elif pagina == 10 and not mostrando_pago:
		# En el ensayo siempre queda una hebra antigua después del pago parcial.
		mostrando_pago = true
		pagar({"deuda":1, "nueva":false}, i)
		for b in opciones:
			b.hide()
			b.queue_free()
		opciones.clear()
		_opcion("Ver el rescate",0)
		_enlazar()
		preload("res://scripts/ui/ritual/foco_eleccion.gd").preparar(opciones[0])
	elif pagina == 9 and i == 1:
		_salir()
	else:
		_ir(pagina+1)

func pagar(estado: Dictionary, indice: int) -> void:
	velo.cambiar(estado)
	for j in opciones.size():
		var b := opciones[j]
		b.disabled = true
		b.modulate.a = 1. if j == indice else .35
		if mostrando_pago and j == indice:
			var eleccion := RitualDesign.label(b.accessibility_name.get_slice("·",0).strip_edges(),29,ORO,true)
			texto.add_child(eleccion)
			var nota := RitualDesign.label("El bronce desciende. Un cabo sigue prendido del hombro.",26,PAPEL,true)
			nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			texto.add_child(nota)

func _input(event: InputEvent) -> void:
	if not visible or cerrado: return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if not hojas.is_empty(): _salir()

func _salir() -> void:
	cerrado = true
	hide()
	if is_instance_valid(volver):volver.grab_focus()
	queue_free()
