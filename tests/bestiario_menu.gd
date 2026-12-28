extends Node
const B = preload("res://scripts/combat/bestiario.gd")
var fallos := 0
var salida := OS.get_environment("LAMINAS")
func _ready() -> void:
	if not OS.get_user_data_dir().contains("ValdrisValidation"):
		get_tree().quit(2)
		return
	run.call_deferred()
func foto(nombre: String) -> void:
	if salida.is_empty(): return
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_png(salida.path_join(nombre+".png"))
func check(ok: bool, texto: String) -> void:
	if not ok:
		print("FALLO156 ",texto)
		fallos+=1
func run() -> void:
	var portada = load("res://scenes/ui/main_menu.tscn").instantiate()
	add_child(portada)
	for j in 70: await get_tree().process_frame
	check(portada.main_container.get_node("Bestiario").is_visible_in_tree(),"Portada")
	foto("Portada")
	portada.queue_free()
	await get_tree().process_frame
	var visor = load(B.ESCENA).instantiate()
	add_child(visor)
	for j in 8: await get_tree().process_frame
	for g in B.INDICE.size():
		visor.secciones[g].pressed.emit()
		for i in B.INDICE[g].size():
			visor.rivales[i].pressed.emit()
			visor.rivales[i].grab_focus()
			var id: String = B.INDICE[g][i]
			await get_tree().process_frame
			if id=="coro":
				await get_tree().process_frame
				var mascaras=visor.retrato.actor.mascaras
				check(not mascaras.primera_lectura and mascaras.t>0., "Animación de La Congregación")
				check(mascaras.rostros.size()==7 and mascaras.rostros.all(func(cara:Transform2D): return cara.origin!=Vector2.ZERO), "Siete máscaras dibujadas")
			check(visor.nombre.text == B.titulo(id) and visor.figura.texture != null,id)
			check(visor.nombre.size.x<925 and visor.historia.size.y<149 and visor.rivales[i].size.x<455,"Tamaño "+id+" "+str(visor.historia.size)+" "+str(visor.rivales[i].size))
			if id in ["portadora","espigadora","pesador","coro","capitan","descosido","jauria","el_insepulto","sabueso_ii","interprete","testigo","bailarin","cosechador","palido"]: foto(id)
	for i in B.SALAS.size():
		visor.salas.item_selected.emit(i)
		check(B.sala==i,"Sala")
	for i in 5:
		visor.votos[i].pressed.emit()
		check(B.escuela==i,"Escuela")
	visor.secciones[1].pressed.emit()
	visor.votos[3].pressed.emit()
	visor.salas.item_selected.emit(2)
	visor.iniciar.grab_focus()
	await get_tree().process_frame
	foto("JuezTrigal")
	print("MENU156 ",fallos)
	get_tree().quit(int(fallos>0))
