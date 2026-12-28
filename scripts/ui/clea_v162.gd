extends Node2D
## Secuencias RGBA del compositor V162. Pivote común en el apoyo de los pies.
const TILE := 448
const FOOT := Vector2(224,397)
const TEMPO := {"light":0.54,"heavy":0.70,"brace":0.48,"hurt":0.344,"hurt_h":0.594,
	"block":0.49,"break":0.344,"crush":0.594,"death":1.801}
var movimiento244:=preload("res://scripts/ui/ritual/mov244.gd").new()
const FALL := [0.154,0.326,0.482,0.730,0.925,1.058,1.206,1.801]
var sheets := {}
var action := ""
var elapsed := 0.0
var remates := {}
var vigilia := preload("res://scripts/combat/vigilia.gd").new(false)
var facciones:=preload("res://scripts/ui/facciones.gd").new()
var aterrizaje:=1.
var carga:=0.
var guard := 0.0
var protected := false
var reach := 0.0
var height := 0.0
var follow:=Vector2.ZERO
var fx := ""
var fx_time := 0.0
var fx_at := Vector2.ZERO
var impact_at := Vector2.ZERO
var start_guard := 0.0
var active_frame := 0
var prepared41:=false
var halo_time:=0.0
const Eclipse = preload("res://scripts/ui/eclipse_guardia.gd")
var eclipse_age:=Eclipse.TIME

var eclipse_school:=0

func perfect_guard(school:int) -> void:
	if action=="death":return
	# Al vaciarse el Bloqueo, la reacción normal habría elegido "break".
	start("block")
	eclipse_school=school
	eclipse_age=0.0


func _ready() -> void:
	for key in TEMPO.keys()+["idle","guard","lift","fx0","fx1","fx2","fx3","fx4","fx5","fx6"]:
		sheets[key] = load("res://art/clea/"+key+".png")
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

# Solo la pose de Clea sostiene el contacto. El efecto y el rival siguen vivos.
var contacto:=0.

func sostener_golpe(letal:bool,absorbido:bool) -> void:
	if action not in ["heavy","light"] or not MapRitualDesign.motion_enabled:return
	contacto=.096 if letal else (.038 if absorbido else (.074 if action=="heavy" else .046))

func resto_pose() -> float:
	return maxf(0.,float(TEMPO.get(action,0.))-elapsed)+contacto

func start(key: String) -> void:
	if action == "death": return
	if key != "rescate": velo_rescate = null
	aterrizaje=1.
	carga=0.
	contacto=0.
	action = key
	elapsed = 0.0
	if key == "death": fx = ""
	queue_redraw()

func effect(key: String, point := Vector2.ZERO) -> void:
	if action == "death": return
	if key=="fx5": halo_time=0.88
	fx = key
	fx_at = point
	fx_time = 0.0

func ritual(data: CardData) -> void:
	if data.damage > 0: return
	match data.id:
		"bv_cenizas","cenizas_de_ur","bv_rito": effect("fx4")
		"bv_plegaria","plegaria_menor","bv_voto": effect("fx3")
		_: effect("fx1" if data.block > 0 else "fx5")
	if data.block > 0 and action.is_empty() and guard >= 0.95: start("brace")

func strike(target: EnemyVisual, heavy: bool) -> void:
	if action == "death": return
	var rect := target.sprite_container.get_global_rect()
	var center := to_local(rect.get_center())
	reach = maxf(0.0,center.x-121)
	height = clampf(center.y+(42 if heavy else 149),-30,112)
	impact_at = Vector2(reach+121,height-(42 if heavy else 149))
	start_guard = guard
	AudioManager.cue_162("pesado" if heavy else "ataque")
	start("heavy" if heavy else "light")
	guard = 1.0

func reaction(blocked: int, lost: int) -> void:
	if blocked > 0:
		start("block" if protected else ("crush" if lost >= 10 else "break"))
	elif lost > 0:
		start("hurt_h" if lost >= 10 else "hurt")

# La reacción empieza al terminar el remate de la carta, sin simular daño.
var escucha_final:=-1.
var guardia_inicial:=0.
var inicio_final:=-1.

func ultimo_grito(edad:float)->void:
	if not action.is_empty():return
	if edad>=3.43:
		guard=0.
		escucha_final=-1.
		return
	if inicio_final<0.:
		inicio_final=edad
		guardia_inicial=guard
	escucha_final=remap(edad,inicio_final,3.43,0.,3.43)

func _procesar_grito()->void:
	var s:=escucha_final
	if s<.21:
		guard=lerpf(guardia_inicial,1.,smoothstep(.0,.21,s))
	else:
		guard=1.-smoothstep(2.62,3.43,s)
	if s>=3.43:escucha_final=-1.

func _process(delta: float) -> void:
	aterrizaje+=delta
	if eclipse_age<Eclipse.TIME: eclipse_age+=delta
	halo_time=maxf(0.0,halo_time-delta)
	if not fx.is_empty():
		fx_time += delta
		if fx_time >= 0.48: fx = ""
	if not action.is_empty():
		var pausa:=minf(contacto,delta)
		contacto-=pausa
		elapsed += delta-pausa
		if action == "rescate":
			_mover_manga(delta)
		if elapsed >= (DURACION_RESCATE if action == "rescate" else TEMPO[action]):
			velo_rescate = null
			if action == "death":
				set_process(false)
			else:
				if action!="rescate":
					facciones.reaccion(action)
					if action in ["heavy","light"]:
						carga=1. if action=="heavy" else .74
						aterrizaje=elapsed-float(TEMPO[action])*.873
					vigilia.soltar(.52 if action in ["heavy","hurt_h","crush"] else .30)
				guard = 1.0 if action in ["light","heavy","brace","block"] else 0.0
				action = ""
	elif escucha_final>=0.:
		_procesar_grito()
	else:
		guard = move_toward(guard,1.0 if protected and inicio_final<0. else 0.0,delta/0.20)
	facciones.avanzar(delta,action.is_empty() and (guard<=0. or guard>=1.))
	vigilia.avanzar(delta,guard)
	queue_redraw()
	vigilia.asiento=_asiento(aterrizaje)*carga

static func _asiento(t:float)->Vector2:
	# La rodilla recibe el peso y el pecho se adelanta al volver a levantarse.
	if t<=0. or t>=.44:return Vector2.ZERO
	var peso:=smoothstep(0.,.093,t)*(1.-smoothstep(.093,.32,t))
	var alzar:=smoothstep(.15,.31,t)*(1.-smoothstep(.31,.44,t))
	return Vector2(-6.8,11.4)*peso+Vector2(2.,-2.4)*alzar

func tile(key: String, frame: int, pos: Vector2) -> void:
	var shade:=Color.WHITE
	if key.begins_with("fx"):
		shade=Color(1,.87,.74,.82*smoothstep(0,.062,fx_time)*(1-smoothstep(.35,.48,fx_time)))
	var cell:int=sheets[key].get_width()/4
	var origin := Vector2(frame%4,frame/4)*cell
	draw_texture_rect_region(sheets[key],Rect2(pos,Vector2(TILE,TILE)),Rect2(origin,Vector2(cell,cell)),shade)

# Las claves expresan tiempo normalizado y dibujo. Los índices negativos
# remiten al golpe pesado. Se reserva tiempo para armar y recoger el codo.
const PESADO := [
	Vector2(.09,0),Vector2(.115,2),Vector2(.14,3),Vector2(.18,4),
	Vector2(.21,7),Vector2(.24,9),Vector2(.285,-7),Vector2(.345,-10),
	Vector2(.387,-12),Vector2(.422,-13),Vector2(.456,-14),Vector2(.48,-15),
	Vector2(.50,-16),Vector2(.534,-17),Vector2(.563,-18),Vector2(.592,-19),
	Vector2(.635,30),Vector2(.674,22),Vector2(.735,24),Vector2(.80,26),
	Vector2(.855,28),Vector2(.895,22),Vector2(.927,3),Vector2(.96,2),Vector2(1,0)
]
const LIGERO := [
	Vector2(.09,0),Vector2(.126,2),Vector2(.16,3),Vector2(.197,4),
	Vector2(.234,7),Vector2(.275,10),Vector2(.326,11),Vector2(.37,12),
	Vector2(.405,13),Vector2(.436,14),Vector2(.46,15),Vector2(.48,16),
	Vector2(.50,17),Vector2(.53,18),Vector2(.59,19),Vector2(.65,20),
	Vector2(.685,22),Vector2(.74,24),Vector2(.797,26),Vector2(.85,28),
	Vector2(.894,22),Vector2(.926,3),Vector2(.96,2),Vector2(1,0)
]
# Registro de la sien, medido en celdas de 672. La malla del remate
# ya incluye la corrección de proporciones de la 0.158.
const SIEN := {
	0:Vector2(380,267),2:Vector2(386,279),3:Vector2(404,274),
	4:Vector2(436,324),7:Vector2(470,350),9:Vector2(450,329),10:Vector2(454,319),
	11:Vector2(399,310),12:Vector2(394,303),13:Vector2(342,295),14:Vector2(343,295),
	15:Vector2(342,291),16:Vector2(341,315),17:Vector2(341,315),18:Vector2(341,315),
	19:Vector2(341,315),20:Vector2(438,316),22:Vector2(420,323),24:Vector2(403,257),
	26:Vector2(389,243),28:Vector2(369,254),30:Vector2(422,354),
	-7:Vector2(377,283),-10:Vector2(345,260),-12:Vector2(349,259),-13:Vector2(355,257),
	-14:Vector2(384,253),-15:Vector2(394,303),-16:Vector2(401,303),
	-17:Vector2(407,303),-18:Vector2(432,343),-19:Vector2(422,397)
}
const Enlace=preload("res://scripts/combat/enlace.gd")
var enlace:=Enlace.new()
var sien_pesado:=PESADO.map(func(p:Vector2):return SIEN[int(p.y)])
var sien_ligero:=LIGERO.map(func(p:Vector2):return SIEN[int(p.y)])

func _cursor(claves:Array,u:float)->float:
	for i in range(1,claves.size()):
		var a:Vector2=claves[i-1]
		var b:Vector2=claves[i]
		if u<=b.x:return i-1+clampf((u-a.x)/(b.x-a.x),0.,1.)
	return claves.size()-1

func _dibujo(claves:Array,u:float)->int:
	return absi(int(claves[roundi(_cursor(claves,u))].y))

func _desvio(pesado:bool,u:float)->Vector2:
	var claves:=PESADO if pesado else LIGERO
	var pista:=sien_pesado if pesado else sien_ligero
	var t:=_cursor(claves,u)
	var i:=roundi(t)
	var delta:=Enlace.ajuste(pista,t,i).clamp(Vector2(-39,-29),Vector2(39,29))
	delta*=smoothstep(.09,.16,u)*(1.-smoothstep(.938,1.,u))
	return delta

static func planta_aire(f:int)->float:
	return {24:532.,26:475.,28:565.}.get(f,590.)

func _pintar_ataque(pesado:bool,u:float):
	var claves:=PESADO if pesado else LIGERO
	var f:=int(claves[roundi(_cursor(claves,u))].y)
	var delta:=_desvio(pesado,u)
	active_frame=absi(f)
	var codo:=Vector2.ZERO
	var giro:=0.
	if f==-7:
		codo=Vector2(300,296)
		giro=lerpf(-.63,.12,smoothstep(.26,.318,u))
	elif f==11:
		codo=Vector2(336,290)
		giro=lerpf(-.86,.0,smoothstep(.296,.354,u))
	elif f==19:
		codo=Vector2(398,365)
		giro=1.19*smoothstep(.547,.624,u)
	var hoja:Texture2D=sheets["heavy" if f<0 else "light"]
	var celda:=Rect2(Vector2(active_frame%4,active_frame/4)*672.,Vector2.ONE*672.)
	var remate:=_remate(active_frame) if f<=-15 else null
	var aire:=f in [24,26,28]
	var cintura:=maxf(422.,SIEN[f].y+48.)
	var origen:=follow-FOOT
	if aire:
		# La suela sigue un arco continuo. La nuca conserva su propia trayectoria.
		var t:=clampf((u-.707)/.166,0.,1.)
		var planta:float={24:550.,26:490.,28:583.}[f]
		var aire_y:=604.-planta-86.*sin(PI*t)
		var paso:=Vector2(delta.x,aire_y)
		origen+=paso*(TILE/672.)
		delta-=paso
		cintura=365.
	elif u>.873:
		delta+=_asiento((u-.873)*float(TEMPO[action]))*(1.5 if pesado else 1.11)
	enlace.pintar(self,hoja,celda,origen,TILE/672.,delta,cintura,planta_aire(f),codo,giro,remate)

# Algunas poses del golpe descendente están pintadas con la cabeza
# en primer plano. Compensación fija por dibujo, anclada en la nuca.
# Las coordenadas son píxeles de la celda original de 672.
func _remate(f:int)->ArrayMesh:
	if remates.has(f):return remates[f]
	var nuca:=Vector2(369+6*(f-15),316)
	if f==18:nuca=Vector2(411,357)
	if f==19:nuca=Vector2(396,410)
	var vertices:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var indices:=PackedInt32Array()
	var hoja:Texture2D=sheets["heavy"]
	for y in 43:
		for x in 43:
			var p:=Vector2(x,y)*16.
			var d:=p-nuca
			var radio:=(d-Vector2(13,-23)).length()
			var peso:=1.-smoothstep(53.,101.,radio)
			vertices.append((p-d*(.19*peso))*(TILE/672.))
			uv.append((Vector2(f%4,f/4)*672.+p.clamp(Vector2.ONE,Vector2.ONE*671.))/hoja.get_size())
			if x*y>0:
				var k:=vertices.size()-1
				indices.append_array(PackedInt32Array([k-44,k-43,k,k-44,k,k-1]))
	var datos:=[]
	datos.resize(Mesh.ARRAY_MAX)
	datos[Mesh.ARRAY_VERTEX]=vertices
	datos[Mesh.ARRAY_TEX_UV]=uv
	datos[Mesh.ARRAY_INDEX]=indices
	var m:=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,datos)
	remates[f]=m
	return m

func _draw() -> void:
	var pose := action
	var shift := Vector2.ZERO
	var lift := 0.0
	var fase:=0.
	var escucha:=pose.is_empty() and escucha_final>=.21 and escucha_final<2.62
	if escucha:
		pose="brace"
		var s:=escucha_final
		# Cubre el rostro, resiste las respuestas del coro y afloja los brazos.
		active_frame=_dibujo([Vector2(.21,0),Vector2(.25,1),Vector2(.29,2),
			Vector2(.33,3),Vector2(.37,4),Vector2(.41,5),Vector2(.46,6),
			Vector2(.52,7),Vector2(.61,8),Vector2(.75,9),Vector2(.93,10),
			Vector2(1.18,11),Vector2(1.45,10),Vector2(1.64,11),Vector2(1.83,12),
			Vector2(2.,13),Vector2(2.15,14),Vector2(2.28,15),Vector2(2.4,16),
			Vector2(2.5,17),Vector2(2.56,18),Vector2(2.62,19)],s)
	elif pose == "rescate":
		if tramo_rescate < 6:
			pose = "death"
			active_frame = [0, 1, 2, 3, 2, 1][tramo_rescate]
		else:
			pose = "lift"
			active_frame = roundi(7. * (1. - smoothstep(.72, 1.13, elapsed)))
	elif pose.is_empty():
		if guard > 0 and guard < 1:
			pose = "lift"
			active_frame = roundi(11*guard)
		else:
			pose = "guard" if guard >= 1 else "idle"
			active_frame = 0
	else:
		var u := minf(1.0,elapsed/float(TEMPO[pose]))
		var count: int = sheets[pose].get_height()/(sheets[pose].get_width()/4)*4
		active_frame = roundi(u*(count-1))
		if pose == "death":
			active_frame = 0
			while active_frame < 7 and elapsed >= FALL[active_frame]: active_frame += 1
			var desde:float=0. if active_frame==0 else FALL[active_frame-1]
			var tramo:=clampf(inverse_lerp(desde,FALL[active_frame],elapsed),0.,1.)
			# Cede la rodilla, cae el torso y el último pliegue se asienta.
			if active_frame in [2,3,4]:tramo=pow(tramo,1.34)
			elif active_frame>=5:tramo=1.-pow(1.-tramo,1.6)
			movimiento244.pose(self,"clea_death",sheets.death,sheets.death,active_frame,mini(7,active_frame+1),tramo,672)
		elif pose in ["light","heavy"]:
			var heavy:=pose=="heavy"
			fase=u
			var avance:=smoothstep(.098,.449 if heavy else .482,u)
			var regreso:=smoothstep(.594,.873,u)
			var travel:=avance-regreso
			lift=sin(PI*avance)*(12. if heavy else 8.)
			shift=Vector2(reach,clampf(height,-5.,5.))*travel
			if u<.09 and start_guard<1.:
				pose="lift"
				active_frame=roundi(11*lerpf(start_guard,1.,smoothstep(0.,.09,u)))
	follow=shift-Vector2(0,lift)
	draw_set_transform(shift,0,Vector2(1,0.12))
	for i in 8:
		draw_circle(Vector2.ZERO,108.0-i*8,Color(0.02,0.01,0.008,0.13-lift/460.0))
	draw_set_transform(Vector2.ZERO)
	if action in ["heavy","light"]:
		vigilia.pisada(self,Vector2(-49,0),elapsed-.085,.70 if action=="heavy" else .52)
		vigilia.pisada(self,Vector2(-48,0),elapsed-.873*float(TEMPO[action]),.94 if action=="heavy" else .70)
	if escucha:
		tile(pose,active_frame,-FOOT)
	elif action.is_empty():
		vigilia.pisada(self,Vector2(-48,0),aterrizaje if carga>0. else vigilia.apoyo,.94*carga if carga>0. else vigilia.intensidad)
		vigilia.pintar(self,sheets[pose],-FOOT,active_frame,guard)
		if pose in ["idle","guard"]:
			facciones.pintar(self,-FOOT+vigilia.perfil_actual(),pose=="guard")
	elif pose in ["light","heavy"]:
		_pintar_ataque(pose=="heavy",fase)
	else:
		tile(pose,active_frame,follow-FOOT)
	if action == "death" and MapRitualDesign.motion_enabled:
		_polvo_caida(elapsed-.46,Vector2(28,-4),.52)
		_polvo_caida(elapsed-1.18,Vector2(131,-5),1.)
	if action == "rescate": _dibujar_manga()
	if (halo_time>0 or prepared41) and pose in ["guard","idle","lift"]:
		var strength:=maxf(.68 if prepared41 else 0.,sin(PI*halo_time/0.88))
		var halo:=Vector2(30 if pose=="idle" else 11,-247-8*(1-halo_time))
		draw_set_transform(halo,0,Vector2(1,0.24))
		for n in 4:
			draw_arc(Vector2.ZERO,37+n,0,TAU,56,Color(1,.78,.36,strength*(.88 if n==0 else .13)),1.1,true)
		draw_set_transform(Vector2.ZERO)
		preload("res://scripts/ui/ritual/insignia.gd").symbol(self,halo+Vector2(0,-11),"crown",Color(1,.82,.42,strength),.92)
	if not fx.is_empty():
		var anchor := Vector2(224,304)
		if fx == "fx0": anchor.y = 224
		if fx == "fx2": anchor.y = 304
		tile(fx,mini(15,int(fx_time/0.48*16)),fx_at-anchor)
	if eclipse_age<Eclipse.TIME and action!="death": Eclipse.draw(self,eclipse_age,eclipse_school)

## Rescate de Giramecia. Los fotogramas comparten el apoyo de los pies.
## Se usa la primera parte de la caída, sin entrar en el estado de muerte.
const Lino = preload("res://scripts/combat/lino.gd")
const DURACION_RESCATE := 1.18
const ARTICULACIONES := [
	Vector2(201,246), Vector2(193,261), Vector2(202,292),
	Vector2(214,334), Vector2(202,292), Vector2(193,261), Vector2(204,264)
]
var manga := Lino.new()
var velo_rescate: Node2D
var tramo_rescate := 0

func rescate(velo: Node2D) -> void:
	if action == "death": return
	velo_rescate = velo
	tramo_rescate = 0
	start("rescate")
	var mano := ARTICULACIONES[0] - FOOT
	manga.anudar(mano, mano + Vector2(12, 6), 5.)
	if is_instance_valid(velo_rescate): velo_rescate.tiron()

func _mover_manga(delta: float) -> void:
	var t := elapsed
	tramo_rescate = 0
	for corte in [.095, .178, .265, .495, .609, .72]:
		if t >= corte: tramo_rescate += 1
	var mano: Vector2 = ARTICULACIONES[tramo_rescate] - FOOT
	var extremo := mano + Vector2(64, -45)
	if is_instance_valid(velo_rescate) and velo_rescate.is_visible_in_tree():
		var local := get_global_transform_with_canvas().affine_inverse()
		extremo = local * velo_rescate.get_global_transform_with_canvas() * velo_rescate.nudo_local()
	var tender := smoothstep(.015, .27, t)
	var soltar := smoothstep(.69, 1.08, t)
	var punta := mano.lerp(extremo, tender * (1. - soltar))
	punta.y += sin(PI * soltar) * 42.
	var tension := smoothstep(.18, .41, t) - smoothstep(.55, .84, t)
	manga.avanzar(mano, punta, lerpf(47., 1.5, tension), delta)

func _dibujar_manga() -> void:
	var t := elapsed
	var alfa := smoothstep(0., .10, t) * (1. - smoothstep(.78, 1.09, t))
	var tiron := smoothstep(.18, .39, t) - smoothstep(.54, .84, t)
	var rojo := Color("982621").lerp(Color("cf8945"), tiron * .86)
	rojo.a = alfa
	# Cabos de color desigual. La luz del bronce se pierde hacia la costura.
	var hebra_base := Color(.41, .12, .06, alfa)
	manga.pintar(self, hebra_base, 2.35)
	for i in Lino.TRAMOS:
		var a := manga.puntos[i]
		var b := manga.puntos[i+1]
		var normal := (b-a).orthogonal().normalized()
		var luz := rojo.lerp(Color("8c241c", alfa), smoothstep(5., 12., i))
		var onda := normal * (1.25 * sin(float(i)*1.6+t*8.))
		draw_line(a, b, luz, 1.6, true)
		draw_line(a + normal, a.lerp(b,.66) + onda, Color(1.,.8,.53,.75*alfa), .9, true)
		draw_line(a - normal, b - normal*.4, Color(.14,.035,.025,.7*alfa), .8, true)
		if i in [1, 4, 8]:
			var punta := a.lerp(b,.65) - normal * (4. + sin(t*15.+i)*1.6)
			draw_line(a, punta, Color(luz,.7*alfa), .85, true)
	var mano: Vector2 = ARTICULACIONES[tramo_rescate] - FOOT
	for i in 2:
		var origen := mano + Vector2(-9, i * 5 - 5)
		var vuelta := PackedVector2Array([origen, origen+Vector2(4,3), origen+Vector2(13,5), origen+Vector2(18,4)])
		draw_polyline(vuelta, Color(.18,.04,.02,alfa), 3.9, true)
		draw_polyline(vuelta, rojo, 2., true)
		draw_line(vuelta[1], vuelta[2], Color(1.,.8,.53,.7*alfa), .9, true)
	draw_circle(mano, 3.5, hebra_base)
	draw_arc(mano, 3., -.5, 5., 10, rojo, 1.5, true)
	for i in 3:
		var largo := 12. + i * 5.
		var hebra := mano + Vector2(2, 0)
		var cola := Vector2(sin(6.*t+i*.72)*9. - 11.*tiron, largo*(1.-.4*tiron))
		draw_polyline(PackedVector2Array([hebra, hebra+cola*.52+Vector2(-5,0), hebra+cola]), rojo, 1.45, true)

# Dos contactos locales. No consumen el generador aleatorio de la expedición.
func _polvo_caida(t:float,origen:Vector2,fuerza:float) -> void:
	if t<=0. or t>=.59:return
	for i in 22:
		var u:=clampf((t-fposmod(7.31*i,.08))/(.29+.21*fposmod(i*.731,1.)),0.,1.)
		var dir:=1. if i%2 else -1.
		var vuelo:=Vector2(dir*(23.+float(i*23%107))*u,-(4.+float(i*13%29))*4.*u*(1.-u))
		var tinte:=Color("d6b58a",.49*fuerza*sin(PI*u)*(1.-u))
		draw_circle(origen+vuelo*fuerza,1.2+u*2.1,tinte)
