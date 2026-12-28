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
func _ready():
	if not OS.get_user_data_dir().contains("ValdrisValidation"):get_tree().quit(2);return
	run.call_deferred()
func run():
	RunState.current_slot=3407
	RunState.reset_run_state()
	RunState.player_current_health=32
	RunState.begin_practice()
	seed(3407)
	c=load("res://scenes/combat/combat_prototype.tscn").instantiate()
	add_child(c)
	var filter=preload("res://tests/filtro34.gd").new()
	add_child(filter)
	m=c.get_node("Mando")
	await frames(100)
	await key(JOY_BUTTON_A,10)
	var r=c.results_ui
	var cards:Array[CardData]=[]
	for item in c.combat_ui.hand_container.get_children():
		if item is CardVisual:cards.append(item.card_data)
	r.show_victory(cards,100,0,0)
	await frames(24)
	var row=r.cards_container
	check(not row.get_child(0).has_focus(),"oferta sin preselección")
	await key(JOY_BUTTON_A)
	check(row.get_child(0).has_focus() and not r.selected_card,"primer toque enfoca")
	await key(JOY_BUTTON_DPAD_RIGHT)
	check(row.get_child(1).has_focus(),"derecha")
	await key(JOY_BUTTON_DPAD_DOWN)
	check(r.skip_btn.has_focus(),"omitir")
	await key(JOY_BUTTON_DPAD_UP)
	await key(JOY_BUTTON_A)
	check(r.selected_card!=null and not r.skip_btn.visible,"elegir una carta cierra la oferta")
	var elegida=r.selected_card
	await key(JOY_BUTTON_A)
	check(r.selected_card==elegida,"no duplica la recompensa")
	c.queue_free()
	await frames(4)
	var relics=preload("res://scripts/ui/relic_selection_ui.gd").new()
	add_child(relics)
	relics.show_modal("elite")
	await frames(25)
	check(not relics._relic_container.get_child(0)._select_btn.has_focus(),"reliquias sin preselección")
	await key(JOY_BUTTON_A)
	check(relics._relic_container.get_child(0)._select_btn.has_focus() and not relics._decision_taken,"foco reliquia")
	await key(JOY_BUTTON_DPAD_RIGHT)
	check(relics._relic_container.get_child(1)._select_btn.has_focus(),"navegar reliquias")
	await key(JOY_BUTTON_A)
	check(relics._decision_taken and relics._selected_relic!=null,"recoger reliquia")
	print("FIN ",errors)
	get_tree().quit(errors)
