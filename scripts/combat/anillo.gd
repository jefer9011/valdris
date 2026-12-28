extends Node2D
const Stage=preload("res://scripts/ui/ritual/escenario.gd")
## Los EnemyVisual originales conservan los PV, los estados, el turno y el guardado.
const CLIPS = preload("res://scripts/combat/anillo_clips.gd").DATA
const GOLD := Color("#eec984")
const TRACKS = [[[6,510],[5,740],[6,320],[5,390]],[[10,490],[9,170],[8,610],[9,260]],[[7,600],[0,355],[1,210],[0,460]]]
var battle
var pack := false
var foco_sabueso := -1
var luz_sabuesos := Vector3.ZERO
var members := [null,null,null]
var clock := 0.0
var active := -1
var age := 0.0
var duration := 0.0
var clip := ""
var heavy := false
var guarded := false
var pages: Array[Texture2D] = []
var variations := {}
var labels := []
var detail: Label

const Reposo=preload("res://scripts/combat/vigilia.gd")
var vigilia:Reposo
var reserva_clips
const Banco=preload("res://scripts/map/encounter_cache.gd")
func setup(combat, restored: bool) -> void:
	if not pack and RunState.current_enemy_path.ends_with("/palido.tres"): vigilia=Reposo.new(true)
	battle = combat
	battle.combat_ui.ritual_layout.reflow()
	battle.targeting_line.zones = pick
	for model in battle._encounter_targets():
		var i := ["jauria","sabueso_ii","sabueso_iii"].find(model.enemy_data.resource_path.get_file().get_basename()) if pack else 0
		members[i] = model
		model.hide()
		model.detection_area.collision_layer = 0
	if not restored and RunState.current_map and RunState.last_visited_node_idx >= 0:
		var node: MapNodeData = RunState.current_map.nodes[RunState.last_visited_node_idx]
		if node.column in range(4,13) and node.row in [0,2 if RunState.current_map.encounter_distribution_version==162 else MapGenerator.MAX_WIDTH-1]:
			var sanity: int = battle.sanity_manager.current_sanity
			members[0].set_block(12 if sanity >= 75 else 4 if sanity >= 50 else 0)
			battle.log_event("Sello del diezmo · %d de bloqueo" % members[0].block,"ENEMY")
	Stage.mount(battle,"interprete" if battle.interpreter else ("jauria" if pack else "palido"))
	for i in (3 if pack else 1):
		var label := RitualDesign.label("",23,GOLD,true)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(label)
		labels.append(label)
	detail = RitualDesign.label("",21)
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_theme_constant_override("outline_size",5)
	add_child(detail)
	for page in (2 if pack else 1):
		pages.append(load("res://art/anillo/%s_%d.png" % ["tinta" if pack else "vigilia",page]))

	if not pack and not reserva_clips and RunState.current_enemy_path.ends_with("/palido.tres"):
		reserva_clips=Banco.en_combate(self,"anillo")
		preparar_turno()

func preparar_turno():
	if not reserva_clips or pack:return
	var golpe:String=["estocada","tajo","sentencia"][members[0].current_intention_index%3]
	reserva_clips.turno(["golpe0","fuerte0",golpe+"0",golpe+"1","ceniza0"])

func living(i:int) -> bool:
	return is_instance_valid(members[i]) and members[i].current_health > 0

func pressure() -> bool:
	return living(0) and living(1) and living(2)

func intent(model: EnemyVisual) -> Dictionary:
	var move := model.active_intention().duplicate()
	if move.type != "ATTACK": return move
	if pack:
		if pressure(): move.value += 3
		if not living(0) and model == members[1]: move.value -= 4
		move.name = "Desgarro" if move.value >= 10 else "Mordida"
	elif model.current_intention_index%3 == 0 and battle.bv.ataques >= 2:
		move.value += 9
	return move

func feet(i:int=0) -> Vector2:
	var width := get_viewport_rect().size.x
	return Vector2(width*([0.459,0.665,0.862][i] if pack else .752),Stage.floor_y(self)+([-20,6,-23][i] if pack else 0))

func panel(i:int) -> Rect2:
	return Rect2(feet(i).x-115,(feet(i).y-318 if pack else 104+Stage.margin(get_viewport_rect().size)),230,44)

func pick(at: Vector2) -> Node:
	for i in labels.size():
		if not living(i): continue
		var area := Rect2(feet(i)-Vector2(163,270 if pack else 468),Vector2(326,290 if pack else 488))
		if area.has_point(at) or panel(i).has_point(at): return members[i]
	return null

func aim(actor, model, strong:bool) -> void:
	var point: Vector2 = actor.to_local(feet(members.find(model))+Vector2(-78,-117 if pack else -182))
	actor.reach = point.x-121
	actor.height = point.y+(42 if strong else 149)
	actor.impact_at = point

func sound(cue:String) -> void:
	var player := AudioStreamPlayer.new()
	if cue == "ceniza": player.stream = preload("res://audio/bailarin/ceniza.wav")
	else:
		var variant:int = variations.get(cue,0)
		variations[cue] = (variant+1)%3
		player.stream = load("res://audio/anillo/%s%d.wav" % [cue,variant])
	player.bus = AudioManager.mix162.route("impacto" if cue == "herida" else cue)
	player.volume_db = -2
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()

func start(i:int,key:String,seconds:float) -> void:
	active = i
	clip = key
	if material is ShaderMaterial:
		material.set_shader_parameter("solid",key.begins_with("estocada") or key.begins_with("sentencia"))
	age = 0
	duration = seconds
	queue_redraw()
	if not pack:
		pages.resize(1)
		for page in ceili(CLIPS[key][0]/20.0):
			pages.append(load("res://art/anillo/%s_%d.png" % [key,page]))

func rest() -> void:
	if vigilia and not clip.begins_with("estocada") and clip!="ceniza0":
		vigilia.soltar(.62 if clip.begins_with("sentencia") or clip=="fuerte0" else .36)
	if material is ShaderMaterial:material.set_shader_parameter("solid",false)
	active = -1
	clip = ""
	queue_redraw()
	if not pack: pages.resize(1)

func hurt(model: EnemyVisual,strong:bool) -> void:
	var i := members.find(model)
	var dead := model.current_health <= 0
	heavy = strong or dead
	if pack:
		start(i,"ash" if dead else "hurt",1.67 if dead else (0.672 if strong else 0.29))
		sound("herida")
	else:
		var key := "ceniza0" if dead else ("fuerte0" if strong else "golpe0")
		start(i,key,CLIPS[key][1]*0.001)
	if dead: sound("ceniza")
	await get_tree().create_timer(duration,false).timeout
	rest()

const TEAR_GAP:=.22
const SLASH_GAP:=.21
const PACK_TEMPO:=[1.,1.07,.94]

func act(model: EnemyVisual, move:Dictionary, mult:float) -> void:
	var i := members.find(model)
	if move.type == "BLOCK":
		start(i,"guard",0.52)
		AudioManager.play("shield_block")
		await battle._execute_enemy_action(model,move,mult)
		await get_tree().create_timer(duration,false).timeout
		rest()
		return
	guarded = battle.player_block > 0
	var phase := model.current_intention_index%3
	var pre:float
	if pack:
		heavy = move.value >= 10
		desgarro165=preload("res://scripts/combat/precision.gd").split(battle,model,move)>1
		pre=.63*PACK_TEMPO[i]
		start(i,"bite",pre+(.30 if desgarro165 else .10)+.54*PACK_TEMPO[i])
		sound("salto")
	else:
		var key:String = ["estocada","tajo","sentencia"][phase]+str(int(guarded))
		var track:Array = CLIPS[key]
		pre = track[1]*0.001
		start(i,key,pre+track[2]*0.001)
		sound("gesto"+str(phase))
	var hp:int = battle.player_current_health
	await get_tree().create_timer(pre-0.15,false).timeout
	if not pack and phase == 2: sound("acero2")
	await battle._execute_enemy_action(model,move,mult,self,pre,TEAR_GAP if pack else SLASH_GAP)
	if pack:
		if hp > battle.player_current_health: sound("presa")
	elif phase != 2: sound("acero"+str(phase))
	await get_tree().create_timer(maxf(0.01,duration-age),false).timeout
	rest()

func _process(delta:float) -> void:
	clock += delta
	if pack:
		var objetivo := Vector3.ZERO
		if foco_sabueso >= 0 and living(foco_sabueso):
			objetivo[foco_sabueso] = 1.
		luz_sabuesos = luz_sabuesos.lerp(objetivo, 1. - exp(-17. * delta)) if MapRitualDesign.motion_enabled else objetivo
	if vigilia: vigilia.avanzar(delta)
	age += delta
	var incoming := 0
	for i in labels.size():
		var label:Label = labels[i]
		label.visible = false
		if not living(i): continue
		var model:EnemyVisual = members[i]
		var m := intent(model)
		var amount := model.get_intent_value(m)
		if m.type == "ATTACK": incoming += amount
		var status := ""
		if model.vulnerable_turns: status += "   Vulnerable %d" % model.vulnerable_turns
		if model.weak_turns: status += "   Débil %d" % model.weak_turns
		label.text = "%s\n%s" % [model.enemy_data.enemy_name,("Aturdido" if model.stun_turns else "%s   %d" % [m.name,amount])+status]
		label.position = panel(i).position+Vector2(0,6)
		label.size = Vector2(panel(i).size.x,99)
		if not pack:
			detail.text = "Ataques jugados   %d / 2" % mini(2,battle.bv.ataques) if model.current_intention_index%3 == 0 else ""
			detail.position = panel(i).position+Vector2(-830,78)
			detail.size = Vector2(599,112)
	detail.visible = false
	if pack:
		var hint := "Jauría completa · +3 de daño por ataque" if pressure() else "Jauría dispersa"
		if living(1): hint += "     /     Vínculo del segundo sabueso activo" if living(0) else "     /     Vínculo roto"
		detail.text = hint+"\nAtaque total   %d     ·     Daño previsto   %d" % [incoming,maxi(0,incoming-battle.player_block)]
		if battle._enemy_turn_active: detail.text = hint
		detail.position = Vector2(feet(1).x-460,310)
		detail.size = Vector2(920,88)
	queue_redraw()

func shadow(pos:Vector2,alpha:float) -> void:
	draw_set_transform(pos,0,Vector2(1,0.13))
	for j in 5: draw_circle(Vector2.ZERO,122-j*14,Color(0.025,0.014,0.025,alpha*0.15))
	draw_set_transform(Vector2.ZERO)

# Cada sabueso conserva su apoyo y su silueta mientras escucha.
# Reutiliza las zonas pintadas del visor, en coordenadas de la celda.
const POSTURAS={
	"sabueso_i":[2.9,Vector4(.47,.56,.24,.22),Vector4(.19,.59,.21,.21),Vector4(.86,.71,.12,.22),Vector2(-5,-14),Vector2(-14,25),Vector2(12,-6)],
	"sabueso_ii":[2.4,Vector4(.48,.7,.24,.18),Vector4(.23,.73,.22,.16),Vector4(.83,.76,.11,.16),Vector2(-7,-12),Vector2(-19,-12),Vector2(10,-8)],
	"sabueso_iii":[3.5,Vector4(.46,.55,.22,.23),Vector4(.25,.37,.24,.25),Vector4(.85,.71,.13,.23),Vector2(1,-12),Vector2(12,-23),Vector2(-8,11)]
}
var mallas165:={}
var desgarro165:=false

func _piel(i:int,f:int,side:float,carga:float) -> void:
	var clave:String=["sabueso_i","sabueso_ii","sabueso_iii"][i]
	var p:Array=POSTURAS[clave]
	if not mallas165.has(i):
		var indices:=PackedInt32Array()
		var uv:=PackedVector2Array()
		var plano:=PackedVector2Array()
		var pesos:=PackedVector3Array()
		var pagina:=pages[0].get_size()
		for y in 17:
			for x in 21:
				var u:=Vector2(x/20.,y/16.)
				var w:=Vector3.ZERO
				for j in 3:
					var z:Vector4=p[j+1]
					var d:=(u-Vector2(z.x,z.y))/Vector2(z.z,z.w)
					w[j]=(1.-smoothstep(.09,1.,d.length_squared()))*(1.-smoothstep(.82,.94,u.y))
				pesos.append(w)
				plano.append((u-Vector2(.5,329./340.))*side)
				uv.append((Vector2(f%4,f/4)+u)*510./pagina)
				if x<20 and y<16:
					var k:=y*21+x
					indices.append_array(PackedInt32Array([k,k+1,k+21,k+1,k+22,k+21]))
		mallas165[i]=[indices,uv,plano,pesos]
	var m:Array=mallas165[i]
	var puntos:PackedVector2Array=m[2].duplicate()
	var a:float=clock*TAU/p[0]+i*2.1
	var pecho:Vector2=p[4]*(.78*sin(a)+.22*sin(2.*a-.6))*.001*side+Vector2(6,18)*carga
	var cuello:Vector2=p[5]*(smoothstep(-.56,.94,sin(a*.61-.84))-.45)*.001*side+Vector2(12,23)*carga
	var cola:Vector2=p[6]*(.73*sin(a-1.2)+.27*sin(a*1.63))*.001*side
	for j in puntos.size():
		var w:Vector3=m[3][j]
		puntos[j]+=pecho*w.x+cuello*w.y+cola*w.z
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),m[0],puntos,PackedColorArray([_luz_sabueso(i)]),m[1],PackedInt32Array(),PackedFloat32Array(),pages[0].get_rid())

func _luz_sabueso(i: int) -> Color:
	return Color.WHITE.lerp(Color(1.21, 1.145, 1.066), luz_sabuesos[i])

func dog(i:int) -> void:
	var pos := feet(i)
	var f := 5
	var angle := 0.0
	var lift := 0.0
	var fade := 0.0
	var size:float = [345,380,320][i]
	var quieto:int=[5,8,7][i]
	var carga:=0.
	f=quieto
	if active==i and clip=="guard":
		carga=.68*pow(sin(PI*clampf(age/duration,0.,1.)),2.)
	elif active==i and clip=="bite":
		var contacto:float=.63*PACK_TEMPO[i]
		var despues:=age-contacto
		var salida:=TEAR_GAP+.06 if desgarro165 else .095
		var ida:=smoothstep(.095,contacto,age)
		var vuelta:=smoothstep(salida,duration-contacto-.055,despues)
		var viaje:=ida-vuelta
		var segundo:=sin(PI*clampf(despues/TEAR_GAP,0.,1.)) if desgarro165 else 0.
		var arco:=4.*viaje*(1.-viaje)
		var presa:float=to_local(battle.player_visual.clea.global_position).x+(150. if guarded else 94.)+size*.39
		pos.x=lerpf(pos.x,presa,viaje)+31.*segundo
		lift=arco*(43. if despues>0 else (88. if heavy else 57.))+viaje*(77. if guarded else (109. if heavy else 88.))-12.*segundo
		angle=arco*(-.085 if despues>0 else .105)+.053*segundo
		carga=smoothstep(0.,.115,age)*(1.-smoothstep(.115,.21,age))
		carga+=smoothstep(.85,.98,vuelta)*(1.-smoothstep(duration-.062,duration,age))
		if age>.14 and vuelta<.96:
			if despues<0.:
				f=[9,10,11,12,13][mini(4,int(ida*5.))]
			elif despues<salida:
				f=14 if segundo>.45 else 13
			else:
				f=[13,12,11,10,9,8][mini(5,int(vuelta*6.))]
		if lift > 15:
			for j in 9:
				var v := fmod(age*3.5+j*0.381,1)
				draw_circle(pos+Vector2(58+78*v,-lift-60+18*sin(j*9)+41*v*v),3.6-3*v,Color("211821"))
	elif active==i:
		f = 24+(mini(4 if clip=="ash" else 7,int(age/0.084)) if heavy else [0,1,2,1,0][mini(4,int(age/0.058))])
		if clip == "ash": fade = clampf((age-0.42)/1.25,0,1)
	shadow(pos,(1-fade)*(1-lift/230))
	pos.y -= lift
	set_meta("track"+str(i),pos)
	var side := 340*size/305
	var region := Rect2(Vector2(f%4,(f%20)/4)*340,Vector2(340,340))
	draw_set_transform(pos,angle)
	if f==quieto:
		_piel(i,f,side,carga)
	else:
		draw_texture_rect_region(pages[f/20],Rect2(-side/2,-side*329/340,side,side),Stage.source(pages[f/20],region),Color(_luz_sabueso(i),1-fade))
	draw_set_transform(Vector2.ZERO)
	if fade>0:
		for j in 76:
			var ash := Vector2(104*sin(j*34.8)+fade*j,-34-j%53-fade*(77+j*2))
			draw_circle(pos+ash,1+j%3,Color(0.07,0.04,0.08,sin(fade*PI)))

# Posición de la máscara respecto al centro de cada dibujo, en píxeles
# originales. En Sentencia la referencia horizontal es el inicio de celda
# porque el rayo ocupa casi toda la hoja al descargar.
const Enlace=preload("res://scripts/combat/enlace.gd")
const Pulso=preload("res://scripts/combat/pulso.gd")
var marcha:=Pulso.new()
var enlace:=Enlace.new()
const ESTOCADA:=[
	Vector2(-67,301),Vector2(-67,301),Vector2(-84,342),Vector2(-83,342),Vector2(-94,369),Vector2(-94,365),
	Vector2(-94,355),Vector2(-95,361),Vector2(-95,341),Vector2(-91,341),Vector2(-92,341),Vector2(-80,301),
	Vector2(-86,296),Vector2(-100,367),Vector2(-102,365),Vector2(-103,382),Vector2(-102,385),Vector2(-95,363),
	Vector2(-98,363),Vector2(-94,342),Vector2(-99,369),Vector2(-101,364),Vector2(-111,380),Vector2(-109,382),
	Vector2(-104,385),Vector2(-105,362),Vector2(-104,362),Vector2(-68,319),Vector2(-68,313),Vector2(-69,321),
	Vector2(-80,326),Vector2(-81,325),Vector2(-79,324),Vector2(-81,322),Vector2(-83,390),Vector2(-79,392),
	Vector2(-29,346),Vector2(-29,345),Vector2(4,317),Vector2(5,319),Vector2(6,306),Vector2(7,301),
	Vector2(7,306),Vector2(12,293),Vector2(-46,329),Vector2(-47,331),Vector2(-48,330),Vector2(-54,344),
	Vector2(-57,341),Vector2(7,304),Vector2(9,312),Vector2(11,311),Vector2(13,295),Vector2(12,293),
	Vector2(-46,328),Vector2(-46,333),Vector2(-65,337),Vector2(-63,336),Vector2(-76,326),Vector2(-67,301)
]
const TAJO:=[
	Vector2(-67,301),Vector2(-61,301),Vector2(-50,301),Vector2(-77,341),Vector2(-77,341),
	Vector2(-92,376),Vector2(-93,376),Vector2(-94,376),Vector2(-98,376),Vector2(-91,376),
	Vector2(-92,427),Vector2(-89,427),Vector2(-83,427),Vector2(-86,427),Vector2(-87,427),Vector2(-86,427),
	Vector2(-90,365),Vector2(-94,353),Vector2(-94,373),Vector2(-89,373),Vector2(-89,370),Vector2(-91,370),
	Vector2(-96,374),Vector2(-68,386),Vector2(-72,397),Vector2(-68,408),Vector2(-70,415),Vector2(-70,415),
	Vector2(-87,426),Vector2(-89,416),Vector2(-78,337),Vector2(-74,320),Vector2(-64,332),Vector2(-65,328),
	Vector2(-64,329),Vector2(-73,337),Vector2(-68,326),Vector2(-73,346),Vector2(-68,360),Vector2(-68,360),
	Vector2(-97,369),Vector2(-98,369),Vector2(-77,341),Vector2(-67,301)
]
const SENTENCIA:=[
	Vector2(1156,301),Vector2(1156,301),Vector2(1156,301),Vector2(1156,301),
	Vector2(1110,363),Vector2(1110,363),Vector2(1110,363),
	Vector2(1088,382),Vector2(1086,382),Vector2(1086,382),Vector2(1085,382),Vector2(1084,382),
	Vector2(1075,364),Vector2(1073,364),Vector2(1071,364),
	Vector2(1138,316),Vector2(1136,316),Vector2(1135,316),Vector2(1133,316),Vector2(1131,316),
	Vector2(1131,327),Vector2(1130,327),Vector2(1130,327),Vector2(1130,327)
]
# Retira el brazo por la línea del ataque antes de retroceder.
static func _pose_filo(f:int,estocada:bool)->int:
	if not estocada:return f
	if f<24:return 24
	if f>=37:return 25
	if f>=34:return [28,27,25][f-34]
	return f

static func _gesto(f:int,estocada:bool,rito:bool)->Vector2:
	if rito:
		if f>=57:f=0
		elif f>=55:f=5
		elif f>=52:f=9
		elif f>=50:f=13
		elif f>=46:f=17
		return SENTENCIA[mini(f,23)]
	return ESTOCADA[_pose_filo(f,true)] if estocada else TAJO[f]

func _compensar(t:float,k:int,ultimo:int,estocada:bool,rito:bool)->Vector2:
	var pista:=[]
	var i:=floori(t)
	for j in range(i-1,i+3):
		pista.append(_gesto(clampi(j,0,ultimo),estocada,rito))
	var d:=Enlace.ajuste(pista,1.+t-i,k-i+1)
	# Al saltar, las piernas siguen el impulso del peto.
	return d.clamp(Vector2(-32,-25),Vector2(32,25))

# Interpolar sólo la traslación de la figura entre dibujos. La tinta
# del arma conserva sus bordes incluso al cambiar de página del atlas.
func _centro(f:int)->float:
	return preload("res://scripts/combat/rastros.gd").center(pages[1+f/20],f)

func _paso(cursor:float,ultimo:int)->float:
	var i:=floori(cursor)
	var a:=_centro(maxi(0,i-1))
	var b:=_centro(i)
	var c:=_centro(mini(ultimo,i+1))
	var d:=_centro(mini(ultimo,i+2))
	var t:=cursor-i
	# B-spline cúbica. Velocidad continua en los cambios de página.
	var q:=1.-t
	return (q*q*q*a+(4.-6.*t*t+3.*t*t*t)*b+(4.-6.*q*q+3.*q*q*q)*c+t*t*t*d)/6.

func _tiempo_filo(segundos:float,pre:float,total:float,ultimo:int,doble:bool)->float:
	if doble:
		# Tajo hiere dos veces. El pie se despega después del segundo corte.
		if segundos<pre:return 26.*segundos/pre
		if segundos<pre+SLASH_GAP:return 26.+3.*(segundos-pre)/SLASH_GAP
		return lerpf(29.,ultimo,clampf((segundos-pre-SLASH_GAP)/(total-pre-SLASH_GAP),0.,1.))
	return minf(ultimo,segundos/total*(ultimo+1))

func _armar(cursor:float):
	marcha.preparar(cursor)
	var apoyo:=feet()
	set_meta("track0",apoyo)
	shadow(apoyo,1.)
	last_drawn=pages[0]
	if not vigilia:vigilia=Reposo.new(true)
	vigilia.marcha=marcha
	vigilia.pintar(self,last_drawn,apoyo-Vector2(233,434),2,0.,Pulso.ESCALA)
	vigilia.marcha=null

# La punta expulsa un frente de presión. La resolución del daño sigue en act().
const VIAJE:=.40
static func _instante(t:float,impacto:float)->float:
	var salida:=impacto-VIAJE
	if t<salida:return 30.*t/salida
	if t<impacto:return 30.+2.*(t-salida)/VIAJE
	return minf(59.,32.+27.*(t-impacto)/1.187)

static func _frente(t:float,impacto:float)->float:
	return clampf(1.+(t-impacto)/VIAJE,0.,1.)

func _onda(impacto:float,clea_x:float):
	var t:=age-impacto
	if t< -VIAJE-.13 or t>.31:return
	var inicio:=feet()+Vector2(-356,-242)
	var fin:=Vector2(clea_x+(116. if guarded else 42.),feet().y-194.)
	var frente:=_frente(age,impacto)
	var u:=frente*(.72+.28*frente)
	var punto:=inicio.lerp(fin,u)
	var fuerza:=smoothstep(-VIAJE-.13,-VIAJE,t)*(1.-smoothstep(.0,.19,t))
	var radio:=16.+184.*pow(u,.76)+165.*maxf(0.,t)
	var hueso:=Color("fff1cd")
	var oro:=Color("d69b54")
	var humo:=Color("51413c")
	# Costillas de tinta tras la cresta. Cada punta pierde opacidad.
	for banda in 5:
		var linea:=PackedVector2Array()
		var tonos:=PackedColorArray()
		var ancho:float=[42.,19.,7.,3.,1.6][banda]
		var tinte:Color=[humo,oro,hueso,hueso,oro][banda]
		var a:float=[.32,.29,.55,1.,.84][banda]
		for i in 53:
			var s:=(i-26)/26.
			var curva:=s*s*(.41+.08*s)
			var veta:=sin(s*21.+u*8.)+sin(s*46.-u*5.)
			var eco:float=[.11,.035,.012,0.,.24][banda]
			var x:=radio*(curva+eco)+veta*(.8 if banda==3 else 2.5)
			linea.append(punto+Vector2(x,s*radio))
			tonos.append(Color(tinte,a*fuerza*(1.-smoothstep(.42,1.,absf(s)))))
		draw_polyline_colors(linea,tonos,ancho,true)
	# Esquirlas del filo y ceniza barrida a ras de suelo.
	for i in 48:
		var s:=sin(i*71.32)
		var r:=fposmod(i*.618-u*1.65,1.)
		var p:=punto+Vector2(s*s*radio*.42+r*154.,s*radio*.92)
		var brillo:=fuerza*sin(PI*r)*(.4+.5*absf(s))
		draw_line(p,p+Vector2(8.+26.*r,-s*13.),Color(oro.lerp(hueso,r),brillo),1.+i%3*.52,true)
		var suelo:=Vector2(punto.x+224.*r,feet().y-4.-(i%9)*5.*sin(PI*r))
		draw_line(suelo,suelo+Vector2(8.+r*34.,-r*5.),Color(oro,.55*brillo*u),1.7,true)
	var chispa:=smoothstep(-.13,0.,t+VIAJE)*(1.-smoothstep(0.,.12,t+VIAJE))
	for foco in [inicio,fin]:
		var luz:=chispa if foco==inicio else smoothstep(-.03,.012,t)*(1.-smoothstep(.012,.29,t))
		if luz<=.001:continue
		for i in 8:
			draw_circle(foco,6.+i*6.,Color(oro,.095*luz))
		for i in 17:
			var dir:=Vector2.RIGHT.rotated(i*2.4)
			var largo:=(34.+i%5*14.)*luz
			draw_line(foco+dir*3.,foco+dir*largo,Color(hueso,luz*.87),1.9,true)

func knight() -> void:
	if active < 0:
		set_meta("track0",feet())
		shadow(feet(),1)
		last_drawn=pages[0]
		if not vigilia:vigilia=Reposo.new(true)
		vigilia.pisada(self,feet()+Vector2(88,0),vigilia.apoyo,vigilia.intensidad)
		vigilia.pintar(self,last_drawn,feet()-Vector2(233,434),2,0.,474./448.)
	else:
		var track:Array = CLIPS[clip]
		var f := mini(track[0]-1,int(age/duration*track[0]))
		var tile := Vector2(track[3],384)
		var origin:=feet()
		# La máscara del primer dibujo queda 34 px a la derecha del reposo.
		var empalme:=1.-smoothstep(0.,.18,minf(age,duration-age))
		origin.x-=34.*empalme if clip!="ceniza0" else 34.*(1.-smoothstep(0.,.18,age))
		var apoyo:=feet()
		var estocada:=clip.begins_with("estocada")
		var doble:=clip.begins_with("tajo")
		var rito:=clip.begins_with("sentencia")
		var cursor:=minf(track[0]-1,age/duration*track[0])
		var k:=f
		if estocada or doble:
			var beat:float=track[1]*.001
			cursor=_instante(age,beat) if estocada else _tiempo_filo(age,beat,duration,track[0]-1,true)
			k=roundi(cursor)
			f=_pose_filo(k,estocada)
			var clea_x:float=to_local(battle.player_visual.clea.global_position).x
			if estocada:
				if cursor<Pulso.IDA or cursor>=Pulso.VUELTA:
					_armar(cursor)
					_onda(beat,clea_x)
					return
				origin.x=apoyo.x+1643.2-_centro(f)*tile.x*2.08
			else:
				var centro:=_paso(cursor,track[0]-1)
				origin.x+=(centro-_centro(f))*tile.x*2.08
				var llegada:=1.-smoothstep(.43,.81,centro)
				origin.x+=(clea_x+1177.-feet().x)*llegada
				origin.y-=3.*llegada
				origin.x-=28.*smoothstep(beat+.08,beat+.18,age)*(1.-smoothstep(beat+.20,beat+.35,age))
				apoyo.x=origin.x-1580.*1.04+tile.x*2.08*_centro(f)-18.*(1.-llegada)
				# Frenar antes del apoyo y conservarlo durante la flexión.
				var suelo:=smoothstep(35.,38.,cursor)
				var fijar:=(feet().x-apoyo.x)*suelo
				origin.x+=fijar
				apoyo.x+=fijar
				if vigilia:
					vigilia.pisada(self,feet()+Vector2(70,0),age-.62,.72)
					vigilia.pisada(self,feet()+Vector2(83,0),age-lerpf(beat+.21,duration,9./14.),1.)
		set_meta("track0",apoyo)
		shadow(get_meta("track0"),.83)
		last_drawn=pages[1+f/20]
		var pos:=origin-Vector2(1580-track[4],718)*1.04
		var celda:=Stage.source(last_drawn,Rect2(Vector2(f%4,(f%20)/4)*tile,tile))
		if estocada or doble or rito:
			# Sentencia mantiene intactos los fotogramas de la descarga.
			var muestreo:=maxf(0.,cursor-.5) if rito else cursor
			var d:=_compensar(muestreo,k,track[0]-1,estocada,rito)
			if doble:d+=Pulso.caer(cursor)
			var aire:=doble and (k in range(17,25) or k in range(30,38))
			var escala:=tile.x*2.08/celda.size.x
			if aire:
				pos+=d*escala
				d=Vector2.ZERO
			var cintura:=clampf(_gesto(k,estocada,rito).y+55.,406.,449.)
			var filo:=_gesto(k,estocada,rito).x
			if not rito:filo+=_centro(f)*celda.size.x
			enlace.pintar(self,last_drawn,celda,pos,escala,d,cintura,533.,Vector2.ZERO,0.,null,filo)
			if estocada:_onda(track[1]*.001,to_local(battle.player_visual.clea.global_position).x)
		else:
			draw_texture_rect_region(last_drawn,Rect2(pos,tile*2.08),celda)

# Los comandos de CanvasItem usan el RID hasta el siguiente redibujado.
var last_drawn:Texture2D
func _draw() -> void:
	for i in labels.size():
		if not living(i): continue
		var chosen:bool = battle.targeting_line.is_active and battle.targeting_line.current_target == members[i]
		
		if chosen: draw_arc(feet(i)-Vector2(0,85 if pack else 160),133 if pack else 173,0,TAU,64,GOLD,3,true)
		if pack and active!=i: dog(i)
	if pack:
		if active>=0: dog(active)
	elif living(0) or active>=0: knight()

