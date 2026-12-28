extends Node
var c
var checks := 0
var failed := 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error("CHECK FAILED: "+label)
	else: print("OK ",label)

func frames(n: int) -> void:
	for i in n: await get_tree().process_frame

func card(key: String) -> CardVisual:
	return c._add_card_to_hand(load("res://resources/letania/"+key+".tres"),0,true)

func ready_turn() -> void:
	for i in 1200:
		if c.fsm.current_state == CombatStateMachine.State.PLAYER_TURN: break
		await frames(1)
	await frames(15)
	check(c.is_player_turn,"turno del jugador")

func launch() -> void:
	c = load("res://scenes/combat/combat_prototype.tscn").instantiate()
	add_child(c)
	await ready_turn()

func _ready() -> void:
	if not OS.get_user_data_dir().contains("ValdrisValidation"):
		get_tree().quit(2)
		return
	run.call_deferred()

const V = preload("res://scripts/combat/votos.gd")
const P = preload("res://scripts/combat/precision.gd")

func press(code:int):
	var e:=InputEventJoypadButton.new()
	e.button_index=code
	e.pressed=true
	Input.parse_input_event(e)
	await frames(2)
	var up:=InputEventJoypadButton.new()
	up.button_index=code
	Input.parse_input_event(up)
	await frames(2)

const SelectorBloqueo = preload("res://scripts/combat/elegir_bloqueo.gd")

func abrir_selector(carta: CardVisual, nombre: String) -> SelectorBloqueo:
	c.play_card(carta,c.player_visual)
	for i in 60:
		await frames(1)
		for dialogo in c.get_children():
			if dialogo is SelectorBloqueo and not dialogo.closed and not dialogo.options.is_empty():
				check(dialogo.index == -1, nombre+" abre sin selección")
				return dialogo
	check(false, nombre+" abre el selector de bloqueo")
	return null

func elegir_segunda(carta: CardVisual, nombre: String) -> void:
	var dialogo := await abrir_selector(carta,nombre)
	if dialogo == null: return
	# La primera dirección da foco. La segunda avanza al valor deseado.
	for i in [0,1]:
		await press(JOY_BUTTON_DPAD_RIGHT)
		if not is_instance_valid(dialogo) or dialogo.closed:
			check(false, nombre+" no debe confirmar al navegar")
			return
		check(dialogo.index == i and dialogo.options[i].has_focus(), nombre+" enfoca la opción "+str(i+1))
	await press(JOY_BUTTON_A)

func run():
	Engine.time_scale=8
	RunState.current_slot=831
	ProgressionManager.load_progression(831)
	RunState.reset_run_state()
	RunState.iniciar_letania()
	V.start(0)
	var seen:={}
	for seed_id in 180:
		for item in V.offer(RunState.current_deck,4,seed_id):
			seen[item.id]=true
	for id in P.CARDS:check(seen.has(id),"oferta "+id)
	RunState.current_enemy_path="res://resources/umbral/palido.tres"
	await launch()
	var p=c.precision
	var move={"type":"ATTACK","name":"Tajo","value":9}
	check(P.split(c,c.enemy,move)==2 and P.portion(9,2,0)==5 and P.portion(9,2,1)==4,"reparto impar")
	var m=card("medida")
	var dialogo := await abrir_selector(m,"Medida al cancelar")
	await press(JOY_BUTTON_A)
	check(is_instance_valid(dialogo) and not dialogo.closed and dialogo.index == 0 and dialogo.options[0].has_focus(),"A sin selección solo enfoca la primera opción")
	await press(JOY_BUTTON_B)
	check(not c._action_in_progress and c.energy==3 and c.player_block==0,"cancelar con mando")
	await elegir_segunda(m,"Medida")
	await frames(45)
	check(c.player_block==5 and c.energy==2,"mando elige 5")
	c.player_block=0
	await c.play_card(card("segunda"),c.player_visual)
	await c.play_card(card("retorno"),c.enemy)
	check(c.player_block==5 and p.second==c.turn_count and p.response==c.turn_count,"armar Segunda y Filo")
	c.energy=3
	var old=c.enemy.current_health
	var hp=c.player_current_health
	await c._execute_enemy_action(c.enemy,move)
	check(c.player_visual.clea.eclipse_age<c.player_visual.clea.Eclipse.TIME and c.player_visual.clea.action=="break","Eclipse persiste sin ocultar el segundo golpe")
	check(AudioManager.guard_next==[1,0,0,0],"un sonido perfecto para los dos impactos de Tajo")
	check(c.player_visual.clea.eclipse_school==0,"animación de Fe")
	check(c.bv.luz==1 and p.marked and c.enemy.current_health==old-5,"Fe y respuesta")
	check(c.player_current_health==hp-1,"segunda intención entre impactos")
	p.hit(c,c.enemy,1,1,0,1)
	check(c.bv.luz==1 and old==c.enemy.current_health+5,"una vez por turno")
	var state=p.save()
	p.marked=false
	p.restore(state)
	check(p.save()==state,"restauración")
	c.turn_count+=1
	var q=card("quiebre")
	c.enemy.set_block(6)
	old=c.enemy.current_health
	check(c.get_card_damage_context(V.card(22)).strength==6 and p.marked,"Réplica preparada")
	await c.play_card(q,c.enemy)
	check(not p.marked and c.enemy.block==0 and c.enemy.current_health==old-9 and c.enemy.vulnerable_turns==1,"Quiebre antes del daño")
	for k in [1,2,3]:
		c.turn_count+=1
		RunState.run_metrics.initial_vows=[k]
		c.player_block=1
		p.hit(c,c.enemy,3,3,0,1)
		check(p.perfect!=c.turn_count,"exceso")
		c.player_block=0
		p.hit(c,c.enemy,3,2,0,1)
		check(p.perfect!=c.turn_count,"perforación")
		c.sanity_manager.change_sanity(30-c.sanity_manager.current_sanity)
		p.hit(c,c.enemy,3,3,0,1)
		check(c.player_visual.clea.eclipse_school==k,"animación de la escuela "+str(k))
		match k:
			1:check(c.bv.dolor>0,"Herida")
			2:
				check(c.get_card_cost(V.card(4))==0 and c.get_card_cost(V.card(4),true)==1,"descuento manual")
				await c.play_card(card("cenizas"),c.player_visual)
				check(not p.discount,"descuento gastado")
			3:check(c.sanity_manager.current_sanity==26,"umbral")
	c.turn_count+=1
	c.player_block=2
	var ced=card("ceder")
	await elegir_segunda(ced,"Ceder")
	await frames(50)
	check(c.player_block==0 and p.trim==c.turn_count,"retirar 2")
	RelicManager.clear_relics()
	var found:={}
	for i in 100:
		var offer=RelicPoolManager.green_legacy([V.card(22)],14,i)
		if offer:found[offer.id]=offer
	check(found.size()==2,"oferta de reliquias")
	for item in found.values():RelicManager.add_relic(item)
	old=c.enemy.current_health
	c.enemy.vulnerable_turns=0
	p.hit(c,c.enemy,4,4,0,1)
	check(p.draw==c.turn_count+1 and c.enemy.current_health==old-3,"robo y Campana")
	c.bv.ataques=0
	c.turn_count+=1
	check(p.bonus(c,V.card(22),false)==9,"Espuela y Réplica")
	c.queue_free()
	await frames(4)
	RelicManager.clear_relics()
	RunState.reset_run_state()
	RunState.iniciar_letania()
	RunState.current_enemy_path="res://resources/umbral/capitan.tres"
	await launch()
	var intent=c.captain.intent()
	check(intent.name=="Reverencia" and P.split(c,c.enemy,intent)==2,"Reverencia en dos cortes")
	c.player_block=7
	hp=c.player_current_health
	await c._execute_enemy_action(c.enemy,intent)
	check(c.player_visual.clea.eclipse_age>0,"Reverencia no reinicia el efecto")
	check(c.player_current_health==hp-7 and c.precision.marked,"Reverencia premia el primer corte")
	print("PRECISION ",checks," FALLOS ",failed)
	await AudioManager.prepare_shutdown()
	get_tree().quit(int(failed>0))
