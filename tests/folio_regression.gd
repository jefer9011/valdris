extends Node
var fallos := 0
var salida := OS.get_environment("FOLIOS")
func verificar(ok: bool, nota: String) -> void:
	if not ok:
		fallos += 1
		push_error("CHECK FAILED " + nota)
	else: print("OK ",nota)

func esperar(n: int) -> void:
	for i in n: await get_tree().process_frame

func esperar_rescate(libro) -> void:
	for i in 240:
		if libro.rescatada and libro.clea.action == "rescate": return
		await esperar(1)

func foto(nombre: String) -> void:
	if salida.is_empty(): return
	RenderingServer.force_draw(false)
	var img := get_viewport().get_texture().get_image()
	verificar(img.save_png(salida.path_join(nombre+".png")) == OK, nombre)

func _ready() -> void:
	if not OS.get_user_data_dir().contains("ValdrisValidation"):
		get_tree().quit(2)
		return
	probar.call_deferred()

func probar() -> void:
	var menu = load("res://scenes/ui/main_menu.tscn").instantiate()
	add_child(menu)
	await esperar(75)
	var previo := ProgressionManager.listener_memory.duplicate(true)
	var partida := RunState.run_metrics.duplicate(true)
	var entrada: Button = menu.main_container.get_node("EnsayoEscucha")
	verificar(entrada.is_visible_in_tree(), "Entrada en portada")
	foto("Portada")
	entrada.pressed.emit()
	var libro = menu.get_child(-1)
	for i in 12:
		if i == 11: await esperar_rescate(libro)
		else: await esperar(19)
		verificar(libro.pagina == i and not libro.opciones[0].has_focus(),"Sin preselección en hoja "+str(i))
		var tab:=InputEventAction.new()
		tab.action="ui_focus_next"
		tab.pressed=true
		get_viewport().push_input(tab)
		verificar(libro.opciones[0].has_focus(),"Foco al navegar en hoja "+str(i))
		verificar(libro.texto.size.y <= 850 and libro.texto.size.x <= 880,"Lectura sin recorte "+str(i))
		for b in libro.opciones:
			verificar(b.get_child(0).size.y <= b.size.y, "Precio legible")
		foto(["Cordon","Barca","Paga","Registro","Campana","Vinculo","Custodia","Acreedora","Confidente","Nudo","Reves","Rescate"][i])
		if i < 11: libro.opciones[0].pressed.emit()
		if i == 10:
			await esperar(45)
			verificar(libro.velo.destino == Vector3(1,0,0), "Hebra antigua en ensayo")
			foto("Parcial")
			libro.opciones[0].pressed.emit()
	verificar(libro.clea.action == "rescate", "Clea responde al tirón")
	libro.opciones[0].pressed.emit()
	await esperar_rescate(libro)
	verificar(libro.clea.action == "rescate", "Repetir")
	libro.accesos[0].pressed.emit()
	await esperar(2)
	verificar(libro.pagina == 0, "Regresar a recuerdos")
	var escape := InputEventAction.new()
	escape.action = "ui_cancel"
	escape.pressed = true
	Input.parse_input_event(escape)
	await esperar(4)
	verificar(not is_instance_valid(libro) and entrada.has_focus(), "Salir y recuperar foco")
	verificar(previo == ProgressionManager.listener_memory and partida == RunState.run_metrics,"Sin progreso ni cambios")
	menu.queue_free()
	await esperar(4)
	RunState.current_slot = 97
	ProgressionManager.load_progression(97)
	RunState._clear_memory()
	RunState.iniciar_letania()
	RunState.player_current_sanity = 20
	RunState.current_map = preload("res://scripts/map/verde.gd").generate(449153)
	RunState.last_visited_node_idx = 0
	RunState.current_enemy_path = "res://resources/umbral/palido.tres"
	RunState.run_metrics.listener_roll = 1
	ProgressionManager.listener_memory = {"pages":[0,1,2,3,4],"final146":2,"debt149":3}
	var c = load("res://scenes/combat/combat_prototype.tscn").instantiate()
	add_child(c)
	for i in 600:
		if c.is_player_turn: break
		await get_tree().process_frame
	await esperar(30)
	var e = c.escucha
	escoger.call_deferred(e)
	await e.after()
	verificar(e.deuda.resto and e.deuda.deuda == 1 and e.state.pending == 2, "Coste y pago parcial de campaña")
	c.queue_free()
	await esperar(5)
	AudioManager.stop_all()
	print("FOLIO_RESULT ",fallos)
	get_tree().quit(fallos)

func escoger(e) -> void:
	await esperar(24)
	var libro = e.get_child(-1)
	verificar(libro.opciones.size()==3 and libro.accesos.is_empty(),"Cobro de campaña sin navegación de ensayo")
	foto("CampanaReal")
	libro.opciones[2].grab_focus()
	var aceptar := InputEventKey.new()
	aceptar.keycode = KEY_ENTER
	aceptar.pressed = true
	Input.parse_input_event(aceptar)
	await esperar(2)
	aceptar = aceptar.duplicate()
	aceptar.pressed = false
	Input.parse_input_event(aceptar)
	await esperar(5)
	if is_instance_valid(libro) and libro.cerrado:
		verificar(libro.velo.destino == Vector3(1,0,0) and libro.velo.progreso < 1.,"Desciende el bronce en campaña")
		await esperar(15)
		foto("Cobro")
	elif is_instance_valid(libro):
		verificar(false, "Intro confirma la elección")
		libro.opciones[2].pressed.emit()
