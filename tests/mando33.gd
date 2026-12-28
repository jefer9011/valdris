extends Node
var errors:=0
var c
var m
func check(ok,text):
	print("CHECK " if ok else "FAIL ",text)
	if not ok:errors+=1
func frames(n):
	for i in n:await get_tree().process_frame
func key(k:int,n:=5):
	for down in [true,false]:
		var e:=InputEventJoypadButton.new()
		e.button_index=k
		e.device=0
		e.pressed=down
		Input.parse_input_event(e)
		await frames(2)
	await frames(n)
func eje_visor(valores: Array):
	for valor in valores:
		var eje := InputEventJoypadMotion.new()
		eje.device = 0
		eje.axis = JOY_AXIS_LEFT_X
		eje.axis_value = valor
		Input.parse_input_event(eje)
		await frames(2)

func photo(name):
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/private/tmp/v026/Mando"+name+".png")
func goto(hand_key):
	for i in 6:
		if is_instance_valid(m.card) and m.card.card_data.resource_path.ends_with(hand_key+".tres"):return
		await key(JOY_BUTTON_DPAD_RIGHT)
	print("DEBUG Falta ",hand_key, " ",m.card.card_data.resource_path if m.card else "-")
func _ready():
	if not OS.get_user_data_dir().contains("ValdrisValidation"):get_tree().quit(2);return
	run.call_deferred()
func run():
	var menu=load("res://scenes/ui/main_menu.tscn").instantiate()
	add_child(menu)
	await frames(30)
	await key(JOY_BUTTON_RIGHT_SHOULDER,26)
	check(menu.get_node("Portada").variant==1,"portada")
	await key(JOY_BUTTON_A,26)
	check(menu.slot_container.visible,"archivo")
	await key(JOY_BUTTON_DPAD_DOWN,12)
	await photo("Archivo")
	await key(JOY_BUTTON_B,24)
	check(menu.main_container.visible,"volver")
	menu.queue_free()
	await frames(3)
	RunState.current_slot=3305
	ProgressionManager.load_progression(3305)
	RunState.reset_run_state()
	RunState.iniciar_letania()
	RunState.current_map=preload("res://scripts/map/verde.gd").generate(42)
	var map=load("res://scenes/map/map.tscn").instantiate()
	add_child(map)
	await frames(30)
	await key(JOY_BUTTON_RIGHT_SHOULDER,16)
	check(map._focused_node!=null and map._focused_node.is_available,"ruta")
	await photo("Mapa")
	await key(JOY_BUTTON_START,8)
	check(map.shell.modal.visible,"menú del mapa")
	await key(JOY_BUTTON_B,8)
	check(not map.shell.modal.visible,"cerrar mapa")
	map.queue_free()
	await frames(4)
	RunState.current_enemy_path="res://resources/umbral/jauria.tres"
	RunState.is_in_combat=true
	RunState.current_deck.clear()
	for k in ["golpe","golpe","escudo","escudo","golpe"]:RunState.current_deck.append(load("res://resources/letania/"+k+".tres"))
	seed(3301)
	c=load("res://scenes/combat/combat_prototype.tscn").instantiate()
	add_child(c)
	m=c.get_node("Mando")
	while c.fsm.current_state!=CombatStateMachine.State.PLAYER_TURN:await frames(1)
	await frames(24)
	await key(JOY_BUTTON_DPAD_RIGHT,18)
	check(is_instance_valid(m.card),"mano")
	var start_index=m.index
	for x in [.15,.85,.98,.0]:
		var stick:=InputEventJoypadMotion.new()
		stick.axis=JOY_AXIS_LEFT_X
		stick.axis_value=x
		Input.parse_input_event(stick)
		await frames(3)
	check(m.index==start_index+1,"stick y zona muerta")
	await key(JOY_BUTTON_X,20)
	check(c.combat_ui.detail_overlay.visible,"inspección")
	await photo("Inspeccion")
	var inicial: int = c.inspector.index
	var total: int = c.inspector.cards.size()
	await eje_visor([.12,.51,.67,.89,.94,.87,.46,.73,.88])
	await frames(35)
	await eje_visor([.98,.85,.77])
	check(c.inspector.index == (inicial+1)%total,"visor avanza una sola carta al mantener el stick")
	await eje_visor([.18,.83,.92,0.])
	check(c.inspector.index == (inicial+2)%total,"visor permite avanzar al volver al centro")
	await eje_visor([-.83,-.95,-.64,0.])
	check(c.inspector.index == (inicial+1)%total,"visor retrocede una sola carta")
	await key(JOY_BUTTON_DPAD_LEFT)
	check(c.inspector.index == inicial,"visor conserva cruceta")
	await key(JOY_BUTTON_B,10)
	await key(JOY_BUTTON_RIGHT_SHOULDER,18)
	check(m.reading.showing(),"intenciones")
	await photo("Intencion")
	c.player_visual.update_statuses(2,1)
	await frames(3)
	for i in 3:await key(JOY_BUTTON_RIGHT_SHOULDER,5)
	await frames(12)
	check(m.info is StatusIconUI and not c.active_tooltips.is_empty(),"estado")
	await photo("Estado")
	await key(JOY_BUTTON_B)
	await goto("golpe")
	var energy=c.energy
	var old=m.card
	await key(JOY_BUTTON_A,9)
	check(m.aim.size()==3,"tres objetivos")
	await key(JOY_BUTTON_DPAD_RIGHT,18)
	check(c.targeting_line.current_target==c.ring.members[1],"segundo sabueso")
	await photo("Apuntar")
	await key(JOY_BUTTON_B)
	check(not c.targeting_line.is_active and c.energy==energy and old==m.card,"cancelar")
	await key(JOY_BUTTON_A)
	await key(JOY_BUTTON_DPAD_RIGHT)
	var hp=c.ring.members[1].current_health
	await key(JOY_BUTTON_A,48)
	check(c.ring.members[1].current_health<hp,"daño al segundo")
	await goto("escudo")
	await key(JOY_BUTTON_A,16)
	check(c.targeting_line.current_target==c.player_visual,"Clea")
	await photo("Clea")
	await key(JOY_BUTTON_A,40)
	check(c.player_block>0,"bloqueo")
	await key(JOY_BUTTON_START,12)
	check(is_instance_valid(c._pause_menu),"pausa")
	await key(JOY_BUTTON_B,12)
	check(not is_instance_valid(c._pause_menu),"reanudar")
	var trigger:=InputEventJoypadMotion.new()
	trigger.axis=JOY_AXIS_TRIGGER_RIGHT
	trigger.axis_value=1.
	Input.parse_input_event(trigger)
	await frames(10)
	check(c._action_in_progress or not c.is_player_turn,"fin de turno")
	await frames(22)
	c.queue_free()
	await frames(6)
	RunState.reset_run_state()
	RunState.iniciar_letania()
	RunState.current_enemy_path="res://resources/umbral/testigo.tres"
	RunState.is_in_combat=true
	RunState.current_deck.clear()
	for k in 5:RunState.current_deck.append(load("res://resources/letania/golpe.tres"))
	c=load("res://scenes/combat/combat_prototype.tscn").instantiate()
	add_child(c)
	m=c.get_node("Mando")
	while c.fsm.current_state!=CombatStateMachine.State.PLAYER_TURN:await frames(1)
	await frames(22)
	await key(JOY_BUTTON_DPAD_RIGHT,8)
	await key(JOY_BUTTON_A,10)
	check(m.aim.size()==2,"dos objetivos del Testigo")
	if c.targeting_line.current_target!=c.witness:await key(JOY_BUTTON_DPAD_RIGHT,12)
	check(c.targeting_line.current_target==c.witness,"vínculo")
	await photo("Testigo")
	await key(JOY_BUTTON_A,42)
	check(c.witness.cut,"corte")
	var choices:Array[CardData]=[]
	for k in ["avanzar","egida","cera"]:choices.append(load("res://resources/letania/"+k+".tres"))
	c.results_ui.show_victory(choices,100,0,0,"Prueba de recompensas")
	await frames(24)
	await key(JOY_BUTTON_DPAD_UP,10)
	check(get_viewport().gui_get_focus_owner() is CardVisual,"foco recompensa")
	await key(JOY_BUTTON_X,12)
	check(c.combat_ui.detail_overlay.visible,"inspección de recompensa")
	await key(JOY_BUTTON_B,5)
	await key(JOY_BUTTON_A,12)
	check(c.results_ui.selected_card!=null,"elegir recompensa")
	c.queue_free()
	await frames(8)
	print("FIN ",errors)
	get_tree().quit(errors)
