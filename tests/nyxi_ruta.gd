extends "res://tests/nyxi_157.gd"

# Prueba gráfica sintética. Se puede renderizar en segundo plano sin robar
# el foco al usuario. La suspensión real se comprueba aparte en nyxi_157.
func preparar_entrada() -> void:
	if salida.is_empty():return
	var actual:=get_tree().current_scene
	if actual==null:return
	var mando=actual.get_node_or_null("Mando")
	if mando and mando.focus_lost:
		print("FOCO157 Retorno simulado en ",actual.name)
		mando._notification(NOTIFICATION_APPLICATION_FOCUS_IN)

func pulsar(k:int,n:=4) -> void:
	preparar_entrada()
	await super.pulsar(k,n)

func eje(k:int,v:float) -> void:
	preparar_entrada()
	await super.eje(k,v)

func destino(path:String):
	for i in 750:
		await tic(1)
		var escena:=get_tree().current_scene
		if escena and escena.scene_file_path==path and escena.is_node_ready():return escena
	ver(false,"Abrir "+path)
	get_tree().quit(3)

func esperar(c,turno:int) -> void:
	for j in 1300:
		if c.is_player_turn and c.turn_count==turno and not c._action_in_progress:break
		await tic(1)
	await tic(40)
	ver(c.turn_count==turno and c.is_player_turn,"Turno "+str(turno))

func probar() -> void:
	var portada:="res://scenes/ui/main_menu.tscn"
	get_tree().current_scene=null
	get_tree().change_scene_to_file(portada)
	var titulo=await destino(portada)
	await tic(60)
	for j in 6:
		if titulo.main_container.get_node("Bestiario").has_focus():break
		await eje(JOY_AXIS_LEFT_Y,.8)
		await eje(JOY_AXIS_LEFT_Y,0.)
	ver(titulo.main_container.get_node("Bestiario").has_focus(),"Stick desde portada")
	await pulsar(JOY_BUTTON_A)
	var v=await destino(B.ESCENA)
	await tic(10)
	for g in B.INDICE.size():
		if g>0:await pulsar(JOY_BUTTON_RIGHT_SHOULDER)
		for i in B.INDICE[g].size():
			if i>0:await pulsar(JOY_BUTTON_DPAD_DOWN)
			var clave:String=B.INDICE[g][i]
			ver(v.rivales[i].has_focus() and v.retrato.id==clave and v.nombre.text==B.titulo(clave),"Ficha "+clave)
			var r=v.retrato
			if r.actor:
				var reloj:float=r.actor.clock
				await tic(4)
				ver(r.actor.clock>reloj and not v.figura.visible,"Dibujo "+clave)
			elif v.figura.material is ShaderMaterial and not r.laminas.is_empty():
				var inicio:Vector2=v.figura.material.get_shader_parameter("aire")
				await tic(20)
				ver(v.figura.material.get_shader_parameter("aire")!=inicio,"Respiración "+clave)
			elif v.figura.texture is AtlasTexture and clave not in ["coro","la_congregacion"]:
				var cuadros:={}
				for n in 95:
					r._process(.1)
					var t:AtlasTexture=v.figura.texture
					cuadros[t.region]=true
					if not Rect2(Vector2.ZERO,t.atlas.get_size()).encloses(t.region):
						ver(false,"Límites "+clave)
						break
				ver(cuadros.size()>1,"Ciclo "+clave)
			else:
				var anterior:Transform2D=v.figura.get_transform()
				await tic(20)
				ver(v.figura.get_transform()!=anterior,"Reposo "+clave)
	await pulsar(JOY_BUTTON_RIGHT_SHOULDER)
	await pulsar(JOY_BUTTON_RIGHT_SHOULDER)
	ver(B.grupo==1 and B.rival==0,"Vuelta al Juez")
	await pulsar(JOY_BUTTON_A)
	await pulsar(JOY_BUTTON_A)
	await pulsar(JOY_BUTTON_DPAD_LEFT)
	ver(B.sala==10 and v.salas.selected==10,"Recorrer escenarios en ambos sentidos")
	await pulsar(JOY_BUTTON_B)
	ver(B.sala==0 and v.salas.has_focus(),"Cancelar escenario")
	await pulsar(JOY_BUTTON_A)
	for i in 11:
		await pulsar(JOY_BUTTON_DPAD_RIGHT)
		ver(B.sala==(i+1)%11,"Escenario "+str(i))
	for j in 2:await pulsar(JOY_BUTTON_DPAD_RIGHT)
	await pulsar(JOY_BUTTON_A)
	for j in 4:
		await pulsar(JOY_BUTTON_DPAD_DOWN)
		ver(B.escuela==j+1 and v.votos[j+1].has_focus(),"Escuela "+str(j+1))
	await pulsar(JOY_BUTTON_DPAD_UP)
	await pulsar(JOY_BUTTON_A)
	ver(v.iniciar.has_focus() and B.escuela==3 and B.sala==2,"Cordura en el trigal")
	foto("Eleccion")
	await pulsar(JOY_BUTTON_START)
	var c=await destino(B.COMBATE)
	await esperar(c,1)
	ver(RunState.bestiario.id=="pesador" and RunState.bestiario.sala==2 and RunState.run_metrics.initial_vows==[3],"Configuración de ensayo")
	var m=c.get_node("Mando")
	await pulsar(JOY_BUTTON_DPAD_RIGHT,18)
	await pulsar(JOY_BUTTON_X,16)
	ver(c.combat_ui.detail_overlay.visible,"Inspeccionar")
	await pulsar(JOY_BUTTON_B,18)
	ver(not c.combat_ui.detail_overlay.visible,"Cerrar inspección")
	foto("Mano")
	for j in 5:
		if is_instance_valid(m.card) and m.card.card_data.energy_cost>0 and m.card.is_playable:break
		await pulsar(JOY_BUTTON_DPAD_RIGHT)
	var energia:int=c.energy
	await pulsar(JOY_BUTTON_A,10)
	ver(not m.aim.is_empty(),"Apuntar en ensayo")
	await pulsar(JOY_BUTTON_B)
	ver(m.aim.is_empty() and c.energy==energia,"Cancelar sin gastar")
	await pulsar(JOY_BUTTON_A,10)
	await pulsar(JOY_BUTTON_A,95)
	ver(c.energy<energia,"Jugar carta")
	for valor in [.18,.53,.79]:await eje(JOY_AXIS_TRIGGER_RIGHT,valor)
	ver(c.turn_count==1 and c.is_player_turn,"Zona muerta del gatillo")
	for valor in [.85,1.,.91]:await eje(JOY_AXIS_TRIGGER_RIGHT,valor)
	await esperar(c,2)
	await eje(JOY_AXIS_TRIGGER_RIGHT,.97)
	await tic(12)
	ver(c.turn_count==2 and c.is_player_turn,"ZR sostenido solo termina un turno")
	await eje(JOY_AXIS_TRIGGER_RIGHT,0.)
	await pulsar(JOY_BUTTON_START)
	ver(is_instance_valid(c._pause_menu),"Pausa")
	await pulsar(JOY_BUTTON_START)
	ver(not is_instance_valid(c._pause_menu),"Reanudar")
	await pulsar(JOY_BUTTON_START)
	await eje(JOY_AXIS_LEFT_Y,.9)
	await eje(JOY_AXIS_LEFT_Y,.94)
	await eje(JOY_AXIS_LEFT_Y,0.)
	ver(c._pause_menu.find_child("QuitWithoutSaving",true,false).has_focus(),"Volver sin guardar")
	await pulsar(JOY_BUTTON_A)
	v=await destino(B.ESCENA)
	ver(v.rivales[0].has_focus() and B.grupo==1 and B.sala==2 and B.escuela==3 and RunState.bestiario.is_empty(),"Regreso a la ficha")
	await pulsar(JOY_BUTTON_B)
	titulo=await destino(portada)
	ver(titulo.main_container.visible,"Salir del libro")
	print("FIN157 ",total," ",fallos)
	get_tree().quit(int(fallos>0))
