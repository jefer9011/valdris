extends Node

const State = CombatStateMachine.State
const COMBAT = preload("res://scenes/combat/combat_prototype.tscn")
const GOLPE = preload("res://resources/letania/golpe.tres")
const LIMIT := 2400
var c
var k
var errors := 0
var checks := 0
var impacts: Array[int] = []

func _ready():
	if not OS.get_user_data_dir().contains("ValdrisValidation"):
		get_tree().quit(2)
		return
	run.call_deferred()

func check(ok, msg):
	checks += 1
	if not ok:
		push_error("CHECK FAILED " + msg)
		errors += 1
	else:
		print("OK ", msg)

func wait_for_turn(number: int):
	for i in LIMIT:
		if c.fsm.current_state == State.PLAYER_TURN and c.turn_count == number and not c._action_in_progress:
			k = c.captain
			return
		if c.fsm.current_state in [State.DEFEAT, State.VICTORY]: break
		await get_tree().process_frame
	check(false, "No se pudo iniciar el turno %d" % number)
	get_tree().quit(1)
	await get_tree().process_frame

func enter(saved: Dictionary = {}):
	if is_instance_valid(c):
		c.queue_free()
		await get_tree().process_frame
	if saved.is_empty():
		RunState.current_slot = 94
		ProgressionManager.load_progression(94)
		RunState.reset_run_state()
		var menu = load("res://scenes/ui/main_menu.tscn").instantiate()
		add_child(menu)
		menu.captain_trial.button_pressed = true
		menu._prepare_new_run()
		menu.queue_free()
		seed(16208)
		RunState.current_deck.clear()
		for key in ["golpe","golpe","escudo","escudo","escudo"]:
			RunState.current_deck.append(load("res://resources/letania/" + key + ".tres"))
	else:
		RunState.combat_state = saved.duplicate(true)
	c = COMBAT.instantiate()
	add_child(c)
	c.player_visual.impact_received.connect(record_hit)
	await wait_for_turn(saved.get("turn_count", 1))

func record_hit(lost: int, blocked: int):
	if c.fsm.current_state == State.ENEMY_TURN:
		impacts.append(lost + blocked)

func play(key: String):
	for card in c.combat_ui.hand_container.get_children():
		if card.is_leaving or card.card_data.id != "bv_" + key: continue
		var before = c.cards_played_this_turn
		if key == "golpe":
			c._on_card_targeting_started(card)
			c.targeting_line._check_for_targets(k.feet() - Vector2(0,200))
			check(c.targeting_line.current_target == c.enemy, "Objetivo del golpe")
			c._on_card_targeting_ended(card)
		else:
			c.play_card(card,c.player_visual)
		for i in LIMIT:
			if not c._action_in_progress: break
			await get_tree().process_frame
		check(not c._action_in_progress and c.cards_played_this_turn == before + 1, "Se resolvió " + key)
		return
	check(false, "Falta " + key)

func finish(expected: Array):
	var next = c.turn_count + 1
	impacts.clear()
	await c._on_end_turn_pressed()
	await wait_for_turn(next)
	check(impacts == expected, "Turno %d · impactos %s, previstos %s" % [next - 1, impacts, expected])

func intent(title: String, damage: int):
	var move = k.intent()
	check(move.name == title and move.value == damage, "%s %d · obtenido %s %d" % [title,damage,move.name,move.value])

func victory(reason: String):
	for i in LIMIT:
		if c.fsm.current_state in [State.VICTORY, State.DEFEAT]: break
		await get_tree().process_frame
	check(c.fsm.current_state == State.VICTORY, reason)
	# La disolución y el registro de victoria continúan tras cambiar el estado.
	for i in LIMIT:
		if c.results_ui.visible: break
		await get_tree().process_frame
	check(c.results_ui.visible, "Desenlace del Capitán")

func opening() -> Dictionary:
	await enter()
	check(k != null and c.enemy.current_health == 82 and c.player_current_health == 50, "Inicio del duelo")
	intent("Reverencia",14)
	check(c.get_card_damage_context(GOLPE).strength == 2, "Apertura de Reverencia")
	await play("golpe")
	# Golpe Consagrado abre por 8 y Reverencia añade 2 al primer ataque.
	check(c.enemy.current_health == 72 and c.player_current_health == 49, "Apertura y Guardia")
	await play("golpe")
	check(c.enemy.current_health == 63 and c.player_block == 5 and c.player_current_health == 49, "Segundo ataque, contra bloqueada")
	intent("Reverencia",14)
	await play("escudo")
	await finish([7,7])
	intent("Espejo áureo",0)
	check(k.mirror() and k.streak == 1, "Conserva la racha entre turnos")
	c.save_combat_state()
	check(RunState.combat_state.capitan.compas == 2 and RunState.combat_state.enemy.intent == 1, "Guardado con el compás actual")
	return RunState.combat_state.duplicate(true)

func break_mirror():
	var hp = c.player_current_health
	var foe = c.enemy.current_health
	await play("escudo")
	var shield = c.player_block
	await play("golpe")
	check(c.player_current_health == hp and c.player_block == shield - 6 and c.enemy.current_health == foe, "Reflejo íntegro absorbido")
	check(k.snapshot().broken and not k.mirror() and k.streak == 0, "Espejo roto y racha interrumpida")
	intent("Espejo roto",0)
	await play("golpe")
	check(c.enemy.current_health == foe - 6 and c.player_block == shield - 7, "El segundo golpe atraviesa el espejo y recibe Guardia")
	await finish([])
	check(not k.charged, "Sin carga tras romper el espejo")
	intent("Aguja",11)
	await play("golpe")
	intent("Aguja",11)
	await play("golpe")
	intent("Aguja",17)

func legacy_mirror(saved: Dictionary):
	# En la versión sin compás, el espejo ocupaba el índice 3 del ciclo.
	var legacy = saved.duplicate(true)
	legacy.capitan.erase("compas")
	legacy.enemy.intent = 3
	await enter(legacy)
	intent("Espejo áureo",0)
	check(k.mirror() and c.enemy.current_intention_index == 1, "Se conserva la intención del guardado antiguo")
	var hp = c.player_current_health
	await play("golpe")
	check(c.player_current_health == hp - 8 and c.enemy.current_health == 63, "El espejo devuelve el golpe de apertura sin bloqueo")
	await finish([])
	intent("Aguja",11)

func leave_mirror(saved: Dictionary):
	await enter(saved)
	check(k.mirror() and not c.enemy.visible and k.streak == 1 and c.enemy.current_health == 63, "Restauración del espejo y la racha")
	await play("escudo")
	check(k.streak == 2 and c.enemy.current_health == 63, "Dos defensas aún no provocan Burla")
	await play("escudo")
	check(k.streak == 0 and c.enemy.current_health == 62, "Burla cuesta 1 PV y reinicia la racha")
	await finish([])
	check(k.charged, "Espejo intacto carga la Aguja")
	intent("Aguja",19)
	await play("golpe")
	intent("Aguja",19)
	await play("golpe")
	intent("Aguja",25)
	await play("escudo")
	await finish([25])
	check(not k.charged, "Aguja consume la carga")
	intent("La sonrisa vacía",10)
	var sanity = c.sanity_manager.current_sanity
	await play("golpe")
	await play("golpe")
	await play("escudo")
	var hp = c.player_current_health
	await finish([10])
	check(c.player_current_health == hp and c.sanity_manager.current_sanity == sanity - 11, "Sonrisa bloqueada · 8 de cordura y 3 de turno")
	intent("Reverencia",14)
	check(c.enemy.current_health == 28 and not k.anger, "Sin Furia a 28")
	await play("golpe")
	check(k.anger and c.player_current_health == hp - 2, "La Guardia aumenta en el golpe que activa Furia")
	await play("golpe")
	await play("escudo")
	await finish([7,7])
	await finish([])
	await play("golpe")
	if k.alive(): await play("golpe")
	await victory("Victoria por ataque")

func boundaries():
	await enter()
	c.enemy.current_health = 28
	k.fury()
	check(not k.anger and k.guard_damage() == 1, "Guardia normal a 28")
	c.enemy.current_health = 27
	k.fury()
	check(k.anger and k.guard_damage() == 2, "Furia a 27 inclusive")
	c.enemy.current_health = 1
	for i in 3: await play("escudo")
	await victory("Burla puede derrotarlo")

func run():
	Engine.time_scale = 6
	var saved = await opening()
	await break_mirror()
	await legacy_mirror(saved)
	await leave_mirror(saved)
	await boundaries()
	c.queue_free()
	Engine.time_scale = 1
	AudioManager.stop_all()
	await get_tree().create_timer(.3).timeout
	print("CAPITAN ",checks," comprobaciones")
	print("END fallos ",errors)
	get_tree().quit(1 if errors else 0)
