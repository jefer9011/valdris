extends Node
## Un solo retrato activo. Los dibujantes no reciben combate, intenciones ni audio.
const OJOS = preload("res://scripts/combat/testigo_points.gd").TRACK
const CICLOS = {
	"capitan":preload("res://scripts/combat/capitan_clips.gd").DATA.idle0,
	"bailarin":preload("res://scripts/combat/bailarin_clips.gd").DATA.idle0,
	"interprete":preload("res://scripts/combat/interprete.gd").TRACK.idle0,
	"cosechador":preload("res://scripts/combat/cosechador.gd").MOVES.reposo,
	"segador":preload("res://scripts/combat/cosechador.gd").MOVES.reposo
}
class Congregacion extends Node2D:
	var mascaras:=preload("res://congregacion/mascara.gd").new()
	var clock:=0.
	func _ready():
		mascaras.es_retrato=true
		mascaras.reglas=preload("res://congregacion/liturgia.gd").new()
		mascaras.position=Vector2(-425,-842)
		add_child(mascaras)
		_process(0.)
	func _process(dt:float):
		clock+=dt
		mascaras.actualizar(clock,0.,int(clock/3.)%7,0.,0.)

class Clasica extends Node2D:
	var manto:=MeshInstance2D.new()
	var clock:=0.
	func _ready():
		var arte=preload("res://congregacion/mascara.gd")
		manto.mesh=arte.preparar_manto(0)
		manto.texture=arte.CLOTH
		manto.position=Vector2(-425,-842)
		manto.material=ShaderMaterial.new()
		manto.material.shader=preload("res://congregacion/escena.gdshader")
		add_child(manto)
	func _process(dt:float):
		clock+=dt
		manto.material.set_shader_parameter("t",clock)

class Caballero extends Node2D:
	var clock:=0.
	var cuerpo:=preload("res://scripts/combat/vigilia.gd").new(true)
	var dibujo:Texture2D=load("res://art/anillo/vigilia_0.png")
	func _process(dt:float):
		clock+=dt
		cuerpo.avanzar(dt)
		queue_redraw()
	func _draw():
		preload("res://scripts/ui/ritual/escenario.gd").shadow(self,Vector2.ZERO,150.)
		cuerpo.pintar(self,dibujo,Vector2(-224,-410),2)

class Bailarin extends Node2D:
	var vals:=preload("res://scripts/combat/vals.gd").new()
	var hojas: Array[Texture2D]=[]
	var clock:=0.
	func _ready():
		for i in ceili(CICLOS.bailarin[0]/20.):
			hojas.append(load("res://art/bailarin/idle0_%d.png"%i))
	func _process(dt:float):
		clock+=dt
		queue_redraw()
	func _draw():
		var f:=int(fmod(clock*1000.,CICLOS.bailarin[1])*CICLOS.bailarin[0]/CICLOS.bailarin[1])
		vals.pintar(self,hojas[f/20],f,Vector2(-441,-536),1.,clock,false)

class Vidrio extends "res://glass/portadora.gd":
	func _ready():
		add_child(derrumbe) # El retrato no ejecuta setup del combate.
		add_child(veil)
		atlas=texture("poses")
		build_rig(texture("vacio"))
	func _draw():
		shadow(Vector2.ZERO,1.)
		draw_body(Vector2.ZERO)

class Espiga extends "res://eco/espiga.gd":
	func _ready():
		last_move="Primer surco"
	func feet(_i:int=0) -> Vector2: return Vector2.ZERO

class Hilo extends "res://sastre/descosido.gd":
	func _ready():
		atlas=load("res://sastre/poses.png")
	func feet(_i:int=0) -> Vector2: return Vector2.ZERO

class Juez extends "res://peso/pesador.gd":
	func _ready():
		beast=load("res://peso/galgo.png")
		add_child(sheet)
		add_child(seal_board)
		rig()
	func feet(_i:int=0) -> Vector2: return Vector2.ZERO
	func _process(dt:float):
		clock+=dt
		beam=.042*sin(clock*1.68)
		swing=.046*sin(clock*1.68-.7)
		trailing=-.041*sin(clock*1.68-.92)
		queue_redraw()

var movimiento244:=preload("res://scripts/ui/ritual/mov244.gd").new()
var figura: TextureRect
var flancos: Array[TextureRect]
var actor: Node2D
var id: String
var raiz: String
var tiempo := 0.
var paginas := {}
var ultimo := -1
# Centro y radios de tres zonas de la pintura (cuerpo, gesto, arrastre).
# Las amplitudes se expresan en milésimas de la lámina. Los bordes quedan fijos.
const ALIENTO = preload("res://scripts/ui/ritual/aliento.gdshader")
const LAMINAS = {
	"el_guardian_del_umbral":[4.8,Vector4(.47,.29,.22,.29),Vector4(.19,.68,.13,.24),Vector4(.41,.61,.16,.25),Vector2(-2,-6),Vector2(-7,5),Vector2(5,1)],
	"vareth_voz_del_signo":[5.6,Vector4(.49,.26,.17,.25),Vector4(.72,.29,.15,.13),Vector4(.69,.54,.14,.27),Vector2(0,-5),Vector2(3,-12),Vector2(8,2)],
	"el_cosechador":[3.3,Vector4(.50,.29,.17,.27),Vector4(.3,.7,.17,.2),Vector4(.66,.47,.13,.24),Vector2(-4,-9),Vector2(7,8),Vector2(5,6)],
	"heraldo_menor":[4.7,Vector4(.49,.32,.2,.3),Vector4(.28,.25,.14,.14),Vector4(.32,.54,.17,.3),Vector2(0,-6),Vector2(-6,-9),Vector2(-8,1)],
	"susurro_del_rey":[4.1,Vector4(.5,.35,.35,.49),Vector4(.25,.31,.21,.19),Vector4(.5,.68,.22,.29),Vector2(2,-16),Vector2(-8,-17),Vector2(18,-7)],
	"los_acolitos_divididos":[3.8,Vector4(.33,.29,.17,.33),Vector4(.64,.33,.16,.32),Vector4(.54,.69,.27,.23),Vector2(-3,-8),Vector2(4,9),Vector2(-5,2)],
	"el_escriba_sin_ojos":[5.2,Vector4(.46,.34,.19,.29),Vector4(.53,.14,.15,.17),Vector4(.29,.57,.14,.29),Vector2(-2,-5),Vector2(4,7),Vector2(-6,1)],
	"la_viuda_del_ladrillo":[4.4,Vector4(.52,.27,.19,.27),Vector4(.37,.2,.12,.13),Vector4(.30,.57,.20,.36),Vector2(-1,-6),Vector2(-9,6),Vector2(-13,4)],
	"el_insepulto":[3.6,Vector4(.40,.42,.38,.28),Vector4(.83,.24,.16,.18),Vector4(.19,.42,.19,.23),Vector2(5,-11),Vector2(8,-13),Vector2(4,-7)],
	"custodio_de_las_urnas":[5.,Vector4(.52,.33,.33,.22),Vector4(.22,.34,.14,.17),Vector4(.76,.66,.2,.19),Vector2(1,-10),Vector2(3,7),Vector2(5,2)],
	"penitente_del_bronce":[5.4,Vector4(.56,.34,.22,.3),Vector4(.3,.2,.16,.2),Vector4(.52,.65,.17,.22),Vector2(-3,-6),Vector2(-3,8),Vector2(-3,3)],
	"oficiante_del_ultimo_coro":[4.7,Vector4(.69,.29,.36,.27),Vector4(.34,.5,.13,.19),Vector4(.71,.62,.25,.32),Vector2(-4,-9),Vector2(3,-6),Vector2(9,2)],
	"sabueso_i":[2.9,Vector4(.47,.56,.24,.22),Vector4(.19,.59,.21,.21),Vector4(.86,.71,.12,.22),Vector2(-5,-14),Vector2(-14,25),Vector2(12,-6)],
	"sabueso_ii":[2.4,Vector4(.48,.7,.24,.18),Vector4(.23,.73,.22,.16),Vector4(.83,.76,.11,.16),Vector2(-7,-12),Vector2(-19,-12),Vector2(10,-8)],
	"sabueso_iii":[3.5,Vector4(.46,.55,.22,.23),Vector4(.25,.37,.24,.25),Vector4(.85,.71,.13,.23),Vector2(1,-12),Vector2(12,-23),Vector2(-8,11)]
}
const COMPANIAS = {"los_dos_insepultos":"el_insepulto","guardia_funeraria":"el_insepulto","cortejo_del_ultimo_coro":"oficiante_del_ultimo_coro"}
var laminas: Array = []

func _preparar(t:TextureRect, clave:String, fase:float=0.) -> void:
	var perfil:Array=LAMINAS[clave]
	var mat:=ShaderMaterial.new()
	mat.shader=ALIENTO
	if t.texture is AtlasTexture:
		var a:AtlasTexture=t.texture
		var dim:=a.atlas.get_size()
		var o:=a.region.position/dim
		var s:=a.region.size/dim
		mat.set_shader_parameter("celda",Vector4(o.x,o.y,s.x,s.y))
	for i in 3:mat.set_shader_parameter(["torso","gesto","tela"][i],perfil[i+1])
	t.material=mat
	laminas.append([mat,perfil,fase])

func _sabueso(t:TextureRect,i:int) -> void:
	# Acecho, cuerpo a ras de suelo y escucha alta. Sin corte de silueta.
	var f:int=[5,8,7][i]
	t.texture.region=Rect2(Vector2(f%4,f/4)*510,Vector2.ONE*510)
	_preparar(t,["sabueso_i","sabueso_ii","sabueso_iii"][i],i*2.1)

func _animar(lamina:Array) -> void:
	var mat:ShaderMaterial=lamina[0]
	var p:Array=lamina[1]
	var a:float=tiempo*TAU/p[0]+lamina[2]
	var respiracion:=.78*sin(a)+.22*sin(2.*a-.6)
	var gesto:=smoothstep(-.56,.94,sin(a*.61-.84))-.45
	var cola:=.73*sin(a-1.2)+.27*sin(a*1.63)
	mat.set_shader_parameter("aire",p[4]*respiracion*.001)
	mat.set_shader_parameter("impulso",p[5]*gesto*.001)
	mat.set_shader_parameter("arrastre",p[6]*cola*.001)
	mat.set_shader_parameter("luz",.065*gesto)



func mostrar(visor,clave: String) -> void:
	if is_instance_valid(actor):
		actor.hide()
		actor.queue_free()
		actor=null
	id=clave
	tiempo=0.
	ultimo=-1
	paginas.clear()
	figura=visor.figura
	flancos=visor.flancos
	figura.scale=Vector2.ONE
	figura.self_modulate=Color.WHITE
	figura.pivot_offset=figura.size*Vector2(.5,1.)
	laminas.clear()
	figura.material=null
	movimiento244=preload("res://scripts/ui/ritual/mov244.gd").new()
	for t in flancos:t.material=null
	match id:
		"bailarin": actor=Bailarin.new()
		"coro":actor=Congregacion.new()
		"la_congregacion":actor=Clasica.new()
		"los_acolitos_divididos":
			actor=preload("res://scripts/combat/acolitos.gd").new()
			actor.retrato=true
		"golpea","llora":
			var rival:=preload("res://scripts/combat/penitentes.gd").new()
			rival.retrato=true
			rival.llora=id=="llora"
			rival.tejer()
			actor=rival
		"palido": actor=Caballero.new()
		"portadora": actor=Vidrio.new()
		"espigadora": actor=Espiga.new()
		"descosido": actor=Hilo.new()
		"pesador": actor=Juez.new()
	figura.visible=actor==null
	if actor:
		actor.position=Vector2(952,718)
		actor.scale=Vector2.ONE*float({"los_acolitos_divididos":1.10,"coro":.71,"la_congregacion":.78,"golpea":1.22,"llora":1.19,"bailarin":1.12,"palido":1.16,"portadora":.89,"espigadora":.96,"descosido":1.05,"pesador":.97}[id])
		actor.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		visor.hoja.add_child(actor)
		visor.hoja.move_child(actor,figura.get_index())
	elif CICLOS.has(id):
		raiz="res://"+str(visor.ATLAS[id][0]).trim_suffix("_0")
		paginas[0]=figura.texture.atlas
	elif id=="jauria":
		_sabueso(flancos[0],0)
		_sabueso(figura,1)
		_sabueso(flancos[1],2)
	elif id.begins_with("sabueso_"):
		_sabueso(figura,["sabueso_i","sabueso_ii","sabueso_iii"].find(id))
	else:
		var ficha:String=COMPANIAS.get(id,id)
		if LAMINAS.has(ficha):_preparar(figura,ficha)
	_process(0.)

func _process(dt:float) -> void:
	if actor or not figura:return
	tiempo+=dt
	for lamina in laminas:_animar(lamina)
	if id in ["segador","cosechador","interprete"]:
		var canta:=id=="interprete"
		var cursor:float=3.*(1.-cos(tiempo*TAU/8.)) if canta else fmod(tiempo,1.96)*8./1.96
		var indice:=int(cursor)
		var siguiente:=mini(6,indice+1) if canta else (indice+1)%8
		var hoja:AtlasTexture=figura.texture
		hoja.region=Rect2(Vector2(indice%4,indice/4)*hoja.region.size,hoja.region.size)
		movimiento244.pose(figura,"voz_idle0" if canta else "trigo_reposo",hoja.atlas,hoja.atlas,indice,siguiente,cursor-indice,795 if canta else 648,.88 if id=="segador" else 0.)
		return
	if CICLOS.has(id) or id=="testigo":
		var f:int
		if id=="testigo":
			f=roundi((OJOS.idle0.size()-1)*(.5-.5*cos(tiempo*PI/2.55)))
		else:
			var ciclo:Array=CICLOS[id]
			f=int(fmod(tiempo*1000.,ciclo[1])*ciclo[0]/ciclo[1])
		if f==ultimo:return
		ultimo=f
		var atlas:AtlasTexture=figura.texture
		var tam:=atlas.region.size
		var pagina:=int(f/20)
		if id!="testigo":
			if not paginas.has(pagina):paginas[pagina]=load(raiz+"_"+str(pagina)+".png")
			atlas.atlas=paginas[pagina]
		var celda:=f if id=="testigo" else f%20
		atlas.region=Rect2(Vector2(celda%4,celda/4)*tam,tam)
	elif id.begins_with("minion_"):
		var fase:=tiempo*1.7+(PI if id=="minion_susurrador" else 0.)
		figura.self_modulate=Color("bc8b58").lerp(Color.WHITE,.5+.5*sin(fase))
		figura.position.y=318.+sin(fase*.73)*5.
