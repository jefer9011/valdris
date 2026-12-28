extends Control
## Dos impresiones temporales en GPU. La fila interactiva vuelve al centro al terminar.
const MATERIAL=preload("res://scripts/ui/hoja_visor.gdshader")
var formato := Vector2(1220,846)
var centro:CenterContainer
var destino:Control
var animacion:Tween
var caras:Array[ShaderMaterial]=[]
var tam:Vector2
var aviso:=Callable()
var base:Vector2

func imprimir(fila:Control)->ViewportTexture:
	var superficie:=SubViewport.new()
	superficie.size=Vector2i(tam)
	superficie.transparent_bg=true
	superficie.disable_3d=true
	superficie.gui_disable_input=true
	superficie.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(superficie)
	var pagina:=CenterContainer.new()
	pagina.size=tam
	superficie.add_child(pagina)
	fila.reparent(pagina,false)
	return superficie.get_texture()

func iniciar(contenedor:CenterContainer,antes:Control,despues:Control,direccion:int,arte:bool,cubierta:=false):
	centro=contenedor
	destino=despues
	mouse_filter=Control.MOUSE_FILTER_STOP
	z_index=30
	tam=formato.min(centro.size)
	size=tam
	position=((centro.size-tam)*.5).round()
	var a:=imprimir(antes)
	var b:=imprimir(despues)
	for capa in (4 if cubierta else 2):
		var movil:=capa>0
		var forma:=PlaneMesh.new()
		forma.orientation=PlaneMesh.FACE_Z
		forma.size=tam
		forma.center_offset=Vector3(tam.x*.5,tam.y*.5,0.)
		forma.subdivide_width=60 if movil else 0
		forma.subdivide_depth=22 if movil else 0
		var m:=ShaderMaterial.new()
		m.shader=MATERIAL
		m.set_shader_parameter("anterior",a)
		m.set_shader_parameter("siguiente",b)
		m.set_shader_parameter("tam",tam)
		m.set_shader_parameter("sentido",float(signi(direccion)))
		m.set_shader_parameter("movil",movil)
		m.set_shader_parameter("tapa",cubierta and capa in [0,3])
		m.set_shader_parameter("hojas",cubierta and capa in [1,2])
		caras.append(m)
		var hoja:=MeshInstance2D.new()
		hoja.mesh=forma
		hoja.material=m
		add_child(hoja)
	if cubierta:return
	animacion=create_tween()
	animacion.tween_method(_doblar,0.,1.,.68 if arte else .54).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	animacion.tween_callback(terminar)

func _doblar(t:float):
	for m in caras:m.set_shader_parameter("avance",t)

func encuadernar(contenedor:CenterContainer,cerrar:bool,al_final:Callable):
	var fila:=contenedor.get_child(0)
	var tapa:=preload("res://scripts/ui/tapa_visor.gd").new()
	tapa.custom_minimum_size=formato
	add_child(tapa)
	iniciar(contenedor,tapa,fila,1,false,true)
	base=position
	pivot_offset=tam*.5
	aviso=al_final
	_abrir(1. if cerrar else 0.)
	animacion=create_tween()
	if not cerrar:animacion.tween_interval(.12)
	animacion.tween_method(_abrir,1. if cerrar else 0.,0. if cerrar else 1.,.48 if cerrar else .62).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if cerrar:animacion.tween_interval(.13)
	animacion.tween_callback(terminar)

func _abrir(t:float):
	var cerrado:=1.-smoothstep(0.,.92,t)
	scale=Vector2.ONE*(1.-.18*cerrado)
	position=base-Vector2(tam.x*.25*cerrado*scale.x,-19.*cerrado)
	for i in caras.size():
		var avance:=t
		if i in [1,2]:avance=clampf((t-.046*(3-i))/(1.-.046*(3-i)),0.,1.)
		caras[i].set_shader_parameter("avance",avance)

func terminar():
	if is_queued_for_deletion():return
	if animacion and animacion.is_running():animacion.kill()
	if is_instance_valid(destino) and is_instance_valid(centro):
		destino.reparent(centro,false)
	hide()
	queue_free()
	if aviso.is_valid():aviso.call()
