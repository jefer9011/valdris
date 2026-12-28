extends Control
## Interludio del Anillo Verde tras el Bailarín.
signal continuar(recuerdo:String)
const FONDO=preload("res://art/events/teatro_hali.png")
const POZO=preload("res://art/events/el_pozo_de_voces.png")
const OJO=preload("res://art/ui/map/event.svg")
const JEFE=preload("res://art/ui/map/boss.svg")
const ORO=Color("e2bf7e")
const MARFIL=Color("f5e7ce")
const HISTORIAS=[
	"Seis gotas a la vez. La séptima se retrasa. Arriba, una bailarina sostiene el pie en el aire hasta que cae.",
	"Al hundirse la cara, una corista pierde el aliento. La mujer que canta a su lado abre la boca por las dos."
]
var estado=0
var reloj=0.
var pagina=0.
var opciones:Array[Button]=[]
var pulso:AudioStreamPlayer
var eco:AudioStreamPlayer
var plano:Control
var cerrado=false
var vista_dev:=false
var fondo:ColorRect
var nodos:Array[Button]=[]
const ENLACES=[Vector2(1052,491),Vector2(1305,267)]

var banco

func _entrar(recuerdo:String):
	if is_instance_valid(banco):
		await banco.preparar_entrada(RunState.current_enemy_path)
		if not is_inside_tree():return
	RunState.run_metrics.erase("cisterna_pendiente")
	RunState.run_metrics["cisterna57"] = recuerdo
	if RunState.save_run_to_slot(ProgressionManager.current_slot) != OK:
		push_warning("No se pudo guardar el paso al coro.")
	preload("res://scripts/ui/ritual/umbral.gd").cross(get_tree(),"res://scenes/combat/combat_prototype.tscn")

func _ready():
	# Aquí se abandona el combate sin volver al mapa. Reutilizar la precarga
	# del anillo durante la lectura, incluso si se omite el augurio.
	if not vista_dev and DisplayServer.get_name()!="headless":
		banco=preload("res://scripts/map/encounter_cache.gd").new()
		RunState.add_child(banco)
		for archivo in ResourceLoader.list_directory("res://congregacion/audio"):
			if archivo.ends_with(".wav") or archivo.ends_with(".ogg"):
				banco.common["res://congregacion/audio/"+archivo]=true
		banco.common["res://art/escenarios/bailarin.png"]=true
		# Anticipar las tomas comunes que el coro necesitará junto a sus voces.
		for path in AudioManager.pendientes_combate58():
			banco.common[path]=true
		if not RunState.current_enemy_path.is_empty():
			banco.common[RunState.current_enemy_path]=true
		banco.prepare()
		_anticipar_mantos()
		tree_exiting.connect(banco.finish,CONNECT_DEFERRED | CONNECT_ONE_SHOT)
	if not vista_dev:
		continuar.connect(_entrar,CONNECT_ONE_SHOT)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	fondo=ColorRect.new()
	fondo.color=Color("09070b")
	fondo.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(fondo)
	fondo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	plano=Control.new()
	add_child(plano)
	plano.size=Vector2(1920,1080)
	plano.draw.connect(pintar)
	resized.connect(ajustar)
	ajustar()
	if vista_dev:
		pulso=AudioStreamPlayer.new()
		pulso.bus=&"Music"
		pulso.stream=preload("res://congregacion/audio/Ostinato.wav")
		pulso.volume_db=-20
		add_child(pulso)
		pulso.play()
	else:
		pulso=AudioManager.begin_cistern()
	eco=AudioStreamPlayer.new()
	eco.bus=AudioManager.mix162.FX
	eco.volume_db=-13
	add_child(eco)
	for i in 2:
		var b=Button.new()
		b.flat=true
		b.focus_mode=FOCUS_ALL
		b.mouse_default_cursor_shape=CURSOR_POINTING_HAND
		for estilo in ["normal","hover","focus","pressed","hover_pressed"]:
			b.add_theme_stylebox_override(estilo,StyleBoxEmpty.new())
		b.pressed.connect(elegir.bind(i))
		b.mouse_entered.connect(b.grab_focus)
		b.mouse_filter=MOUSE_FILTER_STOP
		plano.add_child(b)
		opciones.append(b)
		var punto=Button.new()
		punto.flat=true
		punto.focus_mode=FOCUS_NONE
		punto.mouse_default_cursor_shape=CURSOR_POINTING_HAND
		punto.position=ENLACES[i]-Vector2(51,51)
		punto.size=Vector2(102,102)
		punto.mouse_entered.connect(b.grab_focus)
		punto.pressed.connect(elegir.bind(i))
		for estilo in ["normal","hover","pressed","hover_pressed"]:
			punto.add_theme_stylebox_override(estilo,StyleBoxEmpty.new())
		plano.add_child(punto)
		nodos.append(punto)
	presentar(0)
	var recuerdo: Dictionary = RunState.run_metrics.get("listener", {})
	var deuda: Dictionary = recuerdo.get("reves", {})
	if not vista_dev and recuerdo.get("seen", false) and deuda.get("soltado", false):
		var velo = preload("res://scripts/combat/velo_reves.gd").new()
		plano.add_child(velo)
		velo.position = Vector2(1560, 517)
		velo.scale = Vector2.ONE * 1.78
		velo.iniciar(deuda, int(recuerdo.get("bond", -1)) + 1, true)

# Construir una superficie por fotograma durante la lectura. El combate
# también puede pedirlas directamente al restaurar una partida.
func _anticipar_mantos():
	for i in 2:
		await get_tree().process_frame
		if not is_inside_tree() or cerrado: return
		preload("res://congregacion/mascara.gd").preparar_manto(i)

func ajustar():
	var zoom=minf(size.x/1920.,size.y/1080.)
	plano.scale=Vector2.ONE*zoom
	plano.position=(size-plano.size*zoom)*.5

func presentar(p):
	estado=p
	for nodo in nodos:nodo.visible=p==0
	pagina=0.
	opciones[1].visible=p<2
	for i in 2:
		var b=opciones[i]
		b.position=Vector2(208,645+i*112)
		b.size=Vector2(655,90)
		b.focus_neighbor_bottom=b.get_path_to(opciones[1-i]) if p<2 else NodePath()
		b.focus_neighbor_top=b.focus_neighbor_bottom
	opciones[0].grab_focus()
	if p==0:return
	if eco.playing:
		var anterior:=eco
		eco=AudioStreamPlayer.new()
		eco.bus=anterior.bus
		eco.volume_db=-13.
		add_child(eco)
		var tail:=anterior.create_tween()
		tail.tween_property(anterior,"volume_linear",0.,.22)
		tail.tween_callback(anterior.queue_free)
	eco.stream=[null,preload("res://congregacion/audio/hilo185.wav"),preload("res://congregacion/audio/doble.wav"),preload("res://congregacion/audio/traspaso.wav")][p]
	eco.play()

func elegir(i):
	if cerrado or not opciones[i].visible:return
	if estado==0 and i==0:presentar(1)
	elif estado==1:presentar(2+i)
	else:
		cerrado=true
		for b in opciones+nodos:b.disabled=true
		var fade=create_tween().set_parallel()
		fade.tween_property(plano,"modulate:a",0.,.28)
		if vista_dev:fade.tween_property(pulso,"volume_linear",0.,.28)
		fade.tween_property(eco,"volume_linear",0.,.28).set_trans(Tween.TRANS_SINE)
		await fade.finished
		continuar.emit(HISTORIAS[estado-2] if estado>=2 else "")

func _process(delta):
	reloj+=delta
	pagina+=delta
	plano.queue_redraw()

func frase(pos:Vector2,texto:String,tamano:int,color:Color,serif=true):
	var fuente=RitualDesign.heading_font() if serif else ThemeDB.fallback_font
	plano.draw_string(fuente,pos,texto,HORIZONTAL_ALIGNMENT_LEFT,-1,tamano,color)

func pintar():
	var tinta=Color("0a0a11")
	var imagen=FONDO if estado==0 else POZO
	plano.draw_rect(Rect2(-1920,-1080,5760,3240),tinta)
	var margen=640 if estado==0 else 1000
	plano.draw_texture_rect(imagen,Rect2(margen,-516,1280,1926),false,Color(.93,.84,.73,.96))
	# Penumbra de la galería sobre el margen interior de la ilustración.
	plano.draw_polygon([Vector2(margen,0),Vector2(1330,0),Vector2(1330,1080),Vector2(margen,1080)],[tinta,Color(tinta,0),Color(tinta,0),tinta])
	plano.draw_polygon([Vector2(640,730),Vector2(1920,730),Vector2(1920,1080),Vector2(640,1080)],[Color(tinta,0),Color(tinta,0),Color(tinta,.84),tinta])
	for i in 60:
		var pt=Vector2(80+fposmod(193.4*i+reloj*3,1770),fposmod(373.43*i-reloj*(4+i%5),1080))
		plano.draw_circle(pt,1.+float(i%3)*.45,Color(ORO,.28+.21*sin(reloj*1.6+i)))
	var titulo="El último desvío" if estado==0 else "La cisterna del teatro"
	frase(Vector2(217,225),"A N I L L O   V E R D E      /      "+("U M B R A L" if estado==0 else "A U G U R I O"),19,ORO,false)
	frase(Vector2(210,331),titulo,74,MARFIL)
	plano.draw_line(Vector2(216,376),Vector2(857,376),Color(ORO,.48),1.4,true)
	var historia="Los tramoyistas levantan el telón a mano. La cadena del contrapeso baja por una trampilla. Abajo gotea agua sobre piedra."
	var opciones_txt=["Bajar a la cisterna","Cruzar el telón"]
	if estado==1:
		historia="Siete caras de yeso flotan en la cisterna. El dorador ha puesto una criba en el desagüe. Al final de cada función recoge el oro que sueltan las bocas."
		opciones_txt=["Escuchar las gotas","Hundir una de las caras"]
	elif estado>=2:
		historia=HISTORIAS[estado-2]
		opciones_txt=["Cruzar el telón"]
	plano.draw_multiline_string(RitualDesign.heading_font(),Vector2(216,451),historia,HORIZONTAL_ALIGNMENT_LEFT,710,32,-1,Color(MARFIL,smoothstep(.0,.32,pagina)))
	for i in opciones_txt.size():
		var b=opciones[i]
		var encendido=b.has_focus()
		var p=b.position+Vector2(42,45)
		var col=ORO if encendido else Color("ab9985")
		plano.draw_circle(p,31,Color("161218"))
		plano.draw_arc(p,31,0.,TAU,48,col,1.6,true)
		if encendido:
			plano.draw_arc(p,36,reloj,reloj+2.2,30,ORO,1.7,true)
			plano.draw_line(p+Vector2(54,34),p+Vector2(514,34),Color(ORO,.48),1.,true)
		plano.draw_texture_rect(OJO if (estado==0 and i==0) or estado==1 else JEFE,Rect2(p-Vector2(21,21),Vector2(42,42)),false,col)
		frase(p+Vector2(58,10),opciones_txt[i],31,MARFIL if encendido else col)
	if estado==0:
		# Dos recorridos confluyen en el mismo encuentro.
		var base=Vector2(1138,785)
		var final=ENLACES[1]
		var recodo=ENLACES[0]
		for i in 2:
			var via=recodo if i==0 else Vector2(1300,550)
			var color=ORO if opciones[i].has_focus() else Color("877865")
			for n in 44:
				var u=n/44.
				var q=base.lerp(via,2*u) if u<.5 else via.lerp(final,2*u-1.)
				plano.draw_circle(q,2.4,color)
		for p in [recodo,final,base]:
			var radio=16 if p==base else 48
			plano.draw_circle(p,radio,Color("130f17"))
			plano.draw_arc(p,radio,0.,TAU,60,ORO,2.,true)
			if p!=base:plano.draw_texture_rect(OJO if p==recodo else JEFE,Rect2(p-Vector2(29,29),Vector2(58,58)),false,ORO)
			else:plano.draw_circle(p,6,ORO)
	else:
		for i in 2:
			var u=fposmod(pagina,3.65)-[.12,1.06][i]
			if u>0. and u<1.:
				plano.draw_set_transform(Vector2(1316,752),-.15,Vector2(1,.59))
				plano.draw_arc(Vector2.ZERO,6+u*80,0.,TAU,50,Color(ORO,sin(PI*u)*.85),2.,true)
				plano.draw_set_transform(Vector2.ZERO)
