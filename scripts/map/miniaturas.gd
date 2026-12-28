extends Node
## Cinco vistas compartidas y una independiente para el destino inspeccionado.
const MALLAS := {
	"B": preload("res://art/mapa/carcosa/combate.res"),
	"E": preload("res://art/mapa/carcosa/elite.res"),
	"R": preload("res://art/mapa/carcosa/hoguera.res"),
	"T": preload("res://art/mapa/carcosa/botica.res"),
	"A": preload("res://art/mapa/carcosa/portal.res"),
}
const TIPOS := ["B","A","R","","E"]
const VERDE := preload("res://scripts/map/verde.gd")
const TONO := preload("res://shaders/ui/tallas_carcosa.gdshader")
const ATLAS := preload("res://art/mapa/carcosa/piezas.png")
const RAIZ := preload("res://art/mapa/carcosa/mandragora.png")
const ESCALA := {"B":1.35,"E":1.76,"R":1.1,"T":1.16,"A":1.09}
var vistas := {}
var foco: Control
var seleccion := -1.0
var apertura := 0.0
var calor := 0.0
var tiempo_campanas := 0.0
var intensidad := 0.0
var reloj := 0.0
var entrada := 0.0
var activo := true
var ultima_luz := -1.0

static func marca(n: MapNodeData) -> String:
	if VERDE.green():
		return "A" if n.visual_symbol=="A" else VERDE.mark(n.visual_symbol)
	return TIPOS[n.type]

func _ready() -> void:
	activo=MapRitualDesign.motion_enabled
	for tipo in MALLAS:
		_crear(tipo,tipo)
	_crear("foco","B")

func _crear(clave:String,tipo:String) -> void:
	var v:=SubViewport.new()
	v.name="Miniatura_"+clave
	v.size=Vector2i(256,256) if clave=="foco" else Vector2i(192,192)
	v.transparent_bg=true
	v.own_world_3d=true
	v.gui_disable_input=true
	v.msaa_3d=Viewport.MSAA_2X if tipo=="B" else Viewport.MSAA_DISABLED
	v.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(v)
	var cam:=Camera3D.new()
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.position.z=6.
	v.add_child(cam)
	var modelo:=MeshInstance3D.new()
	var mat:=ShaderMaterial.new()
	mat.shader=TONO
	mat.set_shader_parameter("pigmento",ATLAS)
	modelo.material_override=mat
	modelo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	v.add_child(modelo)
	var elite
	if clave in ["foco","E"]:
		elite=preload("res://scripts/map/elite_articulada.gd").new()
		v.add_child(elite)
		elite.montar(ATLAS)
	var combate
	if clave in ["foco","B"]:
		combate=preload("res://scripts/map/combate_articulado.gd").new()
		v.add_child(combate)
		combate.montar(ATLAS,MALLAS.B.get_meta("recorte"),ESCALA.B)
	vistas[clave]={"combate":combate,"elite":elite,"visor":v,"cam":cam,"pieza":modelo,"mat":mat,"tipo":tipo}
	_modelar(clave,tipo)

func _modelar(clave:String,tipo:String) -> void:
	var datos:Dictionary=vistas[clave]
	datos.tipo=tipo
	if datos.combate: datos.combate.visible=tipo=="B"
	if datos.elite: datos.elite.visible=tipo=="E"
	datos.pieza.mesh=MALLAS[tipo]
	datos.cam.size=ESCALA[tipo]
	datos.mat.set_shader_parameter("tipo",MALLAS.keys().find(tipo))
	var recorte:Vector4=datos.pieza.mesh.get_meta("recorte")
	if tipo=="T": recorte=Vector4(0,0,RAIZ.get_width(),RAIZ.get_height())
	datos.mat.set_shader_parameter("pigmento",RAIZ if tipo=="T" else ATLAS)
	datos.mat.set_shader_parameter("recorte",recorte)
	datos.visor.render_target_update_mode=SubViewport.UPDATE_ONCE

func textura(tipo:String) -> Texture2D:
	if not vistas.has(tipo): return null
	return vistas[tipo].visor.get_texture()

func observar(destino:Control) -> void:
	if is_instance_valid(foco) and foco!=destino:
		foco.resaltar(false)
	if foco!=destino:
		apertura=0.
		intensidad=0.
		tiempo_campanas=0.
	foco=destino
	if not foco or not foco.miniatura: return
	calor=0.
	entrada=0.
	_modelar("foco",destino.categoria)
	foco.resaltar(true)
	_actualizar(true)

func _process(delta:float) -> void:
	if not is_instance_valid(foco) or not foco.miniatura: return
	activo=MapRitualDesign.motion_enabled
	reloj+=delta
	if foco.categoria=="E":
		var tintinea:bool=activo and (foco.sobre_elite or seleccion>=0.)
		intensidad=move_toward(intensidad,1. if tintinea else 0.,delta*3.3)
		if intensidad>0.: tiempo_campanas+=delta
		else: tiempo_campanas=0.
	if foco.categoria in ["A","T"]:
		var objetivo:=1. if foco.hovered or seleccion>=0. else 0.
		apertura=move_toward(apertura,objetivo,delta*(2.65 if foco.categoria=="A" else 1.92)) if activo else objetivo
	if foco.categoria=="R":
		var encendida:bool=foco.hovered or seleccion>=0.
		var objetivo:=1. if encendida else 0.
		calor=move_toward(calor,objetivo,delta*4.8) if activo else objetivo
	entrada=minf(1.,entrada+delta*4.5)
	if seleccion>=0.: seleccion+=delta
	_actualizar(false)

func _actualizar(forzar:bool) -> void:
	var luz := 0.
	if foco.hovered or foco.button.has_focus() or seleccion>=0.:
		luz = smoothstep(0.,1.,entrada) if activo and seleccion<0. else 1.
	if foco.categoria in ["A","T"]:
		luz=smoothstep(0.,1.,apertura)
	if foco.categoria=="R":
		luz=calor if seleccion<0. else 1.
		vistas.foco.mat.set_shader_parameter("tiempo_fuego",reloj if activo else 0.)
	elif foco.categoria!="E" and not forzar and seleccion<0. and luz==ultima_luz: return
	ultima_luz=luz
	var d:Dictionary=vistas.foco
	var paso := seleccion if activo else -1.
	if not activo and d.tipo=="A" and seleccion>=0.: paso=.7
	if d.tipo=="A": paso=minf(paso,.79)
	if d.tipo=="E":
		d.elite.posar(tiempo_campanas,intensidad if activo else 0.,minf(paso,.75),luz)
	if d.tipo=="B":
		d.combate.posar(paso,luz,activo)
	d.mat.set_shader_parameter("atencion",luz)
	d.mat.set_shader_parameter("mordida",paso)
	d.visor.render_target_update_mode=SubViewport.UPDATE_ONCE
