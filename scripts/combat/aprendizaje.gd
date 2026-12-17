extends CanvasLayer
## Una lección en el combate real. El progreso sólo vive mientras dura la escena.
enum Step { READ, INSPECT, STRIKE, SHIELD, FAITH, ASH, SECOND, PASS, TRIAL, RESOLVE, DONE }
var step:=Step.READ
var battle
var pad
var panel:=PanelContainer.new()
var heading:=Label.new()
var body:=Label.new()
var action:=Label.new()
var leave:=Button.new()
var replay:=Button.new()
var page:=VBoxContainer.new()
var previous:=""
var waiting:=false
var initial_hp:=0
var lost:=0
var warning:=0.
var finished:=false
var exiting:=false

func setup(c):
	battle=c
	pad=c.get_node("Mando")
	if RunState.practice_device>=0:pad.use_device(RunState.practice_device)
	layer=31
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel.custom_minimum_size.x=614
	panel.add_theme_stylebox_override("panel",RitualDesign.reading_panel(RitualDesign.GOLD,16))
	add_child(panel)
	preload("res://scripts/ui/ritual/firmamento.gd").mount(panel,30.)
	page.mouse_filter=Control.MOUSE_FILTER_IGNORE
	page.add_theme_constant_override("separation",8)
	panel.add_child(page)
	for line in [heading,body,action]:
		page.add_child(line)
		line.mouse_filter=Control.MOUSE_FILTER_IGNORE
		line.custom_minimum_size.x=582
		line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		line.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		line.add_theme_font_size_override("font_size",21)
		line.add_theme_color_override("font_color",Color("fff1dc"))
	heading.add_theme_font_override("font",RitualDesign.heading_font())
	heading.add_theme_font_size_override("font_size",25)
	heading.add_theme_color_override("font_color",Color("ffda91"))
	action.add_theme_color_override("font_color",Color("aee2e3"))
	var row:=HBoxContainer.new()
	row.alignment=BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter=Control.MOUSE_FILTER_IGNORE
	page.add_child(row)
	for button in [replay,leave]:
		row.add_child(button)
		preload("res://scripts/ui/ritual/journal.gd").link(button)
		button.custom_minimum_size=Vector2(212,36)
	replay.text="Repetir práctica"
	replay.hide()
	leave.text="Salir de la práctica"
	leave.focus_mode=Control.FOCUS_NONE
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

func accepts(data:CardData)->bool:
	match step:
		Step.STRIKE:return data.id=="bv_golpe"
		Step.SHIELD:return data.id=="bv_escudo"
		Step.ASH:return data.id=="bv_cenizas" and battle.bv.preparada
		Step.SECOND:return data.id=="bv_golpe"
		Step.TRIAL:return true
	return false

func reject():
	warning=1.45

func played():
	match step:
		Step.STRIKE:step=Step.SHIELD
		Step.SHIELD:step=Step.FAITH
		Step.ASH:step=Step.SECOND
		Step.SECOND:step=Step.PASS
	warning=0.

func pass_turn()->bool:
	if step==Step.PASS:
		step=Step.TRIAL
		waiting=true
		return true
	if step==Step.TRIAL and not waiting:
		initial_hp=battle.player_current_health
		step=Step.RESOLVE
		waiting=true
		return true
	reject()
	return false

func _process(dt):
	if exiting or not is_instance_valid(battle) or not is_instance_valid(battle.targeting_line):return
	if not battle.is_node_ready():return
	var ui=battle.combat_ui
	var reading=ui.ritual_layout.reading
	if step==Step.READ and reading and reading.tip.visible and reading.previous in reading.chips:
		step=Step.INSPECT
	if step==Step.INSPECT and ui.detail_overlay.visible:step=Step.STRIKE
	if step==Step.FAITH and battle.bv.preparada:step=Step.ASH
	elif step==Step.ASH and not battle.bv.preparada and not battle._action_in_progress:step=Step.FAITH
	var ready_now:bool=battle.fsm.current_state==CombatStateMachine.State.PLAYER_TURN and not battle._action_in_progress and not battle._eye_action_pending
	if waiting and ready_now:
		waiting=false
		if step==Step.RESOLVE:
			lost=maxi(0,initial_hp-battle.player_current_health)
			step=Step.DONE
			finished=true
			replay.show()
			leave.text="Volver al menú"
			leave.focus_mode=Control.FOCUS_ALL
			if pad.pad>=0:leave.grab_focus()
	panel.visible=ready_now and battle._help_available() and not ui.log_panel.visible and not (reading and reading.tip.visible) and (battle.active_tooltips.is_empty() or not is_instance_valid(pad.info))
	if not panel.visible:return
	warning=maxf(0.,warning-dt)
	var joy:bool=pad.pad>=0
	var title:=""
	var line:=""
	var how:=""
	var own:String="Elige la carta y confirma sobre Clea con "+pad.names[0]+"." if joy else "Arrastra la carta a Clea o haz doble clic."
	var dmg:int=battle.enemy.get_intent_value(battle.ring.intent(battle.enemy))
	var needed:=maxi(0,dmg-5)
	match step:
		Step.READ:
			title="El primer juramento   ·   1 / 9"
			line="«Antes de alzar el escudo, mira su espada». El Caballero Pálido ya ha elegido su primer golpe."
			how="Pulsa "+pad.names[5]+" para leer la intención." if joy else "Pasa el cursor sobre la espada con el número."
		Step.INSPECT:
			title="Una lección grabada en acero   ·   2 / 9"
			line="Clea reconoce la guardia de su antiguo instructor. Busca Golpe Consagrado y lee cuándo hace más daño."
			how="Vuelve con "+pad.names[1]+". Elige con ← → e inspecciona con "+pad.names[2]+"." if joy else "Haz clic derecho en una carta para ampliarla."
		Step.STRIKE:
			title="El primer golpe   ·   3 / 9"
			line="Golpe Consagrado inflige 8 de daño si abre el turno. Después inflige 6. Tienes 3 de energía."
			how="Elige Golpe Consagrado. Pulsa "+pad.names[0]+" para apuntar y otra vez para atacar." if joy else "Arrastra Golpe Consagrado al Caballero."
		Step.SHIELD:
			title="Tras el oro   ·   4 / 9"
			line="Se acerca una estocada de %d. Escudo de la Fe bloquea 9 mientras tu cordura supere 75."%dmg
			how=own
		Step.FAITH:
			title="La promesa de Clea   ·   5 / 9"
			line="De sus 11 de daño, 5 atraviesan el escudo. Prepara Convicción para ahorrar 1 de energía en tu próxima carta con coste."
			how="Pulsa "+pad.names[3]+" para preparar Convicción." if joy else "Pulsa Convicción bajo la energía o usa F."
		Step.ASH:
			title="Lo que arde   ·   6 / 9"
			line="Cenizas de Ur cuesta ahora 0. Cambia 5 de cordura por 9 de bloqueo. Pronto sabrás para qué."
			how=own
		Step.SECOND:
			title="El desafío del Caballero   ·   7 / 9"
			line="Atacar otra vez subirá la Estocada de 11 a 20. Tus 18 de bloqueo ya cubren los 15 que puedes detener."
			how="Usa el otro Golpe Consagrado y observa su intención."
		Step.PASS:
			title="Las cenizas hablan   ·   8 / 9"
			line="Estocada de %d. Perderás 5 de vida. Ahora tienes %d de cordura y Escudo de la Fe solo dará 6 de bloqueo."%[dmg,battle.sanity_manager.current_sanity]
			how="Termina el turno con "+pad.names[6]+"." if joy else "Pulsa Terminar turno para recibir la estocada."
		Step.TRIAL:
			title="Ahora, sin mi voz   ·   9 / 9"
			line="El bloqueo se disipó. El Tajo inflige %d y 5 son inevitables. Pierde solo esos 5. Elige tú las cartas."%dmg
			how="Bloqueo %d / %d   ·   Termina el turno%s."%[battle.player_block,needed,(" con "+pad.names[6]) if joy else ""]
		Step.DONE:
			title="Juramento cumplido" if lost==5 else "Una cicatriz que recordar"
			line="Detuviste 9 de los 14 de daño. «Ya sabes qué cuesta protegerte». Clea baja el escudo. Tras el yelmo solo queda silencio." if lost==5 else "Perdiste %d de vida. Podías bloquear 9 del Tajo de 14 con Cenizas de Ur o con dos escudos de 6."%lost
			how="Práctica terminada. Tus expediciones permanecen intactas."
	if warning>0.:how="Sigue el juramento. "+how
	var key:=title+line+how
	if key!=previous:
		heading.text=title
		body.text=line
		action.text=how
		previous=key
		panel.reset_size()
		panel.reset_size.call_deferred()
	var view:=get_viewport().get_visible_rect().size
	panel.position=Vector2(roundf((view.x-panel.size.x)*.5),roundf(view.y*.32 if finished else 138.))
