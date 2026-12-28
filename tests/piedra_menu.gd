extends Node
var fallos := 0
var destino := OS.get_environment("PIEDRA_CAPTURAS")
var portada
var escena
var menu

func _ready() -> void:
	if not OS.get_user_data_dir().contains("ValdrisValidation"):
		get_tree().quit(2)
		return
	probar.call_deferred()

func comprobar(ok: bool, nota: String) -> void:
	if not ok:
		fallos+=1
		push_error(nota)
	else: print("OK · ",nota)

func esperar(n: int) -> void:
	for i in n: await get_tree().process_frame

func foto(nombre: String) -> void:
	if destino.is_empty() or DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(destino.path_join(nombre+".png"))

func tecla(k: Key) -> void:
	for down in [true,false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.pressed = down
		Input.parse_input_event(e)
		await esperar(2)

func clic(local: Vector2) -> void:
	var posicion: Vector2 = escena.to_global(local)
	var mover := InputEventMouseMotion.new()
	mover.position = posicion
	mover.global_position = posicion
	get_viewport().push_input(mover,true)
	await esperar(2)
	for down in [true,false]:
		var e := InputEventMouseButton.new()
		e.position = posicion
		e.global_position = posicion
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		get_viewport().push_input(e,true)
		await esperar(2)

func probar() -> void:
	menu = load("res://scenes/ui/main_menu.tscn").instantiate()
	add_child(menu)
	portada = menu.get_node("Portada")
	escena = portada.escena
	await esperar(20)
	await foto("inicio")
	comprobar(escena.sonido.aire.playing and not AudioManager.is_loop_active(AudioManager.MUSIC_MENU),"Viento de portada")
	comprobar(escena.proxima>=9. and escena.proxima<=16., "Primera visita entre 9 y 16 segundos")
	for i in 5:
		var b: Button = portada.botones[i]
		var punto: Vector2 = escena.to_global(Vector2(310,escena.RITMO[i]))
		comprobar(b.get_global_rect().has_point(punto),b.text)
	await tecla(KEY_DOWN)
	comprobar(escena.activa==1,"Foco del teclado")
	await foto("tutorial")
	await tecla(KEY_UP)
	escena.reloj = escena.proxima-.05
	await get_tree().create_timer(2.6).timeout
	comprobar(escena.mano.visible and escena.sonido.unas.playing,"Agarre espontáneo y roce")
	await get_tree().create_timer(1.2).timeout
	await foto("agarre")
	comprobar(escena.sono and escena.proxima-escena.visita>=65.55 and escena.proxima-escena.visita<=115.55,"Siguiente visita")
	escena.reloj=escena.visita+18.
	await esperar(3)
	comprobar(escena.mano.visible,"Agarre prolongado")
	escena.reloj=escena.visita+21.
	await esperar(3)
	comprobar(not escena.mano.visible,"Retirada")
	for i in 3: await clic(escena.amuleto())
	comprobar(escena.reloj-escena.visita<1.,"Tres toques")
	await tecla(KEY_M)
	comprobar(escena.sonido.silenciado,"Silencio")
	await tecla(KEY_M)
	await tecla(KEY_P)
	var t: float = escena.reloj
	await esperar(5)
	comprobar(escena.reloj==t,"Pausa")
	await tecla(KEY_P)
	await clic(Vector2(310,435))
	await get_tree().create_timer(.8).timeout
	comprobar(menu.slot_container.visible,"Abrir archivo")
	await foto("archivo")
	portada.options.visible=true
	await esperar(8)
	await foto("opciones")
	var volver: Button = menu.slot_container.get_node("BackButton")
	comprobar(volver.get_global_rect().end.y<=get_viewport().get_visible_rect().size.y,"Volver accesible")
	volver.pressed.emit()
	await get_tree().create_timer(.8).timeout
	comprobar(menu.main_container.visible,"Regreso")
	await foto("regreso")
	menu.queue_free()
	await esperar(3)
	OS.delay_msec(250)
	await esperar(15)
	print("PIEDRA · fallos ",fallos)
	get_tree().quit(int(fallos>0))
