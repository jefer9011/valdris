extends Node2D
signal selected(index:int)
const NAMES = ["Protección","Hostilidad","Dependencia"]
const OPTIONS = ["Cubrir la campana","Arrancar una hebra","Pedirle que guíe tu mano"]
const EFFECTS = ["+6 de bloqueo inicial","+1 de fuerza y −6 de cordura","+1 carta inicial y −1 energía en turno 2"]
const PAGES = [
 ['El cordón de lino','Mi madre me alzaba para alcanzar la cuerda. Un toque por cada barca que volvía del otro lado del río. Yo contaba las luces. Ella, a los que faltaban.'],
 ['La última barca','Aquella noche até el cordón a mi muñeca. Cerraron el portón y seguí tocando hasta que las manos del otro lado dejaron de golpear.'],
 ['La paga','El recaudador puso un diente de oro en mi palma. «Por cada casa que calles, otro». En la cocina esperaba mi hermano con el cuenco vacío. Acepté el primero.'],
 ['El registro','Con la punta de una aguja bordé los nombres en el revés del velo. Cuando me quitaron la lengua pensé que bastaría con dar la vuelta a la tela.'],
 ['La campana pequeña','Ahora recuerdo por qué la llevo al cuello. Cuando el agua me cubrió la boca, mi hermano la ató allí. «Si vuelves a oírnos, contesta».']

]
var battle
var foe_name:String
var state:Dictionary
var history:Array
var active := -1
var age := 0.0
var action := "idle"
var opacity := 0.0
var line:Label
var figure:Sprite2D
var sheets := {}
var levels := [0,0,0]
var trial := false
var bell:AudioStreamPlayer

func setup(c, restored:bool):
	battle=c
	foe_name=c.enemy.enemy_data.enemy_name
	if RunState.run_metrics.is_empty(): RunState.record_metric("escucha_inicio")
	var metrics:Dictionary=RunState.run_metrics
	trial=metrics.has("trial13")
	history=[] if trial else ProgressionManager.listener_memory.get("history",[]).duplicate(true)
	for entry in history:
		if entry.mark>=0: levels[entry.mark]=mini(3,levels[entry.mark]+1)
	if not metrics.has("listener"):
		if not metrics.has("listener_roll"): metrics.listener_roll=RandomNumberGenerator.new().randi_range(1,6)
		if not metrics.has("listener_uid"): metrics.listener_uid=Crypto.new().generate_random_bytes(12).hex_encode()
		metrics.listener={"rare":trial or metrics.listener_roll==1,"seen":false,"hint":false,"choices":[],"last_step":0,"pending":metrics.get("trial13",-1),"played":[0,0,0],"page":false,"uid":metrics.listener_uid}
	state=metrics.listener
	if not state.has("bond"): state.bond=state.pending if trial else tie(-1)
	if not restored:
		state.active=state.pending
		state.pending=-1
	active=state.get("active",-1)
	visible=state.rare
	set_process(visible)
	if not visible: return
	c.player_visual.impact_received.connect(hit)
	position=Vector2(561,405)
	figure=Sprite2D.new()
	bell=AudioStreamPlayer.new()
	add_child(figure)
	figure.region_enabled=true
	add_child(bell)
	bell.bus = AudioManager.mix162.BELL
	line=RitualDesign.label("",18,Color("#f7dba9"),true)
	line.position=Vector2(-124,118)
	line.size=Vector2(290,86)
	line.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	line.mouse_filter=Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("outline_size",5)
	add_child(line)
	for key in ["idle","guard","hit","strike","bell"]:
		for i in (2 if key=="idle" else 1):
			sheets[key+str(i)]=load("res://art/escucha/b%d%s_%d.png"%[state.bond+1,key,i])

func enter()->int:
	var draw:=gift()
	if active<0: return draw
	if active==0: battle.player_block+=6
	if active==1:
		battle.player_strength+=1
		battle.sanity_manager.change_sanity(-6)
	battle.log_event(NAMES[active]+" · "+EFFECTS[active])
	if state.seen: ring()
	return draw+int(active==2)

func card(data):
	var key:String=data.id
	var category:int=0 if key in ["bv_escudo","bv_bronce","bv_vigilia","bv_cilicio","bv_diezmo"] else (1 if key in ["bv_cenizas","bv_ofrenda","bv_rito","bv_pira"] else (2 if data.is_sacred() or key in ["bv_plegaria","bv_cera","bv_absolucion","bv_voto","bv_juicio","bv_hilo","bv_voz"] else -1))
	if category>=0: state.played[category]+=1
	if visible and opacity>.35 and action!="bell":
		cue("strike" if data.card_type==CardData.CardType.ATTACK else "guard")

func hit(lost:int,absorbed:int):
	if lost==0 and absorbed>0: hint()
	if opacity>.35 and action!="bell": cue("hit" if lost else "guard")

func hint():
	if not visible or state.hint or state.seen or battle.sanity_manager.current_sanity<25: return
	state.hint=true
	ring()
	line.text="«Otra vez esa campana…»"

func cue(key:String):
	action=key
	age=0

func ring():
	cue("bell")
	bell.stream=load("res://audio/escucha/bell%d%d.wav"%[state.bond+1,int(state.get("air",false))])
	state.air=not state.get("air",false)
	AudioManager.mix162.ring_bell()
	bell.play()

func _process(delta):
	age+=delta
	var mind:int=battle.sanity_manager.current_sanity
	var revealed:bool=mind<25 and battle.player_current_health>0
	if revealed and not state.seen:
		state.seen=true
		ring()
		var msg:String="«Eras tú.»" if state.hint else "«¿Desde cuándo…?»"
		if history.size():
			var last:Dictionary=history.back()
			msg="La última vez abriste el portón. ¿Por qué has vuelto?" if last.win else "Te vi caer ante %s."%last.foe
		battle.log_event("La Escucha · "+msg)
		line.text=msg
	var target:=.92 if revealed else (.21 if mind<50 else 0.0)
	if action=="bell" and age<.65: target=maxf(target,.34)
	opacity=move_toward(opacity,target,delta*1.6)
	figure.modulate.a=opacity
	if active>=0 and (line.text.is_empty() or age>1.1):
		line.text=NAMES[active]+"\n"+EFFECTS[active]
		line.modulate.a=1
	elif active<0:
		line.modulate.a=clampf(3-age,0,1)
	if action!="idle" and age>=1.15: cue("idle")
	if opacity<=0:
		if figure.visible:
			figure.hide()
			queue_redraw()
		return
	figure.show()
	var frame:=int(age*40/4.245)%40 if action=="idle" else mini(13,int(age*14/1.15))
	figure.texture=sheets[action+str(frame/20)]
	var ratio:=figure.texture.get_width()/992.0
	figure.scale=Vector2.ONE/ratio
	var tile:=Vector2(248,336)*ratio
	figure.region_rect=Rect2(Vector2(frame%4,frame%20/4)*tile,tile)
	queue_redraw()

func _draw():
	if not visible or opacity<=0: return
	for i in 3:
		var ink:Color=[Color("#e7c683"),Color("#c95244"),Color("#baa6ee")][i]
		ink.a=opacity*.7
		for j in levels[i]:
			draw_arc(Vector2(45,-95),32+j*5,i*TAU/3+.1,(i+1)*TAU/3-.1,24,ink,1.4,true)

func steps()->int:
	var n:=0
	for event in RunState.run_metrics.events:
		if event.kind=="node_entered": n+=1
	return n

func prayers()->int:
	var n:=0
	for event in RunState.run_metrics.events:
		if event.kind=="rest_action" and event.action=="sanity": n+=1
	return n

func tie(proposal:int)->int:
	var votes:=[prayers(),int(RunState.pacto_grano),2 if state.get("answer","")=="sí" else 0]
	if not trial:
		var shore=preload("res://scripts/map/orilla.gd")
		var sign:int=shore.SIGNS.find(shore.prior().get("id",""))
		if sign>=0:votes[sign]+=1
	for event in RunState.run_metrics.events:
		if event.kind=="green_choice":
			if event.choice in ["close","wax","return","well"]: votes[0]+=1
			if event.choice in ["sell","breach","oath"]: votes[1]+=1
	for e in history.slice(-3):
		if e.bond>=0: votes[e.bond]+=1
	var last:=-1
	for i in state.choices:
		last=i
		votes[i]+=3
	if proposal>=0:
		last=proposal
		votes[last]+=3
	if votes.max()==0: return -1
	return last if last>=0 and votes[last]==votes.max() else votes.find(votes.max())

func archive(win:bool):
	if trial or state.get("filed",false): return
	for e in history:
		if e.uid==state.uid: return
	var mark:=mark_for_run()
	var h:=history.slice(-11)
	h.append({"answer":state.get("answer",""),"uid":state.uid,"mark":mark,"bond":state.bond,"win":win,"foe":foe_name,"step":steps(),"round":battle.turn_count,"mind":battle.sanity_manager.current_sanity,"choices":state.choices.duplicate()})
	ProgressionManager.listener_memory.history=h
	state.filed=true
	if ProgressionManager.save_progression()!=OK:
		state.filed=false
		push_warning("No se pudo guardar la memoria de La Escucha.")

func mark_for_run()->int:
	var scores:Array=state.played.map(func(n):return mini(4,n))
	scores[1]+=5*int(RunState.pacto_grano)
	scores[2]+=3*prayers()
	return scores.find(scores.max()) if scores.max()>0 else -1

func gift()->int:
	if state.get("mercy",false):
		state.mercy=false
		battle.player_block+=4
		battle.log_event("Amparo · +4 de bloqueo")
	if state.get("left",0)<=0: return 0
	state.left-=1
	if state.face==0: battle.player_block+=8
	if state.face==1: battle.player_strength+=2
	battle.log_event(["Custodia · +8 de bloqueo","Acreedora · +2 de fuerza","Confidente · +1 carta"][state.face])
	return int(state.face==2)

func testimony(n:int):
	if n<6 or battle.sanity_manager.current_sanity>=25: return
	var k:=mark_for_run()
	if k<0: k=2
	var face:String=["La Custodia","La Acreedora","La Confidente"][k]
	if state.has("answer"):
		if state.get("returned",false) or n < maxi(11,state.at+2) or state.left>0: return
		state.returned=true
		state.mercy=state.answer=="no"
		await ask(face,"Me negaste tu mano. Recibes 4 de bloqueo en el próximo combate." if state.mercy else "Aceptaste mi trato. La campana no exige un segundo pago.",["Seguir"])
		return
	var cost:String=["Entrega 6 de cordura por 8 de bloqueo inicial.","Entrega 5 de vida por 2 de fuerza.","Entrega 12 de oro por una carta inicial adicional."][k]
	var lack:bool=[battle.sanity_manager.current_sanity<6,battle.player_current_health<=5,state.gold<12][k]
	var offer:=["Rechazar el trato"]
	if not lack: offer.push_front("Sellar el trato")
	if k==2: cost+=" Oro disponible · "+str(state.gold)+"."
	var phrase:String=["Te cubriste.","Recurriste a cenizas u ofrendas.","Buscaste amparo en la fe."][k]
	var result:int=await ask(face,phrase+" "+cost+" El efecto dura dos combates."+(" No puedes pagar el precio." if lack else ""),offer)
	state.at=n
	state.face=k
	state.answer="sí" if result==0 and not lack else "no"
	state.left=2 if state.answer=="sí" else 0
	if state.left:
		if k==0: battle.sanity_manager.change_sanity(-6)
		if k==1:
			battle.player_current_health-=5
			battle.player_visual.update_health(battle.player_current_health)
		if k==2:
			state.gold-=12
			if RunState.current_map and RunState.current_map.encounter_distribution_version==162: RunState.run_metrics.gold=state.gold

func after():
	if trial or not state.rare: return
	if RunState.current_map and RunState.current_map.encounter_distribution_version==162: state.gold=RunState.run_metrics.gold
	else: state.gold=state.get("gold",0)+(48 if RunState.current_map and RunState.last_visited_node_idx>=0 and RunState.current_map.nodes[RunState.last_visited_node_idx].type==MapNodeData.NodeType.ELITE else 24)
	if not state.seen: return
	var found:Array=ProgressionManager.listener_memory.get("pages",[]).duplicate()
	if not state.page:
		var page:=0 if found.is_empty() else (4 if found.size()==4 else -1)
		var best:=0
		for i in 3:
			if levels[i]>best and not found.has(i+1) and found.has(0):
				best=levels[i]
				page=i+1
		if page>=0:
			await ask(PAGES[page][0],PAGES[page][1],["Guardar el recuerdo"])
			found.append(page)
			ProgressionManager.listener_memory.pages=found
			state.page=true
			if ProgressionManager.save_progression()!=OK: push_warning("Recuerdo pendiente de guardado.")
	var n:=steps()
	await testimony(n)
	if battle.sanity_manager.current_sanity>=25 or state.choices.size()>=2 or n < (3 if state.choices.is_empty() else 10) or n < state.last_step+3: return
	var buttons:=[]
	for i in 3:
		var k:=tie(i)
		buttons.append(OPTIONS[i]+"    ·    "+NAMES[k]+"    "+EFFECTS[k])
	buttons.append("Soltar el hilo    ·    Sin efecto")
	var pick:int=await ask("Un hilo entre las dos","La campana se ha enganchado en la manga de Clea. Por primera vez, la mano bajo el velo tiembla.\nEl vínculo afectará al próximo combate.",buttons)
	state.last_step=n
	if pick<3:
		state.bond=tie(pick)
		state.pending=state.bond
		state.choices.append(pick)
		ring()

func ask(title:String,body:String,buttons:Array)->int:
	var modal:=CanvasLayer.new()
	modal.layer=80
	add_child(modal)
	var shade:=ColorRect.new()
	shade.color=Color(0.02,0.01,0.03,.89)
	modal.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box:=VBoxContainer.new()
	box.theme=RitualDesign.get_theme()
	box.add_theme_constant_override("separation",20)
	shade.add_child(box)
	box.custom_minimum_size.x=890
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.grow_vertical=Control.GROW_DIRECTION_BOTH
	box.grow_horizontal=Control.GROW_DIRECTION_BOTH
	box.add_child(RitualDesign.label(title,36,Color("#f3cb87"),true))
	var text:=RitualDesign.label(body,23)
	text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	box.add_child(text)
	for i in buttons.size():
		var button:=Button.new()
		button.text=buttons[i]
		button.custom_minimum_size.y=54
		button.pressed.connect(selected.emit.bind(i))
		box.add_child(button)
		if i==0: button.grab_focus()
	var answer:int=await selected
	modal.queue_free()
	return answer

