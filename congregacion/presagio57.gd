extends RefCounted
## La predicción usa únicamente la rueda visible de herencias.
## Nunca se consulta la solución del enigma para iluminar una máscara.
const ORO=Color("ffda87")
const SANGRE=Color("ff8559")
const MARFIL=Color("fff0cd")
var fuente:=-1
var destino:=-1
var peligro:=false
var inicio:=-1.
var oido:=false
var proximo:=0.
var sonido:AudioStreamPlayer
var tono:AudioStreamPlayer
var confirmacion:AudioStreamPlayer
var nucleo:=false
var ultimo:=-1
var ultimo_t:=-10.
var eventos:=0
var avisos:=0

func instalar(k):
	for j in 3:
		var voz=AudioStreamPlayer.new()
		k.add_child(voz)
		match j:
			0:sonido=voz
			1:tono=voz
			2:confirmacion=voz
	sonido.stream=preload("res://congregacion/audio/presagio.wav")
	tono.stream=preload("res://congregacion/audio/descenso.wav")
	confirmacion.stream=preload("res://congregacion/audio/traspaso.wav")

func actualizar(k,actor):
	var libre=k.c.is_player_turn and not k.c._action_in_progress
	nucleo=libre and actor==k.c.enemy
	var fuente_nueva=k.focus if libre else -1
	if fuente_nueva>=0 and (not k.fissures[fuente_nueva] or k.r.rotas[fuente_nueva]):
		fuente_nueva=-1
	var siguiente=k.r.receptora(fuente_nueva)
	var grave=siguiente>=0 and k.aviso56(fuente_nueva)
	if fuente_nueva!=fuente or destino!=siguiente or grave!=peligro:
		fuente=fuente_nueva
		destino=siguiente
		peligro=grave
		inicio=k.t
		oido=false
	if destino<0 or oido or k.t-inicio<.155 or k.t<proximo:return
	oido=true
	proximo=k.t+.53
	avisos+=1
	sonido.volume_db=-13. if peligro else -16.
	sonido.pitch_scale=.89 if peligro else 1.07
	sonido.play()
	if peligro:
		tono.stream=preload("res://congregacion/audio/descenso.wav") if destino==4 else preload("res://congregacion/audio/doble.wav")
		tono.volume_db=-9.
		tono.play()

func recibir(k,origen:int,i:int):
	if i<0 or not k.alive() or k.r.rotas[i]:return
	ultimo_t=k.t
	ultimo=i
	eventos+=1
	confirmacion.volume_db=-11.
	confirmacion.pitch_scale=.93 if i in [4,6] else 1.04
	confirmacion.play()
	if k.sequence.next_face()==i:k.speak(i,true,origen)

func halo(k,i:int,alpha:float,color:Color,alerta:bool):
	var f=k.fx
	var pos=k.at(i)
	var radio=56.+k.phase*5.+3.*sin(5.*k.t)
	for j in 2:
		var lado=1. if j==0 else -1.
		var camino=PackedVector2Array()
		for h in 29:
			var a=-1.23+2.46*h/28.
			camino.append(pos+Vector2(lado*cos(a)*radio,sin(a)*radio*1.15))
		f.draw_polyline(camino,Color("170b14",alpha*.8),5.,true)
		f.draw_polyline(camino,Color(color,alpha),1.9,true)
		k.golpe_fx.estrella(f,camino[14],11.+3.*sin(k.t*6),color,alpha)
	if alerta:
		for j in 2:
			var p=pos+Vector2(0,-radio*1.14-9.-10.*j-2.*sin(k.t*7.))
			f.draw_polyline([p+Vector2(-11,-5),p+Vector2(0,3),p+Vector2(11,-5)],Color(color,alpha),2.6,true)

func trazo(k,i:int,j:int,color:Color,a:float,viaje:float):
	var f=k.fx
	var desde=k.at(i)
	var hasta=k.at(j)
	var eje=(hasta-desde).normalized()
	var normal=eje.orthogonal()
	var medio=(desde+hasta)*.5
	# El hilo pasa por fuera de la corona para evitar que atraviese las caras.
	if normal.dot(medio-k.center(k.c.enemy))<0.:normal=-normal
	var punto=medio+normal*minf(desde.distance_to(hasta)*.37,88.)
	var ruta=PackedVector2Array()
	for h in 33:
		var u=h/32.
		var p=desde.lerp(hasta,u)+normal*sin(PI*u)*((punto-medio).length()+3.*sin(u*9.-k.t*5.))
		ruta.append(p)
	f.draw_polyline(ruta.slice(5,28),Color(Color("100911"),.86*a),5.,true)
	f.draw_polyline(ruta.slice(5,28),Color(color,a*.85),1.55,true)
	for n in (19 if viaje>=0. else 3):
		var v=clampf(viaje*1.32-n*.018,0.,1.) if viaje>=0. else .15+.7*fposmod(k.t*1.13+n/3.,1.)
		var h=mini(31,int(v*32.))
		var pos=ruta[h].lerp(ruta[h+1],v*32.-h)
		if viaje>=0.:pos+=normal*sin(n*2.+k.t*9.)*sin(v*PI)*11.
		k.golpe_fx.estrella(f,pos,12. if n==0 else 6.,color,a*sin(v*PI))

func pintar(k):
	if destino>=0 and not k.r.rotas[fuente] and not k.r.rotas[destino]:
		var a=smoothstep(0.,.115,k.t-inicio)
		var color=SANGRE if peligro else ORO
		trazo(k,fuente,destino,color,a,-1.)
		halo(k,destino,a,color,peligro)
	var dt=k.t-ultimo_t
	if dt<1. and ultimo>=0 and not k.r.rotas[ultimo]:
		halo(k,ultimo,1.-smoothstep(.4,1.,dt),MARFIL,false)
