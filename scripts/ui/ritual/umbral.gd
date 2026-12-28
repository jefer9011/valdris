extends CanvasLayer
## Un solo velo sobre el árbol. En un augurio cubre el intercambio del panel
## sin desmontar el mapa. En combate sobrevive a ambas escenas.
const MAP := "res://scenes/map/map.tscn"
const MENU := "res://scenes/ui/main_menu.tscn"
const BATTLE := "res://scenes/combat/combat_prototype.tscn"
const PORTAL := preload("piedra/fondo.png")
const MIST := preload("piedra/nube.png")
const VEIL := preload("entrevelos.gdshader")
const TOUCH := preload("piedra/toque.wav")
const PAPER := preload("piedra/papel31.wav")
const STEEL := preload("res://audio/anillo/acero10.wav")
const ECHO := preload("piedra/eco.wav")

# Centro del detalle en coordenadas de la ilustración y alto del recorte.
const DETAIL := {
	"callador":Vector3(.396,.43,.35), "luto":Vector3(.512,.131,.30),
	"bronce":Vector3(.42,.31,.36), "aula":Vector3(.56,.61,.41),
	"barca":Vector3(.6,.613,.44), "velo":Vector3(.32,.511,.34),
	"grajo":Vector3(.665,.426,.42), "campana":Vector3(.52,.475,.43),
	"pozo":Vector3(.254,.686,.42), "mercader":Vector3(.219,.237,.38),
	"oraculo":Vector3(.339,.30,.42), "teatro":Vector3(.797,.625,.34)
}
static var siguiente_quema := true
var quema := false
var curtain := ColorRect.new()
var ink:ShaderMaterial
var clock := 0.
var kind:String
var moving:bool
var pendulum:Sprite2D
var flock:Control
var depth:=0.
var desde_portal:=false
var desde_filo:=false
var desde_fauces:=false
var funcion


static func busy() -> bool:
	return RunState.has_node("Entrevelos")

static func _make(style:String, art:Texture2D=null, key:=""):
	var veil=load("res://scripts/ui/ritual/umbral.gd").new()
	veil.name="Entrevelos"
	veil.layer=185
	veil.process_mode=Node.PROCESS_MODE_ALWAYS
	RunState.add_child(veil)
	veil.setup(style,art,key)
	return veil

static func cross(tree:SceneTree, path:String, cache:Node=null, ojo:=Vector3.ZERO, fauces:=Vector3.ZERO,ultimo_acto:=false):
	if busy() or tree==null:return
	var style:="mapa" if path==MAP else ("puerta" if path==MENU else "combate")
	var animar:=path==BATTLE and MapRitualDesign.motion_enabled and DisplayServer.get_name()!="headless"
	if animar and RunState.current_enemy_path=="res://resources/umbral/bailarin.tres" and ultimo_acto:
		var teatro=_make("funcion")
		teatro.travel(path,cache)
		return
	if animar and fauces.z>0.:
		var boca=_make("fauces")
		boca._abismo(fauces)
		boca.travel(path,cache)
		return
	var filo:=animar and ojo.z>0.
	var veil=_make("filo" if filo else style)
	if filo:
		veil._reflejar(ojo)
	veil.travel(path,cache)

func _abismo(origen:Vector3) -> void:
	desde_fauces=true
	kind="combate"
	ink=ShaderMaterial.new()
	ink.shader=preload("res://shaders/ui/fauces_carcosa.gdshader")
	ink.set_shader_parameter("origen",origen)
	curtain.material=ink
	# La cola persiste al desmontar el mapa.
	_sound(preload("res://audio/carcosa/grito.res"),-9.,1.09)

func _reflejar(ojo:Vector3) -> void:
	desde_filo=true
	kind="combate"
	const Bestiario=preload("res://scripts/combat/bestiario.gd")
	var rival:=RunState.current_enemy_path.get_file().get_basename()
	var pintura:=Bestiario.pintura(Bestiario.ORIGEN.get(rival,0))
	ink=ShaderMaterial.new()
	ink.shader=preload("res://shaders/ui/reflejo_filo.gdshader")
	ink.set_shader_parameter("origen",ojo)
	ink.set_shader_parameter("metal",preload("res://art/mapa/carcosa/piezas.png"))
	ink.set_shader_parameter("lamina",pintura)
	ink.set_shader_parameter("pintado",pintura!=null)
	curtain.material=ink

static func dawn():
	if busy() or DisplayServer.get_name()=="headless":return
	var veil=_make("inicio")
	veil._cover(1.)
	veil.reveal()

static func enrollar():
	if DisplayServer.get_name()=="headless" or not MapRitualDesign.motion_enabled:return
	var veil=_make("retorno")
	await veil.seal()

static func close_page(page:CanvasLayer):
	await enrollar()
	page.queue_free()
	# El mapa recoloca la cámara bajo el papel antes de desplegarse.

static func desplegar():
	var velo=RunState.get_node_or_null("Entrevelos")
	if not velo or velo.kind!="retorno" or velo.depth<.999:return
	await RunState.get_tree().process_frame
	await RunState.get_tree().process_frame
	if is_instance_valid(velo):velo.reveal()

static func lumbre(origen:Vector2,botica:=false):
	if DisplayServer.get_name()=="headless" or not MapRitualDesign.motion_enabled:return null
	var velo=_make("botica" if botica else "refugio")
	if botica:
		var brote=preload("res://scripts/ui/ritual/brote.gd").new()
		brote.material=velo.ink
		velo.curtain.add_child(brote)
		brote.sembrar(origen)
	velo.ink.set_shader_parameter("origen",origen)
	await velo.seal()
	return velo

static func turn(art:Texture2D, key:String, origen:=Vector2(-1.,-1.), ancho:=0.):
	if DisplayServer.get_name()=="headless" or not MapRitualDesign.motion_enabled:return null
	var veil=_make("augurio",art,key)
	if origen.x>=0.:
		veil.desde_portal=true
		veil.ink.set_shader_parameter("portal",origen)
		if ancho>0.:
			veil._atravesar(origen,ancho)
	await veil.seal()
	return veil

func _atravesar(origen:Vector2, ancho:float) -> void:
	var plano:=ShaderMaterial.new()
	plano.shader=preload("res://shaders/ui/travesia_carcosa.gdshader")
	for dato in ["lamina","zona","centro","amplitud"]:
		plano.set_shader_parameter(dato,ink.get_shader_parameter(dato))
	plano.set_shader_parameter("pigmento",preload("res://art/mapa/carcosa/piezas.png"))
	plano.set_shader_parameter("portal",origen)
	plano.set_shader_parameter("ancho_inicial",ancho)
	ink=plano
	curtain.material=ink

func setup(style:String, art:Texture2D, key:String):
	kind=style
	moving=MapRitualDesign.motion_enabled and DisplayServer.get_name()!="headless"
	add_child(curtain)
	curtain.color=Color("090807")
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	curtain.mouse_filter=Control.MOUSE_FILTER_STOP
	if style=="funcion":
		ink=ShaderMaterial.new()
		ink.shader=preload("res://shaders/ui/funcion.gdshader")
		curtain.material=ink
		funcion=preload("res://scripts/ui/ritual/funcion.gd").new()
		add_child(funcion)
		move_child(funcion,0)
		funcion.iniciar()
		return
	if style=="botica":
		curtain.color=Color.TRANSPARENT
		ink=ShaderMaterial.new()
		ink.shader=preload("res://shaders/ui/brote_carcosa.gdshader")
		return
	if style=="retorno":
		ink=ShaderMaterial.new()
		ink.shader=preload("res://shaders/ui/pergamino.gdshader")
		ink.set_shader_parameter("paisaje",preload("res://art/mapa/carcosa/lago.png"))
		curtain.material=ink
		_sound(preload("res://audio/carcosa/enrollar.res"),-10.,1.)
		return
	if style=="refugio":
		quema=siguiente_quema
		siguiente_quema=not quema
		ink=ShaderMaterial.new()
		ink.shader=preload("res://shaders/ui/lumbre_carcosa.gdshader")
		ink.set_shader_parameter("quemar",quema)
		curtain.material=ink
		return
	if style in ["filo","fauces"]: return
	if moving:
		var detail:Vector3=DETAIL.get(key,Vector3(.5,.41,.48))
		if kind=="combate":
			match RunState.current_enemy_path.get_file().get_basename():
				"palido","pesador","descosido":
					art=load("res://art/folio/cenizas.png")
					detail=Vector3(.49,.45,.36)
				"capitan","testigo","bailarin","interprete","portadora":
					art=load("res://art/folio/quiebre.png")
					detail=Vector3(.695,.453,.263)
				_:
					art=load("res://art/trigo/abismo.png")
					detail=Vector3(.396,.272,.485)
		elif kind=="mapa":
			art=load("res://art/trigo/campo.png")
			detail=Vector3(.469,.423,.483)
			flock=Control.new()
			flock.mouse_filter=Control.MOUSE_FILTER_IGNORE
			add_child(flock)
			flock.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			flock.draw.connect(_birds)
		elif kind=="puerta":
			art=PORTAL
			detail=Vector3(.781,.394,.772)
			pendulum=Sprite2D.new()
			pendulum.texture=preload("piedra/colgante.png")
			pendulum.offset=Vector2(0.,pendulum.texture.get_height()*.5)
			add_child(pendulum)
		elif art==null:
			art=PORTAL
			detail=Vector3(.414,.144,.417)
		ink=ShaderMaterial.new()
		ink.shader=VEIL
		if art is AtlasTexture:
			var r:Rect2=art.region
			var dim:Vector2=art.atlas.get_size()
			ink.set_shader_parameter("zona",Vector4(r.position.x/dim.x,r.position.y/dim.y,r.size.x/dim.x,r.size.y/dim.y))
			art=art.atlas
		ink.set_shader_parameter("lamina",art)
		ink.set_shader_parameter("bruma",MIST)
		ink.set_shader_parameter("centro",Vector2(detail.x,detail.y))
		ink.set_shader_parameter("amplitud",detail.z)
		ink.set_shader_parameter("sangre",float(kind=="combate"))
		ink.set_shader_parameter("folio",float(kind in ["augurio","retorno"]))
		ink.set_shader_parameter("regreso",float(kind in ["retorno","puerta"]))
		curtain.material=ink
	_cover(0.)
	if moving:
		match kind:
			"combate":_sound(STEEL,-13.,.64)
			"puerta","mapa":_sound(ECHO,-10.,.76)
			"augurio":
				if key=="callador":_sound(TOUCH,-12.,.71)
				elif key not in ["barca","velo","bronce","aula"]:_sound(PAPER,-9.,.82)

func _sound(clip:AudioStream, db:float, pitch:float):
	# Dejar que la cola se apague en la sala siguiente.
	var voice:=AudioStreamPlayer.new()
	voice.stream=clip
	voice.bus=&"SFX"
	voice.volume_db=db
	voice.pitch_scale=pitch
	RunState.add_child(voice)
	voice.finished.connect(voice.queue_free)
	voice.play()

func _input(_event):
	get_viewport().set_input_as_handled()

func _process(dt):
	if not ink:return
	clock+=dt
	ink.set_shader_parameter("reloj",clock)
	ink.set_shader_parameter("pulso",sin(clock*2.45))

	if flock:flock.queue_redraw()
	if pendulum:
		pendulum.position=Vector2(curtain.size.x*.527,-12)
		pendulum.scale=Vector2.ONE*curtain.size.y*.51/pendulum.texture.get_height()
		pendulum.rotation=.078*sin(clock*3.76+.8)*exp(-clock*.51)
		pendulum.modulate=Color(1.4,1.29,1.,smoothstep(.71,.98,depth))

func _birds():
	# Tres grajos cruzan el arco a diferentes distancias. El reflejo se pierde antes.
	var h:=flock.size.y
	var t:=clock*.159
	for i in 3:
		var flight:=fmod(t+float(i)*.073+.26,1.)
		var beat:=sin(12.*clock+2.1*i)
		var size:float=h*[.013,.007,.01][i]
		var x:=flock.size.x*.5+h*(flight-.5)
		var y:=h*(.411-.085*flight+.056*sin(i*2.4+clock*1.2))
		var opacity:=smoothstep(.69,.955,depth)*smoothstep(0.,.24,flight)*(1.-smoothstep(.72,.99,flight))
		var wing:=PackedVector2Array([Vector2(-1,-beat*.71),Vector2(-.48,-.36*beat-.21),Vector2(0,.085),Vector2(.45,-.26*beat-.28),Vector2(.91,-beat*.62),Vector2(.45,-.26*beat-.095),Vector2(0,.32),Vector2(-.48,-.36*beat-.045)])
		flock.draw_set_transform(Vector2(x,y),-.16,Vector2.ONE*size)
		flock.draw_colored_polygon(wing,Color(.035,.021,.012,opacity))
		flock.draw_set_transform(Vector2(x,h*1.35-y),.16,Vector2(size*1.4,-size*.57))
		flock.draw_colored_polygon(wing,Color(.022,.018,.01,opacity*.32))

func _cover(value:float):
	depth=value
	if ink:ink.set_shader_parameter("cierre",value)
	else:curtain.modulate.a=value

func seal():
	if not moving:
		_cover(1.)
		return
	var duration:float={"combate":.32,"augurio":.34,"retorno":.56}.get(kind,.40)
	if desde_portal: duration=1.42
	if desde_filo: duration=1.64
	if desde_fauces: duration=1.59
	if kind=="refugio":duration=1.78
	if kind=="botica":duration=1.92
	if funcion:duration=3.18
	var tween:=create_tween()
	tween.tween_method(_cover,0.,1.,duration).set_trans(Tween.TRANS_LINEAR if funcion or kind in ["refugio","botica"] or desde_portal or desde_filo or desde_fauces else Tween.TRANS_SINE)
	await tween.finished

# El azar de las visitas vive en la sesión, separado de la semilla del mapa.
# Ninguna tirada de cartas, guardado ni acción del jugador depende de él.
class Visitas:
	const INTERVALO := 7
	const SILENCIO_MS := 45000
	const FRECUENCIA := 24
	var azar := RandomNumberGenerator.new()
	var faltan := 0
	var hasta := 0
	var anterior := ""

	func elegir(tipo:String, ahora:int) -> bool:
		if tipo not in ["mapa","puerta","combate","augurio"]:return false
		if faltan>0:
			faltan-=1
			return false
		if ahora<hasta or tipo==anterior or azar.randi_range(1,FRECUENCIA)!=1:return false
		_registrar(tipo,ahora)
		return true

	func fondo(lugar:String, ahora:int) -> bool:
		# Una única oportunidad por combate, aunque dure muchos turnos.
		if lugar not in ["segador","jauria","bailarin","capitan"]:return false
		if faltan>0 or ahora<hasta:return false
		if azar.randi_range(1,5 if lugar=="segador" else 12)!=1:return false
		_registrar(lugar,ahora)
		return true

	func _registrar(tipo:String,ahora:int):
		anterior=tipo
		faltan=INTERVALO
		hasta=ahora+SILENCIO_MS

const RASTRO := preload("rastro_hali.gdshader")
const MANTO := preload("res://art/cards/mirada_del_rey.png")
const MASCARA := preload("res://art/cards/susurros_de_la_mascara.png")
const CORONA := preload("res://art/cards/presencia_deL_rey.png")

static func visitas_de_sesion() -> Visitas:
	if not RunState.has_meta(&"visitas_hali"):
		RunState.set_meta(&"visitas_hali",Visitas.new())
	return RunState.get_meta(&"visitas_hali")

func _visita():
	if not moving or RunState.practice or get_tree().paused:return
	var visitas:=visitas_de_sesion()
	if not visitas.elegir(kind,Time.get_ticks_msec()):return
	match kind:
		"mapa":
			# La orilla de arriba queda vacía.
			_rastro(MANTO,Vector4(.498,.36,.151,.265),Vector2(-.025,.678),.213,.675,.219)
		"puerta":
			_rastro(MANTO,Vector4(.483,.343,.182,.285),Vector2(.235,.293),.38,.265,.208)
		"combate":
			var ojo:bool=not desde_filo and not desde_fauces and ink.get_shader_parameter("lamina").resource_path=="res://art/trigo/abismo.png"
			var lugar:=Vector2(-.058,.457) if ojo else Vector2(.45,.263)
			_rastro(CORONA,Vector4(.428,.332,.17,.184),lugar,.119,.39,.168)
		"augurio":
			_rastro(MASCARA,Vector4(.201,.225,.572,.589),Vector2(-.573,.337),.264,.147,.194)

func _rastro(arte:Texture2D, recorte:Vector4, lugar:Vector2, alto:float, fuerza:float, segundos:float):
	# El desplazamiento horizontal se mide desde el centro en alturas del lienzo,
	# igual que el plano de entrevelos. Conservar el encuadre en pantallas anchas.
	var huella:=TextureRect.new()
	huella.mouse_filter=Control.MOUSE_FILTER_IGNORE
	huella.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	huella.texture=arte
	var alto_px:=curtain.size.y*alto
	var aspecto:=arte.get_size().aspect()*recorte.z/recorte.w
	huella.size=Vector2(alto_px*aspecto,alto_px)
	huella.position=Vector2(.5*curtain.size.x-.5*huella.size.x,0.)+lugar*curtain.size.y
	var mat:=ShaderMaterial.new()
	mat.shader=RASTRO
	mat.set_shader_parameter("niebla",MIST)
	mat.set_shader_parameter("recorte",recorte)
	mat.set_shader_parameter("agua",float(kind=="mapa"))
	mat.set_shader_parameter("pigmento",Vector3(.80,.655,.25))
	mat.set_shader_parameter("fuerza",fuerza)
	mat.set_shader_parameter("instante",0.)
	huella.material=mat
	add_child(huella)
	var pulso:=create_tween()
	pulso.tween_method(func(t:float):mat.set_shader_parameter("instante",t),0.,1.,segundos)
	pulso.tween_callback(huella.queue_free)

func reveal():
	if kind=="retorno":
		_sound(preload("res://audio/carcosa/desplegar.res"),-9.,1.)
	elif not funcion and kind not in ["refugio","botica"]:_visita()
	var duration:float={"inicio":.88,"retorno":1.18,"augurio":.35,"combate":.39}.get(kind,.47)
	if funcion:
		ink.set_shader_parameter("abriendo",true)
		funcion.abrir()
		duration=1.46
	elif kind in ["refugio","botica"]:
		ink.set_shader_parameter("abriendo",true)
		duration=1.22
		if quema:
			duration=1.69
			_sound(preload("res://audio/carcosa/quemar.res"),-8.,1.)
	elif desde_portal or desde_filo or desde_fauces:
		ink.set_shader_parameter("abriendo",true)
		duration=.88 if desde_filo else (.72 if desde_fauces else .78)
	var tween:=create_tween()
	if moving and not desde_portal and kind in ["inicio","augurio"]:tween.tween_interval(.075)
	tween.tween_method(_cover,1.,0.,duration if moving else .12).set_trans(Tween.TRANS_LINEAR if funcion else Tween.TRANS_SINE)
	tween.tween_callback(queue_free)

func travel(path:String,cache:Node):
	await seal()
	if is_instance_valid(cache):
		await cache.preparar_entrada(RunState.current_enemy_path)
	var tree := get_tree()
	await tree.process_frame
	if DisplayServer.get_name() == "headless" or not RunState.letania:
		if tree.change_scene_to_file(path) != OK:
			queue_free()
			return
	else:
		# Mantener el velo en el árbol y repartir la construcción, la salida
		# de la escena anterior y los _ready entre fotogramas distintos.
		var destination: PackedScene
		if not ResourceLoader.has_cached(path) and ResourceLoader.load_threaded_request(path, "PackedScene") == OK:
			while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				await tree.process_frame
			if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED:
				destination = ResourceLoader.load_threaded_get(path)
		if not destination:
			destination = load(path) as PackedScene
		var next := destination.instantiate() if destination else null
		if not next:
			push_error("No se pudo preparar " + path)
			queue_free()
			return
		await tree.process_frame
		if tree.current_scene:
			tree.unload_current_scene()
			await tree.process_frame
		if path == BATTLE:
			next.set_meta(&"entrada_escalonada", true)
			# Evitar el primer recorrido visible de los controles provisionales.
			# Ocultarlos antes de que los hijos reciban _enter_tree y _ready.
			if RunState.current_enemy_path == "res://glass/portadora.tres":
				next.hide()
				next.get_node("UILayer").hide()
				next.get_node("DistortedUILayer").hide()
			var viewport := tree.root
			if viewport.msaa_2d == Viewport.MSAA_DISABLED:
				viewport.msaa_2d = Viewport.MSAA_4X
				next.tree_exiting.connect(func(): viewport.msaa_2d = Viewport.MSAA_DISABLED, CONNECT_ONE_SHOT)
				await tree.process_frame
		elif path == MAP:
			next.set_meta(&"preparar_salas", true)
		tree.change_scene_to_node(next)
	await tree.scene_changed
	if DisplayServer.get_name()!="headless":
		while tree.current_scene and tree.current_scene.has_meta(&"preparar_salas"):
			await tree.process_frame
		while tree.current_scene and tree.current_scene.has_meta(&"entrada_escalonada"):
			await tree.process_frame
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
	reveal()
