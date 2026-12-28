class_name MapRitualPaths
extends Control
## El lago, los puentes y la bruma siguen el desplazamiento de la partida.
signal pisada(curva:Curve2D, distancia:float)
var routes: Array[Dictionary] = []
var levels: Array[Dictionary] = []
var hover_node: MapNodeData
var caminando: MapNodeData
var pisadas:=0
var pulso:=0.
var posicion:MapNodeData
var entradas:=PackedVector2Array()
var centro_actual:=Vector2.ZERO
var time := 0.0
var motion_enabled := true
const LAGO=preload("res://art/mapa/carcosa/lago.png")
const AGUA=preload("res://shaders/ui/agua_carcosa.gdshader")
var agua:=TextureRect.new()
var bruma:=TextureRect.new()
var piedra:=MeshInstance2D.new()
var azar:=RandomNumberGenerator.new()
var pausa:=0.
var edad:=-1.
var suceso:=""
var origen:=Vector2.ZERO
var senda:=PackedVector2Array()
var ruido:=NoiseTexture2D.new()

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	azar.randomize()
	pausa=azar.randf_range(9.,19.)
	var ruido_base:=FastNoiseLite.new()
	ruido_base.frequency=.012
	ruido_base.fractal_octaves=4
	ruido.noise=ruido_base
	ruido.seamless=true
	ruido.width=384
	ruido.height=384
	for plano in [agua,piedra,bruma]:
		plano.show_behind_parent=true
		add_child(plano)
		var mat:=ShaderMaterial.new()
		plano.material=mat
		if plano==piedra:
			mat.shader=preload("res://shaders/ui/calzada.gdshader")
		else:
			plano.mouse_filter=Control.MOUSE_FILTER_IGNORE
			plano.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
			plano.texture=LAGO
			plano.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
			mat.shader=AGUA
			mat.set_shader_parameter("vapor",ruido)
			mat.set_shader_parameter("delante",plano==bruma)

func reconstruir(rutas:Array[Dictionary], niveles:Array[Dictionary]):
	for ruta in rutas:
		if ruta.abierta or ruta.recorrida:
			var curva:=Curve2D.new()
			for punto in ruta.points: curva.add_point(punto)
			ruta.curva=curva
			ruta.pasos=clampi(roundi(curva.get_baked_length()/75.),5,8)
	var puente=preload("res://scripts/map/viaducto.gd").new().construir(rutas)
	limpiar_rastro()
	routes=rutas
	levels=niveles
	piedra.mesh=puente
	call_deferred("ajustar")
func ajustar():
	for capa in [agua,bruma]:
		capa.material.set_shader_parameter("alto",size.y/maxf(1.,size.x*1.5))
	queue_redraw()

func _process(delta: float) -> void:
	if not motion_enabled or not is_visible_in_tree():return
	time+=delta
	pulso=maxf(0.,pulso-delta*4.5)
	for capa in [agua,bruma]:
		capa.material.set_shader_parameter("reloj",time)
	if edad>=0.:
		edad+=delta
		if suceso=="campanario":
			agua.material.set_shader_parameter("torre",smoothstep(0.,3.,edad)*(1.-smoothstep(7.,11.,edad)))
		if edad>11.:
			edad=-1.
			pausa=azar.randf_range(21.,53.)
	else:
		pausa-=delta
		if pausa<=0.:
			var n:=azar.randi_range(0,59)
			invocar("rey" if n==0 else ("cortejo" if n<28 else ("reflejo" if n<42 else "campanario")))
	queue_redraw()

func invocar(tipo:String):
	var vista:=get_global_transform_with_canvas().affine_inverse()*get_viewport_rect()
	var opciones:=[]
	for ruta in routes:
		var p:PackedVector2Array=ruta.points
		if absf(p[0].x-p[-1].x)>160. and absf(p[16].y-vista.get_center().y)<245.:
			opciones.append(p)
	if opciones.is_empty():
		pausa=3.
		return
	var camino:PackedVector2Array=opciones[azar.randi_range(0,opciones.size()-1)]
	var centro:=camino[16]
	origen=centro+Vector2(0,72)
	senda=camino
	if tipo=="rey": origen=camino[19]
	if tipo=="campanario":
		agua.material.set_shader_parameter("centro",origen)
	suceso=tipo
	edad=0.

func figura(pos:Vector2,h:float,color:Color,fase:float):
	var a:=color.a
	var d:=h*.18
	draw_colored_polygon(PackedVector2Array([pos+Vector2(-d,0),pos+Vector2(-d*.57,-h*.75),pos+Vector2(0,-h),pos+Vector2(d*.56,-h*.73),pos+Vector2(d*(1.3+.32*sin(fase)),0)]),color)
	draw_circle(pos-Vector2(0,h*.766),d*.45,Color(.036,.032,.028,a))
	draw_line(pos+Vector2(-d*.42,-h*.68),pos-Vector2(d*.77,1),Color(.9,.74,.51,.62*a),.85,true)

func aparicion():
	var a:=smoothstep(0.,2.,edad)*(1.-smoothstep(7.8,11.,edad))
	match suceso:
		"cortejo":
			for j in 7:
				var x:=clampf(12.+edad*1.27-j*1.13,1.,30.)
				var p:=senda[int(x)].lerp(senda[int(x)+1],x-floorf(x))+Vector2(0,sin(j+edad*3.1))
				figura(p,15.+j%3,Color(.07,.06,.055,.78*a),edad+j)
				if j%3==0:draw_circle(p+Vector2(4,-11),1.35,Color(1,.76,.35,a))
		"rey":
			figura(origen,47.,Color(.68,.52,.19,a*.62),edad)
			for k in 3:
				draw_line(origen+Vector2(k*3-3,-42),origen+Vector2(k*4-4,-48-k%2*3),Color(.85,.69,.33,a*.58),1.4,true)
		"reflejo":
			for j in 54:
				var p:=origen+Vector2(j*3.-80.,sin(j*.06)*25+sin(edad*2.+j)*2.)
				draw_line(p,p+Vector2(4,0),Color(.81,.63,.34,.31*a),1.5)
				if j%10==0:draw_line(p,p+Vector2(0,-25),Color(.68,.59,.45,.23*a),3.)

func _draw() -> void:
	var vista:=get_global_transform_with_canvas().affine_inverse()*get_viewport_rect()
	for level in levels:
		var y:float=level.y
		if absf(y-vista.get_center().y)>vista.size.y*.5:continue
		draw_string(RitualDesign.heading_font(),Vector2(12,y),"%02d"%(level.column+1),HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color("d1bb8c"))
	for ruta in routes:
		var puntos:PackedVector2Array=ruta.points
		if absf(puntos[16].y-vista.get_center().y)>vista.size.y*.5+235.:continue
		if ruta.cerrada:
			continue
		if ruta.abierta and caminando==ruta.to:
			_huellas(ruta,pisadas,true)
		elif ruta.recorrida:
			_huellas(ruta,ruta.pasos,false)
		elif not caminando and (ruta.abierta or hover_node==ruta.from or hover_node==ruta.to):
			var cerca:bool=hover_node==ruta.from or hover_node==ruta.to
			var luz:=Color("ffdb92") if cerca else Color("b4d3dc")
			var fuerza:=1. if ruta.abierta else .39
			draw_polyline(puntos,Color(luz,.25*fuerza),7.,true)
			draw_polyline(puntos,Color(luz,.85*fuerza),2.,true)
			if motion_enabled and ruta.abierta:
				var paso:=fposmod(time*.22+float(ruta.offset),1.)*31.
				var p:=puntos[int(paso)].lerp(puntos[int(paso)+1],fposmod(paso,1.))
				draw_circle(p,5,Color(luz,.24))
				draw_circle(p,2,luz)
		if absf(puntos[0].x-puntos[-1].x)>168.:
			var farol:=puntos[12]+Vector2(0,-11)
			draw_rect(Rect2(farol-Vector2(3,13),Vector2(6,14)),Color("392e23"))
			draw_rect(Rect2(farol-Vector2(1.5,16),Vector2(3,5)),Color("ffdf92"))
			for j in 4:
				draw_circle(farol-Vector2(0,14),4+j*4,Color(1,.57,.16,.07+.021*sin(time*4.+farol.x)))
	if motion_enabled and edad>=0.:aparicion()
	if not caminando:_orientar()

func _orientar():
	var t:=time if motion_enabled else 0.
	var latido:=.5+.5*sin(t*2.3)
	var dorado:=Color("ffda86")
	if posicion:
		# El halo queda bajo la miniatura y sigue la cámara y la niebla.
		var pie:=centro_actual+Vector2(0,24)
		draw_set_transform(pie,0,Vector2(1.,.54))
		for i in 20:
			draw_circle(Vector2.ZERO,105.-i*3.+latido*6.,Color(1.,.58,.12,.033))
		for i in 8:
			var a:=TAU*i/8.+t*.085
			draw_arc(Vector2.ZERO,72.+latido*3.,a+.06,a+.69,15,Color(dorado,.74),1.8,true)
		draw_set_transform(Vector2.ZERO)
		for i in 22:
			var vida:=fposmod(.618*i+t*.26,1.)
			var x:=65.*sin(i*12.1)+sin(t+i)*5.
			var p:=pie+Vector2(x,-vida*(80.+i%6*8.)+10.*cos(i))
			var brillo:=sin(PI*vida)
			draw_circle(p,4.,Color(1.,.63,.18,.25*brillo))
			draw_circle(p,1.6,Color(dorado,brillo))
		var cima:=centro_actual-Vector2(0,103+latido*5.)
		for i in 6:draw_circle(cima,23.-3*i,Color(1.,.65,.22,.055))
		preload("res://scripts/ui/ritual/astro41.gd").star(self,cima,13.,dorado)
		draw_polyline([cima+Vector2(-9,11),cima+Vector2(0,20),cima+Vector2(9,11)],dorado,2.,true)
	else:
		# Solo los accesos visibles y realmente transitables.
		for p in entradas:
			var base:=p+Vector2(0,112)
			draw_line(base,base+Vector2(0,63),Color("b58b52"),1.6,true)
			for i in 3:
				var y:=fposmod(t*.59+i/3.,1.)
				var c:=base+Vector2(0,49.-y*52.)
				var luz:=Color(dorado,.36+.64*sin(PI*y))
				draw_polyline([c+Vector2(-9,7),c,c+Vector2(9,7)],Color("16110c"),5.,true)
				draw_polyline([c+Vector2(-9,7),c,c+Vector2(9,7)],luz,2.2,true)

func limpiar_rastro() -> void:
	caminando=null
	pisadas=0
	pulso=0.
	queue_redraw()

func caminar(destino:MapNodeData, paisaje:Node) -> void:
	if not motion_enabled: return
	for ruta in routes:
		if not ruta.abierta or ruta.to!=destino: continue
		caminando=destino
		var total:int=ruta.pasos
		for i in total:
			if caminando!=destino or not motion_enabled: break
			pisadas=i+1
			pulso=1.
			pisada.emit(ruta.curva,_distancia(ruta,i))
			paisaje.pisar(i,i==total-1,_humedad(ruta,i))
			queue_redraw()
			var intervalo:=.35 if i%2==0 else .32
			if i==total-2: intervalo=.39
			if i==total-1: intervalo=.26
			await get_tree().create_timer(intervalo,false).timeout
		return

func _distancia(ruta:Dictionary, indice:int) -> float:
	var largo:float=ruta.curva.get_baked_length()
	var margen:=minf(99.,largo*.35)
	return lerpf(57.,largo-margen,float(indice)/(ruta.pasos-1))

func _humedad(ruta:Dictionary, i:int) -> float:
	# La piedra cerca de los estribos retiene agua. La parte más alta se seca.
	var u:float=float(i)/(ruta.pasos-1)
	return clampf(.89-.68*sin(PI*u)+.18*sin(i*4.2+ruta.points[0].x),.12,1.)

func _huellas(ruta:Dictionary, cantidad:int, marcha:bool) -> void:
	var curva:Curve2D=ruta.curva
	var limite:=curva.get_baked_length() if cantidad==ruta.pasos else _distancia(ruta,cantidad-1)
	var trazo:=PackedVector2Array()
	for i in range(0,int(limite),8): trazo.append(curva.sample_baked(i))
	trazo.append(curva.sample_baked(limite))
	# La película de agua oscurece las losas sin ocultar sus juntas.
	draw_polyline(trazo,Color("070f164d"),12.,true)
	draw_polyline(trazo,Color("0b131c76"),6.,true)
	for i in cantidad:
		var d:=_distancia(ruta,i)
		var dir:=curva.sample_baked_with_rotation(d).x
		var lado:=1. if i%2==0 else -1.
		var p:=curva.sample_baked(d)+dir.orthogonal()*lado*2.3
		var luz:=pulso if marcha and i==cantidad-1 else 0.
		var agua:=_humedad(ruta,i)
		var giro:=dir.angle()+lado*.105+sin(p.x)*.05
		draw_set_transform(p,giro,Vector2(.96+.09*sin(p.y),lado*(.84+.21*agua)))
		# Talón desgastado, arco interrumpido y puntera arrastrada.
		for j in 9:
			var y:=(j-4.)*.94
			var borde:=y*y*.24
			var grano:=sin(p.x*1.3+j*71.1)
			var tono:=Color(.029,.046,.052,.68+.21*grano)
			draw_line(Vector2(-3.+borde*.65+grano,y),Vector2(10.-borde+grano,y),tono,1.25,true)
			if j>0 and j<8:
				draw_line(Vector2(-11.+borde+grano,y),Vector2(-6.+.6*grano,y),tono,1.3,true)
			if j<3: draw_line(Vector2(-7.,y),Vector2(0.,y),Color(tono,.45),1.,true)
		var reflejo:=Color(.68,.75,.72,.32+.27*agua+.33*luz)
		for j in 6:
			var x:=sin(p.y+j*35.)*8.
			var y:=cos(p.x+j*13.)*3.2
			draw_line(Vector2(x,y),Vector2(x+1.6+agua*1.9,y-.45),reflejo,.75,true)
		for j in 7:
			var ang:=p.y+j*2.4
			var gota:=Vector2(cos(ang)*12.,sin(ang)*5.)*(1.+(1.-luz)*.32)
			draw_circle(gota,.42+.48*agua,Color(.05,.06,.06,.85),true,-1,true)
			if luz>0.:
				draw_line(gota,gota+Vector2.from_angle(ang)*luz*3.,Color(.83,.88,.83,luz*agua),1.,true)
		draw_set_transform(Vector2.ZERO)

static func curve(start:Vector2,end:Vector2)->PackedVector2Array:
	var points:=PackedVector2Array()
	var dif:=end-start
	var lado:=1. if sin(start.x*.04+end.x*.08)>0. else -1.
	var deriva:=lado*(48. if absf(dif.x)<130. else 14.)
	var a:=start+Vector2(dif.x*.27+deriva,dif.y*.54)
	var b:=end+Vector2(-dif.x*.26+deriva,dif.y*-.54)
	for i in 33:
		var t:=i/32.
		points.append(start.bezier_interpolate(a,b,end,t)+Vector2(0.,24.-sin(t*PI)*16.))
	return points
