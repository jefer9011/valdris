extends Node2D
const R=preload("res://congregacion/liturgia.gd")
const Stage=preload("res://scripts/ui/ritual/escenario.gd")
const CHOIR=preload("res://congregacion/coro.png")
const GOLD=Color("eac577")
const IVORY=Color("fff0cf")
var c
var masks
var portal:ColorRect
var fissures:=[0,0,0,0,0,0,0]
var hard:=false
var canon
var ahead:=true
var sequence=preload("res://congregacion/partitura.gd").new()
var impulse=RandomNumberGenerator.new()
var r=R.new()
var nodes=[]
var allies=[null,null]
var target:=-1
var fast:=false
var t:=0.
var phase:=0.
var rise:=-10.
var full_choir:=false
var severity:=0
var summons:=false
var backlash:=0
var absorbed:=0
var cost_paid:=0
var recoil_at:=-10.
var last_guard:=0
var last_loss:=0
var recoil_start:=Vector2.ZERO
func axis()->float:
	return lerpf(1385.,1288.,smoothstep(0.,1.,phase))

var dark:=false
var motion:=0.
var gesture:=0.
var active:=-1
var speech:=-1
var layered:=true
var previous_voice:AudioStreamPlayer
var previous_echo:AudioStreamPlayer
var voice_take:=[0,0,0,0,0,0,0]
var hint_until:=-1.
var cooldown:=0.
var turn:=-1
var strokes=[]
var thrust:=[0.,0.]
var entry:=[0.,0.]
var call_at:=-5.
var pointing:=0.
var pointing_at:=-1
var over:=""
var song
var piano
var musica56
var golpe_fx=preload("res://congregacion/conjuro.gd").new()
var font
var fx:Node2D
var focus:=-1
var dwell:=0.
var rec:=-1
var notice:=""
var until:=0.
var captures:=0
var peaks:=0
var summoned:=0
var muted:=0
var parent_alive:=true
var presagio
var variante56="base"
var golpes56=[]
func porcentaje56():
	var a=25 if "25" in variante56 else (40 if "A" in variante56 else 0)
	var b=10*captures if "B" in variante56 else 0
	return 100-a+b

func nucleo56(dano:int)->int:
	var ajustado=DamageRules.aplicar_nucleo(dano,porcentaje56())
	if fast:golpes56.append([dano,ajustado,captures])
	return ajustado

func aviso56(i):
	return r.receptora(i) in [4,6] and c.enemy.active_intention().face!=r.receptora(i)

var gotas:Array[AudioStreamPlayer]=[]
var marca_gota:=-1
func pulso_oro():
	if gotas.is_empty() or canon.fila.is_empty() or not alive():return
	# El ataque del sonido de la cisterna tarda 0,2 s en alcanzar su pico.
	var ciclo=floori(t/canon.CICLO)
	var reloj=fposmod(t,canon.CICLO)
	var indice=1 if reloj>=canon.ECO+.36 else (0 if reloj>=canon.CORO+.36 else -1)
	if indice<0 or ciclo*2+indice==marca_gota:return
	marca_gota=ciclo*2+indice
	if not c.is_player_turn or c._action_in_progress or (indice==0 and canon.fila.size()==1):return
	var gota=gotas[indice]
	if not gota.playing:gota.play()

var pistas58:Dictionary={}
func preparar_audio():
	# Las referencias pertenecen al encuentro, no a las voces temporales.
	var claves=["entrada","grito","salida","Coro","Desesperacion"]
	if summons:claves.append_array(["puno","aire"])
	for i in 9:claves.append("voz54_"+str(i))
	for i in 7:claves.append("voz"+str(i))
	for clave in claves:pistas58[clave]=load("res://congregacion/audio/"+clave+".wav")
	AudioManager.preparar_combate58()
	if canon:
		for i in 2:
			var gota=AudioStreamPlayer.new()
			gota.stream=preload("res://congregacion/audio/hilo.wav")
			gota.pitch_scale=1.21 if i else .98
			gota.volume_db=-8. if i else -10.
			add_child(gota)
			gotas.append(gota)

func setup(b):
	c=b
	variante56="ABC"
	hard=true
	full_choir=true
	var semilla=int(RunState.run_metrics.coro_seed)
	impulse.seed=semilla+53000
	sequence.reset_phase(c.enemy.enemy_data,false)
	canon=preload("res://congregacion/canon.gd").new(semilla)
	canon.preparar(1)
	c.enemy.choir52=self
	c.enemy.hide()
	c.enemy.detection_area.collision_layer=0
	c.targeting_line.zones=pick
	for i in 7:
		var n=Node2D.new()
		n.name=R.EMOCIONES[i]
		n.set_meta("mask52",true)
		nodes.append(n)
		add_child(n)
	if fast:return
	c.combat_ui.ritual_layout.reflow()
	Stage.mount(c,"bailarin")
	portal=ColorRect.new()
	portal.mouse_filter=Control.MOUSE_FILTER_IGNORE
	portal.position=Vector2(464,-12)
	portal.size=Vector2(1460,ground()+50.)
	portal.material=ShaderMaterial.new()
	portal.material.shader=preload("res://congregacion/portal.gdshader")
	portal.show_behind_parent=true
	add_child(portal)
	masks=preload("res://congregacion/mascara.gd").new()
	masks.reglas=r
	add_child(masks)
	if canon and "C" in variante56:
		presagio=preload("res://congregacion/presagio57.gd").new()
		presagio.instalar(self)
	golpe_fx.instalar(self)
	preload("res://congregacion/preparacion58.gd").preparar(self)
	preparar_audio()
	fx=Node2D.new()
	add_child(fx)
	fx.draw.connect(paint)
	font=RitualDesign.heading_font()
	AudioManager.set_context("verde_coro")
	piano=AudioStreamPlayer.new()
	piano.bus=AudioManager.mix162.SCORE
	add_child(piano)
	var pieza=load("res://congregacion/audio/Ostinato.wav").duplicate()
	pieza.loop_mode=AudioStreamWAV.LOOP_FORWARD
	pieza.loop_end=1287720
	piano.stream=pieza
	piano.volume_linear=0.
	piano.play()
	score("Coro")
	musica56=preload("res://congregacion/musica56.gd").new()
	add_child(musica56)
	musica56.iniciar()
	sound("entrada",-13.)
	update_rig()
func alive():
	return c._is_valid_enemy_target(c.enemy)
func register(unit,i):
	unit.hide()
	unit.detection_area.collision_layer=0
	allies[i]=unit
	entry[i]=t
	summoned+=1
func order(raw:Dictionary)->Dictionary:
	if ahead:raw=sequence.preview()
	var i:int=R.MASCARA.get(raw.name,-1)
	if i<0:return raw
	if r.rotas[i]:
		return {"type":"SILENCIO","value":0,"face":i,"name":"Voz silenciada","description":"Solo quedan fragmentos de la máscara.","murmur":""}
	var cmd=raw.duplicate()
	cmd.face=i
	var extra:int=r.memorias[i].size()*R.BONUS
	if cmd.type=="SUMMON_AND_BLOCK":
		cmd.value+=extra
		if not summons:
			cmd.name="Risa de porcelana"
			cmd.description="El coro se protege con %d de bloqueo."%cmd.value
	else:cmd.echo=floori(float(extra)/cmd.get("hits",1))
	return cmd
func second():
	dark=true
	rise=t
	sequence.reset_phase(c.enemy.enemy_data,true)
	if not full_choir:sequence.pending=sequence.pending.filter(func(i):return sequence.cycle.has(i))
	if not fast:
		score("Desesperacion")
		musica56.fase=true
		musica56.niveles(1.4)
	sound("grito",-13.)
func valid(node,data):
	var i=nodes.find(node)
	return i>=0 and alive() and not r.rotas[i] and data.damage>0 and data.card_type==CardData.CardType.ATTACK and not data.is_aoe and data.targeting_mode==CardData.TargetingMode.SINGLE_ENEMY
func at(i):return masks.to_global(masks.lugar(i))
func ground():return Stage.floor_y(self)
func foot(i):return Vector2(667+214*i,ground()-7)
func center(enemy):
	if enemy==c.enemy:return masks.to_global(masks.origen)
	return foot(allies.find(enemy))-Vector2(0,90)
func anchors(data):
	var table=c.targeting_line.anchors
	for unit in c._encounter_targets():table[unit]=center(unit)
	for i in R.RUEDA:
		if valid(nodes[i],data):table[nodes[i]]=at(i)
func pick(p):
	if alive():
		for i in 7:
			if p.distance_to(at(i))<47:return nodes[i]
		if ((p-center(c.enemy))/Vector2(111.,135.)).length()<1.:return c.enemy
	for i in 2:
		if c._is_valid_enemy_target(allies[i]) and Rect2(foot(i)-Vector2(111,192),Vector2(222,204)).has_point(p):return allies[i]
	return null
func aim(actor,enemy,heavy):
	if fast:return
	var p=actor.to_local(at(target) if target>=0 else center(enemy))
	actor.reach=p.x-121
	actor.height=maxf(-20,p.y+(42 if heavy else 149))
	actor.impact_at=p
func price(i:int)->int:
	if not severity or not alive() or c.enemy.current_health<=R.GRIETA:return 0
	if i<0 or r.rotas[i] or (hard and not fissures[i]):return 0
	var dest=r.receptora(i)
	if dest<0 or i==c.enemy.active_intention().face:return 0
	return severity*(1+r.memorias[i].size()+r.memorias[dest].size())

func retaliate(amount:int,i:int):
	var result=DamageRules.hit(amount,c.player_block,c.player_current_health)
	backlash+=amount
	absorbed+=result.blocked
	cost_paid+=result.lost
	c.player_block=result.block
	c.player_current_health=result.health
	c.player_visual.update_block(result.block)
	c.player_visual.update_health(result.health)
	c.player_visual.show_hit_feedback(result.blocked,result.lost)
	c.log_event("Contracanto · %d de daño, %d detenido"%[amount,result.blocked],"DAMAGE")
	if fast:return
	recoil_start=at(i)
	last_guard=result.blocked
	last_loss=result.lost
	recoil_at=t
	sound("voz54_8",-9.)
	AudioManager.play("shield_block" if not result.lost else "player_hit")

func fracture(damage):
	var i=target
	var dest=r.receptora(i)
	if damage<=0:return 0
	if i<0 or i>=7 or r.rotas[i]:return 0
	if canon and fissures[i] and i!=canon.fila.front():
		notice="A destiempo   ·   La máscara resiste"
		until=t+1.64
		var hueco=sound("voz54_8",-11.)
		if hueco:hueco.pitch_scale=.69
		return 0
	if hard and fissures[i]==0:
		fissures[i]=1
		var escama=sound("voz54_7",-13.)
		if escama:escama.pitch_scale=1.45
		return 0
	var answer=price(i)
	if not r.romper(i):return 0
	if canon:canon.romper(i)
	if answer>0:retaliate(answer,i)
	captures+=1
	if ahead:sequence.inherit_voice(i,dest if full_choir or sequence.cycle.has(dest) else -1)
	if dest>=0:peaks=maxi(peaks,r.memorias[dest].size())
	c.enemy._update_intention_ui()
	if not fast:
		masks.silenced[i]=t
		strokes.append([i,dest,t,false])
		var quiebra=sound("voz54_7",-7.)
		if quiebra:quiebra.pitch_scale=.86+.05*i
		notice=R.EMOCIONES[i]+"   →   "+R.EMOCIONES[dest]+"    +%d"%(4*r.memorias[dest].size()) if dest>=0 else "La última voz se apaga"
		until=t+1.35
	return c.enemy.take_damage(R.GRIETA if dest>=0 else c.enemy.current_health,true,false)
func hit(unit,amount):
	if fast:return
	if unit==c.enemy:motion=.92
	var p=at(target) if target>=0 else center(unit)
	strokes.append([p,amount,t])
func apertura():
	if canon:canon.preparar(c.turn_count)
	elif not hard or not dark:return
	# Una vez agotado el último ataque, recuperar un Golpe real evita la mano eterna de Rito.
	var deck=c.deck_manager
	for card in deck.draw_pile+deck.discard_pile:
		if card.damage>0:return
	for card in c.combat_ui.hand_container.get_children():
		if not card.is_leaving and card.card_data.damage>0:return
	for card in deck.exhaust_pile:
		if card.id=="bv_golpe":
			deck.exhaust_pile.erase(card)
			deck.draw_pile.append(card)
			if canon:canon.rescates+=1
			c.log_event("Último aliento · recuperas un Golpe agotado","INFO")
			notice="Último aliento   ·   Recuperas un Golpe"
			until=t+2.
			break
func perform(cmd):
	if canon:canon.resolver(self)
	if cmd.type=="SILENCIO":
		muted+=1
		if not fast:
			sound("voz54_4",-15.)
			await get_tree().create_timer(.38).timeout
		return
	if fast:return
	golpe_fx.lanzar(self,cmd)
	active=cmd.face
	call_at=t
	speak(active,true)
	# La transiente principal llega unos 200 ms después de arrancar el archivo.
	golpe_sonoro(cmd)
	await get_tree().create_timer(.84).timeout

func golpe_sonoro(cmd):
	var espera=[.64,.75,.82,.81,.70,.83,.78][active]
	await get_tree().create_timer(espera).timeout
	if not is_inside_tree():return
	var timbre=[1.19,.88,1.08,.92,.74,1.16,1.29][active]
	var mental=cmd.type=="SANITY_ATTACK"
	var golpe=sound("voz54_8" if mental else "voz54_7",-10. if mental else -12.)
	if golpe:golpe.pitch_scale=timbre
	if cmd.type=="ATTACK_MULTI":segunda_hoja()

func segunda_hoja():
	await get_tree().create_timer(.15).timeout
	if is_inside_tree():
		var hoja=sound("voz54_7",-13.)
		if hoja:hoja.pitch_scale=1.07

func lunge(unit):
	var i=allies.find(unit)
	if i>=0:thrust[i]=1.;sound("puno" if i==0 else "aire",-13.)
func snapshot() -> Dictionary:
	return {
		"rotas":r.rotas.duplicate(), "memorias":r.memorias.duplicate(true),
		"fisuras":fissures.duplicate(), "capturas":captures, "azar":impulse.state,
		"fila":canon.fila.duplicate(), "anterior":canon.anterior, "restaurada":canon.restaurada,
		"sello":canon.sello, "rito":canon.rito,
		"turnos":sequence.turns.duplicate(), "pendientes":sequence.pending.duplicate()
	}

func restaurar(datos:Dictionary):
	dark=c.enemy.phase_two_active
	if dark:
		rise=t-4.
		phase=1.
		score("Desesperacion")
		musica56.fase=true
		musica56.niveles(.35)
	sequence.reset_phase(c.enemy.enemy_data,dark)
	if not datos.is_empty():
		r.rotas.assign(datos.rotas)
		r.memorias.assign(datos.memorias.duplicate(true))
		fissures.assign(datos.fisuras)
		captures=datos.capturas
		impulse.state=datos.azar
		canon.fila.assign(datos.fila)
		canon.anterior=datos.anterior
		canon.restaurada=datos.restaurada
		canon.sello=datos.sello
		canon.rito=datos.rito
		sequence.turns.assign(datos.turnos)
		sequence.pending.assign(datos.pendientes)
	c.enemy.hide()
	c.enemy.detection_area.collision_layer=0
	c.enemy._update_intention_ui()
	update_rig()

func cerrar(victoria:bool):
	set_process(false)
	if musica56.fundido and musica56.fundido.is_valid():musica56.fundido.kill()
	var fade=create_tween().set_parallel()
	for player in musica56.canales+[song,piano]:
		fade.tween_property(player,"volume_linear",0.,.54)
	fade.tween_property(self,"modulate:a",0.,.65)
	if victoria:sound("salida",-9.)
	await fade.finished
	for player in musica56.canales+[song,piano]:
		player.stop()
	hide()

func score(track):
	if fast:return
	if song:
		var old=song
		var tween=create_tween()
		tween.tween_property(old,"volume_linear",0.,1.1)
		tween.tween_callback(old.queue_free)
	song=AudioStreamPlayer.new()
	song.bus=AudioManager.mix162.SCORE
	add_child(song)
	song.stream=pistas58[track].duplicate()
	song.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
	song.stream.loop_end=roundi(song.stream.get_length()*song.stream.mix_rate)
	song.volume_linear=0.
	song.finished.connect(song.play)
	song.play(piano.get_playback_position() if dark else 0.)

func sound(key,db):
	if fast:return
	if not pistas58.has(key):return
	var p=AudioStreamPlayer.new()
	add_child(p)
	p.bus=AudioManager.mix162.FX
	p.volume_db=db
	p.stream=pistas58[key]
	p.finished.connect(p.queue_free)
	p.play()
	return p

func fade_voice(old):
	if not is_instance_valid(old):return
	var fade=old.create_tween()
	fade.tween_property(old,"volume_db",-55.,.11)
	fade.tween_callback(old.queue_free)

func toggle_mix():
	layered=not layered
	get_tree().root.set_meta("capas",layered)
	hint_until=t+1.65
	cooldown=0.
	if alive():speak(focus if focus>=0 else c.enemy.active_intention().face,true)

func speak(i,force=false,origen=-1):
	if i<0 or r.rotas[i] or (not force and cooldown>t):return
	if speech==i and cooldown>t and not force:return
	speech=i
	cooldown=t+1.94
	fade_voice(previous_voice)
	fade_voice(previous_echo)
	if not layered:
		previous_voice=sound("voz"+str(i),(-7. if force else -10.)+[4.,-2.,14.,.5,-1.,-1.5,2.][i])
		return
	var weight=r.memorias[i].size()
	var index=voice_take[i]%3
	voice_take[i]+=1
	previous_voice=sound("voz54_"+str(i),(-6.5 if force else -13.)+[.0,-.8,1.,.0,1.,-1.,2.][i])
	if is_instance_valid(previous_voice):
		previous_voice.pitch_scale=[1.,.969,1.027][index]-(.024 if dark else 0.)-.012*weight
	if weight>0:
		# Una sola sombra audible, incluso con seis recuerdos.
		var lost=origen if origen in r.memorias[i] else r.memorias[i][0]
		previous_echo=sound("voz54_"+str(lost),-16. if force else -21.)
		if is_instance_valid(previous_echo):previous_echo.pitch_scale=.87-.022*weight
func update_rig():
	var rise_amount=smoothstep(.0,1.,phase)
	var release=sin(PI*rise_amount)
	var edad=t-rise if dark else -1.
	masks.edad=edad
	var recoge=sin(PI*smoothstep(.0,.44,edad)) if dark else 0.
	masks.scale=Vector2(lerpf(1.04,1.09,rise_amount)-.032*recoge,lerpf(.97,.89,rise_amount)-.034*recoge)
	masks.position=Vector2(axis()+17.*recoge,ground()+9.+3.*rise_amount)-Vector2(300,814)*masks.scale
	var elapsed=t-call_at
	gesture=smoothstep(0.,.45,elapsed)*(1.-smoothstep(.87,1.35,elapsed))
	var cmd=c.enemy.active_intention()
	var face=active if gesture>.01 else int(cmd.get("face",0))
	if pointing_at<0:pointing_at=face
	var pose=0. if cmd.type=="SILENCIO" else (.81+.19*gesture)
	var step=get_process_delta_time()*4.3
	# La máscara gira el brazo hacia la nueva cara sin replegarlo.
	pointing_at=face
	pointing=move_toward(pointing,pose,step)
	masks.cast=smoothstep(0.,.42,elapsed)*(1.-smoothstep(.48,.8,elapsed))
	masks.slam=smoothstep(.55,.75,elapsed)*(1.-smoothstep(.76,1.27,elapsed))
	portal.material.set_shader_parameter("t",t)
	portal.material.set_shader_parameter("apertura",rise_amount)
	portal.material.set_shader_parameter("pulso",masks.slam+release)
	masks.actualizar(t,rise_amount,pointing_at,pointing,motion)
	if c.targeting_line.anchors.has(c.enemy):c.targeting_line.anchors[c.enemy]=center(c.enemy)
	for i in 7:
		nodes[i].global_position=at(i)
		if c.targeting_line.anchors.has(nodes[i]):c.targeting_line.anchors[nodes[i]]=at(i)
	masks.foco=focus
	masks.pulso=rec
	masks.intensidad=clampf((until-t)*1.45,0.,1.)
func _process(dt):
	if fast or not c:return
	t+=dt
	golpe_fx.avanzar(self)
	phase=clampf((t-rise-.1)/1.62,0.,1.) if dark else 0.
	motion=move_toward(motion,0.,dt*3.)
	for i in 2:thrust[i]=move_toward(thrust[i],0.,dt*2.5)
	if alive():
		update_rig()
		pulso_oro()
		var actor=c.targeting_line.current_target if c.targeting_line.is_active else pick(get_global_mouse_position())
		var hover=nodes.find(actor)
		if hover!=focus:focus=hover;dwell=0.
		dwell+=dt
		if presagio:presagio.actualizar(self,actor)
		if focus>=0 and dwell>.25 and dwell<.7 and c.is_player_turn and (not presagio or presagio.destino<0):speak(focus)
		if turn!=c.turn_count and c.is_player_turn:
			turn=c.turn_count
			speak(c.enemy.active_intention().face)
	elif parent_alive:
		parent_alive=false
		create_tween().tween_property(portal,"modulate:a",0.,.7)
		create_tween().tween_property(masks,"modulate:a",0.,.65)
	for s in strokes.duplicate():
		if t-s[2]>.96:strokes.erase(s)
		elif s.size()==4 and s[1]>=0 and not s[3] and t-s[2]>.55:
			s[3]=true
			if presagio:
				presagio.recibir(self,s[0],s[1])
				continue
			rec=s[1]
			sound("voz54_8",-14. if layered else -10.)
			if layered and alive() and not r.rotas[rec] and sequence.next_face()==rec:
				speak(rec,true)
	queue_redraw()
	fx.queue_redraw()
func txt(p,s,size,col=IVORY,w=620.):
	p=p.round()-Vector2(w*.5,0)
	draw_string_outline(font,p,s,HORIZONTAL_ALIGNMENT_CENTER,w,size,5,Color(.04,.02,.03,.97))
	draw_string(font,p,s,HORIZONTAL_ALIGNMENT_CENTER,w,size,col)
func strip(p,w):
	for j in 12:
		draw_rect(Rect2(p-Vector2(w*.5+j*3,25+j),Vector2(w+6*j,44+2*j)),Color(.028,.015,.024,.115))
	draw_line(p+Vector2(-w*.46,24),p+Vector2(w*.46,24),Color(GOLD,.45),1.)
func life(u,p,w):
	draw_rect(Rect2(p-Vector2(w/2+2,9),Vector2(w+4,27)),Color("18101b"))
	draw_rect(Rect2(p-Vector2(w/2,7),Vector2(w,23)),Color("421522"))
	draw_rect(Rect2(p-Vector2(w/2,7),Vector2(w*u.current_health/u.enemy_data.max_health,23)),Color("942231"))
	draw_rect(Rect2(p-Vector2(w/2,7),Vector2(w,23)),Color(GOLD,.7),false,1.2)
	txt(p+Vector2(0,11),"%s / %s"%[u.current_health,u.enemy_data.max_health],18)
	if u.block:txt(p+Vector2(w/2+36,11),"◇ %d"%u.block,22,Color("8fd9ff"))
func preview_damage(i:int)->String:
	var next=r.receptora(i)
	if next<0:return "El coro pierde toda su vida restante"
	if not ahead:return "Silencia y sustituye el daño por 10 directos"
	var second_phase=dark or c.enemy.current_health-R.GRIETA<=c.enemy.enemy_data.max_health*c.enemy.enemy_data.phase_two_health_ratio or (hard and captures+1>=4)
	var preview=preload("res://congregacion/partitura.gd").new()
	preview.reset_phase(c.enemy.enemy_data,second_phase)
	if not full_choir and (not sequence.cycle.has(next) or not preview.cycle.has(next)):return "10 directos   ·   Voz fuera de fase"
	var action=preview.movements[next]
	var bonus=R.BONUS*(1+r.memorias[i].size()+r.memorias[next].size())
	var hits=action.get("hits",1)
	var mult=c.enemy.enemy_data.phase_two_multiplier if second_phase else 1.
	var value=int(action.value*mult)
	if action.type=="SUMMON_AND_BLOCK":value=action.value
	if action.type.begins_with("ATTACK"):
		value=DamageRules.attack(action.value,c.enemy.strength,c.enemy.weak_turns>0,mult,c.player_vulnerable_turns>0)
	value+=int(bonus/hits)
	var suffix=" × 2" if hits==2 else ""
	if action.type=="ATTACK_IGNORE_BLOCK":suffix=" directo"
	if action.type=="SANITY_ATTACK":suffix=" cordura"
	if action.type=="SUMMON_AND_BLOCK":suffix=" bloqueo"
	return "10 directos   ·   Al cerrar turno   ·   %s%s"%[value,suffix]

func intencion57()->Dictionary:
	var cmd=c.enemy.active_intention()
	var i=cmd.face
	var silencio=c.enemy.stun_turns>0 or cmd.type=="SILENCIO"
	var valor=c.enemy.get_intent_value(cmd)
	var icono="sword"
	var cifra=str(valor)
	var tono=CombatPalette.intention(cmd.type)
	var detalle=c.enemy.get_intent_description(cmd).trim_prefix(cmd.name+": ").replace("; ",". ")
	if silencio:
		icono="curse"
		cifra="—"
		tono=IVORY
		detalle="Este turno la voz no puede actuar."
	elif cmd.type=="SANITY_ATTACK":
		icono="eye"
		cifra="−"+cifra
		detalle="El objetivo pierde %d de Cordura y conserva su Bloqueo."%valor
		if cmd.has("weak"):detalle+=" Aplica %d de Débil."%cmd.weak
	elif cmd.type=="SUMMON_AND_BLOCK":
		icono="guard"
		detalle="La Congregación gana %d de Bloqueo."%valor
		if summons and not c.minions_alive:detalle+=" Invoca al coro."
	elif cmd.type=="ATTACK_MULTI":cifra+=" × "+str(cmd.hits)
	elif cmd.type=="ATTACK_IGNORE_BLOCK":cifra+=" !"
	var hereda=ahead and not sequence.pending.is_empty() and not silencio
	if hereda:
		detalle+="\nHereda "+", ".join(r.memorias[i].map(func(n):return R.EMOCIONES[n]))+". El valor ya incluye la herencia."
	var rito=""
	if canon and canon.rito!="":
		rito="Permutar" if canon.rito=="Permutar" else "Restaurar"
		detalle+="\n"+canon.aviso()+"."
	detalle+="\n%d voces  ·  Núcleo al %d%%."%[7-captures,porcentaje56()]
	return {"value":cifra,"icon":icono,"color":tono,"title":R.EMOCIONES[i]+"  ·  "+cmd.name,
		"detail":detalle,"hidden":false,"ancho":140 if cifra.length()>3 else 110,
		"rito":rito,"hereda":hereda}

func _draw():
	if fast or not c:return
	if parent_alive:Stage.shadow(self,Vector2(axis()+41,ground()),370.+95.*phase)
	for i in 2:
		var a=allies[i]
		if not c._is_valid_enemy_target(a):continue
		var l:float=sin(PI*thrust[i])
		var p=foot(i)
		var dim=Vector2(235,156) if not i else Vector2(247,193)
		var src=Rect2(0,0,1090,724) if not i else Rect2(1170,0,1002,724)
		Stage.shadow(self,p,98.)
		draw_set_transform(p-Vector2(l*88,l*14+sin(3*t+i)*3),-l*.18)
		draw_texture_rect_region(CHOIR,Rect2(-dim*Vector2(.5,1),dim),src,Color(1,1,1,smoothstep(0.,.46,t-entry[i])))
		draw_set_transform(Vector2.ZERO)
		life(a,p+Vector2(0,24),148.)
		var m=a.active_intention()
		txt(p-Vector2(0,dim.y+8),m.name+"  "+str(a.get_intent_value(m)),20,GOLD)
	if alive():
		var cmd=c.enemy.active_intention()
		var i=cmd.face

		var header=Vector2(688.-70.*phase,151)
		var info=""
		if focus>=0 and not presagio:
			var dest=r.receptora(focus)
			if r.rotas[focus]:info=R.EMOCIONES[focus]+"   ·   Sin voz"
			elif hard and not fissures[focus]:info=R.EMOCIONES[focus]+"   ·   Primer golpe agrieta"
			elif dest<0:info="Última máscara   ·   Fin de la Congregación"
			else:
				info=R.EMOCIONES[focus]+"   →   "+R.EMOCIONES[dest]+"    +%d"%(4*(1+r.memorias[focus].size()))
				draw_dashed_line(at(focus),at(dest),Color(GOLD,.72),1.8,5.)
				draw_arc(at(dest),40.,0,TAU,52,Color(IVORY,.74),1.8,true)
		elif t<until:info=notice
		var tinte=GOLD
		if canon and not canon.fila.is_empty():
			if presagio and presagio.nucleo and t>=until:
				info="Núcleo   ·   Recibe el %d%% del daño"%porcentaje56()
			elif presagio and presagio.fuente>=0 and t>=until-.72:
				var j=presagio.destino
				if j<0:
					info="Última máscara  ·  Romperla acaba el combate"
				else:
					var incremento=R.BONUS*(1+r.memorias[presagio.fuente].size())
					info="Si se rompe → %s  +%d"%[R.EMOCIONES[j],incremento]
					if j!=i:info+="  ·  Se adelanta"
					tinte=presagio.SANGRE if presagio.peligro else presagio.ORO
			elif focus>=0 and not r.rotas[focus] and t>=until:
				info=R.EMOCIONES[focus]+("   ·   Escudo intacto" if not fissures[focus] else "   ·   Sin escudo")
		if info!="":
			strip(header,minf(485.,font.get_string_size(info,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+42.))
			txt(header+Vector2(0,6),info,19,tinte,490.)
		if focus>=0 and not r.rotas[focus] and (not hard or fissures[focus]) and not canon:
			txt(header+Vector2(0,86),preview_damage(focus),18)
		if severity>0:
			var warning="Contracanto   ·   Rotura fuera de turno"
			var cost=price(focus)
			if cost>0:
				warning="Contracanto   %d   ·   Bloqueas %d   ·   Pierdes %d PV"%[cost,mini(cost,c.player_block),maxi(0,cost-c.player_block)]
			elif focus>=0 and not r.rotas[focus]:
				warning="Grieta sin represalia" if hard and not fissures[focus] else "Rotura sin represalia"
			if t-recoil_at<.85:warning="Contracanto   ·   %d bloqueados   ·   −%d PV"%[last_guard,last_loss]
			txt(header+Vector2(0,140 if canon else 119),warning,18,Color("ffc29b") if cost>0 else IVORY,550.)

func paint():
	golpe_fx.pintar(self)
	if t-recoil_at<.55:
		var end=c.player_visual.clea.to_global(c.player_visual.clea.follow)-Vector2(0,178)
		for j in 3:
			var last_point=recoil_start
			var age=(t-recoil_at)/.55
			for h in range(1,37):
				var u=h/36.
				var pos=recoil_start.lerp(end,u)+Vector2(0,sin(PI*u)*(30.*(j-1)+62.*sin(6.*u+age*3.+j)))
				fx.draw_line(last_point,pos,Color(.01,.0,.018,.69*(1.-age)),9.*(1.-age)+1.,true)
				fx.draw_line(last_point,pos,Color(GOLD,.85*(1.-age)),1.7,true)
				last_point=pos
	var start=t-rise
	if start>=0. and start<1.8:
		for j in 96:
			var u=clampf((start-.32-.35*float(j%13)/13.)/.96,0.,1.)
			var v=Vector2((j%2*2-1)*(.25+.075*(j%10)),-.35-.28*float(j%5))
			var q=Vector2(axis()+240*sin(j*6.9),ground()-1)+v*220*u+Vector2(0,155*u*u)
			fx.draw_line(q,q-v*8.,Color(GOLD,.72*sin(PI*u)),1.4,true)

	if alive():
		var cmd=c.enemy.active_intention()
		var i=cmd.face
		if not r.rotas[i]:
			for j in 3:
				var ang=t*1.2+j*TAU/3
				fx.draw_arc(at(i),51+phase*6+sin(3*t)*2,ang,ang+1.48,24,GOLD,2.5,true)
			if ahead and not sequence.pending.is_empty():
				var p=at(i)-Vector2(0,65+phase*6+3*sin(t*4))
				fx.draw_colored_polygon([p-Vector2(9,0),p+Vector2(0,12),p+Vector2(9,0),p-Vector2(0,5)],IVORY)
		for j in 7:
			if fissures[j] and not r.rotas[j]:
				fx.draw_polyline([at(j)+Vector2(-7,-25),at(j)+Vector2(4,-7),at(j)+Vector2(-4,3),at(j)+Vector2(7,21)],GOLD,2.)
		if presagio:presagio.pintar(self)
		elif focus>=0 and r.receptora(focus)>=0:
			var dest=r.receptora(focus)
			var v=(at(dest)-at(focus)).normalized()
			fx.draw_dashed_line(at(focus)+v*33,at(dest)-v*30,Color(GOLD,.87),2.,5.)
			fx.draw_arc(at(dest),37.,0,TAU,52,Color(IVORY,.76),1.8,true)
	for s in strokes:
		var u=t-s[2]
		if s.size()==3:
			var p=s[0]-Vector2(0,43.+u*63.)
			var text="−%d"%s[1] if s[1]>0 else ("Grieta" if hard and target>=0 else "Bloqueo")
			fx.draw_string_outline(font,p-Vector2(100,0),text,HORIZONTAL_ALIGNMENT_CENTER,200,32,5,Color(Color.BLACK,1.-u))
			fx.draw_string(font,p-Vector2(100,0),text,HORIZONTAL_ALIGNMENT_CENTER,200,32,Color(IVORY,1.-u))
			continue
		var from=at(s[0])
		for h in 26:
			var v=Vector2.from_angle(h*2.4+t*.28)
			var q=from+v*(24.+(58+h%5*9)*u)+Vector2.DOWN*133*u*u
			var tri=PackedVector2Array([q+v*6,q+v.orthogonal()*3,q-v*(h%7+2)])
			if h%3==0:
				fx.draw_colored_polygon(tri,Color(GOLD,maxf(0.,1.-u*1.65)))
			elif u<.76:
				var chip=[Rect2(1342,536,164,152),Rect2(1545,605,108,165),Rect2(1657,654,100,100)][h%5%3]
				var size=(11+h%9)*(1.-u/.76)
				fx.draw_set_transform(q,h+u*(h%7-3)*3.)
				fx.draw_texture_rect_region(masks.FACES,Rect2(-size,-size,size*2,size*2),chip)
				fx.draw_set_transform(Vector2.ZERO)
		if s[1]<0:continue
		if presagio:
			if not r.rotas[s[1]]:
				presagio.trazo(self,s[0],s[1],presagio.ORO,1.-smoothstep(.48,.72,u),clampf(u/.55,0.,1.))
			continue
		var to=at(s[1])
		var v=(to-from).normalized().orthogonal()
		for h in 42:
			var j=smoothstep(.02,.66,u-h*.004)
			var q=from.lerp(to,j)+v*sin(j*PI)*(54.+13*cos(h*.7+u*10))
			fx.draw_circle(q,13.*sin(PI*j),Color(.02,.008,.017,.65))
			fx.draw_circle(q,(2.+h%3)*sin(PI*j),Color(GOLD,.87))
		if u>.57:fx.draw_arc(to,19+100*(u-.57),0,TAU,48,Color(GOLD,(.96-u)*2.),3.,true)
