extends "res://scripts/combat/cosechador.gd"
## La misma hoz vuelve sobre el surco. El daño se reparte después de aplicar
## los modificadores para que el despertar sume cinco una sola vez.
const PREC=preload("res://scripts/combat/precision.gd")
const UMBRAL:=37
const IDA:=.58
const VUELTA:=.46
const TIERRA:=1.08
const RAIZ:=.50
const OXIDO:=Color("ce4531")
const MARFIL:=Color("fee5a0")

var sonido248:=preload("res://scripts/combat/sonido_segador248.gd").new()
var despierto:=false
var brote:=0.
var cortes:=0
var onda:=ColorRect.new()

func setup(combat,restored:bool) -> void:
	movimiento244.ink.shader=preload("res://scripts/combat/hueso246.gdshader")
	add_child(sonido248)
	onda.mouse_filter=Control.MOUSE_FILTER_IGNORE
	onda.size=Vector2(560.,460.)
	onda.material=ShaderMaterial.new()
	onda.material.shader=preload("res://scripts/combat/onda253.gdshader")
	onda.hide()
	add_child(onda)
	super.setup(combat,restored)
	despierto=members[0].current_health<=UMBRAL
	brote=1. if despierto else 0.

func intent(model:EnemyVisual) -> Dictionary:
	var move:=model.active_intention().duplicate()
	var activo:=model.current_health<=UMBRAL
	if move.type=="ATTACK":
		if model.current_intention_index%4==0:
			move.cortes_segador=3 if activo else 2
			if model.current_intention_index>=4: move.value+=3
		else:
			move.cortes_segador=2 if activo else 1
			if bound>0:move.value+=10 if exposed else 7
		if activo:move.value+=5
	return move

func lectura_segador(model:EnemyVisual,move:Dictionary,col:Color)->Dictionary:
	var activo:=model.current_health<=UMBRAL
	var parts:=PREC.split(battle,model,move)
	var total:=model.get_intent_value(move)
	var text:String=move.description
	var value:=str(total)
	var phase:=model.current_intention_index%4
	if phase==0 and activo:text="Dos cortes de hoz y un tercero desde la tierra. Desde el segundo ciclo suma 3 de daño total."
	if phase==1:
		text+="\nBloqueo · %d/9"%mini(9,battle.player_block)
		value="2"
	elif phase==2:
		text+="\n"+("Atadura · +%d incluido."%(10 if exposed else 7) if bound>0 else "Sin Atadura, pierde la bonificación.")
	elif phase==3:
		value="—"
	if parts>1:
		var seq:=PackedStringArray()
		for i in parts:seq.append(str(PREC.portion(total,parts,i,move)))
		value=" → ".join(seq)
		text+="\n%d de daño total."%total
	text+="\n"+("Despierto · +5 de daño total por ataque." if activo else "Despierta al quedar con 37 de vida.")
	if model.weak_turns:text+="\nDébil  "+str(model.weak_turns)
	if model.vulnerable_turns:text+="\nVulnerable  "+str(model.vulnerable_turns)
	return {"value":value,"icon":"sword" if move.type=="ATTACK" else "curse","text":move.name,
		"title":"El Último Segador · "+move.name,"color":CombatPalette.VULNERABLE if phase==1 else col,
		"detail":text,"hidden":false,"ancho":204 if parts==3 else (156 if parts==2 else 96)}

func act(model:EnemyVisual,move:Dictionary,mult:float) -> void:
	var phase:=model.current_intention_index%4
	if living(0) and model.current_health<=UMBRAL and brote<1.:
		await get_tree().create_timer((1.-brote)/1.18,false).timeout
	cortes=PREC.split(battle,model,move)
	bound=maxi(0,bound-1)
	animate(["segar","atar","cosechar","campo"][phase])
	if phase in [1,3]:sound("gesto"+str(phase))
	if phase==0 or phase==2:
		var first:=IDA if phase==0 else TIERRA
		var gap:=VUELTA if phase==0 else RAIZ
		duration=first+gap*(cortes-1)+(.56 if phase==0 else .74)
		await battle._execute_enemy_action(model,move,mult,self,first,gap)
	elif phase==1:
		await get_tree().create_timer(1.075,false).timeout
		sound("eco1")
		bound=2
		exposed=battle.player_block<9
		HitFeedback.verse(battle.player_visual,"Nudo de luto · 2",CombatPalette.VULNERABLE)
		battle._update_player_status_ui()
		battle.log_event("Nudo de luto · Entierro +%d mientras dure la Atadura."%(10 if exposed else 7),"ENEMY")
	else:
		battle.log_event("Vísperas · La hoz recoge la ceniza del surco.","ENEMY")
	await get_tree().create_timer(maxf(.01,duration-age),false).timeout
	rest()

func _pose_siega(_paso:float,_data:Array)->float:
	# Anticipación, barrido, retroceso del brazo y nuevo enganche del filo.
	if clip=="segar":
		if age<IDA:return .52*smoothstep(.025,IDA,age)
		if age<IDA+VUELTA:return .52+.24*smoothstep(IDA,IDA+.18,age)-.39*smoothstep(IDA+.18,IDA+VUELTA,age)
		var t:=age-IDA-VUELTA
		if cortes==3 and t<VUELTA:return .37+.22*smoothstep(.02,VUELTA,t)
		return lerpf(.59 if cortes==3 else .37,1.,smoothstep(duration-.56,duration,age))
	if age<TIERRA:return .59*smoothstep(.04,TIERRA,age)
	var hold:=TIERRA+RAIZ*(cortes-1)
	return .59-.055*sin(PI*smoothstep(TIERRA,hold+.001,age))+.41*smoothstep(hold,duration,age)

func _process(delta:float)->void:
	super._process(delta)
	sonido248.avanzar(age)
	_onda_segador()
	if not living(0):return
	var activo:bool=members[0].current_health<=UMBRAL
	if activo and not despierto:
		sonido248.tocar("vertebras",-5.,1.17)
		sonido248.tocar("grito",-4.,.85)
		battle.log_event("El Último Segador despierta. La tierra devuelve el último golpe.","ENEMY")
	despierto=activo
	brote=move_toward(brote,1. if activo else 0.,delta*1.18)
	var move:=intent(members[0])
	detail.text="EL ÚLTIMO SEGADOR\n"+move.name+"\n"+("Despierto · daño +5" if activo else "Despierta con 37 de vida")

func _tinte_siega()->float:
	return .78+.22*brote

# Centros de cara y filo en coordenadas de celda reducidas a 108 de alto.
# Solo los ataques necesitan seguir el desplazamiento de toda la lámina.
const SIEGA=[
	Vector4(151,62,146,89),Vector4(151,62,146,89),Vector4(151,62,146,89),Vector4(151,62,146,89),
	Vector4(151,62,146,89),Vector4(149,62,143,89),Vector4(154,48,132,69),Vector4(148,48,128,69),
	Vector4(135,47,114,69),Vector4(119,47,98,69),Vector4(113,47,92,69),Vector4(113,53,71,51),
	Vector4(101,53,60,51),Vector4(99,53,57,52),Vector4(78,69,56,92),Vector4(78,69,56,92),
	Vector4(78,69,56,92),Vector4(78,69,56,92),Vector4(83,69,62,92),Vector4(90,56,84,86),
	Vector4(94,56,88,86),Vector4(107,56,99,86),Vector4(124,56,114,86),Vector4(137,56,127,86),
	Vector4(142,54,133,84),Vector4(143,54,134,84),Vector4(147,62,141,89),Vector4(150,62,144,89),Vector4(151,62,146,89)]

func _guia(f:int)->Vector4:
	match clip:
		"reposo":return Vector4(56,[40,45,51,56,56,51,46,40][f],50,88)
		"segar":return SIEGA[f]
		"cosechar":
			if f<3 or f>=45:return SIEGA[0]
			if f<8:return Vector4(158,48,136,69)
			if f<20:return Vector4(157,45,141,33)
			if f<23:return Vector4(139,45,121,27)
			if f<27:
				var x:float=[122.,111.,106.,104.][f-23]
				return Vector4(x,52,x-40.,49)
			if f<39:return Vector4(78,69,56,92)
			if f<43:
				var x:float=[108.,115.,118.,125.][f-39]
				return Vector4(x,54,x-10.,84)
			return Vector4(141,62,136,89)
		"atar":return SIEGA[0] if f<3 else Vector4(158,48,135,69)
		"campo":return Vector4(82,35,47,68) if f>=16 and f<24 else Vector4(57,44,48,81)
	return Vector4.ZERO

func _aura_siega(ancla:Vector2) -> void:
	var tinta:=movimiento244.ink
	var grid:Vector4=tinta.get_shader_parameter("grid")
	var cells:Vector4=tinta.get_shader_parameter("cells")
	var f:=int(grid.z)*4+int(cells.x)
	var n:=(f+1)%8 if clip=="reposo" else mini(f+1,MOVES[clip][0]-1)
	var t:float=tinta.get_shader_parameter("phase")
	var a:=_guia(f)
	var b:=_guia(n)
	var ataque:=clip in ["segar","cosechar"]
	var golpe:=IDA if clip=="segar" else TIERRA
	var pulso:=fposmod(clock+.83,3.73)
	var eco:=smoothstep(.84,1.10,pulso)-smoothstep(1.18,1.65,pulso)
	if ataque:
		eco=smoothstep(golpe-.54,golpe-.33,age)-smoothstep(golpe-.28,golpe+.045,age)
	if brote>0. and brote<1.:eco=maxf(eco,sin(PI*brote))
	if a==Vector4.ZERO or clip=="campo":eco=0.
	var calor:=brote*(1.-smoothstep(.12,.77,age/duration) if clip=="fin" else 1.)
	tinta.set_shader_parameter("rostros",Vector4(a.x,a.y,b.x,b.y))
	tinta.set_shader_parameter("eco",eco)
	tinta.set_shader_parameter("rescoldo",Vector2(calor,clock))
	if calor<.001:return
	_ceniza(ancla,calor)
	if a==Vector4.ZERO:
		huellas.clear()
		return
	var origen:=ancla
	if ataque:
		var rastros:=preload("res://scripts/combat/rastros.gd")
		var x:=lerpf(rastros.center(pages[f/20],f),rastros.center(pages[n/20],n),t)
		origen.x-=clampf((x-.727)*960.*1.81,-543.,0.)
	elif clip=="atar":origen.x-=14.*(smoothstep(.03,.42,age)-smoothstep(.74,1.55,age))
	var guia:=a.lerp(b,t)
	var filo:=origen-Vector2(1335-MOVES[clip][4],796)*.905+Vector2(guia.z,guia.w)*7.24
	if not huellas.is_empty() and filo.distance_to(Vector2(huellas[-1].x,huellas[-1].y))>310.:huellas.clear()
	_seguir_hoz(filo)
	_estela(calor*(1. if ataque else .64))

var huellas:Array[Vector3]=[]

func _seguir_hoz(p:Vector2):
	if not huellas.is_empty() and clock==huellas.back().z:return
	while not huellas.is_empty() and clock-huellas[0].z>.31:huellas.pop_front()
	var previo:=p if huellas.is_empty() else Vector2(huellas.back().x,huellas.back().y)
	var n:=clampi(ceili(previo.distance_to(p)/16.),1,24)
	var inicio:=clock if huellas.is_empty() else huellas[-1].z
	for j in range(1,n+1):
		var q:=previo.lerp(p,float(j)/n)
		huellas.append(Vector3(q.x,q.y,lerpf(inicio,clock,float(j)/n)))
	while huellas.size()>62:huellas.pop_front()

func _estela(fuerza:float):
	if fuerza<.01:return
	for i in huellas.size():
		var v:=huellas[i]
		var t:=clampf((clock-v.z)/.31,0.,1.)
		var q:=Vector2(v.x,v.y)
		var semilla:=v.z*307.+v.x*.07
		var a:=(1.-t)*fuerza
		var d:=Vector2(34.*cos(semilla)+12.,-46.-36.*sin(semilla*2.))
		var b:=q+d*t+Vector2(sin(semilla)*13.,cos(semilla*4.)*20.)
		draw_circle(b,13.*a,Color("230212",a*.38))
		draw_circle(b,7.*a,Color("ae0815",a*.54))
		draw_line(b,b+d*.16,Color("ffbd68" if sin(semilla)>.72 else "fa2614",a),3.3*a+.4,true)

func sound(cue:String) -> void:
	# La caída ya contiene su propio aliento y el golpe de la hoz.
	if cue!="ceniza":super.sound(cue)

func animate(key:String) -> void:
	sonido248.comenzar(key,self)
	super.animate("cosechar" if despierto and key=="segar" else key)
	clip=key
	movimiento244.ink.set_shader_parameter("agonia",0.)

# En vigilia la hoz dibuja el corte sin abandonar su lugar.
func _guia_distancia(f:int)->Vector4:
	if f<3:return SIEGA[0]
	if f<8:return Vector4(158,48,136,69)
	return Vector4(157,45,141,33)

func _quieto():
	var fin:=clip=="fin"
	var gesto:="fin" if fin else "cosechar"
	var data:Array=MOVES[gesto]
	var cursor:=0.
	if fin:
		cursor=5.*smoothstep(0.,.14,age)+4.*smoothstep(.11,.36,age)+3.*smoothstep(.30,.62,age)
	else:
		var t:=IDA if clip=="segar" else TIERRA
		var intervalo:=VUELTA if clip=="segar" else RAIZ
		var ultimo:=t+intervalo*(cortes-1)
		cursor=14.*smoothstep(0.,t-.29,age)
		for i in cortes:
			var u:=age-t-i*intervalo
			cursor-=9.*(smoothstep(-.28,-.10,u)-smoothstep(-.10,.12,u))
		cursor*=1.-smoothstep(ultimo+.12,duration-.03,age)
	var f:=int(cursor)
	var n:=f+1
	var tile:=Vector2(data[3],432)
	var pie:=feet()
	last_drawn=pages[0]
	movimiento244.pose(self,"trigo_"+gesto,last_drawn,last_drawn,f,n,cursor-f,648,_tinte_siega())
	var tinta:=movimiento244.ink
	tinta.set_shader_parameter("agonia",age if fin else 0.)
	set_meta("track0",pie)
	Stage.shadow(self,pie,218,.94*(1.-smoothstep(.24,.98,age) if fin else 1.))
	var origen:=pie-Vector2(1335-data[4],796)*.905
	if fin:
		huellas.clear()
		tinta.set_shader_parameter("rescoldo",Vector2(maxf(.58,brote)*(1.-smoothstep(.55,1.32,age)),clock))
		tinta.set_shader_parameter("eco",0.)
		origen+=Vector2(4.*sin(47.*age),3.*sin(65.*age))*smoothstep(.2,.54,age)
	else:
		var guia:=_guia_distancia(f).lerp(_guia_distancia(n),cursor-f)
		var a:=_guia_distancia(f)
		var b:=_guia_distancia(n)
		# Compensar el pie posterior al levantar el brazo.
		origen.x+=clampf(cursor-2.,0.,1.)*54.+clampf(cursor-7.,0.,1.)*30.
		tinta.set_shader_parameter("rostros",Vector4(a.x,a.y,b.x,b.y))
		var ecos:=0.
		for i in cortes:
			var t:=age-(IDA+i*VUELTA if clip=="segar" else TIERRA+i*RAIZ)
			ecos=maxf(ecos,smoothstep(-.50,-.32,t)-smoothstep(-.27,-.035,t))
		tinta.set_shader_parameter("eco",ecos)
		tinta.set_shader_parameter("rescoldo",Vector2(brote,clock))
		_ceniza(pie,brote)
		_seguir_hoz(origen+Vector2(guia.z,guia.w)*7.24)
		_estela(brote)
	draw_texture_rect_region(last_drawn,Rect2(origen,tile*1.81),Stage.source(last_drawn,Rect2(Vector2(f%4,f/4)*tile,tile)))
	if fin:
		_evaporar(pie)
	elif battle.targeting_line.is_active and battle.targeting_line.current_target==members[0]:
		draw_arc(pie-Vector2(0,229),205,0,TAU,72,GOLD,3,true)

func _evaporar(pie:Vector2):
	for i in 168:
		var h:=fposmod(i*.618034,1.)
		var t:=(age-.24-h*.88-.14*sin(i*3.8))/.50
		if t<=0. or t>=1.:continue
		var a:=sin(PI*t)
		var p:=pie+Vector2((160.-h*105.)*sin(i*2.35)+44.*sin(5.*t+i)-52.*h,-33.-h*463.-t*(120.+65.*cos(i)))
		draw_circle(p,13.*a,Color("1b070a",.39*a))
		draw_line(p,p+Vector2(5.*sin(i+t*6.),-7.-13.*h),Color("ffc180" if i%6==0 else "b02813",a*.87),a*3.+.3,true)

# Las ventanas más largas duran 0,45 s, menos que el intervalo entre contactos.
func _onda_segador():
	onda.visible=false
	if not despierto or not clip in ["segar","cosechar"]:return
	var inicio:=IDA if clip=="segar" else TIERRA
	var paso:=VUELTA if clip=="segar" else RAIZ
	for i in cortes:
		var t:=age-inicio-i*paso
		if t<-.24 or t>.21:continue
		var u:=clampf(1.+t/.24,0.,1.)
		var a:=smoothstep(-.24,-.16,t)*(1.-smoothstep(.025,.21,t))
		var desde:=feet()+Vector2(-131.,-480.)
		var hasta:=to_local(battle.player_visual.clea.global_position)+Vector2(48.,-172.)
		var p:=desde.lerp(hasta,u)+Vector2(0.,-48.*sin(PI*u))
		onda.position=p-onda.size*Vector2(.21,.5)
		onda.material.set_shader_parameter("corte",Vector4(t,1. if i%2==0 else -1.,u,a))
		onda.visible=true
		return

func _draw():
	if pages.is_empty():return
	var pie:=feet()
	var clea:=to_local(battle.player_visual.clea.global_position)
	if clip=="fin" or (despierto and clip in ["segar","cosechar"]):
		_quieto()
	else:
		super._draw()
	if not living(0):return
	if clip=="segar":
		if not despierto:
			_filo(pie,clea,age-IDA,1.)
			_filo(pie,clea,age-IDA-VUELTA,-1.)
		if cortes==3:_fosa(clea,age-IDA-2.*VUELTA,.72)
	elif clip=="cosechar":
		_fosa(clea,age-TIERRA,1.)
		if cortes==2:_fosa(clea,age-TIERRA-RAIZ,1.32)
	elif clip=="atar" or clip=="campo":
		_hebras(pie,clea,clip=="campo")

func _ceniza(p:Vector2,a:float):
	for i in 39:
		var t:=fposmod(clock*(.32+.17*sin(i*13.))+i*.617,1.)
		var q:=p+Vector2(148.*sin(i*19.7)+t*159.+sin(t*8.+i)*27.,-235.-t*307.+48.*cos(i*7.))
		var luz:=a*sin(PI*t)
		var r:=1.8+1.1*cos(i*3.4+clock*5.)
		draw_circle(q,r*2.6,Color(OXIDO,luz*.09))
		draw_line(q,q+Vector2(r,-r*1.6),Color(MARFIL if i%4==0 else OXIDO,luz*.86),r,true)

func _filo(p:Vector2,target:Vector2,t:float,dir:float):
	if t<-.32 or t>.18:return
	var u:=smoothstep(-.32,.04,t)
	var a:=smoothstep(-.32,-.09,t)*(1.-smoothstep(.015,.18,t))
	var centro:=p.lerp(target,u)+Vector2(19.,-163.)
	for i in 3:
		var ant:=centro
		for j in 27:
			var f:=j/26.
			var q:=centro+Vector2(329.*pow(1.-f,2.)-55.*sin(f*PI),dir*(f-.45)*240.+i*8.*sin(f*4.+i))
			var w:=sin(PI*f)
			if j>0:
				if i==0:draw_line(ant,q,Color(OXIDO,a*.35),14.*w+.4,true)
				draw_line(ant,q,Color(MARFIL if i==0 else OXIDO,a*w),(.6+3.*w)/(i+1.),true)
			ant=q

func _fosa(p:Vector2,t:float,scale_y:float):
	if t<-.37 or t>.43:return
	for i in 11:
		var x:=sin(i*2.4+.6)*136.
		var u:=t-absf(x)*.00043-.029*cos(i*4.)
		var a:=smoothstep(-.27,-.08,u)*(1.-smoothstep(.075,.32,u))
		var base:=p+Vector2(x,cos(i*32.)*12.)
		var h:=scale_y*(144.+68.*sin(i*7.4))*smoothstep(-.14,.035,u)*a
		if h<2.:continue
		var ant:=base
		for j in range(1,21):
			var f:=j*.05
			var offset:=(-x*.47+29.*cos(i*7.))*f*f+sin(f*8.+i*16.)*17.*f
			var q:=base+Vector2(offset*h/180.,-h*f)
			var w:=(1.-f)*(.79+.18*sin(i+f*15.))
			draw_line(ant,q,Color(Color("251411"),a),w*16.+.7,true)
			var borde:=Vector2(5.*w,0.)
			draw_line(ant+borde,q+borde,Color(Color("dc7635"),a*.86),2.4*w+.6,true)
			if j==8 or j==14:
				var ramal:=q+Vector2(sin(i*5.+j)*h*.16,-h*.17)
				draw_line(q,ramal,Color(Color("592919"),a),3.*w+.5,true)
				draw_line(ramal,ramal+Vector2(6.,-h*.08),Color(MARFIL,a*.68),1.,true)
			ant=q
		for j in 5:
			var v:=j+i*5
			var polvo:=base+Vector2(sin(v*3.7)*u*190.,-h*(.12+.22*sin(v)*sin(v)))
			draw_circle(polvo,1.1+absf(cos(v))*2.,Color(MARFIL if j==0 else OXIDO,a*.68))

func _hebras(p:Vector2,target:Vector2,recoger:bool):
	var u:=age/duration
	for i in 45:
		var t:=clampf(u*1.7-i*.015,0.,1.)
		if recoger:t=1.-t
		var q:=p.lerp(target,t)+Vector2(67.*sin(i*3.),-9.-sin(t*PI)*(35.+i%7*19.))
		var d:=Vector2(15.,-6.*cos(t*PI))
		draw_line(q,q+d,Color(OXIDO if i%3 else MARFIL,sin(t*PI)*.86),1.9,true)
