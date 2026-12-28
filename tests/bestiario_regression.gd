extends Node
const B = preload("res://scripts/combat/bestiario.gd")
var fallos := 0
var n := 0
var salida := OS.get_environment("LAMINAS")
var original: Dictionary
var progreso: Dictionary
var mazo: Array
var memoria: Dictionary
var mapa
var discos := {}
func comprobar(ok: bool, nombre: String) -> void:
	if not ok:
		fallos += 1
		push_error("FALLO156 " + nombre)

func _ready() -> void:
	if not OS.get_user_data_dir().contains("ValdrisValidation"):
		get_tree().quit(2)
		return
	run.call_deferred()

func guardar_testigos() -> void:
	for slot in 3:
		RunState.current_slot = slot
		ProgressionManager.load_progression(slot)
		RunState._clear_memory()
		RunState.iniciar_letania()
		RunState.current_map = preload("res://scripts/map/verde.gd").generate(821 + slot)
		RunState.player_current_health = 18 + slot
		RunState.player_current_sanity = 29 + slot
		RunState.aceptar_deuda_fc()
		RunState.combat_state = {"turno":slot,"marca":[11,9]}
		ProgressionManager.listener_memory = {"final146":2,"debt149":slot}
		comprobar(ProgressionManager.save_progression()==OK and RunState.save_run_to_slot()==OK, "Crear ranura de prueba")
		for path in [SaveManager.get_run_path(slot),SaveManager.get_progression_path(slot)]:
			discos[path] = FileAccess.get_sha256(path)
	original = RunState.run_metrics.duplicate(true)
	mazo = RunState.current_deck.duplicate()
	mapa = RunState.current_map
	progreso = ProgressionManager.stats.duplicate(true)
	memoria = ProgressionManager.listener_memory.duplicate(true)

func revisar() -> void:
	comprobar(not RunState.practice and not RunState.dev_duel and RunState.bestiario.is_empty(),"Salir del ensayo")
	comprobar(RunState.current_slot == 2 and RunState.current_map == mapa and RunState.player_current_health == 20 and RunState.player_current_sanity == 31 and RunState.pacto_grano, "Restaurar estado")
	comprobar(RunState.combat_state == {"turno":2,"marca":[11,9]} and RunState.run_metrics == original and RunState.current_deck == mazo,"Restaurar combate y mazo")
	comprobar(ProgressionManager.stats == progreso and ProgressionManager.listener_memory == memoria, "Restaurar memoria")
	for path in discos:
		comprobar(FileAccess.get_sha256(path)==discos[path],"Archivo alterado " + path)

func foto(nombre: String) -> void:
	if salida.is_empty(): return
	RenderingServer.force_draw(false)
	comprobar(get_viewport().get_texture().get_image().save_png(salida.path_join(nombre+".png"))==OK,"Captura "+nombre)

func run() -> void:
	guardar_testigos()
	var ids := []
	var rutas := {}
	for grupo in B.INDICE: ids.append_array(grupo)
	for id in ids: rutas[B.ruta(id)] = true
	for carpeta in ["resources/enemies","resources/umbral","glass","eco","sastre","peso"]:
		var raiz: String = "res://"+carpeta+"/"
		for f in DirAccess.get_files_at(raiz):
			if f.ends_with(".tres") and load(raiz+f) is EnemyData: comprobar(rutas.has(raiz+f),"Falta "+f)
	# Mantener los dibujos de las cartas en caché durante las permutaciones.
	var cartas := []
	for k in B.Votos.KEYS.size(): cartas.append(B.Votos.card(k))
	for id in ids:
		if not salida.is_empty(): break
		for lugar in B.SALAS.size():
			for voto in B.ESCUELAS.size():
				comprobar(B.iniciar(id,lugar,voto),"Preparar "+id)
				comprobar(RunState.current_enemy_path == B.ruta(id) and RunState.current_deck.size()==13 and RunState.player_current_health==50 and RunState.player_current_sanity==100,"Inicio limpio")
				if voto<4:
					for j in 13: comprobar(RunState.current_deck[j] == B.Votos.card(B.Votos.START[voto][j]),"Escuela")
				else: comprobar(not RunState.run_metrics.has("initial_vows"),"Híbrido")
				comprobar(RunState.save_run_to_slot()==ERR_UNAVAILABLE and ProgressionManager.save_progression()==ERR_UNAVAILABLE, "Guardado bloqueado")
				RunState.end_practice()
				n += 1
	revisar()
	print("MATRIZ156 ",n," ",fallos)
	var indices := OS.get_environment("CASOS").split(",",false)
	for i in ids.size():
		var id: String = ids[i]
		if not indices.is_empty() and not indices.has(id): continue
		var lugar := (i+2)%B.SALAS.size()
		if lugar == B.ORIGEN.get(id,10): lugar = 1
		comprobar(B.iniciar(id,lugar,i%5),id)
		var c = load(B.COMBATE).instantiate()
		add_child(c)
		for j in 580:
			if c.fsm.current_state == CombatStateMachine.State.PLAYER_TURN: break
			await get_tree().process_frame
		for j in 25: await get_tree().process_frame
		comprobar(c.is_player_turn and c.enemy.enemy_data.resource_path == B.ruta(id), "Rival "+id)
		comprobar((c.coro52 != null) == (id=="coro"), "Máscaras "+id)
		if id.begins_with("sabueso"): comprobar(c.ring.pack and c._encounter_targets().size()==1,"Sabueso suelto")
		if id == "jauria": comprobar(c._encounter_targets().size()==3,"Jauría")
		var fondo = c.combat_ui.ritual_layout.backdrop
		if lugar != 0:
			var imagen = B.pintura(lugar)
			var visto := false
			for hijo in fondo.get_children():
				if hijo is TextureRect and hijo.visible and hijo.texture == imagen: visto = true
			comprobar(visto == (lugar != 10), "Escenario "+id)
		if c.enemy.visible:
			comprobar(c.combat_ui.ritual_layout.floating.marks.is_empty(),"Vida clásica duplicada "+id)
		foto(id)
		if salida.is_empty():
			var jugada := false
			for key in ["bv_escudo","bv_golpe","bv_avanzar","bv_plegaria"]:
				for carta in c.combat_ui.hand_container.get_children():
					if carta is CardVisual and carta.card_data.id == key:
						await c.play_card(carta,c.player_visual if key in ["bv_escudo","bv_plegaria"] else c.enemy)
						comprobar(c.cards_played_this_turn>0,"Carta "+id)
						print("CARTA156 ",id," ",key)
						jugada = true
						break
				if jugada: break
		var turno: int = c.turn_count
		c._on_end_turn_pressed()
		for j in 1300:
			await get_tree().process_frame
			if c.is_player_turn and c.turn_count > turno: break
		comprobar(c.turn_count>turno and c.is_player_turn,"Turno de "+id)
		print("RIVAL156 ",id," ",lugar," ",i%5," ",c.turn_count," ",c.player_current_health)
		# Revisar en el mismo fotograma que _exit_tree, antes de reanudar el reloj.
		remove_child(c)
		c.queue_free()
		revisar()
		for j in 5: await get_tree().process_frame
		original.active_seconds = RunState.run_metrics.active_seconds
	AudioManager.stop_all()
	print("FIN156 ",fallos)
	await AudioManager.prepare_shutdown()
	get_tree().quit(int(fallos>0))
