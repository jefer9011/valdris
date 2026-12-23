extends RefCounted
## Apoyos y articulaciones en el espacio del dibujo de 448 px.
## Los huesos controlan el reposo y la recuperación. El ataque conserva su atlas.
enum { SUELO, CADERA, PETO, CABEZA, HOMBRO, CODO, ARMA, ESCUDO, MANO, HUESOS }
const TRAMOS := 6
const BANDAS := 3
var palido: bool
var reloj := 0.
var malla := ArrayMesh.new()
var base := PackedVector2Array()
var puntos := PackedVector2Array()
var uv := PackedVector2Array()
var indices := PackedInt32Array()
var huesos: Array[Transform2D] = []
var primario := PackedInt32Array()
var secundario := PackedInt32Array()
var mezcla := PackedFloat32Array()
var vuelo := PackedFloat32Array()
var tramo := PackedInt32Array()
var fraccion := PackedFloat32Array()
var tela := PackedVector2Array()
var velocidad := PackedVector2Array()
const Paso=preload("res://scripts/combat/pulso.gd")
var marcha:Paso
var asiento:=Vector2.ZERO
var apoyo := 1.
var intensidad := 0.
var caida := Vector2.ZERO
var impulso := Vector2.ZERO
var pendulo := 0.
var giro := 0.
var perfil := PackedFloat32Array()
var firme := PackedFloat32Array()
var banda_y := PackedFloat32Array()
var ancho := 0
var suavizado := PackedVector2Array()
var ultimo := -1
var ultima_guardia := -1

func _init(es_caballero:bool):
	palido=es_caballero
	huesos.resize(HUESOS)
	huesos.fill(Transform2D.IDENTITY)
	tela.resize(TRAMOS*BANDAS)
	velocidad.resize(TRAMOS*BANDAS)
	# Más resolución en las muñecas, el perfil y los bordes de metal.
	var rect:=Rect2(0,0,448,448) if palido else Rect2(56,128,304,288)
	var paso:=11 if palido else 8
	var nx:=ceili(rect.size.x/paso)
	var ny:=ceili(rect.size.y/paso)
	ancho=nx+1
	for y in ny+1:
		for x in nx+1:
			var p:=rect.position+rect.size*Vector2(float(x)/nx,float(y)/ny)
			base.append(p)
			if x*y>0:
				var k:=base.size()-1
				indices.append_array(PackedInt32Array([k-nx-2,k-nx-1,k,k-nx-2,k,k-1]))
	suavizado.resize(base.size())
	puntos.resize(base.size())
	uv.resize(base.size())
	_pesos(false)

func _articular(a:int,b:int,t:float):
	primario.append(a)
	secundario.append(b)
	mezcla.append(t)

func _pesos(alzada:bool):
	primario.clear()
	secundario.clear()
	mezcla.clear()
	tramo.clear()
	firme.clear()
	perfil.clear()
	banda_y.clear()
	fraccion.clear()
	vuelo.clear()
	ultima_guardia=int(alzada)
	for p in base:
		var x:=p.x
		var y:=p.y
		var pie:=smoothstep(358.,390.,y)*smoothstep(138.,168.,x) if not palido else smoothstep(355.,390.,y)*smoothstep(67.,115.,x)*(1.-smoothstep(358.,391.,x))
		if not palido:pie=maxf(pie,smoothstep(353.,378.,y)*smoothstep(247.,274.,x))
		firme.append(1.-pie)
		var distancia:float
		var borde:float
		if palido:
			# Espada y mano izquierda comparten una sola transformación rígida.
			if x<minf(192.,187.-(y-251.)*.66) and y>211.:
				_articular(CODO,ARMA,smoothstep(211.,233.,y))
			elif x<201. and y>142. and y<247.:
				_articular(PETO,CODO,smoothstep(144.,208.,y))
			elif y<114. and x<215.:
				_articular(CABEZA,PETO,smoothstep(71.,114.,y))
			elif x>233. and x<324. and y<278.:
				_articular(HOMBRO,MANO,smoothstep(134.,227.,y))
			elif y<212.:
				_articular(PETO,CADERA,smoothstep(132.,212.,y))
			else:
				_articular(CADERA,SUELO,smoothstep(223.,361.,y))
			distancia=(x-239.)/185.
			borde=284.+clampf(y-128.,0.,145.)*.22+maxf(0.,y-274.)*.38
		else:
			# El perfil completo y el cabello acompañan a la nuca. Sólo se funden
			# los bordes exteriores con la hombrera, el cuello y el escudo.
			perfil.append(smoothstep(172.,208.,x)*(1.-smoothstep(288.,320.,x))*(1.-smoothstep(216.,252.,y)))
			var brazo:=192.+(294.-y)*.49
			var escudo:=270. if alzada else 280.+maxf(0.,y-279.)*.30
			if x<brazo-30. and x<187.:
				_articular(HOMBRO,CADERA,smoothstep(191.,342.,y))
			elif x>=escudo and y<(303. if alzada else 392.):
				_articular(ESCUDO,ESCUDO,0.)
			elif x>260. and y<292.:
				_articular(PETO,ESCUDO,smoothstep(260.,escudo,x))
			elif y>268. and x<maxf(160.,brazo+19.) and x<204.:
				_articular(CODO,ARMA,smoothstep(268.,292.,y))
			elif y>209. and y<299. and x<brazo+17.:
				_articular(HOMBRO,CODO,smoothstep(223.,277.,y))
			elif y<290.:
				_articular(PETO,CADERA,smoothstep(239.,290.,y))
			else:
				_articular(CADERA,SUELO,smoothstep(292.,374.,y))
			distancia=(219.-x)/136.
			borde=brazo-15.-12.*smoothstep(324.,362.,y)
		var nivel:=clampf((y-(112. if palido else 244.))/(132. if palido else 73.),0.,1.9999)
		var banda:=int(nivel)
		banda_y.append(fmod(nivel,1.))
		var s:=clampf(distancia,0.,.9999)*(TRAMOS-1)
		tramo.append(banda*TRAMOS+int(s))
		fraccion.append(fmod(s,1.))
		var libre:=smoothstep(borde-6.,borde+38.,x) if palido else (1.-smoothstep(borde-36.,borde,x))*smoothstep(141.,241.,y)
		vuelo.append(libre*smoothstep(.03,.85,distancia))

func soltar(fuerza:float):
	# Un golpe desplaza los hombros antes que el extremo del paño.
	var lado:=1. if palido else -1.
	apoyo=0.
	intensidad=fuerza
	impulso=Vector2(lado*54.,106.)*fuerza
	giro+=lado*.74*fuerza
	for i in velocidad.size():
		var t:=float(i%TRAMOS)/(TRAMOS-1)
		velocidad[i]+=Vector2(lado*29.,-67.)*t*fuerza

func avanzar(dt:float,guardia:=0.):
	# Subpasos acotados para que ni una pausa ni una pantalla lenta lancen la tela.
	var resto:=minf(dt,.12)
	while resto>.000001:
		var h:=minf(resto,1./90.)
		reloj+=h
		apoyo+=h
		resto-=h
		impulso+=(-caida*109.-impulso*14.)*h
		caida+=impulso*h
		var latido:=reloj*1.53+1.1 if palido else reloj*1.83
		var aire:=sin(latido)+.24*sin(2.*latido-.65)
		var meta:float=(.030 if palido else .068)*aire+.012*sin(3.15*reloj)
		giro+=((meta-pendulo)*(33. if palido else 47.)-giro*6.)*h
		pendulo=clampf(pendulo+giro*h,-.135,.135)
		var viento:=sin(reloj*1.41)+.49*sin(reloj*2.86+.7)
		for i in tela.size():
			var n:=i%TRAMOS
			if n==0:continue
			var t:=float(n)/(TRAMOS-1)
			var banda:=float(i/TRAMOS)
			var fase:=reloj*(3.9-.4*banda)-t*4.6+banda*.84
			var onda:=sin(fase)+.39*sin(fase*1.67+1.)
			var soplo:=Vector2((1. if palido else -1.)*(viento*3.6+onda*1.8),onda*(9.8-1.25*banda)+viento*4.)
			var destino:=tela[i-1]*.68+soplo*t
			velocidad[i]+=((destino-tela[i])*(128.-t*54.)-velocidad[i]*11.)*h
			tela[i]=(tela[i]+velocidad[i]*h).limit_length(23.)
	_pose(guardia)

func _girar(i:int,p:Vector2,a:float,delta:Vector2):
	huesos[i]=Transform2D(a,p+delta-p.rotated(a))

func _pose(guardia:float):
	var t:=reloj*.836+.601 if palido else reloj
	var aire:=sin(t*1.83)+.17*sin(t*3.66-.75)
	var carga:=sin(t*1.09+.3)
	var eco:=sin(t*1.83-.54)
	if palido:
		var torso:=Vector2(5.6*carga+2.2*aire,-7.6*aire)+caida
		var mano:=Vector2(2.5*carga, -5.8-3.3*eco)+caida*.46
		# Cuando el puño desciende, la punta descansa sobre el pavimento.
		var filo:=Vector2(-118,167)
		mano.y=minf(mano.y,166.-filo.rotated(pendulo).y)
		_girar(CADERA,Vector2(228,219),.016*carga,torso*.37)
		_girar(PETO,Vector2(224,150),.046*aire,torso)
		_girar(CABEZA,Vector2(169,81),.116*eco+.024*carga,torso+Vector2(2.*eco,-4.8*aire))
		_girar(HOMBRO,Vector2(234,118),.032*aire,torso+Vector2(0,-1.4*eco))
		_girar(CODO,Vector2(179,186),.026*carga,torso.lerp(mano,.65))
		_girar(ARMA,Vector2(155,244),pendulo,mano)
		_girar(MANO,Vector2(285,228),.042*eco,Vector2(5.6*carga-3.5*eco,-3.*aire)+caida*.6)
	else:
		var torso:Vector2=Vector2(2.9*carga+1.7*aire,-3.4*aire)+caida
		var mano:=Vector2(2.7*carga-1.7*eco,-2.5*eco)+caida*.65
		_girar(CADERA,Vector2(234,288),-.015*carga,torso*.39)
		_girar(PETO,Vector2(239,241),.029*aire,torso)
		huesos[CABEZA]=Transform2D(0.,Vector2(2.6*carga+1.2*eco,-3.*aire)+caida*.68)
		_girar(HOMBRO,Vector2(224,228),-.03*eco,torso)
		_girar(CODO,Vector2(209,263),-.035*aire,torso.lerp(mano,.81))
		_girar(ARMA,Vector2(192,294-12*guardia),pendulo,mano)
		var pulso:=sin(1.83*t-.26)
		var pivote:=Vector2(320,389).lerp(Vector2(282,241),guardia)
		_girar(ESCUDO,pivote,.021*pulso-.006*carga,torso*guardia*.78)


func perfil_actual()->Vector2:
	return huesos[CABEZA].origin*smoothstep(0.,.18,apoyo)+asiento

func _geometria(f:int,alzada:bool):
	if ultima_guardia!=int(alzada):_pesos(alzada)
	if ultimo!=f:
		ultimo=f
		var celdas:=Vector2(4,2 if palido else 3)
		for i in base.size():
			var local:=base[i].clamp(Vector2.ONE,Vector2.ONE*447.)
			uv[i]=(Vector2(f%4,f/4)+local/448.)/celdas
	for i in base.size():
		var p:=base[i]
		var pos:Vector2=huesos[primario[i]]*p
		if mezcla[i]>0.:pos=pos.lerp(huesos[secundario[i]]*p,mezcla[i])
		if vuelo[i]>0.:
			var k:=tramo[i]
			var de:=tela[k].lerp(tela[k+1],fraccion[i])
			k+=TRAMOS
			var a:=tela[k].lerp(tela[k+1],fraccion[i])
			pos+=de.lerp(a,banda_y[i])*vuelo[i]
		puntos[i]=pos-p
	# Difundir los desplazamientos en las costuras, nunca las coordenadas UV.
	for paso in 2:
		for i in base.size():
			var x:=i%ancho
			var vecino:=puntos[i-1 if x>0 else i]+puntos[i+1 if x<ancho-1 else i]
			vecino+=puntos[i-ancho if i>=ancho else i]+puntos[i+ancho if i+ancho<base.size() else i]
			suavizado[i]=puntos[i]*.24+vecino*.19
		var tmp:=puntos
		puntos=suavizado
		suavizado=tmp
	# Recuperar la respiración gradualmente al terminar una secuencia dibujada.
	var peso:=smoothstep(0.,.18,apoyo)
	for i in puntos.size():
		var d:=puntos[i]*firme[i]
		if not palido:d=d.lerp(huesos[CABEZA].origin,perfil[i])
		puntos[i]=base[i]+d*peso
		if marcha:
			puntos[i]+=marcha.desplazar(base[i])
		if asiento!=Vector2.ZERO:
			puntos[i]+=asiento*(1.-smoothstep(244.,372.,base[i].y))
	var datos:=[]
	datos.resize(Mesh.ARRAY_MAX)
	datos[Mesh.ARRAY_VERTEX]=puntos
	datos[Mesh.ARRAY_TEX_UV]=uv
	datos[Mesh.ARRAY_INDEX]=indices
	malla.clear_surfaces()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,datos)

func pintar(n:Node2D,atlas:Texture2D,pos:Vector2,f:int,guardia:float=0.,escala:float=1.):
	_geometria(f,guardia>.5)
	n.draw_mesh(malla,atlas,Transform2D(0.,Vector2.ONE*escala,0.,pos))
	if apoyo<.18 or marcha:return
	if palido:
		var brillo:=fposmod(reloj+.83,4.86)/1.17
		if brillo<1.:
			var filo:Transform2D=huesos[ARMA]
			var desde:=pos+(filo*Vector2(141,269))*escala
			var hasta:=pos+(filo*Vector2(37,411))*escala
			_reflejo(n,desde,hasta,brillo,Color("f5ddb5"))
	elif guardia<=0. or guardia>=1.:
		var brillo:=fposmod(reloj+1.92,4.17)/.78
		if brillo<1.:
			var escudo:Transform2D=huesos[ESCUDO]
			var desde:=Vector2(287,288).lerp(Vector2(276,191),guardia)
			var hasta:=Vector2(314,369).lerp(Vector2(287,277),guardia)
			_reflejo(n,pos+(escudo*desde)*escala,pos+(escudo*hasta)*escala,brillo,Color("efb467"))

func _reflejo(n:Node2D,a:Vector2,b:Vector2,t:float,color:Color):
	var centro:=a.lerp(b,.13+.74*smoothstep(0.,1.,t))
	var tangente:=(b-a).normalized()
	var luz:=sin(t*PI)
	for i in 5:
		var v:=tangente*(16.-3.*i)*luz
		n.draw_line(centro-v,centro+v,Color(color,.18*luz),3.-i*.44,true)

# Tierra que levanta la bota al recibir el peso. Sin muestreo aleatorio ni reloj de combate.
func pisada(n:Node2D,pie:Vector2,t:float,vigor:float):
	if t<0. or t>.43:return
	var lado:=1. if palido else -1.
	for i in 13:
		var u:=t-(i%4)*.014
		if u<=0.:continue
		var salida:=Vector2(lado*(58.+(i*79)%153),-(28.+(i*49)%103))*vigor
		var avance:=salida*u+Vector2(0,390.*u*u)
		if avance.y>0.:continue
		var p:=pie+avance+Vector2(lado*(i*31%39),-2.-i%4)
		var ceniza:=Color("b49466") if i%3==0 else Color("5e4836")
		ceniza.a=.52*(1.-smoothstep(.06,.36,u))
		n.draw_line(p,p+Vector2(lado*4.,-1.),ceniza,1.+i%3*.6,true)

