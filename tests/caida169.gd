extends "res://tests/penitencia.gd"
var vistos:={}
func _process(_dt):
	if not activo:return
	vistos[c.ring.cuadro]=true
	if not dir.is_empty():
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_jpg(dir.path_join("%05d.jpg"%n),.92)
	n+=1

func run():
	for id in ["golpea","llora"]:
		ver(B.iniciar(id,0,0),"Iniciar")
		RunState.current_deck.clear()
		for i in 5:RunState.current_deck.append(load("res://resources/letania/"+("avanzar" if i==0 else "golpe")+".tres"))
		c=load(B.COMBATE).instantiate()
		add_child(c)
		for i in 720:
			await pausa(1)
			if c.is_player_turn:break
		await pausa(28)
		vistos.clear()
		activo=true
		print("INICIO169 ",id," ",n)
		await pausa(15)
		var turno:int=c.turn_count
		c._on_end_turn_pressed()
		for j in 810:
			await pausa(1)
			if c.turn_count>turno and c.is_player_turn:break
		ver(vistos.has(17) and vistos.has(19),"Apoyo y remate")
		for paso in 3:
			var ataque:String="bv_avanzar" if paso==0 else "bv_golpe"
			vistos.clear()
			if paso==2:c.enemy.current_health=1
			print("CARTA169 ",n," ",ataque," ",c.enemy.current_health)
			for x in c.combat_ui.hand_container.get_children():
				if x is CardVisual and x.card_data.id==ataque and not x.is_leaving:
					await c.play_card(x,c.enemy)
					break
			await pausa(15)
			print("POSES169 ",n," ",vistos.keys())
			if c.ring.muere:ver(vistos.has(89),"Caída completa")
			else:ver(vistos.has(62) and vistos.has(70) and not c.ring.muere,"Recuperación")
		ver(c.ring.muere and not c.ring.visible and c.fsm.current_state==CombatStateMachine.State.VICTORY,"Victoria")
		activo=false
		remove_child(c)
		c.queue_free()
		await pausa(6)
	print("FIN169 ",fallos," ",n)
	get_tree().quit(int(fallos>0))
