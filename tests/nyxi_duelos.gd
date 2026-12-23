extends "res://tests/nyxi_157.gd"

func probar() -> void:
	var testigos=preload("res://tests/bestiario_regression.gd").new()
	testigos.guardar_testigos()
	var numero:=0
	for grupo in B.INDICE:
		for id in grupo:
			var lugar:=posmod(numero+2,B.SALAS.size())
			var voto:=numero%5
			numero+=1
			ver(B.iniciar(id,lugar,voto),"Inicio "+id)
			var c=load(B.COMBATE).instantiate()
			add_child(c)
			for i in 680:
				if c.fsm.current_state==CombatStateMachine.State.PLAYER_TURN:break
				await tic(1)
			await tic(40)
			var m=c.get_node("Mando")
			await pulsar(JOY_BUTTON_DPAD_RIGHT)
			for i in 5:
				if is_instance_valid(m.card) and m.card.is_playable and m.card.card_data.energy_cost>0:break
				await pulsar(JOY_BUTTON_DPAD_RIGHT)
			if not is_instance_valid(m.card):
				ver(false,"Elegir carta "+id)
				break
			var nombre:String=m.card.card_data.id
			var energia:int=c.energy
			await pulsar(JOY_BUTTON_A)
			var objetivos:int=m.aim.size()
			if objetivos>0:
				if objetivos>1:await pulsar(JOY_BUTTON_DPAD_RIGHT)
				await pulsar(JOY_BUTTON_B)
				ver(m.aim.is_empty() and c.energy==energia,"Cancelar "+id)
				await pulsar(JOY_BUTTON_A)
				await pulsar(JOY_BUTTON_A)
			for j in 500:
				if c.cards_played_this_turn>0 and not c._action_in_progress:break
				await tic(1)
			await tic(40)
			ver(c.cards_played_this_turn==1,"Una carta "+id)
			for valor in [.23,.97,1.,.95,0.]:await eje(JOY_AXIS_TRIGGER_RIGHT,valor)
			for j in 1300:
				if c.is_player_turn and c.turn_count>1:break
				await tic(1)
			ver(c.turn_count==2 and c.is_player_turn,"ZR "+id)
			print("DUELO157 ",id," ",lugar," ",voto," ",nombre," ",objetivos," ",c.turn_count," ",c.player_current_health)
			remove_child(c)
			c.queue_free()
			testigos.revisar()
			await tic(5)
			testigos.original.active_seconds=RunState.run_metrics.active_seconds
	ver(testigos.fallos==0 and numero==34,"Tres ranuras intactas en los 34 duelos")
	testigos.free()
	AudioManager.stop_all()
	print("FIN157 ",total," ",fallos)
	get_tree().quit(int(fallos>0))
