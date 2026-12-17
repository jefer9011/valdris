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
		e.device=9
		e.pressed=down
		Input.parse_input_event(e)
		await frames(2)
	await frames(n)
func photo(name):
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/private/tmp/v026/Leccion"+name+".png")
func goto(hand_key):
	for i in 6:
		if is_instance_valid(m.card) and m.card.card_data.resource_path.ends_with(hand_key+".tres"):return
		await key(JOY_BUTTON_DPAD_RIGHT)
	print("DEBUG Falta ",hand_key, " ",m.card.card_data.resource_path if m.card else "-")
func _ready():
	if not OS.get_user_data_dir().contains("ValdrisValidation"):get_tree().quit(2);return
	run.call_deferred()
func cast(id:String):
	await goto(id)
	await key(JOY_BUTTON_A,10)
	await key(JOY_BUTTON_A,24)
	for i in 90:
		if not c._action_in_progress:break
		await frames(1)
	print("DEBUG ",id," step ",c.lesson.step," block ",c.player_block," cordura ",c.sanity_manager.current_sanity," energy ",c.energy)
func endturn():
	var old=c.turn_count
	print("DEBUG paso ",old," ",c.lesson.step," HP ",c.player_current_health," intent ",c.enemy.active_intention()," block ",c.player_block)
	await c._on_end_turn_pressed()
	for i in 250:
		await frames(1)
		if c.turn_count>old and c.fsm.current_state==CombatStateMachine.State.PLAYER_TURN:break
	await frames(10)
func run():
	RunState.current_slot=3407
	RunState.reset_run_state()
	RunState.player_current_health=32
	RunState.save_run_to_slot()
	var file=SaveManager.get_run_path(3407)
	var before=FileAccess.get_sha256(file)
	var stats=ProgressionManager.stats.duplicate(true)
	var menu=load("res://scenes/ui/main_menu.tscn").instantiate()
	add_child(menu)
	await frames(32)
	await photo("Menu")
	menu.queue_free()
	await frames(3)
	RunState.begin_practice()
	seed(3407)
	c=load("res://scenes/combat/combat_prototype.tscn").instantiate()
	add_child(c)
	var filter=preload("res://tests/filtro34.gd").new()
	add_child(filter)
	m=c.get_node("Mando")
	await frames(100)
	check(c.lesson!=null,"inicio")
	await photo("Bienvenida")
	await key(JOY_BUTTON_A,10)
	await frames(16)
	await photo("Inicio")
	await c._on_end_turn_pressed()
	check(c.turn_count==1,"evitar fin prematuro")
	await key(JOY_BUTTON_RIGHT_SHOULDER,34)
	check(c.lesson.step==1,"lectura")
	await key(JOY_BUTTON_B,40)
	await goto("golpe")
	await key(JOY_BUTTON_X,26)
	await key(JOY_BUTTON_B,46)
	check(c.lesson.step==2,"inspección")
	await cast("golpe")
	check(c.lesson.step==3,"golpe")
	await frames(43)
	await photo("Escudo")
	await cast("escudo")
	check(c.player_block==9,"escudo")
	await frames(45)
	await photo("Fe")
	await key(JOY_BUTTON_Y,53)
	check(c.bv.preparada,"fe")
	await cast("cenizas")
	check(c.energy==1 and c.sanity_manager.current_sanity==73,"precio")
	await frames(42)
	await photo("Precio")
	await cast("golpe")
	check(c.enemy.get_intent_value(c.ring.intent(c.enemy))==20 and c.energy==0,"estocada reforzada")
	await frames(52)
	await endturn()
	check(c.turn_count==2 and c.lesson.step==8,"desafío")
	await frames(55)
	await photo("Desafio")
	var wound:bool="--herida" in OS.get_cmdline_user_args()
	await cast("escudo")
	if not wound:await cast("cenizas")
	await endturn()
	print("DEBUG fin ",c.lesson.step," lost ",c.lesson.lost," t ",c.turn_count," HP ",c.player_current_health," FSM ",c.fsm.current_state)
	check(c.lesson.finished and c.lesson.lost==(8 if wound else 5),"final")
	check(c.lesson.heading.text==("Una cicatriz que recordar" if wound else "Juramento cumplido"),"respuesta")
	await frames(65)
	await photo("Final")
	c.queue_free()
	await frames(4)
	check(not RunState.practice and RunState.player_current_health==32,"restaurar vida")
	check(FileAccess.get_sha256(file)==before,"guardar sin cambios")
	check(stats==ProgressionManager.stats,"estadísticas sin cambios")
	print("FIN ",errors)
	get_tree().quit(errors)
