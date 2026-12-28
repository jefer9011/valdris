extends CanvasLayer
const Escuela=preload("res://scripts/cards/escuela.gd")
const Precision=preload("res://scripts/combat/precision.gd")
var senales=preload("res://scripts/combat/senales258.gd").new()
var welcome:=true
var start:=Button.new()
var guide=preload("res://scripts/combat/guia35.gd").new()
var etapa:=0
var victoria:=false
var turno_pendiente:=0
var objetivo_id:=""
var libre:=false
var invitadas:=false
var tono:=RitualDesign.GOLD
func begin():
	if not welcome:return
	welcome=false
	opciones.hide()
	RunState.run_metrics.initial_vows=[escuela]
	if escuela==3:battle.sanity_manager.change_sanity(64-battle.sanity_manager.current_sanity)
	start.hide()
	leave.hide()
	if pad.pad>=0:pad._clear()
	previous=""
	orientar()

var battle
var pad
var panel:=PanelContainer.new()
var heading:=Label.new()
var body:=RichTextLabel.new()
var action:=RichTextLabel.new()
var leave:=Button.new()
var replay:=Button.new()
var page:=VBoxContainer.new()
var previous:=""
var waiting:=false
var finished:=false
var exiting:=false

func setup(c):
	battle=c
	pad=c.get_node("Mando")
	if RunState.practice_device>=0:pad.use_device(RunState.practice_device)
	layer=31
	add_child(senales)
	add_child(guide)
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel.custom_minimum_size.x=690
	panel.add_theme_stylebox_override("panel",RitualDesign.reading_panel(RitualDesign.GOLD,16))
	add_child(panel)
	preload("res://scripts/ui/ritual/firmamento.gd").mount(panel,30.)
	page.mouse_filter=Control.MOUSE_FILTER_IGNORE
	page.add_theme_constant_override("separation",7)
	panel.add_child(page)
	for line in [heading,body,action]:
		page.add_child(line)
		line.mouse_filter=Control.MOUSE_FILTER_IGNORE
		line.custom_minimum_size.x=658
		line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		if line is RichTextLabel:
			line.bbcode_enabled=true
			line.fit_content=true
			line.scroll_active=false
			line.add_theme_font_size_override("normal_font_size",23)
			line.add_theme_color_override("default_color",Color("fff1dc"))
		else:line.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		line.add_theme_font_size_override("font_size",23)
		line.add_theme_color_override("font_color",Color("fff1dc"))
	heading.add_theme_font_override("font",RitualDesign.heading_font())
	heading.add_theme_font_size_override("font_size",24)
	heading.add_theme_color_override("font_color",Color("ffda91"))
	action.add_theme_color_override("default_color",Color("aee2e3"))
	page.add_child(opciones)
	opciones.alignment=BoxContainer.ALIGNMENT_CENTER
	opciones.add_theme_constant_override("separation",8)
	for k in 4:
		var boton:=Button.new()
		opciones.add_child(boton)
		preload("res://scripts/ui/ritual/journal.gd").link(boton)
		boton.custom_minimum_size=Vector2(155,48)
		boton.focus_mode=Control.FOCUS_ALL
		boton.focus_entered.connect(elegir.bind(k))
		vestir(boton,Escuela.INK[k])
		boton.pressed.connect(elegir.bind(k))
	elegir(0)
	var row:=HBoxContainer.new()
	row.alignment=BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter=Control.MOUSE_FILTER_IGNORE
	page.add_child(row)
	start.text="Entrar en la capilla"
	start.pressed.connect(begin)
	for button in [start,replay,leave]:
		row.add_child(button)
		preload("res://scripts/ui/ritual/journal.gd").link(button)
		button.custom_minimum_size=Vector2(235,48)
		vestir(button,RitualDesign.GOLD)
	replay.text="Repetir práctica"
	replay.hide()
	leave.text="Salir de la práctica"
	leave.focus_mode=Control.FOCUS_ALL
	leave.pressed.connect(exit_lesson)
	replay.pressed.connect(restart)
	panel.hide()
	battle.debug_menu.hide()

func exit_lesson():
	if exiting:return
	exiting=true
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")

func restart():
	if exiting:return
	exiting=true
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
	RunState.practice_device=pad.pad
	RunState.retry_practice=true

# La mano puede recibir foco antes del primer dibujo del panel.
func mostrando_guia()->bool:
	return welcome or finished or waiting or etapa<8

func can_play()->bool:
	return not (welcome or waiting or finished or exiting)

func accepts(data:CardData)->bool:
	return can_play() and (libre or data.id==objetivo_id)

func puede_pasar()->bool:
	return can_play() and (libre or etapa in [2,3])

func reject():
	if welcome:opciones.get_child(escuela).grab_focus()

func reparto(turno:int)->int:
	if turno!=2 or invitadas:return 0
	invitadas=true
	for i in 2:
		var carta:=Votos.card(14+2*escuela+i)
		RunState.current_deck.append(carta)
		battle.deck_manager.draw_pile.append(carta)
	return 2

# Proyección sin jugar la carta ni consumir Convicción. Resolver cada corte por separado.
func prever(d:CardData=null)->Dictionary:
	var enemigo=battle.enemy
	var mente:int=battle.sanity_manager.current_sanity
	var guardia:int=battle.player_block
	var intento:Dictionary=battle.ring.intent(enemigo).duplicate()
	var energia:int=battle.energy
	var luz:int=battle.bv.luz
	var dano:=0
	var pago:=0
	var victima:=""
	var antes:int=enemigo.get_intent_value(intento)
	if d:
		var coste:int=battle.get_card_cost(d)
		if coste>energia:return {"falta":coste-energia}
		energia-=coste
		var contexto:Dictionary=battle.get_card_damage_context(d)
		guardia+=DamageRules.card_block(d,contexto)
		mente-=d.sanity_loss
		if d.card_type==CardData.CardType.ATTACK:
			dano=DamageRules.card_damage(d,contexto,enemigo.vulnerable_turns>0)
			if battle.bv.ataques==1:
				if battle.turn_count==1:intento.value+=9
				if battle.cards_played_this_turn==1:guardia+=6 if mente>=50 else 1
		match d.id:
			"bv_cilicio":
				pago=clampi(battle.player_current_health-1,0,2)
				guardia+=pago*4
			"bv_hilo":
				guardia+=7 if mente<25 else 5
				mente+=8 if mente<25 else -16
			"bv_rito":
				var mano=battle.combat_ui.hand_container.get_children()
				mano.reverse()
				for v in mano:
					if v is CardVisual and not v.is_leaving and not v.is_queued_for_deletion() and v.card_data.id!=d.id:
						victima=v.card_data.card_name
						mente-=6
						break
		if d.id=="bv_voto":
			luz=mini(3,luz+1)
			mente=mini(100,mente+2*luz)
		if d.id=="bv_juicio":
			if luz>=2 and mente>=75:guardia+=3
			luz=0
	var total:int=enemigo.get_intent_value(intento)
	var golpes:=Precision.split(battle,enemigo,intento)
	var vida:int=battle.player_current_health-pago
	var resto:=guardia
	var perfecto:=false
	for i in golpes:
		var parte:=Precision.portion(total,golpes,i,intento)
		var r:=DamageRules.incoming(parte,resto,vida,false,Precision.pierce(intento,total,golpes,i))
		vida=r.health
		resto=r.block
		if r.blocked==parte and resto==0:perfecto=true
	return {"antes":antes,"total":total,"guardia":guardia,"resto":resto,"vida":vida,"pago":pago,"victima":victima,"perdida":battle.player_current_health-pago-vida,"mente":mente,"energia":energia,"dano":dano,"luz":luz,"perfecto":perfecto}

func played(data:CardData):
	if not libre and data.id==objetivo_id:
		etapa+=1
		orientar()
	elif libre:
		panel.hide()
		etapa=8

func pass_turn()->bool:
	if not puede_pasar():return false
	turno_pendiente=battle.turn_count
	waiting=true
	return true

func resolver():
	waiting=false
	etapa=(7 if battle.turn_count==3 else 8) if libre else 4
	orientar()

func orientar():
	libre=etapa>=6
	match etapa:
		0:objetivo_id="bv_golpe"
		1:objetivo_id="bv_escudo"
		2:objetivo_id="bv_cenizas"
		4,5:objetivo_id=Votos.card(14+escuela*2+etapa-4).id
		_:objetivo_id=""
	battle._update_hand_playability()
	battle.combat_ui.set_turn_button_enabled(puede_pasar())

func cerrar(gano:bool):
	waiting=false
	finished=true
	victoria=gano
	var lectura=battle.combat_ui.ritual_layout.reading
	lectura.set_process(false)
	lectura.set_process_input(false)
	lectura.hide()
	TooltipManager.dismiss()
	replay.show()
	leave.show()
	leave.text="Volver al menú"
	leave.focus_mode=Control.FOCUS_ALL
	if pad.pad>=0:leave.grab_focus()

func presentar(titulo:String,linea:String,pie:String):
	var key:=titulo+linea+pie
	if previous!=key:
		previous=key
		heading.text=titulo
		heading.add_theme_color_override("font_color",tono)
		body.text=iluminar(linea)
		action.text=iluminar(pie)
		panel.reset_size()
		panel.reset_size.call_deferred()
	var view:=get_viewport().get_visible_rect().size
	panel.position=Vector2(roundf((view.x-panel.size.x)*.5),roundf((view.y-panel.size.y)*.48 if welcome or finished else 238.))

func _process(_dt):
	if exiting or not is_instance_valid(battle) or not battle.is_node_ready() or not is_instance_valid(battle.targeting_line):return
	var ui=battle.combat_ui
	var listo:bool=battle.fsm.current_state==CombatStateMachine.State.PLAYER_TURN and not battle._action_in_progress and not battle._eye_action_pending
	if waiting and listo and battle.turn_count>turno_pendiente:resolver()
	if listo and not waiting and not puede_pasar():ui.set_turn_button_enabled(false)
	var abierto:bool=battle._help_available() or battle.targeting_line.is_active
	panel.visible=(finished or (listo and not waiting and mostrando_guia())) and abierto and not ui.log_panel.visible and not ui.detail_overlay.visible and not is_instance_valid(battle._pause_menu)
	guide.visible=panel.visible and (welcome or finished)
	guide.welcome=true
	senales.actualizar(self,_dt)
	if not panel.visible:return
	tono=Escuela.INK[escuela]
	var joy:bool=pad.pad>=0
	heading.visible=welcome or finished
	if welcome:
		if joy and not en_menu(get_viewport().gui_get_focus_owner()):opciones.get_child(escuela).grab_focus()
		presentar("El primer juramento   ·   "+Escuela.NAMES[escuela],"«Muéstrame cómo empuñas tu juramento, Clea.»",PROMESAS[escuela]+("\n← →  Elegir    ↑ ↓  Fila    ·    %s  Confirmar    ·    %s  Salir"%[pad.names[0],pad.names[1]] if joy else ""))
		return
	if finished:
		presentar("El Caballero inclina la espada" if victoria else "Clea cae en la capilla",PROMESAS[escuela],"Práctica de "+Escuela.NAMES[escuela]+"   ·   %d turnos"%battle.turn_count)
		return
	var d:CardData
	for v in ui.hand_container.get_children():
		if v is CardVisual and not v.is_leaving and v.card_data and v.card_data.id==objetivo_id:
			d=v.card_data
			break
	var pasar:String="Termina el turno"+(" con "+pad.names[6] if joy else "")
	var verbo:="Juega " if joy else "Arrastra "
	match etapa:
		0,1,4,5:
			if not d:return
			var q:=prever(d)
			var destino:=" al Caballero." if d.damage>0 else " sobre Clea."
			var efecto:="Golpe abre el turno · %d de daño."%q.dano
			if etapa==1:efecto="Estocada · %d de daño. El escudo absorbe %d."%[q.antes,q.guardia]
			if etapa==4:efecto=["Enciende Luz para potenciar Juicio del sol.","Entrega 2 de vida para acumular Heridas.","Vas a agotar "+q.victima+" para alimentar la Pira.","Baja a %d de Cordura para potenciar la Voz."%q.mente][escuela]
			if etapa==5:efecto=["Consumes Luz","Consumes Heridas","La Pira cuenta la carta agotada","Tienes menos de 50 de Cordura"][escuela]+" · %d de daño."%q.dano
			presentar("",verbo+d.card_name+destino,efecto)
		2:
			var perdida:int=prever().perdida
			presentar("",pasar+" · pierdes %d de vida."%perdida,"O juega Cenizas de Ur · pierdes 5 de Cordura.")
		3:presentar("",pasar+".","Tu Bloqueo cubre la Estocada.")
		6:
			var riesgo:int=prever().perdida
			presentar("","Juramento cumplido. Te queda %d de Energía."%battle.energy,"Si pasas, pierdes %d de vida. ¿Te cubres o atacas?"%riesgo)
		7:
			var intento:Dictionary=battle.ring.intent(battle.enemy)
			presentar("","El Caballero prepara "+str(intento.name)+" · %d de daño."%battle.enemy.get_intent_value(intento),"Ya conoces tu juramento. Derrota al Caballero.")

const Votos=preload("res://scripts/combat/votos.gd")
const PROMESAS=[
	"La Luz de Voto del alba fortalece Juicio del sol.",
	"Las Heridas de Cilicio alimentan Diezmo de sangre.",
	"Cada carta agotada aviva la Pira de los fieles.",
	"Con menos de 50 de Cordura, la Voz del umbral gana fuerza."
]
var opciones:=HBoxContainer.new()
var escuela:=0
var reserva:=false
func elegir(k:int):
	if not welcome:return
	escuela=k
	for i in 4:
		var b=opciones.get_child(i)
		var fondo:=RitualDesign.box(Color(Escuela.INK[i],.17 if i==k else .015),Color(Escuela.INK[i],.86 if i==k else .15),1,3)
		b.add_theme_stylebox_override("normal",fondo)
		b.text=("◆ " if i==k else "")+Escuela.NAMES[i]
		b.add_theme_color_override("font_color",Escuela.INK[i] if i==k else Color("c2b6a6"))

func reservar():
	if reserva or escuela not in [1,2]:return
	reserva=true
	var dm=battle.deck_manager
	for key in (["escudo"] if escuela==1 else ["golpe","escudo"]):
		var carta=load("res://resources/letania/"+key+".tres")
		RunState.current_deck.append(carta)
		dm.draw_pile.append(carta)
	dm.pile_counts_changed.emit(dm.draw_pile.size(),dm.discard_pile.size())

const TINTAS={
	"ffa18a":["Golpe Consagrado","Cenizas de Ur","daño","ataque","vida","Herida","Heridas","Cilicio","Diezmo","Martirio"],
	"92d9fa":["Bloqueo perfecto","Bloqueo","escudo","defensa","guardia"],
	"f7d17c":["Luz","Convicción","Energía","Fe","Voto del alba","Juicio del sol","Estocada","Tajo"],
	"d5b2ff":["Cordura","Hilo de Carcosa","Voz del umbral"],
	"c7db93":["Herejía","Agotadas","agotar","agotas","agotada","Pira","Rito"]
}
var palabras:=RegEx.new()
var tinta_por_palabra:={}
func iluminar(frase:String)->String:
	if tinta_por_palabra.is_empty():
		for color in TINTAS:
			for palabra in TINTAS[color]:tinta_por_palabra[palabra.to_lower()]=color
		palabras.compile("(*UCP)(?i)\\b("+"|".join(tinta_por_palabra.keys())+")\\b")
	var texto:=""
	var indice:=0
	for m in palabras.search_all(frase):
		texto+=frase.substr(indice,m.get_start()-indice)+"[color=#"+tinta_por_palabra[m.get_string().to_lower()]+"]"+m.get_string()+"[/color]"
		indice=m.get_end()
	return "[center]"+texto+frase.substr(indice)+"[/center]"

func vestir(b:Button,tinta:Color):
	var marco:=RitualDesign.box(Color(tinta,.32),Color("ffe4a4"),3,3)
	marco.shadow_color=Color(tinta,.52)
	marco.shadow_size=9
	b.add_theme_stylebox_override("focus",marco)
	b.add_theme_color_override("font_focus_color",Color("fff8dc"))

func en_menu(f)->bool:
	return is_instance_valid(f) and (f==start or f==leave or f.get_parent()==opciones)

func navegar(key:int,f):
	if not en_menu(f):f=opciones.get_child(escuela)
	var abajo:bool=f==start or f==leave
	match key:
		JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT:
			if abajo:f=leave if f==start else start
			else:f=opciones.get_child(posmod(escuela+(1 if key==JOY_BUTTON_DPAD_RIGHT else -1),4))
		JOY_BUTTON_DPAD_DOWN: f=start if not abajo else f
		JOY_BUTTON_DPAD_UP: f=opciones.get_child(escuela)
		JOY_BUTTON_A:
			if f==leave:exit_lesson()
			else:begin()
			return
	f.grab_focus()
