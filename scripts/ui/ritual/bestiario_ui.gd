extends Control
## Sala de lectura y preparación de duelos. El estado de campaña solo se aparta
## al entrar en combate. Volver a la portada no requiere cargar una ranura.
const B = preload("res://scripts/combat/bestiario.gd")
const R = preload("res://scripts/ui/ritual/ritual_design.gd")
const ORO = Color("dfbb78")
const MARFIL = Color("faedd6")
const CENIZA = Color("c2b9a9")
const NOCHE = Color("0d0c12")
const VOTOS = ["Luz y juicio","Heridas y represalia","Cenizas y sacrificio","Hilo y voces","Fe y Herejía"]
const NOTAS = {
	"portadora":"Cada grieta en su vestido deja pasar a los Ausentes. Escucha el cristal antes de golpear.",
	"pesador":"La última carta inclina su balanza. Si los platillos quedan a la par, el galgo rompe sus cadenas.",
	"espigadora":"La primera espiga que se inclina anuncia el corte. Observa cómo invierte el orden de la siega.",
	"jauria":"Tres collares. Ningún amo. Derriba al primer sabueso para romper el vínculo con el segundo.",
	"coro":"Siete voces tras el telón. Cada máscara cambia el canto de la Congregación.",
	"la_congregacion":"El antiguo coro de Giramecia. Sus plegarias consumen la cordura de Clea.",
	"sabueso_i":"El primer sabueso, solo y sin la fuerza de la manada.",
	"sabueso_ii":"Lejos del primer collar, Desgarro pierde parte de su fuerza.",
	"sabueso_iii":"El último guardián de la Jauría planta las patas en la tierra."
}
const ATLAS = {
	"portadora":["glass/poses",Rect2(0,0,492,510)], "pesador":["peso/galgo",Rect2()],
	"descosido":["sastre/poses",Rect2(120,0,305,508)],
	"palido":["art/anillo/vigilia_0",Rect2(0,0,448,448)], "jauria":["art/anillo/tinta_0",Rect2(510,510,510,510)],
	"sabueso_i":["art/anillo/tinta_0",Rect2(1020,510,510,510)],"sabueso_ii":["art/anillo/tinta_0",Rect2(1020,1020,510,510)],
	"sabueso_iii":["art/anillo/tinta_0",Rect2(0,0,510,510)],"capitan":["art/capitan/idle0_0",Rect2(0,0,672,528)],
	"bailarin":["art/bailarin/idle0_0",Rect2(0,0,792,576)], "testigo":["art/testigo/idle0",Rect2(0,0,576,576)],
	"interprete":["art/voz/idle0_0",Rect2(0,0,945,795)],"cosechador":["art/trigo/reposo_0",Rect2(0,0,900,648)],
	"segador":["art/trigo/reposo_0",Rect2(900,0,900,648)], "golpea":["congregacion/coro",Rect2(0,0,1090,724)],
	"llora":["congregacion/coro",Rect2(1170,0,1002,724)],
	"coro":["congregacion/manto",Rect2(0,0,877,886)],
	"la_congregacion":["congregacion/manto",Rect2(0,0,877,886)]
}
var retrato := preload("res://scripts/ui/ritual/retrato_vivo.gd").new()
var hoja := Control.new()
var paisaje := TextureRect.new()
var figura := TextureRect.new()
var cielo := Control.new()
var flancos: Array[TextureRect] = []
var secciones: Array[Button] = []
var rivales: Array[Button] = []
var votos: Array[Button] = []
var nombre: Label
var historia: Label
var datos: Label
var ubicacion: Label
var cita: Label
var iniciar: Button
var volver: Button
var salas: OptionButton
var tiempo := 0.
var ocupado := false
var guia: Label
var sala_previa := -1
var selector: Label
const TECLADO = "Flechas   ·   Elegir          Intro   ·   Confirmar          Esc   ·   Volver"

func _ready() -> void:
	AudioManager.set_context("menu")
	_color(self, NOCHE).set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(hoja)
	add_child(retrato)
	hoja.size = Vector2(1920,1080)
	hoja.clip_contents = true
	resized.connect(_ajustar)
	_ajustar()
	_imagen(paisaje,Rect2(0,0,1920,1080))
	paisaje.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	paisaje.modulate = Color("b7acac")
	_velo(Vector2.RIGHT,[0.,.207,.393,.616,.785,1.],[.99,.965,.18,.15,.95,.99])
	_velo(Vector2.DOWN,[0.,.16,.42,.61,.745,1.],[1.,.95,.12,.22,.90,1.])
	hoja.add_child(cielo)
	cielo.mouse_filter = MOUSE_FILTER_IGNORE
	cielo.draw.connect(_ambiente)
	for x in [538,968]:
		var perro := TextureRect.new()
		_imagen(perro,Rect2(x,335,411,353))
		perro.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		perro.modulate = Color("b4aaa0")
		flancos.append(perro)
	_imagen(figura,Rect2(535,220,845,520))
	figura.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_texto("V A L D R I S     /     A R C H I V O   D E L   R E I N O",64,34,650,28,17,ORO)
	_texto("Bestiario de ensayo",62,68,810,75,60,MARFIL,true)
	_texto("Los duelos no alteran tus partidas.",890,82,690,50,24,CENIZA,true,HORIZONTAL_ALIGNMENT_RIGHT)
	volver = _boton("Volver",1620,74,233,61,26)
	volver.pressed.connect(_salir)
	for i in B.GRUPOS.size():
		var b := _boton(B.GRUPOS[i],64+i*361,165,346,58,25)
		b.pressed.connect(_grupo.bind(i))
		secciones.append(b)
	_texto("A D V E R S A R I O",66,262,430,40,18,ORO)
	for i in 10:
		var b := _boton("",64,320+i*66,444,58,24)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(_rival.bind(i))
		rivales.append(b)
	datos = _texto("",520,736,870,41,20,ORO,false,HORIZONTAL_ALIGNMENT_CENTER)
	nombre = _texto("",501,780,910,75,49,MARFIL,true,HORIZONTAL_ALIGNMENT_CENTER)
	historia = _texto("",579,860,755,136,26,CENIZA,true,HORIZONTAL_ALIGNMENT_CENTER)
	historia.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	historia.add_theme_constant_override("line_spacing",6)
	var titulo_sala := _texto("E S C E N A R I O",1427,262,410,40,18,ORO)
	salas = OptionButton.new()
	_colocar(salas,Rect2(1424,322,429,64))
	_estilo(salas,24)
	salas.alignment = HORIZONTAL_ALIGNMENT_LEFT
	salas.get_popup().add_theme_font_size_override("font_size",23)
	salas.get_popup().add_theme_font_override("font",R.heading_font())
	salas.get_popup().add_theme_stylebox_override("panel",R.box(Color("17131c"),ORO,1,12))
	salas.get_popup().add_theme_constant_override("v_separation",14)
	for s in B.SALAS: salas.add_item(s)
	salas.select(B.sala)
	salas.item_selected.connect(_sala)
	selector = _texto("‹   CAMBIAR ESCENARIO   ›",1427,262,410,40,18,MARFIL,false,HORIZONTAL_ALIGNMENT_LEFT)
	selector.mouse_filter = MOUSE_FILTER_IGNORE
	selector.visibility_changed.connect(func(): titulo_sala.visible=not selector.visible)
	selector.hide()
	ubicacion = _texto("",1427,393,430,45,21,CENIZA,true)
	_texto("E S C U E L A",1427,462,430,40,18,ORO)
	for i in B.ESCUELAS.size():
		var b := _boton(B.ESCUELAS[i],1424,511+i*60,429,54,25)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(_escuela.bind(i))
		votos.append(b)
	cita = _texto("",1427,810,430,52,21,CENIZA,true)
	iniciar = _boton("Entrar en combate",1424,897,429,82,31)
	iniciar.add_theme_stylebox_override("normal",R.box(Color("50221feb"),Color("d9ac63"),2,8))
	preload("res://scripts/ui/ritual/firmamento.gd").mount(iniciar,32.)
	iniciar.pressed.connect(_iniciar)
	_texto("LETANÍA     /     ENSAYO SIN GUARDAR",66,1016,600,34,16,ORO)
	guia = _texto(TECLADO,560,1016,1293,34,18,CENIZA,false,HORIZONTAL_ALIGNMENT_RIGHT)
	_grupo(B.grupo,B.rival)
	_escuela(B.escuela)
	rivales[B.rival].grab_focus()
	preload("res://scripts/ui/mando.gd").attach(self,"bestiario")
	var pads := Input.get_connected_joypads()
	if not pads.is_empty(): $Mando.use_device(pads[0])

func guia_mando(activo: bool, teclas: Array) -> void:
	selector.visible = activo and sala_previa >= 0
	if not activo:
		if sala_previa >= 0:
			_sala(sala_previa)
			sala_previa = -1
		guia.text = TECLADO
	elif sala_previa >= 0:
		guia.text = "← →   Cambiar escenario          %s   Aceptar          %s   Cancelar" % [teclas[0],teclas[1]]
	else:
		var inicio := "+" if teclas[6]=="ZR" else "Start"
		guia.text = "%s / %s   Grupo        ↑ ↓   Elegir        ← →   Columna        %s   Confirmar        %s   Volver        %s   Combatir" % [teclas[4],teclas[5],teclas[0],teclas[1],inicio]

func accion_mando(k: int) -> void:
	if ocupado or salas.get_popup().visible: return
	var foco := get_viewport().gui_get_focus_owner()
	var paso := 1 if k in [JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_RIGHT_SHOULDER] else -1
	if sala_previa >= 0:
		if k in [JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT]:
			_sala(posmod(B.sala+paso,B.SALAS.size()))
		elif k in [JOY_BUTTON_A,JOY_BUTTON_B]:
			if k == JOY_BUTTON_B: _sala(sala_previa)
			else: votos[B.escuela].grab_focus()
			sala_previa = -1
			guia_mando(true,$Mando.names)
		return
	if k == JOY_BUTTON_B or (k == JOY_BUTTON_A and foco == volver):
		_salir()
	elif k == JOY_BUTTON_START or (k == JOY_BUTTON_A and foco == iniciar):
		_iniciar()
	elif k in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
		_grupo(posmod(B.grupo+paso,B.GRUPOS.size()))
		rivales[0].grab_focus()
	elif k == JOY_BUTTON_A:
		if foco == salas:
			sala_previa = B.sala
			guia_mando(true,$Mando.names)
		elif foco in votos:
			_escuela(votos.find(foco))
			iniciar.grab_focus()
		elif foco in secciones:
			_grupo(secciones.find(foco))
			rivales[0].grab_focus()
		else:
			if foco in rivales and rivales.find(foco)!=B.rival: _rival(rivales.find(foco))
			salas.grab_focus()
	elif k == JOY_BUTTON_DPAD_LEFT:
		rivales[B.rival].grab_focus()
	elif k == JOY_BUTTON_DPAD_RIGHT:
		if not (foco in votos or foco == iniciar): salas.grab_focus()
	elif k in [JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN]:
		var columna := [salas]+votos+[iniciar]
		if foco in columna:
			var siguiente: Control = columna[posmod(columna.find(foco)+paso,columna.size())]
			if siguiente in votos: _escuela(votos.find(siguiente))
			siguiente.grab_focus()
		else:
			var actual := rivales.find(foco) if foco in rivales else B.rival
			_rival(posmod(actual+paso,B.INDICE[B.grupo].size()))
			rivales[B.rival].grab_focus()

func _ajustar() -> void:
	hoja.scale = Vector2.ONE * minf(size.x/1920.,size.y/1080.)
	hoja.position = (size-hoja.size*hoja.scale)*.5

func _colocar(c: Control, r: Rect2) -> void:
	hoja.add_child(c)
	c.position = r.position
	c.size = r.size

func _color(n: Control, tinta: Color) -> ColorRect:
	var c := ColorRect.new()
	c.color = tinta
	n.add_child(c)
	c.mouse_filter = MOUSE_FILTER_IGNORE
	return c

func _imagen(t: TextureRect, r: Rect2) -> void:
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.mouse_filter = MOUSE_FILTER_IGNORE
	_colocar(t,r)

func _velo(fin: Vector2, pasos: Array, opacidad: Array) -> void:
	var mat := GradientTexture2D.new()
	mat.gradient = Gradient.new()
	mat.gradient.offsets = PackedFloat32Array(pasos)
	var col := PackedColorArray()
	for a in opacidad: col.append(Color(NOCHE,a))
	mat.gradient.colors = col
	mat.fill_to = fin
	mat.width = 512
	mat.height = 256
	var t := TextureRect.new()
	_imagen(t,Rect2(0,0,1920,1080))
	t.texture = mat

func _texto(s: String,x: int,y: int,w: int,h: int,px: int,tinta: Color,serif:=false,alinear:=HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := R.label(s,px,tinta,serif)
	l.horizontal_alignment = alinear
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_colocar(l,Rect2(x,y,w,h))
	return l

func _boton(s: String,x: int,y: int,w: int,h: int,px: int) -> Button:
	var b := Button.new()
	b.text = s
	_estilo(b,px)
	_colocar(b,Rect2(x,y,w,h))
	return b

func _estilo(b: Button,px: int) -> void:
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font",R.heading_font())
	b.add_theme_font_size_override("font_size",px)
	for clave in ["font_color","font_focus_color","font_hover_color","font_pressed_color"]:
		b.add_theme_color_override(clave,MARFIL)
	for estado in ["normal","hover","pressed","focus"]:
		var m := R.box(Color("201c2355") if estado=="normal" else Color("674d3188"),Color("87693f66"),0,5)
		m.content_margin_left = 19
		m.content_margin_right = 19
		m.border_width_bottom = 1
		if estado == "focus":
			m.draw_center = false
			m.set_border_width_all(2)
			m.border_color = Color("f6d898")
		b.add_theme_stylebox_override(estado,m)

func _marcar(fila: Array[Button], indice: int) -> void:
	for i in fila.size():
		var m := fila[i].get_theme_stylebox("normal").duplicate() as StyleBoxFlat
		m.bg_color = Color("67452799") if i==indice else Color("211e2955")
		m.border_width_left = 4 if i==indice else 0
		m.border_color = ORO if i==indice else Color("93724750")
		fila[i].add_theme_stylebox_override("normal",m)
		fila[i].add_theme_color_override("font_color",ORO if i==indice else MARFIL)

func _grupo(i: int, elegido := 0) -> void:
	B.grupo = i
	_marcar(secciones,i)
	var lista: Array = B.INDICE[i]
	for j in rivales.size():
		rivales[j].visible = j < lista.size()
		if j < lista.size():
			rivales[j].text = B.titulo(lista[j])
			rivales[j].add_theme_font_size_override("font_size",21 if rivales[j].text.length()>29 else 24)
	_rival(elegido)
	_enlazar()

func _rival(i: int) -> void:
	B.rival = i
	_marcar(rivales,i)
	var id: String = B.INDICE[B.grupo][i]
	var modelo: EnemyData = load(B.ruta(id))
	nombre.text = B.titulo(id)
	nombre.add_theme_font_size_override("font_size",42 if nombre.text.length()>28 else 49)
	var salud := str(modelo.max_health)
	if not id.begins_with("sabueso_"):
		for p in modelo.companion_paths: salud += " + " + str(load(p).max_health)
	datos.text = "%s PV     /     %s" % [salud,B.GRUPOS[B.grupo].to_upper()]
	var corazon:=datos.get_node_or_null("Corazon") as Control
	if not corazon:
		corazon=preload("res://scripts/ui/ritual/pulso.gd").montar(datos,"vida",26)
		corazon.name="Corazon"
	var ancho:=datos.get_theme_font("font").get_string_size(datos.text,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x
	corazon.position=Vector2((datos.size.x-ancho)*.5-31,7)
	historia.text = NOTAS.get(id,modelo.tactical_hint)
	if historia.text.is_empty(): historia.text = "Primera intención   ·   "+str(modelo.intentions[0].name)
	for j in flancos.size():
		var perro := flancos[j]
		perro.visible = id == "jauria"
		if perro.visible:
			perro.texture = _retrato("sabueso_i" if j == 0 else "sabueso_iii")
	figura.position = Vector2(710,265) if id == "jauria" else Vector2(535,220)
	figura.size = Vector2(492,475) if id == "jauria" else Vector2(845,520)
	if ATLAS.has(id):
		figura.texture = _retrato(id)
	elif modelo.art_texture:
		figura.texture = modelo.art_texture
	else:
		# Los dos esbirros clásicos usan un sello en el combate.
		figura.texture = load("res://art/voz/sign0.png" if id == "minion_golpeador" else "res://art/voz/sign1.png")
		figura.size = Vector2(338,338)
		figura.position = Vector2(791,318)
	retrato.mostrar(self,id)
	_sala(B.sala)

func _retrato(id: String) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = load("res://"+ATLAS[id][0]+".png")
	atlas.region = ATLAS[id][1]
	atlas.filter_clip = true
	return atlas

func _sala(i: int) -> void:
	B.sala = i
	salas.select(i)
	var id: String = B.INDICE[B.grupo][B.rival]
	var origen: int = B.ORIGEN.get(id,10)
	var actual := origen if i == 0 else i
	ubicacion.text = B.SALAS[origen] if i == 0 else ("Escenario original" if actual == origen else "Escenario alternativo")
	paisaje.texture = B.pintura(actual)

func _escuela(i: int) -> void:
	B.escuela = i
	_marcar(votos,i)
	cita.text = "13 cartas     ·     "+VOTOS[i]

func _enlazar() -> void:
	var n: int = B.INDICE[B.grupo].size()
	for i in n:
		var b := rivales[i]
		b.focus_neighbor_top = b.get_path_to(rivales[i-1] if i>0 else secciones[B.grupo])
		b.focus_neighbor_bottom = b.get_path_to(rivales[i+1] if i+1<n else iniciar)
		b.focus_neighbor_right = b.get_path_to(salas)
	for b in secciones:
		b.focus_neighbor_bottom = b.get_path_to(rivales[0])
		b.focus_neighbor_top = b.get_path_to(volver)
	var col: Array = [salas]+votos+[iniciar]
	for i in col.size():
		var b: Control = col[i]
		b.focus_neighbor_left = b.get_path_to(rivales[mini(i,n-1)])
		b.focus_neighbor_top = b.get_path_to(col[i-1] if i>0 else secciones[-1])
		b.focus_neighbor_bottom = b.get_path_to(col[i+1] if i+1<col.size() else volver)

func _iniciar() -> void:
	if ocupado: return
	var id: String = B.INDICE[B.grupo][B.rival]
	if not B.iniciar(id,B.sala,B.escuela): return
	RunState.bestiario["mando"] = $Mando.pad
	ocupado = true
	if get_tree().change_scene_to_file(B.COMBATE) != OK:
		RunState.end_practice()
		ocupado = false
		cita.text = "No se pudo abrir el combate."

func _salir() -> void:
	if not ocupado: get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not salas.get_popup().visible:
		get_viewport().set_input_as_handled()
		_salir()

func _process(delta: float) -> void:
	tiempo += delta
	cielo.queue_redraw()

func _ambiente() -> void:
	for y in [150.,1001.]:
		cielo.draw_line(Vector2(64,y),Vector2(1853,y),Color("9672479e"),1.5)
		var p := Vector2(960,y)
		cielo.draw_colored_polygon(PackedVector2Array([p+Vector2.UP*7,p+Vector2.RIGHT*15,p+Vector2.DOWN*7,p+Vector2.LEFT*15]),ORO)
	for i in 59:
		var t := tiempo*(.16+i%4*.022)+i*1.27
		var p := Vector2(543+i*193%845+sin(t)*16,245+i*71%468+cos(t)*28)
		cielo.draw_circle(p,1.+i%3*.65,Color(ORO,.34+.28*sin(t*3)),true,-1,true)
