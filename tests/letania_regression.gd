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
	check(RunState.current_deck.size()==13 and RunState.player_current_sanity==RunState.player_max_sanity,"inicio BV con cordura completa")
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
	# Sin penetración el bloqueo cubre el golpe: sin herida, la ronda cuesta 3 de cordura, no 7.
	check(c.sanity_manager.current_sanity==52 and c.player_strength==0 and hp-c.player_current_health==0,"bloqueo completo sin penetración ni Rabia")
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
	check(DamageRules.incoming(2,10,50,false,5).block==10,"golpe menor que su penetración")
	check(DamageRules.incoming(24,30,50,false,5).block==11,"resto de bloqueo con penetración")
	check(DamageRules.incoming(24,30,50,false).block==6 and DamageRules.incoming(24,30,50,false).lost==0,"golpe normal, el bloqueo lo cubre")
	var tajo:Dictionary=load("res://resources/umbral/palido.tres").intentions[1]
	check(DamageRules.intent_pierce(tajo)==5 and DamageRules.intent_pierce(load("res://resources/umbral/palido.tres").intentions[0])==0,"solo el Tajo rompe escudo")
	check(not CardPoolManager.get_reward_cards(100,14).any(func(d): return d.has_tag("maldicion")),"sin maldiciones ordinarias")
	var offer:Array[CardData]=preload("res://scripts/combat/votos.gd").offer(RunState.current_deck,3,77)
	var plain:=offer.duplicate()
	c._add_achievement_reward(offer,77)
	check(offer==plain,"sin logros no cambia la oferta")
	ProgressionManager.unlocked_cards.append("guardia_de_zigurats")
	c._add_achievement_reward(offer,77)
	check(offer[0]==plain[0] and offer[2].id=="guardia_de_zigurats","logro desbloqueado entra en la recompensa")
	var eco:Array[CardData]=preload("res://scripts/combat/votos.gd").offer(RunState.current_deck,4,77)
	c._add_achievement_reward(eco,77)
	check(eco[2].id=="guardia_de_zigurats" and eco[3].id.begins_with("bv_"),"la cuarta carta con precio no se sustituye")
	ProgressionManager.unlocked_cards.erase("guardia_de_zigurats")
	ProgressionManager.unlocked_cards.append_array(["muro_de_negacion","signo_amarillo","cera_de_los_palidos"])
	check(CardPoolManager.get_unlocked_achievement_cards().is_empty(),"sin transformaciones, maldiciones ni duplicados de bv_")
	for id in ["muro_de_negacion","signo_amarillo","cera_de_los_palidos"]: ProgressionManager.unlocked_cards.erase(id)
	c.energy = 3
	var guard_before: int = c.player_block
	var classic: CardVisual = c._add_card_to_hand(load("res://resources/cards/guardia_de_zigurats.tres"),0,true)
	await frames(2)
	await c.play_card(classic,c.player_visual)
	check(c.player_block==guard_before+14 and c.energy==1,"carta de logro jugable en el Anillo Verde")
	check(classic.folio and classic.folio.visible and not classic.content_layer.visible,"carta de logro con diseño de folio")
	ProgressionManager.unlocked_cards.append("muro_de_negacion_maldito")
	check(CardPoolManager.get_unlocked_achievement_cards().any(func(d): return d.id=="muro_de_negacion_maldito"),"Muro de Negación se ofrece como logro")
	ProgressionManager.unlocked_cards.erase("muro_de_negacion_maldito")
	var wall_block: int = c.player_block
	var wall_mind: int = c.sanity_manager.current_sanity
	var wall: CardVisual = c._add_card_to_hand(load("res://resources/cards/muro_de_negacion_maldito.tres"),0,true)
	await frames(2)
	await c.play_card(wall,c.player_visual)
	check(c.player_block==wall_block+(18 if wall_mind<50 else 12) and c.sanity_manager.current_sanity==maxi(0,wall_mind-6),"Muro de Negación bloquea y cobra cordura")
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

