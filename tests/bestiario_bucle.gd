extends "res://tests/bestiario_regression.gd"
const PORTADA = "res://scenes/ui/main_menu.tscn"

func ir(path: String):
	for i in 1400:
		await get_tree().process_frame
		var actual := get_tree().current_scene
		if actual and actual.scene_file_path == path and actual.is_node_ready(): return actual
	push_error("FALLO156 Escena "+path)
	get_tree().quit(3)

func run() -> void:
	var arbol := get_tree()
	arbol.current_scene = null
	arbol.change_scene_to_file(PORTADA)
	var portada = await ir(PORTADA)
	guardar_testigos()
	for i in 65: await arbol.process_frame
	portada.main_container.get_node("Bestiario").pressed.emit()
	var visor = await ir(B.ESCENA)
	var casos := [[1,0,2,3,"pausa"],[0,0,3,2,"victoria"],[0,1,1,0,"derrota"]]
	if OS.get_environment("BESTIARIO_COMPLETO") == "1":
		for grupo in B.INDICE.size():
			for indice in B.INDICE[grupo].size():
				casos.append([grupo,indice,0,0,"pausa"])
	for caso in casos:
		var id: String = B.INDICE[caso[0]][caso[1]]
		print("SELECCION156 ",id)
		visor.secciones[caso[0]].pressed.emit()
		visor.rivales[caso[1]].pressed.emit()
		visor.salas.item_selected.emit(caso[2])
		visor.votos[caso[3]].pressed.emit()
		for j in 30: await arbol.process_frame
		comprobar(visor.nombre.text == B.titulo(id), "Retrato "+id)
		comprobar(RunState.run_metrics == original, "Tiempo detenido en el bestiario")
		visor.iniciar.grab_focus()
		var tecla := InputEventKey.new()
		tecla.keycode = KEY_ENTER
		tecla.pressed = true
		Input.parse_input_event(tecla)
		await arbol.process_frame
		tecla = tecla.duplicate()
		tecla.pressed = false
		Input.parse_input_event(tecla)
		var c = await ir(B.COMBATE)
		for j in 600:
			if c.is_player_turn: break
			await arbol.process_frame
		for j in 75: await arbol.process_frame
		comprobar(c.is_player_turn and RunState.bestiario.id==id and c.enemy.enemy_data.resource_path==B.ruta(id) and (c.coro52!=null)==(id=="coro"),"Entró el rival "+id)
		comprobar(RunState.bestiario.sala==caso[2] and RunState.run_metrics.initial_vows==[caso[3]],"Sala y escuela")
		foto("Duelo_"+RunState.bestiario.id)
		match caso[4]:
			"pausa":
				c._show_pause_menu()
				await arbol.process_frame
				comprobar(not c._pause_menu.find_child("SaveAndQuit",true,false).visible,"Sin guardar desde pausa")
				c._pause_menu.find_child("QuitWithoutSaving",true,false).pressed.emit()
			"victoria": c.enemy.take_damage(999)
			"derrota":
				c.player_current_health = 1
				c.player_visual.update_health(1)
				c._on_end_turn_pressed()
		visor = await ir(B.ESCENA)
		for j in 5: await arbol.process_frame
		comprobar(RunState.run_metrics==original,"El reloj sigue intacto")
		revisar()
		comprobar(visor.nombre.text == B.titulo(B.INDICE[caso[0]][caso[1]]) and visor.salas.selected==caso[2] and B.escuela==caso[3],"Retorno con selección")
		print("RETORNO156 ",caso[4]," ",fallos," ",id)
	visor.volver.pressed.emit()
	portada = await ir(PORTADA)
	revisar()
	print("BUCLE156 ",fallos)
	arbol.quit(int(fallos>0))
