extends RefCounted
## Las articulaciones y contornos están en píxeles de cada lámina.
## Las coordenadas devueltas son locales al actor, incluyendo el apoyo del pie.
var reposo:Texture2D=load("res://art/peregrinos/reposo.png")
var gestos:Texture2D=load("res://art/peregrinos/gestos.png")
var ofrenda:Texture2D=load("res://art/peregrinos/ofrenda.png")
var actor:CanvasItem
var base:Transform2D
var reloj:float
var boca:Vector2

func apoyo(pie:Vector2,ancla:Vector2,escala:float):
	base=Transform2D(0.,Vector2.ONE*escala,0.,pie-ancla*escala)

func girar(p:Vector2,angulo:float)->Transform2D:
	return Transform2D(angulo,p-p.rotated(angulo))

func pieza(tex:Texture2D,contorno:Array,mov:=Transform2D.IDENTITY,opacidad:=1.):
	var puntos:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var matriz:=base*mov
	var tam:=tex.get_size()
	for i in range(0,contorno.size(),2):
		var p:=Vector2(contorno[i],contorno[i+1])
		puntos.append(matriz*p)
		uv.append(p/tam)
	actor.draw_polygon(puntos,PackedColorArray([Color(1,1,1,opacidad)]),uv,tex)

func ascua(p:Vector2,calor:float)->Vector2:
	var luz:=.55+.12*sin(9.*reloj)+.07*sin(19.*reloj)+.26*calor
	for j in range(5,0,-1):
		actor.draw_circle(p,j*6.,Color("ff7422",luz*.043))
	actor.draw_circle(p,2.4,Color("ffc069",luz))
	for j in 3:
		var linea:=PackedVector2Array()
		var color:=PackedColorArray()
		for k in 15:
			var u:=k/14.
			var fase:=reloj*2.9-7.5*u+j*.76
			linea.append(p+Vector2((5.+7.*u)*sin(fase)-19.*u,-12.-u*(72.+j*8.)))
			color.append(Color("dbc9ac",.125*(1.-u)))
		actor.draw_polyline_colors(linea,color,2.+j*1.6,true)
	return p

# Malla compartida por las poses de espera y el final del ritual.
# Los cortes de Brasa dejan libre la cadena a partir de la palma.
class Paño:
	var origen:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var indices:=PackedInt32Array()
	func _init(xs:Array,ys:Array,tam:Vector2):
		var ancho:=xs.size()
		for y in ys:
			for x in xs:
				var k:=origen.size()
				var p:=Vector2(x,y)
				origen.append(p)
				uv.append(p/tam)
				if x==xs[0] or y==ys[0] or (x<=1100 and xs[0]>900 and y>312):continue
				indices.append_array(PackedInt32Array([k-ancho-1,k-ancho,k,k-ancho-1,k,k-1]))

var filo:=Paño.new([0,230,305,328,343,377,409,450,500,566,620,690,769,840,920],
	[0,140,223,285,339,394,448,510,550,583,612,665,730,806,887],reposo.get_size())
var brasa:=Paño.new([948,1036,1100,1145,1190,1230,1270,1320,1370,1425,1465,1520,1590,1680,1774],
	[0,155,215,274,312,360,410,469,528,590,660,730,798,860,887],reposo.get_size())

func vestir(pano:Paño,puntos:PackedVector2Array):
	RenderingServer.canvas_item_add_triangle_array(actor.get_canvas_item(),pano.indices,puntos,
		PackedColorArray([Color.WHITE]),pano.uv,[],[],reposo.get_rid())

func aliento_filo(intensidad:float)->Vector2:
	var fase:=reloj*2.28+.24*sin(.91*reloj)
	var aire:=(sin(fase)-.17*sin(2.*fase))*intensidad
	var cuello:=sin(fase-.34)*intensidad
	var pulso:=.040+.046*sin(2.45*reloj-.6)+.009*sin(4.9*reloj)
	var giro:=girar(Vector2(348,538),pulso)
	var mano:=Vector2(-3.,-5.)*cuello
	var puntos:=PackedVector2Array()
	for p in filo.origen:
		var torso:=1.-smoothstep(323.,554.,p.y)
		var cabeza:=1.-smoothstep(190.,302.,p.y)
		var d:=Vector2(5.,-12.)*aire*torso
		d+=Vector2(5.,-3.)*cuello*cabeza
		# Los jirones de la espalda siguen al hombro. La rodilla no se desplaza.
		var borde:=smoothstep(554.,765.,p.x)*smoothstep(210.,395.,p.y)*(1.-smoothstep(641.,806.,p.y))
		var onda:=fase-.004*(p.y-220.)
		d+=Vector2(9.*sin(onda),-6.*sin(onda-.5))*borde*intensidad
		d.x+=6.*sin(onda-.6)*smoothstep(480.,720.,p.y)*(1.-smoothstep(730.,815.,p.y))*intensidad
		var agarre:=smoothstep(390.,544.,p.y)*(1.-smoothstep(343.,409.,p.x))
		agarre*=1.-smoothstep(583.,612.,p.y)*smoothstep(305.,343.,p.x)
		agarre*=1.-smoothstep(730.,806.,p.y)
		d=d.lerp(giro*p-p+mano,agarre)
		puntos.append(base*(p+d))
	vestir(filo,puntos)
	return base*(giro*Vector2(229,714)+mano)

func aliento_brasa(intensidad:float,impulso:=0.)->Vector2:
	var fase:=reloj*1.51+1.7+.23*sin(.58*reloj)
	var aire:=(sin(fase)-.14*sin(2.*fase))*intensidad
	# El puño cede al espirar. Un reajuste esporádico excita el péndulo.
	var ajuste:=pow(.5+.5*sin(.84*reloj),10.)
	var mano:=Vector2(6.*sin(fase-.37),-6.*sin(fase-.55)-8.*ajuste)*intensidad
	var angulo:=.051*sin(fase-.94)+(.036+.065*ajuste)*sin(3.26*reloj-.7)
	var centro:=colgar(base*(Vector2(1036,309)+mano),angulo*intensidad+impulso,167.)
	var puntos:=PackedVector2Array()
	for p in brasa.origen:
		var pecho:=1.-smoothstep(251.,471.,p.y)
		var d:=Vector2(-4.,-10.)*aire*pecho
		d.x+=4.*sin(fase-.52)*(1.-smoothstep(155.,261.,p.y))*intensidad
		var manga:=1.-smoothstep(1145.,1300.,p.x)
		d=d.lerp(mano,manga)
		var onda:=fase-.0045*(p.y-300.)
		d.x+=manga*10.*sin(onda)*smoothstep(314.,546.,p.y)*intensidad
		var velo:=smoothstep(1370.,1510.,p.x)*smoothstep(187.,362.,p.y)
		d+=Vector2(8.*sin(onda),-5.*sin(onda-.4))*velo*intensidad
		d.x+=4.*sin(onda+.005*p.x)*smoothstep(435.,780.,p.y)*intensidad
		puntos.append(base*(p+d*(1.-smoothstep(735.,857.,p.y))))
	vestir(brasa,puntos)
	return ascua(centro,0.)

func espera(lado:int,pie:Vector2,inclinar:=0.)->Vector2:
	if lado==0:
		apoyo(pie+Vector2(-14,0),Vector2(785,863),.503)
		base=base*girar(Vector2(596,855),inclinar)
		return aliento_filo(1.-inclinar/.020)
	apoyo(pie+Vector2(182,0),Vector2(1332,861),.532)
	return aliento_brasa(1.)

# La cadena se recoge en la palma. El cuenco conserva el mismo volumen durante el gesto.
func colgar(punto:Vector2,angulo:float,largo:float)->Vector2:
	var apoyo_previo:=base
	var centro:=punto+Vector2(0,largo).rotated(angulo)
	var union:=centro-Vector2(0,26).rotated(angulo)
	base=Transform2D(angulo,Vector2(.532,(largo-26.)/265.),0.,punto)
	base.origin-=base.basis_xform(Vector2(1036,308))
	pieza(reposo,[965,308,1100,308,1100,574,965,574])
	base=Transform2D(angulo,Vector2.ONE*.532,0.,union)
	base.origin-=base.basis_xform(Vector2(1036,573))
	pieza(reposo,[965,572,1100,572,1100,706,965,706])
	base=apoyo_previo
	return centro

func estocada(pie:Vector2,t:float)->Vector2:
	var peso:=smoothstep(-.38,-.17,t)*(1.-smoothstep(.01,.29,t))
	var suelo:=pie+Vector2(-12.-22.*peso,0)
	if t<-.37 or t>.26:
		apoyo(suelo,Vector2(515,504),.67)
		pieza(gestos,[0,0,540,0,540,264,612,264,612,525,0,525])
		return base*Vector2(21,508)
	apoyo(suelo,Vector2(1150,503),.67)
	var ataque:=smoothstep(-.38,-.205,t)
	var vuelve:=smoothstep(.04,.31,t)
	var brazo:=girar(Vector2(832,199),-.96*(1.-ataque)-.96*vuelve+.065*sin(17.*(t+.22)))
	pieza(gestos,[542,159,793,159,801,180,844,187,844,232,542,232],brazo)
	pieza(gestos,[680,0,1254,0,1254,525,680,525,680,230,831,230,832,193,801,177,780,160,680,160])
	return base*(brazo*Vector2(550,202))

func incensario(pie:Vector2,t:float)->Vector2:
	var eleva:=smoothstep(-.59,-.36,t)
	var cae:=smoothstep(-.305,-.095,t)
	var recoge:=smoothstep(.15,.395,t)
	var suelo:=pie+Vector2(182,0)
	var fase:=t+.24
	var pendulo:=-.16*sin(PI*eleva)+.19*sin(10.*fase+1.)*exp(-maxf(0.,fase)*2.1)
	var largo:=lerpf(165.,102.,eleva-recoge)
	if t<-.16 or t>.225:
		apoyo(suelo,Vector2(354,1222),.652)
		var angulo:=-.38*(1.-eleva)-.68*cae+.34*recoge
		var manga:=girar(Vector2(316,681),angulo)
		var p:=colgar(base*(manga*Vector2(108,675)),pendulo,largo)
		pieza(gestos,[52,620,248,620,258,650,322,666,318,783,278,874,251,980,161,980,161,677,52,677],manga)
		pieza(gestos,[262,530,550,530,550,1254,193,1254,193,973,252,937,274,847,299,778,313,680,262,663])
		return ascua(p,eleva-recoge)
	apoyo(suelo,Vector2(958,1222),.653)
	var p:=colgar(base*Vector2(704,878),pendulo,largo)
	pieza(gestos,[565,535,1254,535,1254,1254,720,1254,720,883,565,883])
	return ascua(p,1.)

# El codo sigue apoyado en el cuerpo y la muñeca viaja con la máscara.
func antebrazo(codo:Vector2,muneca:Vector2,mano:Transform2D)->Transform2D:
	var desde:=muneca-codo
	var hasta:=mano*muneca-codo
	var factor:=Vector2(hasta.length()/desde.length(),1.)
	return Transform2D(hasta.angle(),factor,0.,codo)*Transform2D(-desde.angle(),-codo.rotated(-desde.angle()))

# La máscara permanece encajada. Las manos continúan el gesto por separado.
const MASCARA_FILO=[249,185,346,185,346,278,316,302,289,314,274,299,249,296]
const MASCARA_BRASA=[1100,66,1214,66,1214,177,1171,196,1134,205,1100,190]
const PALMA_BRASA=[1122,190,1140,187,1150,217,1167,199,1170,192,1197,231,1232,270,1228,295,1213,303,1181,256,1135,234]
const CUERPO_BRASA=[1219,0,1690,0,1690,887,1216,887,1216,595,1197,550,1197,446,1143,446,1143,382,1185,378,1201,300,1214,294,1222,268,1219,236]

func retirar_filo(pie:Vector2,t:float)->Vector2:
	var u:=smoothstep(.02,.46,t)
	if t>=.394:
		# Mantener el apoyo de los pies mientras se asienta la espalda.
		var inclinar:=.020*(1.-smoothstep(.394,.59,t))
		return espera(0,pie,inclinar)
	# La inclinación lleva la cara a la posición de reposo con los pies anclados.
	apoyo(pie+Vector2(-13,0),Vector2(791,866),.495)
	base=base*girar(Vector2(670,857),-.070*u)
	var asiento:=Transform2D(0.,Vector2(120,-66))
	# La manga tapa la raíz del brazo. El codo se abre antes que los dedos.
	var codo:=Vector2(467,401)
	var hombro:=Vector2(541,320)
	var angulo:=-1.91*u
	var giro:=girar(hombro,angulo)
	var destino:=giro*codo
	var muneca:=Vector2(359,346)
	var palma:=girar(muneca,-.27*u)
	palma.origin+=Vector2(120,-66).lerp(Vector2(209,13),u)+Vector2(-23.,21.)*sin(PI*u)
	var tramo:=antebrazo(codo,muneca,Transform2D(0.,palma*muneca-muneca+codo-destino))
	tramo.origin+=destino-codo
	# Separación del brazo bajo el borde irregular de la manga.
	pieza(ofrenda,[371,0,920,0,920,887,212,887,212,433,459,426,493,408,536,358,562,326,537,309,495,340,468,375,422,365,371,311])
	pieza(ofrenda,MASCARA_FILO,asiento)
	# El paño interior queda visible cuando se abre el codo.
	var forro:=Transform2D(0.,Vector2(-202,-116))
	pieza(ofrenda,[640,459,701,458,744,426,751,450,723,502,677,535,660,543,646,516],forro)
	pieza(ofrenda,[455,384,497,337,538,308,562,324,543,368,484,429,459,425],giro)
	pieza(ofrenda,[345,322,413,354,465,370,490,381,494,410,479,430,439,426,335,370],tramo)
	if u>.54:
		var libre:=girar(Vector2(522,342),.38*(1.-u))
		libre.origin+=palma*muneca-Vector2(522,342)
		pieza(reposo,[406,309,429,294,450,284,474,301,502,321,540,333,536,358,482,354,449,361,421,350],libre)
	else:pieza(ofrenda,[265,284,286,290,294,319,312,319,301,305,318,298,346,303,371,333,353,361,284,346],palma)

	return base*Vector2(254,714)

func retirar_brasa(pie:Vector2,t:float)->Vector2:
	# La mano libre baja a recoger los eslabones antes de extender el brazo.
	var baja:=smoothstep(.02,.325,t)
	var alza:=smoothstep(.32,.756,t)
	var acomoda:=smoothstep(.32,.59,t)
	var llegada:=smoothstep(.32,.68,t)
	var arranque:=Vector2(1168,436)
	var mano:=girar(Vector2(1140,199),-1.12*baja)
	mano.origin+=Vector2(106,-36).lerp(Vector2(31,221),baja)+Vector2(-38.,-7.)*sin(baja*PI)
	apoyo(pie+Vector2(154,0),Vector2(1315,863),.526)
	var inicio:=base*arranque
	var cara:=Transform2D(0.,Vector2(106,-36))
	if t<.32:
		var foco:=colgar(inicio,.025*sin(PI*baja),105.)
		pieza(ofrenda,CUERPO_BRASA)
		pieza(ofrenda,MASCARA_BRASA,cara)
		var puno:=Vector2(1223,285)
		var manga:=girar(puno,-.21*baja)
		manga.origin+=mano*puno-puno
		pieza(ofrenda,[1206,293,1229,269,1258,287,1254,369,1229,383,1198,381,1196,331],manga)
		pieza(ofrenda,PALMA_BRASA,mano)
		return ascua(foco,0.)
	# La cadena se va soltando a medida que sube el puño, con inercia al frenar.
	apoyo(pie+Vector2(182,0),Vector2(1332,861),.532)
	base=base*girar(Vector2(1332,856),-.079*(1.-llegada))
	var fase:=t-.32
	var pendulo:=-.215*sin(fase*10.6)*exp(-2.23*fase)*(1.-smoothstep(1.07,1.54,t))
	if alza>=1.:return aliento_brasa(smoothstep(.756,1.36,t),pendulo)
	var dedos:=Vector2(1036,309)
	var objetivo:=inicio.lerp(base*dedos,alza)+Vector2(-8.,10.)*sin(PI*alza)
	var centro:=colgar(objetivo,pendulo,lerpf(105.,167.,alza))
	var brazo:=girar(dedos,-.45*(1.-alza))
	brazo.origin+=base.affine_inverse()*objetivo-dedos
	pieza(reposo,[1203,0,1774,0,1774,887,1118,887,1118,543,1156,539,1141,402,1148,311,1203,272])
	# Se retira la mano del cinturón junto con el puño de la manga.
	pieza(reposo,[1003,246,1112,262,1170,272,1184,284,1186,321,1146,319,1083,300,1056,306,1048,314,1014,314],brazo)
	var mano_cerca:=Vector2(-120,24)*(1.-acomoda)
	if acomoda<1.:
		var fondo:=Transform2D(0.,Vector2(-127,-89))
		pieza(reposo,[1401,487,1432,469,1492,448,1500,487,1454,523,1416,528],fondo)
		var repliegue:=Transform2D(0.,mano_cerca)
		pieza(ofrenda,[1237,379,1284,350,1333,340,1358,394,1334,432,1274,402,1238,408],Transform2D(0.,Vector2(96,0)+mano_cerca))
		pieza(reposo,[1275,397,1304,383,1366,354,1375,392,1336,410,1300,436,1276,426],repliegue)
	return ascua(centro,0.)

func desvelar(lado:int,pie:Vector2,edad:float)->Vector2:
	var inicio:=1.47 if lado else 1.25
	var abierto:=smoothstep(inicio+.09,2.23 if lado else 2.13,edad)*(1.-smoothstep(3.02 if lado else 2.93,3.70 if lado else 3.56,edad))
	var arco:=sin(PI*abierto)
	var centro:=Vector2(1160,141) if lado else Vector2(300,253)
	var mano:=girar(centro,(.14 if lado else -.21)*arco)
	mano.origin+=(Vector2(106,-36) if lado else Vector2(120,-66))*(1.-abierto)
	mano.origin+=Vector2(-24.*arco,abierto*(4.*sin(reloj*3.)+(0. if lado else 23.)))
	if lado==0:
		apoyo(pie+Vector2(-13,0),Vector2(791,866),.495)
		boca=base*Vector2(424,179)
		pieza(ofrenda,[371,0,920,0,920,887,212,887,212,433,459,426,466,379,422,365,371,311])
		var brazo:=antebrazo(Vector2(467,401),Vector2(359,346),mano)
		pieza(ofrenda,[345,322,413,354,465,370,490,381,494,410,479,430,439,426,335,370],brazo)
		pieza(ofrenda,[240,180,346,180,346,303,371,333,353,361,240,361],mano)
		return base*Vector2(254,714)
	apoyo(pie+Vector2(154,0),Vector2(1315,863),.526)
	boca=base*Vector2(1270,97)
	pieza(ofrenda,[1219,0,1690,0,1690,887,1080,887,1080,382,1185,378,1201,300,1214,294,1222,268,1219,236])
	# La bocamanga de Brasa cuelga del brazal y oculta el codo bajo el hábito.
	var puno:=Vector2(1223,285)
	var manga:=girar(puno,.19*arco)
	manga.origin+=mano*puno-puno
	pieza(ofrenda,[1206,293,1229,269,1258,287,1254,369,1229,383,1198,381,1196,331],manga)
	pieza(ofrenda,[1098,56,1214,56,1214,215,1197,231,1232,270,1228,295,1213,303,1181,256,1098,233],mano)
	return ascua(base*Vector2(1167,636),abierto)

# Posturas de los dos peregrinos. Las distancias están en píxeles de combate.
# Se mueve la cadena por separado para mantener el volumen del incensario.
var guardia:Texture2D=load("res://art/peregrinos/guardia.png")
var herida:Texture2D=load("res://art/peregrinos/herida.png")
var quiebre:Texture2D=load("res://art/peregrinos/quiebre.png")
var rodillas:Texture2D=load("res://art/peregrinos/rodillas.png")
var caida:Texture2D=load("res://art/peregrinos/caida.png")

func amparo(lado:int,pie:Vector2,fuerza:float,choque:float)->Vector2:
	var pulso:=sin(reloj*2.6)*.007
	if lado==0:
		if fuerza<.58:
			apoyo(pie+Vector2(-15,0),Vector2(523,581),.706)
			var codo:=girar(Vector2(228,287),-1.19+2.29*fuerza+pulso)
			pieza(guardia,[46,120,187,120,193,240,216,264,246,276,240,318,60,318],codo)
			pieza(guardia,[190,0,620,0,620,594,8,594,8,326,222,323,225,269,196,243,194,157,190,154])
			return base*(codo*Vector2(84,145))
		apoyo(pie+Vector2(-233,0),Vector2(810,578),.704)
		var peso:=.043*(1.-fuerza)+.031*choque
		base=base*girar(Vector2(927,574),peso+pulso)
		pieza(guardia,[651,8,1245,8,1245,602,651,602])
		return base*Vector2(778,135)
	if fuerza<.51:
		apoyo(pie+Vector2(179,0),Vector2(354,1236),.691)
		# La cadena asoma por debajo del borde del hábito.
		pieza(guardia,[45,599,603,599,603,1260,166,1260,166,1151,242,1151,242,1039,209,970,148,941,45,940])
		return incienso_bajo()
	apoyo(pie+Vector2(178,0),Vector2(917,1236),.70)
	var levantar:=smoothstep(.50,1.,fuerza)
	var brazo:=girar(Vector2(862,724),-.52*(1.-levantar)+pulso+.10*choque)
	var mano:=base*(brazo*Vector2(697,675))
	var oscilacion:=.096*sin(reloj*3.7)+.17*sin(levantar*PI)-.29*choque
	var foco:=colgar(mano,oscilacion,145.)
	pieza(guardia,[654,618,824,618,836,693,875,716,863,765,792,727,754,710,717,679,655,679],brazo)
	pieza(guardia,[830,608,1246,608,1246,1260,747,1260,747,752,776,713,814,699,830,697])
	return ascua(foco,levantar)

func incienso_bajo()->Vector2:
	var cadena:=girar(Vector2(181,940),.085*sin(reloj*3.7))
	pieza(guardia,[135,938,210,938,210,1007,231,1041,231,1136,127,1136],cadena)
	return ascua(base*(cadena*Vector2(186,1071)),.26)

func sobresalto(lado:int,pie:Vector2,empuje:float)->Vector2:
	if lado==0:
		apoyo(pie+Vector2(-15,0),Vector2(468,563),.749)
		base=base*girar(Vector2(464,557),.082*empuje)
		pieza(quiebre,[1,0,557,0,557,582,1,582])
		return base*Vector2(108,485)
	apoyo(pie+Vector2(183,0),Vector2(282,1219),.724)
	base=base*girar(Vector2(283,1214),.082*empuje)
	var foco:=colgar(base*Vector2(101,838),.27*empuje-.058,138.)
	pieza(quiebre,[20,590,540,590,540,1244,27,1244,27,1081,146,1081,146,838,20,838])
	return ascua(foco,.22)

func retroceso(lado:int,pie:Vector2,impulso:float)->Vector2:
	if lado==0:
		apoyo(pie+Vector2(-17,0),Vector2(502,579),.727)
		base=base*girar(Vector2(503,574),-.082+.104*impulso)
		var hoja:=girar(Vector2(113,333),-.29+.39*impulso)
		pieza(herida,[67,329,146,329,146,444,67,444],hoja)
		pieza(herida,[18,0,641,0,641,592,15,592,15,450,142,450,142,333,18,333])
		return base*(hoja*Vector2(80,435))
	apoyo(pie+Vector2(183,0),Vector2(319,1223),.70)
	base=base*girar(Vector2(303,1221),-.048+.068*impulso)
	var foco:=colgar(base*Vector2(104,724),.32*impulso-.072,142.)
	pieza(herida,[37,595,637,595,637,1241,10,1241,10,978,126,978,126,728,37,728])
	return ascua(foco,.75)

func ceder(lado:int,pie:Vector2,peso:float)->Vector2:
	if lado==0:
		# Apoya la punta contra el suelo antes de soltar el puño.
		apoyo(pie+Vector2(-302,0),Vector2(699,579),.708)
		base=base*girar(Vector2(699,579),.022*(1.-peso))
		pieza(herida,[646,20,1264,20,1264,592,646,592])
		return base*Vector2(699,579)
	apoyo(pie+Vector2(164,0),Vector2(943,1222),.724)
	base=base*girar(Vector2(945,1218),.077*(1.-peso))
	var foco:=colgar(base*Vector2(770,948),-.05-.13*(1.-peso),157.)
	pieza(herida,[677,623,1264,623,1264,1244,816,1244,816,1045,797,1045,797,946,677,946])
	return ascua(foco,.15)

func herir(lado:int,pie:Vector2,u:float,fuerte:bool)->Vector2:
	# Anticipación breve, retroceso y recuperación más lenta.
	if not fuerte:return sobresalto(lado,pie,smoothstep(.0,.23,u)*(1.-smoothstep(.27,1.,u)))
	if u<.13:return sobresalto(lado,pie,u/.13)
	if u<.49:return retroceso(lado,pie,sin(PI*(u-.13)/.36))
	if u<.72:
		if lado==0:return perder_apoyo(pie,(u-.49)/.23)
		return sobresalto(lado,pie,1.-(u-.49)/.23)
	return sobresalto(lado,pie,-.57*sin(PI*(u-.72)/.28))

func perder_apoyo(pie:Vector2,u:float)->Vector2:
	apoyo(pie+Vector2(-17,0),Vector2(491,553),.702)
	base=base*girar(Vector2(365,552),.108*(1.-u))
	pieza(rodillas,[0,0,622,0,622,575,0,575])
	return base*Vector2(24,536)

# Las armas caen por su cuenta al abrirse los dedos.
func soltar(lado:int,pie:Vector2,t:float):
	var op:=1.-smoothstep(.94,1.56,t)
	if op<=0.:return
	if lado==0:
		var u:=clampf((t-.49)/.276,0.,1.)
		var angulo:=PI*.5*u*u
		# La punta resbala mientras la empuñadura describe un arco.
		var punta:=pie+Vector2(-302.-85.*u,-4.-5.*sin(u*PI))
		apoyo(punta,Vector2(659,557),.665)
		pieza(rodillas,[631,424,644,403,671,403,682,428,686,570,626,570],girar(Vector2(659,557),angulo),op)
	else:
		var u:=clampf((t-.344)/.375,0.,1.)
		var vuelco:=smoothstep(.22,.83,u)
		var p:=pie+Vector2(32.-58.*u,-43.+16.*vuelco-8.*absf(sin(2.*PI*u))*(1.-u))
		var rot:=vuelco*1.46+.13*sin(u*10.)*(1.-u)
		# Los tres ramales se sueltan juntos y se amontonan al tocar el suelo.
		for k in 3:
			var a:=p+Vector2(18.*(k-1),-19).rotated(rot)
			var b:=pie+Vector2(40.+36.*u,lerpf(-161.,-4.,minf(1.,u*u*4.)))
			var anterior:=a
			for j in range(1,24):
				var v:=j/23.
				var q:=a.lerp(b,v)
				q+=Vector2(sin(6.*v+k*.21)*11.,sin(18.*v)*12.)*u
				q.y=minf(pie.y-2.-absf(5.*sin(v*13.+k))*u,q.y+v*(1.-v)*u*245.)
				actor.draw_line(anterior,q,Color("391e11",op),2.8,true)
				actor.draw_line(anterior,q,Color("d6a15d" if j%2 else "906033",op),1.12,true)
				anterior=q
		apoyo(p,Vector2(1038,624),.532)
		pieza(reposo,[970,570,1099,570,1099,698,970,698],girar(Vector2(1038,624),rot),op)
		for j in 16:
			var v:=clampf((t-.518-.011*j)/.49,0.,1.)
			var q:=p+Vector2(-18.-(22.+(j*43)%81)*v,lerpf(5.,24.,v)-absf(sin(v*PI*(1.+j%3)))*(29.+j%5*6.)*(1.-v))
			actor.draw_circle(q,1.6,Color("ffad54",sin(PI*v)))

func derrumbe(lado:int,pie:Vector2,t:float)->Vector2:
	if t<.046:return sobresalto(lado,pie,t/.046)
	if t<.201:return retroceso(lado,pie,sin(PI*(t-.046)/.155))
	if lado==0:
		if t<.273:return perder_apoyo(pie,smoothstep(.201,.273,t))
		if t<.396:return ceder(0,pie,smoothstep(.273,.396,t))
		if t<.49:
			apoyo(pie+Vector2(-302,0),Vector2(659,557),.665)
			pieza(rodillas,[624,65,1265,65,1265,578,624,578])
			return pie
		if t<.64:
			apoyo(pie+Vector2(-121,0),Vector2(457,410),.543)
			base=base*girar(Vector2(372,404),.107*(1.-smoothstep(.49,.64,t)))
			pieza(caida,[0,0,766,0,766,466,0,466])
		elif t<.765:
			apoyo(pie+Vector2(-116,0),Vector2(969,554),.55)
			base=base*girar(Vector2(825,539),.062-.08*smoothstep(.62,.76,t))
			pieza(quiebre,[562,242,1263,242,1263,585,562,585])
		else:
			apoyo(pie+Vector2(-118,0),Vector2(1151,399),.514)
			pieza(caida,[770,2,1536,2,1536,458,770,458])
	else:
		if t<.344:
			apoyo(pie+Vector2(157,0),Vector2(282,1198),.594)
			var foco:=colgar(base*Vector2(83,919),.115*(1.-smoothstep(.201,.344,t)),124.)
			pieza(rodillas,[20,579,633,579,633,1244,0,1244,0,1173,107,1173,107,921,20,921])
			return ascua(foco,.31)
		if t<.525:
			apoyo(pie+Vector2(159,0),Vector2(322,981),.611)
			base=base*girar(Vector2(322,970),.04-.113*smoothstep(.35,.525,t))
			pieza(caida,[32,466,757,466,757,1024,32,1024])
		elif t<.638:
			apoyo(pie+Vector2(170,0),Vector2(957,1198),.60)
			base=base*girar(Vector2(949,1194),.109-.13*smoothstep(.525,.638,t))
			pieza(rodillas,[645,604,1265,604,1265,1244,645,1244])
		elif t<.78:
			apoyo(pie+Vector2(172,0),Vector2(961,1207),.652)
			base=base*girar(Vector2(960,1203),.066-.095*smoothstep(.638,.78,t))
			pieza(quiebre,[625,730,1263,730,1263,1245,625,1245])
		else:
			apoyo(pie+Vector2(163,0),Vector2(1141,980),.524)
			pieza(caida,[765,472,1536,472,1536,1024,765,1024])
	soltar(lado,pie,t)
	return pie
