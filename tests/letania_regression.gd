extends Node
var c
var checks := 0
var failed := 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error("CHECK FAILED: "+label)
	else: print("OK ",label)

func frames(n: int) -> void:
	for i in n: await get_tree().process_frame

func card(key: String) -> CardVisual:
	return c._add_card_to_hand(load("res://resources/letania/"+key+".tres"),0,true)

func ready_turn() -> void:
	for i in 1200:
		if c.fsm.current_state == CombatStateMachine.State.PLAYER_TURN: break
		await frames(1)
	await frames(15)
	check(c.is_player_turn,"turno del jugador")

func launch() -> void:
	c = load("res://scenes/combat/combat_prototype.tscn").instantiate()
	add_child(c)
	await ready_turn()

func _ready() -> void:
	if not OS.get_user_data_dir().contains("ValdrisValidation"):
		get_tree().quit(2)
		return
	run.call_deferred()

func run() -> void:
	Engine.time_scale = 20
	RunState.current_slot = 104
	ProgressionManager.load_progression(104)
	RunState.reset_run_state()
	check(not RunState.letania,"perfil clásico")
	var menu = load("res://scenes/ui/main_menu.tscn").instantiate()
	add_child(menu)
	menu._prepare_new_run()
	check(menu.profile.button_pressed and not RunState.pacto_grano,"selector inicial")
	menu.queue_free()
	await frames(4)
	check(RunState.current_deck.size()==13 and RunState.player_current_sanity==82,"inicio BV")
	RunState.current_enemy_path = "res://resources/enemies/el_cosechador.tres"
	await launch()
	check(c.energy==3 and c.bv.carga and c._get_live_hand_count()==5,"mano y carga")
	var a := card("avanzar")
	var g := card("golpe")
	var event := InputEventKey.new()
	event.keycode = KEY_F
	event.pressed = true
	get_viewport().push_input(event,true)
	check(c.bv.preparada and c.get_card_cost(a.card_data)==0,"F real")
	await c.play_card(a,null)
	check(c.bv.preparada and c.energy==3,"objetivo inválido")
	var hp: int = c.enemy.current_health
	await c.play_card(a,c.enemy)
	check(not c.bv.carga and c.energy==3 and hp-c.enemy.current_health==3,"Avanzar")
	await c.play_card(g,c.enemy)
	check(c.energy==2 and hp-c.enemy.current_health==12 and c.player_block==6,"cadena")
	c.sanity_manager.current_sanity = 42
	await c.play_card(card("plegaria"),c.player_visual)
	check(c.bv.recargada and c.bv.carga and c.bv.luz==1 and c.sanity_manager.current_sanity==50,"recarga en 50")
	check(c.bv.preparada,"Plegaria prepara sin F")
	c.toggle_letania()
	check(not c.bv.preparada and c.bv.carga,"F reserva la carga")
	c.toggle_letania()
	var rito := card("rito")
	var fodder := card("escudo")
	var pile: int = c.deck_manager.exhaust_pile.size()
	await c.play_card(rito,c.player_visual)
	check(c.bv.preparada and c.bv.ascua and c.deck_manager.exhaust_pile.size()==pile+1 and not is_instance_valid(fodder),"Rito no gasta carga")
	c.save_combat_state()
	check(RunState.save_run_to_slot(104)==OK,"guardar v3")
	c.queue_free()
	await frames(8)
	RunState.letania = false
	check(RunState.load_run_from_slot(104) and RunState.letania,"cargar perfil")
	await launch()
	check(c.combat_ui.ritual_layout.counters.text.contains("Ascua"),"HUD tras carga")
	check(c.bv.preparada and c.bv.ascua and c.bv.recargada and c.bv.ataques==2,"restaurar turno")
	var block: int = c.player_block
	await c.play_card(card("voto"),c.player_visual)
	check(c.player_block==block+9 and not c.bv.ascua and c.bv.luz==2,"Letanía y Voto")
	c.energy = 3
	c.sanity_manager.current_sanity = 75
	hp = c.enemy.current_health
	await c.play_card(card("juicio"),c.enemy)
	check(hp-c.enemy.current_health==15 and c.player_block==block+12 and c.bv.luz==0,"Juicio y Gracia")
	await c.play_card(card("plegaria"),c.player_visual)
	check(not c.bv.carga,"límite de recarga")
	c.sanity_manager.current_sanity = 55
	hp = c.player_current_health
	await c._on_end_turn_pressed()
	await ready_turn()
	check(c.sanity_manager.current_sanity==48 and c.player_strength==1 and hp-c.player_current_health==5,"penetración, drenaje y Rabia")
	c.sanity_manager.current_sanity = 18
	await c.discard_hand()
	var forced := card("escudo")
	c.energy = 3
	c.madness_impulse_resolved = false
	await c._play_random_card_free()
	await frames(3)
	check(not is_instance_valid(forced) and c.energy==2,"impulso pagado")
	RunState.aceptar_deuda_fc()
	RunState.aceptar_deuda_fc()
	RunState.player_current_health = 15
	check(RunState.current_deck.size()==14 and RestRules.healing()==11,"pacto único")
	c.queue_free()
	await frames(6)
	RunState.combat_state = {}
	RunState.player_current_sanity = 0
	await launch()
	check(not c.bv.carga and c.energy==3 and not c.deck_manager.madness_card_blocked_this_turn,"FC a cero")
	check(c.bv.bonus(load("res://resources/letania/golpe.tres"),0,1,0,false)==3,"primer ataque a 1")
	check(c.bv.bonus(load("res://resources/letania/golpe.tres"),0,1,0,true)==1,"primer ataque automático")
	check(c.bv.bonus(load("res://resources/letania/golpe.tres"),0,0,0,false)==0,"sin bono a cero")
	check(DamageRules.incoming(2,10,50,false).block==10,"ataque menor que el mínimo")
	check(DamageRules.incoming(24,30,50,false).block==11,"resto de bloqueo")
	check(not CardPoolManager.get_reward_cards(100,14).any(func(d): return d.has_tag("maldicion")),"sin maldiciones ordinarias")
	c.queue_free()
	await frames(8)
	AudioManager.stop_all()
	for player in AudioManager.get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream = null
	Engine.time_scale = 1
	await frames(30)
	print("LETANIA ",checks," checks, ",failed," fallos")
	get_tree().quit(1 if failed else 0)

