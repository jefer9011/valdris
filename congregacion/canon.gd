extends RefCounted
const R=preload("res://congregacion/liturgia.gd")
var fila:Array[int]=[0,1,2,3,4,5,6]
var original:String
var rito:=""
var sello:=-1
var anterior:=-1
var restaurada:=-1
var cambios:=0
var cortes:=0
var rescates:=0
var efecto:=-20.
var clase:=""
func _init(semilla:int):
	var azar=RandomNumberGenerator.new()
	azar.seed=semilla*1543+37
	for i in range(6,0,-1):
		var j=azar.randi_range(0,i)
		var tmp=fila[i]
		fila[i]=fila[j]
		fila[j]=tmp
	original="".join(fila.map(func(i):return str(i)))
func preparar(turno:int):
	rito=""
	sello=-1
	if fila.is_empty():return
	if turno in [5,9] and anterior>=0 and restaurada<0:
		rito="Restaurar"
	elif turno%4==3 and fila.size()>=2:
		rito="Permutar"
	if rito!="":sello=fila.front()
func romper(i:int):
	assert(i==fila.front())
	fila.pop_front()
	anterior=i
	if sello==i:
		rito=""
		sello=-1
		cortes+=1
		return true
	return false
func aviso():
	if rito=="Restaurar":return "Restauración   ·   "+R.EMOCIONES[anterior]
	if rito=="Permutar":return "Las voces van a cambiar de lugar"
	return ""
func resolver(k):
	if rito=="" or fila.is_empty():return
	clase=rito
	efecto=k.t
	if rito=="Permutar":
		fila.push_back(fila.pop_front())
		cambios+=1
		if not k.fast:k.sound("voz54_8",-9.)
	else:
		restaurada=anterior
		k.r.rotas[restaurada]=false
		for recuerdos in k.r.memorias:recuerdos.erase(restaurada)
		k.fissures[restaurada]=0
		k.captures-=1
		fila.push_back(restaurada)
		if not k.fast:
			k.sound("voz54_7",-12.)
			k.speak(restaurada,true)
	sello=-1
	rito=""
const CICLO=3.65
const CORO=.12
const ECO=1.06
const DURACION=.87
func lagrima(i:int,segundos:float)->float:
	if fila.is_empty():return -1.
	var age=fposmod(segundos,CICLO)-(ECO if i==fila.front() else CORO)
	return age/DURACION if age>=0. and age<DURACION else -1.
func mostrar(k):
	if fila.is_empty():return
	# Un latido compartido. La voz verdadera llora después de las demás.
	for i in fila:
		var p=k.lugar(i)
		if clase=="Restaurar" and i==restaurada and k.t-efecto<.94:
			var v=smoothstep(.0,.94,k.t-efecto)
			for j in 23:
				var aim=Vector2.from_angle(2.4*j+v)
				var pin=p+aim*(1.-v)*(89.+(j%6)*6.)
				k.draw_line(pin,pin+aim*9.,Color(.97,.75,.44,1.-v),2.2,true)
		var u=lagrima(i,k.t)
		if u>=0.:llorar(k,i,u)
		if k.t-efecto<.72 and ((clase=="Restaurar" and i==restaurada) or clase=="Permutar"):
			var a=(k.t-efecto)/.72
			k.draw_arc(p,70.-a*32.,0.,TAU,48,Color(.98,.78,.48,1.-a),2.,true)

# Cuencas medidas sobre cada recorte del atlas, en píxeles desde su centro.
# El reguero se inclina con la cara y la gota libre cae verticalmente.
const OJOS=[
	Vector2(-100,-45),Vector2(83,-51),Vector2(-89,-51),Vector2(77,-69),
	Vector2(-84,-59),Vector2(59,-102),Vector2(-63,-53)
]
const ORO=Color("f8b54c")
const LUZ=Color("ffd16b")
func llorar(k,i:int,u:float):
	var base:Transform2D=k.rostros[i]
	var ojo=OJOS[i]
	# 4 píxeles de diámetro en la ventana de referencia de 1440 × 810.
	# Compensar la escala del manto, también al abrirse la segunda fase.
	var radio=2.667/k.scale.x
	var alpha=sin(PI*u)
	var p=base*ojo
	var fin=base*(ojo+Vector2(signf(ojo.x)*9.,124.))
	var punta=p.lerp(fin,u)+Vector2.DOWN*pow(maxf(0.,(u-.72)/.28),2)*11.
	var cola=punta.lerp(p,.58)
	k.draw_line(cola,punta,Color(ORO,.85*alpha),1.75,true)
	k.draw_circle(punta,radio,Color(LUZ,alpha),true,-1.,true)
