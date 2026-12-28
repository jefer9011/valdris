extends Node
## Ejecutar exclusivamente con un HOME de validación.
const Regla = preload("res://scripts/combat/reves.gd")
var fallos := 0
var pruebas := 0
var c
func _ready():
	if not OS.get_user_data_dir().contains("ValdrisValidation"):
		get_tree().quit(2)
		return
	probar.call_deferred()

func verificar(valor: bool, texto: String):
	pruebas += 1
	if valor: print("OK ", texto)
	else:
		fallos += 1
		push_error("CHECK FAILED " + texto)

func preparar():
	RunState._clear_memory()
	RunState.iniciar_letania()
	RunState.player_current_sanity = 20
	RunState.current_map = preload("res://scripts/map/verde.gd").generate(449153)
	RunState.last_visited_node_idx = 0
	RunState.current_enemy_path = "res://resources/umbral/palido.tres"
	RunState.run_metrics.listener_roll = 1

func abrir():
	c = load("res://scenes/combat/combat_prototype.tscn").instantiate()
	add_child(c)
	for i in 600:
		if c.fsm.current_state == CombatStateMachine.State.PLAYER_TURN: break
		await get_tree().process_frame
	for i in 15: await get_tree().process_frame
	verificar(c.fsm.current_state == CombatStateMachine.State.PLAYER_TURN, "Combate inicializado")

func cerrar():
	c.queue_free()
	for i in 4: await get_tree().process_frame

func probar():
	Engine.time_scale = 3.
	RunState.current_slot = 94
	ProgressionManager.load_progression(94)
	preparar()
	ProgressionManager.listener_memory = {"pages":[0,1,2,3,4]}
	await abrir()
	var e = c.escucha
	verificar(e.deuda.is_empty() and e.velo == null, "Perfil anterior sin deuda impuesta")
	e.selected.emit.call_deferred(1)
	await e.after()
	verificar(not ProgressionManager.listener_memory.has("final146"), "Aplazar el pacto")
	await cerrar()
	preparar()
	await abrir()
	e = c.escucha
	e.selected.emit.call_deferred(0)
	await e.after()
	ProgressionManager.load_progression(94)
	verificar(ProgressionManager.listener_memory.get("final146") == 2 and e.deuda.is_empty(), "Pacto guardado para la próxima expedición")
	await cerrar()
	ProgressionManager.listener_memory.debt149 = 3
	ProgressionManager.save_progression()
	preparar()
	await abrir()
	e = c.escucha
	verificar(e.state.seen and e.velo.visible and not e.figure.visible and e.velo.destino == Vector3(1,1,0), "Velo cargado y afinidad reiniciada")
	e.selected.emit.call_deferred(2)
	await e.after()
	verificar(e.deuda.resto and e.deuda.deuda == 1 and e.state.pending == 2 and e.velo.destino == Vector3(1,0,0), "Pago parcial con dependencia")
	verificar(Regla.cobrar(e.deuda,0,c) == 0, "Sin segundo pago")
	verificar(RunState.save_run_to_slot(94) == OK and RunState.load_run_from_slot(94), "Guardar y reanudar el pago")
	await cerrar()
	await abrir()
	e = c.escucha
	verificar(c.player_block == 3 and e.deuda.precio == -1 and e.active == 2 and c._get_live_hand_count()==6, "Dependencia en el combate siguiente")
	c.player_block = 0
	c.player_current_health = 4
	await c._execute_enemy_action(c.enemy, {"type":"ATTACK","value":8})
	var clea = c.player_visual.clea
	verificar(clea.action == "rescate" and clea.velo_rescate == e.velo, "Reacción enlazada al impacto mortal")
	for i in 180:
		if clea.tramo_rescate >= 3: break
		await get_tree().process_frame
	verificar(clea.tramo_rescate==3 and clea.action=="rescate", "La rodilla cede y el lino sostiene el peso")
	verificar(clea.manga.puntos[0] == clea.ARTICULACIONES[3] - clea.FOOT, "Anclaje en la manga")
	var extremo = clea.get_global_transform_with_canvas().affine_inverse() * e.velo.get_global_transform_with_canvas() * e.velo.nudo_local()
	verificar(clea.manga.puntos[-1].distance_to(extremo) < 5., "El cabo alcanza el frunce del velo")
	for i in 240:
		if e.velo.progreso == 1.: break
		await get_tree().process_frame
	verificar(c.player_current_health == 1 and e.deuda.roto and e.deuda.deuda == 2, "Impacto mortal interceptado")
	verificar(e.velo.destino == Vector3(1,0,1) and e.velo.progreso == 1., "Conviven la herida y el lino antiguo")
	verificar(not e.salvar(DamageRules.hit(2,0,1),1), "El impacto siguiente puede matar")
	verificar(RunState.save_run_to_slot(94) == OK and RunState.load_run_from_slot(94), "Guardar y reanudar el rescate")
	for i in 240:
		if clea.action.is_empty(): break
		await get_tree().process_frame
	verificar(clea.action.is_empty() and not clea.velo_rescate, "Vuelta al reposo sin retener el velo")
	var restaurada = RunState.run_metrics.listener.reves
	verificar(restaurada.roto and not Regla.rescatar(restaurada,true,DamageRules.hit(2,0,1),1), "La recarga no rearma el rescate")
	verificar(e.llegar_al_agua() and not e.llegar_al_agua() and Regla.forma(e.deuda) == Vector3(0,0,1), "El agua libera solo lo antiguo una vez")
	e.archive(false)
	e.archive(false)
	ProgressionManager.load_progression(94)
	verificar(ProgressionManager.listener_memory.debt149 == 1 and ProgressionManager.listener_memory.history.size()==1, "Un único archivo conserva el rescate nuevo")
	var aislado := {}
	Regla.iniciar(aislado,ProgressionManager.listener_memory,true)
	verificar(aislado.is_empty(), "Ensayo sin legado")
	var t := {}
	Regla.iniciar(t,{"final146":2,"debt149":3},false)
	Regla.cobrar(t.reves,1,c)
	c.sanity_manager.current_sanity = 40
	Regla.entrar(t.reves,c)
	Regla.entrar(t.reves,c)
	verificar(c.sanity_manager.current_sanity==37, "Coste fijo adicional de hostilidad una sola vez")
	verificar(Regla.cisterna(t.reves) and Regla.forma(t.reves)==Vector3.ZERO, "Hilo intacto al llegar al agua")
	Regla.rescatar(t.reves,true,DamageRules.hit(4,0,2),2)
	verificar(Regla.forma(t.reves)==Vector3(0,0,1), "Rescate posterior al agua")
	t = {}
	Regla.iniciar(t,{"final146":2,"debt149":2},false)
	c.player_current_health=50
	Regla.cobrar(t.reves,0,c)
	verificar(c.player_max_health==48 and c.player_current_health==48 and RunState.player_max_health==48, "Protección limita la vida máxima y actual")
	t = {}
	Regla.iniciar(t,{"final146":2,"debt149":3},false)
	Regla.rescatar(t.reves,true,DamageRules.hit(9,0,3),3)
	verificar(t.reves.deuda==3 and not t.reves.nueva and not Regla.cisterna(t.reves), "El tope no crea un cuarto nudo ni libera sin pago")
	await cerrar()
	preparar()
	RunState.run_metrics.listener_roll=6
	await abrir()
	e=c.escucha
	c.player_current_health = 1
	c.player_block = 10
	await c._execute_enemy_action(c.enemy, {"type":"ATTACK","value":5})
	verificar(not e.deuda.roto and c.player_visual.clea.action != "rescate", "Bloqueo sin rescate")
	c.player_block = 0
	await c._execute_enemy_action(c.enemy, {"type":"ATTACK","value":8})
	verificar(not e.visible and not e.velo and e.deuda.roto and c.player_visual.clea.action=="rescate" and not c.player_visual.clea.velo_rescate, "Rescate desde un punto de vida sin revelar a La Escucha")
	await c._execute_enemy_action(c.enemy, {"type":"ATTACK","value":8})
	verificar(c.player_current_health == 0 and c.player_visual.clea.action == "death", "La muerte interrumpe el tirón sin inmunidad adicional")
	# Los golpes inyectados no pasan por el cierre del turno enemigo.
	if c.player_current_health == 0: c._on_defeat()
	for i in 600:
		if c.results_ui.visible: break
		await get_tree().process_frame
	verificar(c.results_ui.visible,"Derrota tras el segundo impacto mortal")
	var muestras := []
	for hz in [30,60,120]:
		var fibra = preload("res://scripts/combat/lino.gd").new()
		var firme := true
		for i in hz:
			var punta := Vector2(180, 35)
			fibra.avanzar(Vector2.ZERO, punta, 38., 1. / hz)
			firme = firme and fibra.puntos[0] == Vector2.ZERO and fibra.puntos[-1] == punta
		verificar(firme and fibra.puntos[6].is_finite() and fibra.puntos[6].y > 24., "Anclajes y gravedad a %d Hz" % hz)
		muestras.append(fibra.puntos[6])
	verificar(muestras[0].distance_to(muestras[1]) < .1 and muestras[1].distance_to(muestras[2]) < .1, "El paso fijo conserva la caída entre frecuencias")
	await cerrar()
	print("REVES_RESULT ",pruebas," pruebas, ",fallos," fallos")
	await AudioManager.prepare_shutdown()
	get_tree().quit(fallos)
