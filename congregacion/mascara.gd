extends Node2D
const CLOTH=preload("res://congregacion/manto.png")
const FACES=preload("res://congregacion/caras.png")
const ARM=preload("res://congregacion/brazo.png")
const ORDEN=preload("res://congregacion/liturgia.gd").RUEDA
var silenced:=[-10.,-10.,-10.,-10.,-10.,-10.,-10.]
var reglas
var foco:=-1
var pulso:=-1
var intensidad:=0.
const ORO=Color("facb72")
var mantos=[]
var t:=0.
var fase:=0.
var gesto:=0.
var cast:=0.
var slam:=0.
var impulso:=0.
var elegida:=0
var origen:=Vector2.ZERO
var rostro:=Vector2.ZERO

var edad:=-1.
var velo
var sima
var orbital:=0.
var velocidad:=0.
var orientacion:=0.
const GIRO:=7.
const COLA:=48.
var anterior:=-1
var penumbra:GradientTexture2D
var mota:GradientTexture2D
var ejes:=PackedVector2Array()
func radial(tamano:int,opacidades:PackedFloat32Array,distancias:PackedFloat32Array)->GradientTexture2D:
	var textura=GradientTexture2D.new()
	var g=Gradient.new()
	var colores=PackedColorArray()
	for alpha in opacidades:colores.append(Color(1,1,1,alpha))
	g.offsets=distancias
	g.colors=colores
	textura.gradient=g
	textura.width=tamano
	textura.height=tamano
	textura.fill=GradientTexture2D.FILL_RADIAL
	textura.fill_from=Vector2(.5,.5)
	textura.fill_to=Vector2(1.,.5)
	return textura

# Los cuatro contornos son radiales y comparten el mismo abanico de 64
# triángulos. Cambian las posiciones, nunca la conectividad ni las UV.
var centros:=PackedVector2Array()
var rostros:Array[Transform2D]=[]
var abanico:=PackedInt32Array()
var tintas:Array[PackedColorArray]=[]
var fragmentos:Array=[]

# Dos superficies inmutables. Solo cambia el material de cada instancia.
# Conservar los 53 × 53 vértices y la diagonal de cada celda del Polygon2D.
static var telas: Array[ArrayMesh] = [null, null]

static func preparar_manto(i:int) -> ArrayMesh:
	if telas[i]: return telas[i]
	var vertices := PackedVector2Array()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()
	var atlas := CLOTH.get_size()
	for y in 53:
		for x in 53:
			var p := Vector2(x,y)/52.
			vertices.append(p*887.)
			uv.append((p*Vector2(877+13*i,886)+Vector2(881*i,0))/atlas)
			if x==0 or y==0: continue
			var k := y*53+x
			indices.append_array(PackedInt32Array([k-1,k-54,k-53, k-53,k,k-1]))
	var surface := []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = vertices
	surface[Mesh.ARRAY_TEX_UV] = uv
	surface[Mesh.ARRAY_INDEX] = indices
	var tela := ArrayMesh.new()
	tela.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surface)
	telas[i] = tela
	return tela

func _ready():
	rostros.resize(7)
	for k in 64:
		abanico.append(64)
		abanico.append(k)
		abanico.append((k+1)%64)
	for layer in 4:tintas.append(PackedColorArray([Color(.014,.009,.018,.87-.195*layer)]))
	for i in 7:fragmentos.append(preparar_fragmentos(i))
	# Opacidad acumulada de los dieciséis discos de la sombra original.
	penumbra=radial(192,[.832,.832,.72,.557,.349,.14,0.],[0.,.09,.25,.5,.75,.92,1.])
	mota=radial(32,[1.,1.,0.],[0.,.82,1.])
	for h in 64:ejes.append(Vector2.from_angle(TAU*h/64.))
	material=ShaderMaterial.new()
	material.shader=preload("res://congregacion/azogue.gdshader")
	for i in 2:
		var mesh:=MeshInstance2D.new()
		mesh.mesh=preparar_manto(i)
		mesh.texture=CLOTH
		mesh.material=ShaderMaterial.new()
		mesh.material.shader=preload("res://congregacion/escena.gdshader")
		mesh.show_behind_parent=true
		add_child(mesh)
		mantos.append(mesh)
	velo=ColorRect.new()
	velo.position=Vector2(-299,-55)
	velo.size=Vector2(1480,1060)
	velo.mouse_filter=Control.MOUSE_FILTER_IGNORE
	velo.show_behind_parent=true
	velo.material=ShaderMaterial.new()
	velo.material.shader=preload("res://congregacion/velo.gdshader")
	add_child(velo)
	sima=ColorRect.new()
	sima.size=Vector2(494.,574.)
	sima.mouse_filter=Control.MOUSE_FILTER_IGNORE
	sima.show_behind_parent=true
	sima.material=ShaderMaterial.new()
	sima.material.shader=preload("res://congregacion/sima.gdshader")
	add_child(sima)

func actualizar(reloj:float,etapa:float,cara:int,accion:float,golpe:float):
	var dt=clampf(reloj-t,.0,.09)
	t=reloj
	fase=etapa
	elegida=cara
	gesto=accion
	impulso=golpe
	var coro=get_parent()
	var blanco=smoothstep(.25,.98,fase)
	var parar=coro.c.targeting_line.is_active or coro.c._action_in_progress
	velocidad=move_toward(velocidad,0. if parar else (.152+.038*sin(t*1.42))*blanco,dt*1.85)
	orbital+=velocidad*dt
	material.set_shader_parameter("fase",blanco)
	var sello=0
	if coro.canon:
		for i in 7:
			if not coro.r.rotas[i] and not coro.fissures[i]:sello|=1<<i
	material.set_shader_parameter("reloj",t)
	material.set_shader_parameter("protegidas",sello)
	var niebla=smoothstep(.09,.47,fase)*(1.-smoothstep(.54,.96,fase))
	velo.visible=niebla>.005
	velo.material.set_shader_parameter("pulso",niebla)
	velo.material.set_shader_parameter("reloj",t)
	for i in 2:
		var m=mantos[i]
		m.visible=fase>.008 if i else fase<.992
		m.material.set_shader_parameter("t",t)
		m.material.set_shader_parameter("fase",float(i))
		m.material.set_shader_parameter("fuerza",impulso)
		m.material.set_shader_parameter("apertura",fase-float(i))
		m.material.set_shader_parameter("conjuro",cast)
		m.material.set_shader_parameter("golpe",slam)
		m.position.y=-14*i
	origen=Vector2(286,530).lerp(Vector2(310,494),fase)+Vector2(5*sin(1.75*t)-23*impulso+10*cast-13*slam,20*impulso-5*sin(3.5*t)-10*cast+12*slam)
	sima.visible=blanco>0.
	sima.position=origen-sima.size*.5
	sima.material.set_shader_parameter("reloj",t)
	sima.material.set_shader_parameter("umbral",blanco)
	centros.resize(7)
	for i in 7:centros[i]=calcular_lugar(i)
	rostro=lugar(cara)
	var theta=wrapf((rostro-origen).angle()+PI*.5,-PI,PI)
	# Manecilla: el brazo gira sobre el centro del hueco hasta la máscara elegida.
	if anterior<0:orientacion=theta
	else:orientacion+=angle_difference(orientacion,theta)*(1.-exp(-dt*GIRO))
	anterior=cara
	queue_redraw()

func lugar(i:int)->Vector2:
	return centros[i] if centros.size()==7 else calcular_lugar(i)

func calcular_lugar(i:int)->Vector2:
	var ang:float=TAU*ORDEN.find(i)/7.-PI*.5+orbital
	var amp:=Vector2(154,165).lerp(Vector2(183,209),fase)
	var offset:=Vector2.ZERO
	if not reglas.rotas[i]:
		match i:
			0:offset.y=-8.*pow(maxf(0.,sin(8*t)),3)*(.5+.5*sin(2*t))
			1:offset=Vector2(4*sin(25*t),-7)*pow(maxf(0.,cos(t*2)),3)
			2:offset.x=5*sin(12*t)*cos(3*t)
			3:offset.y=6.+6.*sin(t*1.3)
			4:offset.y=-6*sin(t*.9)
			5:offset.y=-10.*pow(maxf(0.,cos(3*t)),6)
			6:offset.x=7*cos(2*t)
	return origen+offset+Vector2.from_angle(ang)*(amp+Vector2.ONE*((28.*gesto if i==elegida else 0.)+4*sin(2*t+i)))

func brillo(p:Vector2,r:float,c:Color,a:float):
	if a<=.001 or r<=0.:return
	draw_texture_rect(penumbra,Rect2(p-Vector2.ONE*r,Vector2.ONE*(2.*r)),false,Color(c,a))

func chispa(p:Vector2,r:float,c:Color):
	if c.a<.008 or r<.15:return
	draw_texture_rect(mota,Rect2(p-Vector2.ONE*r,Vector2.ONE*(2.*r)),false,c)
func _draw():
	var dir:=(rostro-origen).normalized()
	var giro:=orientacion
	var aim:=Vector2.UP.rotated(giro)
	var escala:=.243+fase*.026
	var base:=origen
	var distancia:=base.distance_to(rostro)
	var largo:=(1.-gesto)*(.46*320*escala)+gesto*minf(distancia-55.-320*escala,72.+fase*65)
	var wrist:=base+aim*largo
	var c:=Color("ff8b47") if elegida in [1,4,6] else ORO
	for i in 7:
		var p:=lugar(i)
		if reglas!=null and reglas.rotas[i]:
			fractured(p,i)
			continue
		var carga:int=reglas.memorias[i].size() if reglas!=null else 0
		aura(p,i,carga)
		var pick:=gesto if elegida==i else 0.
		var act:=1.-gesto*.18+pick*.31+(.18 if i==foco else 0.)
		brillo(p+Vector2(-3,9),66.,Color.BLACK,.84)
		for signum in [-1.,1.]:
			var radial:=(p-origen).normalized()
			var ancla:Vector2=p+radial.orthogonal()*signum*24.
			draw_line(ancla,ancla+radial*57.+radial.orthogonal()*signum*21.,Color(ORO,.32),1.,true)
		brillo(p,65+pick*30,c,pick*.52)
		var tilt:float=[.1*sin(8.*t),.065*sin(20*t),.17*sin(t*4),-.22+.07*cos(t),.024*sin(t),.055*cos(12*t),.28*sin(1.7*t)][i]
		var breath:float=[.03*sin(8*t),.06*cos(4*t),.014*cos(10*t),.03*sin(t),.02*cos(1.3*t),.1*pow(maxf(0.,cos(t*3)),6),.04*cos(t*2)][i]
		var escala_cara=Vector2(scale.y/scale.x,1.+breath)*(.224+.066*fase+pick*.049)
		rostros[i]=Transform2D(tilt,escala_cara,0.,p)
		draw_set_transform_matrix(rostros[i])
		draw_texture_rect_region(FACES,Rect2(-221,-220,442,440),Rect2((i%4)*443.5,443.5*floori(i/4.),442,440),Color(act,act,act))
		draw_set_transform(Vector2.ZERO)
		if i==3 and not get_parent().canon:
			var age:=fposmod(t*.81,1.)
			draw_line(p+Vector2(-12,2),p+Vector2(-12,3+age*31),Color(ORO,.78*(1.-age)),1.6,true)
		for j in carga:
			var b:=p+Vector2((j-(carga-1)*.5)*10.,52+fase*5.)
			draw_circle(b,5.,Color.BLACK)
			draw_colored_polygon([b+Vector2.UP*5,b+Vector2.RIGHT*3,b+Vector2.DOWN*5,b+Vector2.LEFT*3],ORO)
	if gesto>.6:
		for side in [-1,1]:
			var start:Vector2=wrist+aim*312*escala+aim.orthogonal()*side*62*escala
			var end:Vector2=rostro-dir*44+dir.orthogonal()*side*14
			var prev:=start
			for j in range(1,13):
				var u:=j/12.
				var b:=start.lerp(end,u)+dir.orthogonal()*sin(PI*u)*sin(t*9.+side)*4.
				draw_line(prev,b,Color(c,(gesto-.6)*1.8),1.2,true)
				prev=b
			brillo(start,9,c,(gesto-.6)*2.)
	# La muñeca comparte un solo brazalete. El antebrazo sale del fondo del hueco.
	# El antebrazo nace en el eje y deja una cola corta al otro lado, como una aguja.
	var len:=largo+COLA*escala
	draw_set_transform(wrist,giro)
	draw_texture_rect_region(ARM,Rect2(-66*escala,-14*escala,132*escala,len+14*escala),Rect2(205,307,132,415))
	draw_set_transform(wrist,giro)
	var frame:=clampi(roundi(gesto*3.),0,3)
	draw_texture_rect_region(ARM,Rect2(-271.5*escala,-320*escala,543*escala,358*escala),Rect2(543*frame,0,543,358))
	draw_set_transform(Vector2.ZERO)
	for j in 56:
		var u:=fposmod(t*(.18+.016*(j%4))+.618*j,1.)
		var q:=lugar(j%7).lerp(origen,u*.91)+Vector2.from_angle(j+t)*sin(PI*u)*23.
		chispa(q,1.+j%2,Color(c,sin(u*PI)*(.29+gesto*.34)))

	if get_parent().canon and get_parent().alive():
		get_parent().canon.mostrar(self)
func aura(p:Vector2,i:int,carga:int):
	var abierta:=i==foco
	var fuerza:float=(.93 if abierta else .35)+(.55 if carga else .0)+(.75*intensidad if i==pulso else 0.)
	var radio:=Vector2(44.*scale.y/scale.x,52.)*(1.+.1*fase+.19*gesto*int(i==elegida))
	var radios:=PackedFloat32Array()
	radios.resize(64)
	for k in 64:
		var a:=TAU*k/64.
		radios[k]=1.+.068*sin(6*a+t*2.7+i)+.086*sin(3*a-t*2+i)+.045*cos(13*a-t*4.2+i)
	var puntos:=PackedVector2Array()
	puntos.resize(65)
	puntos[64]=p
	var rid=get_canvas_item()
	var paso=int(t*9)
	for layer in 4:
		for k in 64:puntos[k]=p+ejes[k]*radio*(radios[k]+.045*layer)
		RenderingServer.canvas_item_add_triangle_array(rid,abanico,puntos,tintas[layer])
		if layer==2 or layer==3:
			for tramo in 4:
				var offset=(paso+tramo*16+layer*4)%64
				var cadena=puntos.slice(offset,mini(64,offset+10))
				if offset>54:cadena.append_array(puntos.slice(0,offset-54))
				draw_polyline(cadena,Color(ORO,fuerza*(.88 if layer==2 else .46)),1.5,true)
	for j in 22:
		var edad:=fposmod(t*.53+i*.168+j*.618,1.)
		var v:=Vector2.from_angle(j*4.8+i+t*.28)
		var q:=p+v*radio*(1.+edad*.33)-Vector2(0,edad*23)
		var a:=sin(PI*edad)
		chispa(q,(3+j%6)*a,Color(.012,.005,.017,.34*a))
		chispa(q,1.65*a,Color(ORO,clampf(a*fuerza,0.,1.)))

# Trozos de la cara original recortados en UV. Se desprenden en el impacto y
# conservan solo una porción de la expresión en el borde exterior del hueco.
func fractured(p:Vector2,i:int):
	var age=maxf(0.,t-silenced[i])
	var open=smoothstep(.0,.48,age)
	var d=(p-origen).normalized()
	brillo(p,55.,Color.BLACK,.94)
	var side:float=[-1.,1.,-1.,1.,-1.,-1.,-1.][i]
	var vscale=Vector2(scale.y/scale.x,1.)*(.224+.066*fase)*(1.-open*.09)
	for g in 4:
		var fade=1.-open*[.28,.53,.98,1.][g]
		if fade<.04:continue
		var points:PackedVector2Array=fragmentos[i][g][0]
		var uv:PackedVector2Array=fragmentos[i][g][1]
		var speed=Vector2(side*(4. if g==0 else 9.),4.+7.*g) if g<2 else Vector2(-side*(39.+g*5.),-32.+g*10.)
		var move=speed*open+Vector2.DOWN*(pow(minf(age,.6),2)*232. if g>=2 else 0.)
		draw_set_transform(p+move+d*open*3.,side*open*[.16,-.38,-.67,.88][g],vscale)
		var ink=Color.WHITE.lerp(Color(.64,.57,.51),open)
		ink.a=fade
		draw_polygon(points,PackedColorArray([ink]),uv,FACES)
	draw_set_transform(Vector2.ZERO)

func preparar_fragmentos(i:int)->Array:
	var side:float=[-1.,1.,-1.,1.,-1.,-1.,-1.][i]
	var shift:float=[.11,-.12,.18,.05,-.04,.08,.16][i]
	var cell=Vector2((i%4)*443.5,443.5*floori(i/4.))
	var resultado=[]
	var groups=[
		[[-1,-1],[.08,-1],[-.01,-.62],[.17,-.38],[-.12,-.19],[.01,.06],[-.47,.14],[-1,.58]],
		[[-1,.58],[-.47,.14],[.01,.06],[-.16,.33],[.22,.61],[.08,1],[-1,1]],
		[[.08,-1],[1,-1],[1,-.1],[.35,.22],[.01,.06],[-.12,-.19],[.17,-.38],[-.01,-.62]],
		[[.01,.06],[.35,.22],[1,-.1],[1,1],[.08,1],[.22,.61],[-.16,.33]]]
	for g in groups.size():
		var points=PackedVector2Array()
		var uv=PackedVector2Array()
		for pair in groups[g]:
			var x=pair[0]+(shift if absf(pair[0])<.8 else 0.)
			var local=Vector2(x*-side,pair[1])*219.
			points.append(local)
			uv.append((cell+local+Vector2(221.,220.))/FACES.get_size())
		resultado.append([points,uv])
	return resultado
