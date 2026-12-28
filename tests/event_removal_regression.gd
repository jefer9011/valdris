extends Node
var checks := 0
var failures: Array[String] = []
func check(ok: bool,message: String) -> void:
	checks += 1
	if not ok: failures.append(message);push_error("CHECK FAILED: "+message)
func frames(n: int = 15) -> void:
	for i in n: await get_tree().process_frame
func _ready() -> void:
	if not OS.get_user_data_dir().contains("ValdrisValidation"):get_tree().quit(2);return
	run.call_deferred()
func run() -> void:
	Engine.time_scale = 30
	ProgressionManager.load_progression(102);RunState.current_slot = 102;RunState.reset_run_state()
	var golpe := CardPoolManager.get_card("golpe_consagrado")
	var escudo := CardPoolManager.get_card("escudo_de_la_fe")
	RunState.current_deck.assign([golpe,golpe,escudo]);RunState.player_current_sanity = 45
	var ui := EventUI.new();add_child(ui)
	var data: EventData = load("res://resources/events/tablilla_olvido.tres")
	await ui.show_event(data);await frames()
	var sanity_before := RunState.player_current_sanity
	var choices_before := ui.options_container.get_child_count()
	ui._on_option_selected(data.options[0])
	await frames()
	var picker: DeckViewer = ui.get_node_or_null("EventRemovalPicker")
	check(picker != null and picker.visible,"Removal opens the deck selection overlay")
	check(RunState.current_deck.size() == 3 and RunState.player_current_sanity == sanity_before,"No random removal or cost before choosing")
	ui._on_option_selected(data.options[0]);await frames()
	check(ui.find_children("EventRemovalPicker","DeckViewer",false,false).size() == 1,"Repeated click cannot open a second selector")
	picker.close();await frames(80)
	check(not ui._resolution_claimed and RunState.current_deck.size() == 3,"Cancel restores event without removing a card")
	check(RunState.player_current_sanity == sanity_before,"Cancel costs no sanity")
	check(ui.options_container.get_child_count() == choices_before,"Cancel restores one copy of each option")
	ui._on_option_selected(data.options[0]);await frames()
	picker = ui.get_node("EventRemovalPicker")
	var selected: CardVisual
	for child in picker.grid_container.get_children():
		if child is CardVisual and child.base_card_data == golpe: selected = child;break
	check(selected != null and selected.card_data != selected.base_card_data,"Selector includes transformed cards at low sanity")
	var click := InputEventMouseButton.new();click.button_index = MOUSE_BUTTON_LEFT;click.pressed = true
	picker._on_card_gui_input(click,selected)
	picker._on_card_gui_input(click,selected)
	await frames(150)
	check(RunState.current_deck.size() == 2 and RunState.current_deck.count(golpe) == 1 and RunState.current_deck.has(escudo),"Chosen base card loses exactly one duplicate copy")
	check(RunState.player_current_sanity == sanity_before-5,"One confirmed choice charges exactly five sanity")
	check(ui._can_continue,"Event can continue after confirmed removal")
	check(RunState.save_run_to_slot(102) == OK and RunState.load_run_from_slot(102),"Removal persists through save and reload")
	check(RunState.current_deck.size() == 2 and RunState.current_deck.count(golpe) == 1,"Reload retains the chosen removal")
	ui.queue_free();await frames()
	Engine.time_scale = 1
	await AudioManager.prepare_shutdown()
	print("EVENT_REMOVAL_RESULT "+JSON.stringify({"checks":checks,"failures":failures}))
	get_tree().quit(0 if failures.is_empty() else 1)
