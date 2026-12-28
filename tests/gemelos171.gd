extends "res://tests/penitencia.gd"
const ID="los_acolitos_divididos"
func run():
	ver(ID in B.INDICE[1] and ID not in B.INDICE[3],"Élite")
	ver(G.ACOLITOS in MapGenerator.ELITE_POOL and G.ACOLITOS not in MapGenerator.ENEMY_POOL,"Reparto")
	var relevos:={}
	for semilla in 64:
		RunState.run_metrics.green_seed=semilla
		RunState.current_map=G.generate(semilla)
		var primero=null
		for nodo in RunState.current_map.nodes:
			if nodo.visual_symbol!="K":continue
			if nodo.column==8:primero=nodo
			if nodo.column<10 or not primero:continue
			primero.is_visited=true
			var rival:=G.rival_for(nodo)
			relevos[rival]=true
			nodo.target_enemy=rival
			nodo.is_visited=true
			ver(G.rival_for(nodo)==rival,"Relevo persistente")
			break
	ver(relevos.has(G.ACOLITOS) and relevos.size()==3,"Relevos")
	print("RUTA171 ",relevos)
	ver(B.iniciar(ID,0,0),"Inicio")
	RunState.current_deck.clear()
	for i in 5:RunState.current_deck.append(load("res://resources/letania/golpe.tres"))
	c=load(B.COMBATE).instantiate()
	add_child(c)
	for i in 720:
		await pausa(1)
		if c.fsm.current_state == CombatStateMachine.State.PLAYER_TURN:break
	await pausa(20)
	var r=c.ring
	var orden:=[]
	r.contacto.connect(func(lado):orden.append(lado))
	var a=c.enemy
	var b=r.members[1]
	ver(a.current_health==50 and b.current_health==40,"Dos vidas")
	for i in 2:ver(r.pick(r.feet(i)-Vector2(0,180))==r.members[i],"Objetivo")
	var roto:=OS.get_environment("CASOS")=="bloqueo"
	await golpear(b)
	ver(a.current_health==50 and b.current_health==32,"Herida independiente")
	for turno in 8:
		if turno==4:activo=true
		if turno==5:ver(a.block==5,"Velo")
		if turno==7:
			ver(r.halo>.9,"Aura de Brasa")
			ver(a.block==9 and b.block==4 and r.intent(a).hits==3,"Sello")
			if roto:
				await golpear(a)
				await golpear(a)
				ver(r.intent(a).value==5 and a.block==0,"Sello roto")
		c.player_block=0 if turno==7 else 20
		var hp:int=c.player_current_health
		var previo:int=c.turn_count
		print("PASO ",turno," ",n," ",r.intent(a).name," ",r.intent(b).name)
		c._on_end_turn_pressed()
		for j in 740:
			await pausa(1)
			if r.clip=="replica" and r.armados and r.age>2.32 and r.age<2.91:
				ver(r.pose(0,0.)==43 and r.pose(1,0.)==42,"Dos alturas")
			if c.turn_count>previo and c.fsm.current_state == CombatStateMachine.State.PLAYER_TURN:break
		ver(c.is_player_turn,"Turno")
		if turno==3:ver(b.strength==2,"Fuerza")
		if turno==5:ver(b.current_health==35,"Sutura")
		if turno==7:ver(hp-c.player_current_health==(5 if roto else 12),"Combo")
		await pausa(12)
	print("ORDEN ",orden," ",n)
	ver(orden.slice(6)==([0] if roto else [0,1,2]),"Contactos")
	var primero=b if roto else a
	var ultimo=a if roto else b
	primero.current_health=1
	await golpear(primero)
	ver(r.visible and not c._check_all_enemies_dead() and r.living(int(not roto)),"Sobrevive")
	for k in 8:
		ultimo.current_intention_index=k
		ver(r.intent(ultimo).name not in ["Resonancia","Temple de la brasa","Sutura","Velo de incienso","Tres campanadas"],"Sin vínculo")
	var anterior:int=c.turn_count
	c._on_end_turn_pressed()
	for j in 600:
		await pausa(1)
		if c.turn_count>anterior and c.fsm.current_state == CombatStateMachine.State.PLAYER_TURN:break
	ver(c.is_player_turn,"Respuesta individual")
	ultimo.current_health=1
	await golpear(ultimo)
	await pausa(20)
	ver(not r.visible and c.fsm.current_state==CombatStateMachine.State.VICTORY,"Victoria")
	activo=false
	remove_child(c)
	c.queue_free()
	await pausa(6)
	print("FIN171 ",fallos," ",n)
	get_tree().quit(int(fallos>0))

func golpear(objetivo):
	for x in c.combat_ui.hand_container.get_children():
		if x is CardVisual and x.card_data.id=="bv_golpe" and not x.is_leaving:
			await c.play_card(x,objetivo)
			await pausa(8)
			return
	ver(false,"Falta golpe")
