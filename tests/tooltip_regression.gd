extends Node

var failures := 0
var battle

func check(ok:bool,label:String):
	if not ok:
		failures+=1
		push_error("UI064 "+label)

func frames(count:int):
	for n in count: await get_tree().process_frame

func capture(label:String,count:int):
	await get_tree().create_timer(maxf(UITokens.HOVER_DELAY_CARD, UITokens.HOVER_DELAY_SATELLITE) + .05).timeout
	await frames(3)
	print("view ",get_viewport().get_visible_rect(), " anchor ",TooltipManager.anchor.get_global_rect() if TooltipManager.anchor else Rect2())
	check(TooltipManager.panels.size()==count,label+" cantidad")
	for panel in TooltipManager.panels:
		print(label," ",panel.get_global_rect()," ",panel.get_node("%PrimaryText").get_parsed_text())
		check(get_viewport().get_visible_rect().grow(-15).encloses(panel.get_global_rect()),label+" fuera")
		for child in panel.find_children("*","Control",true,false):
			check(child.mouse_filter==Control.MOUSE_FILTER_IGNORE,label+" captura ratón")
		var limit := 338 if TooltipManager.data.kind=="card" else (340 if label=="relic" else 300)
		check(panel.size.x<=limit,label+" ancho")
		for other in TooltipManager.panels:
			if other!=panel: check(not panel.get_global_rect().intersects(other.get_global_rect()),label+" solapamiento")
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		var image := get_viewport().get_texture().get_image()
		image.save_png("user://"+str(image.get_width())+"-"+label+".png")
		print(ProjectSettings.globalize_path("user://"+str(image.get_width())+"-"+label+".png"))

func _ready():
	if not OS.get_user_data_dir().contains("ValdrisValidation"):
		get_tree().quit(2)
		return
	run.call_deferred()

func run():
	get_viewport().gui_disable_input = true
	get_window().size = Vector2i(1280,720)
	await frames(3)
	var text := KeywordRegistry.rich("Plegaria Menor · 1 de Fuerza · 50 % · 27 daño · Vulnerable · feudo")
	check(text.count("[color=")==5 and text.contains("50%") and text.contains("#D49C7E"),"semántica")
	check(text.contains("[color=#C2A15D]1 de Fuerza[/color]") and CombatPalette.state("strength")==UITokens.CAT_BUFF and UITokens.CAT_BUFF!=UITokens.CAT_FAITH,"Fuerza y Fe")
	check(text==KeywordRegistry.rich(text),"BBCode duplicado")
	RunState.current_slot=104
	ProgressionManager.load_progression(104)
	RunState.reset_run_state()
	var menu = load("res://scenes/ui/main_menu.tscn").instantiate()
	add_child(menu)
	menu._prepare_new_run()
	menu.queue_free()
	await frames(4)
	RunState.current_enemy_path="res://resources/umbral/interprete.tres"
	RelicManager.add_relic(load("res://resources/relics/candelabro_de_hastur.tres"))
	battle=load("res://scenes/combat/combat_prototype.tscn").instantiate()
	add_child(battle)
	for i in 900:
		if battle.is_player_turn: break
		await frames(1)
	await frames(70)
	var reading=battle.combat_ui.ritual_layout.reading
	reading.cursor=Vector2(-1,-1)
	battle.interpreter.word=2
	battle.interpreter.echo="Velo al cuello   ·   Neth   /   Sustraer   ·   6"
	reading.chips[0].grab_focus()
	await frames(16)
	check(not TooltipManager.data.primary.contains("Vael"),"traducción oculta")
	battle.sanity_manager.change_sanity(20-battle.sanity_manager.current_sanity)
	await capture("intent",1)
	check(TooltipManager.data.primary.count("Vael")==1,"Vael")
	reading.chips[0].release_focus()
	await frames(3)
	battle.player_visual._on_passive_hovered()
	await capture("passive",2)
	battle._clear_tooltips()
	for node in battle.player_visual.status_container.get_children():
		if node is StatusIconUI and node.status_type=="sanity":
			node._on_mouse_entered()
			await capture("ojo",3)
			node._on_mouse_exited()
			break
	for node in battle.find_children("*","Control",true,false):
		if node is RelicBar and node._icon_nodes.has("candelabro_de_hastur"):
			var icon=node._icon_nodes["candelabro_de_hastur"]
			icon.mouse_entered.emit()
			await capture("relic",2)
			icon.mouse_exited.emit()
			break
	var card=battle._add_card_to_hand(load("res://resources/cards/cuneiforme_de_sangre.tres"),0,true)
	await frames(45)
	var otra = battle.combat_ui.hand_container.get_child(0)
	otra._on_mouse_entered()
	check(TooltipManager.anchor == otra.visual_root,"primera carta en foco")
	await get_tree().create_timer(UITokens.HOVER_DELAY_CARD * .65).timeout
	check(TooltipManager.panels.is_empty(),"sin ayudas al recorrer la mano")
	card._on_mouse_entered()
	await get_tree().create_timer(UITokens.HOVER_DELAY_CARD * .65).timeout
	check(TooltipManager.panels.is_empty(),"cambiar de carta reinicia la espera")
	await capture("card",2)
	check(card.z_index==20 and card.visual_root.scale.is_equal_approx(UITokens.CARD_HOVER_SCALE),"hover")
	card._on_mouse_exited()
	await frames(12)
	check(TooltipManager.panels.is_empty(),"salida")
	for key in ["golpe","voto"]:
		var chosen = battle._add_card_to_hand(load("res://resources/letania/"+key+".tres"),0,true)
		await frames(38)
		chosen._on_mouse_entered()
		await capture(key,3 if key=="golpe" else 5)
		for item in TooltipManager.panels:
			check(item.position.x==TooltipManager.panels[0].position.x,"columna "+key)
		chosen._on_mouse_exited()
		await frames(10)
	await check_viewports()
	battle.queue_free()
	await frames(2)
	print("UI064 fallos ",failures)
	await AudioManager.prepare_shutdown()
	get_tree().quit(1 if failures else 0)

func check_viewports():
	for resolution in [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(2560,1440)]:
		var viewport := SubViewport.new()
		viewport.size = resolution
		viewport.size_2d_override = Vector2i(1920,1080)
		viewport.size_2d_override_stretch = true
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(viewport)
		var manager = preload("res://scripts/ui/tooltips/tooltip_manager.gd").new()
		viewport.add_child(manager)
		var point := Control.new()
		point.size = Vector2(40,40)
		viewport.add_child(point)
		var info := TooltipData.new("Letanía","Plegaria Menor prepara Convicción.",UITokens.CAT_FAITH,"passive")
		info.define("Convicción")
		manager.request(point,info)
		await get_tree().create_timer(UITokens.HOVER_DELAY_SATELLITE + .05).timeout
		await frames(3)
		check(manager.panels.size()==2,"satélite "+str(resolution))
		var view := viewport.get_visible_rect()
		for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN,Vector2.ONE]:
			point.position = corner*(view.size-point.size)
			await frames(3)
			for panel in manager.panels:
				check(view.grow(-15).encloses(panel.get_global_rect()),"margen "+str(resolution))
		print("UI064 viewport ",viewport.size," · ",view.size)
		viewport.queue_free()
		await frames(2)
