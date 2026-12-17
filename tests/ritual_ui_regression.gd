extends Node
var checks := 0
var failures: Array[String] = []
var rendered := false
var capture_dir := ""
func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures.append(message)
		push_error("CHECK FAILED: " + message)
func frames(count: int = 16) -> void:
	for i in count: await get_tree().process_frame
func capture(name: String) -> void:
	if not rendered: return
	await frames(8)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(capture_dir.path_join(name+".png"))
func _ready() -> void:
	if not OS.get_user_data_dir().contains("ValdrisValidation"):
		get_tree().quit(2)
		return
	rendered = "--capture" in OS.get_cmdline_user_args()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-dir="): capture_dir = arg.trim_prefix("--capture-dir=")
	if rendered: DirAccess.make_dir_recursive_absolute(capture_dir)
	run.call_deferred()
func run() -> void:
	Engine.time_scale = 40.0
	RunState.player_current_sanity = 80
	RunState.player_current_health = 40
	RunState.player_max_health = 50
	var event := EventUI.new()
	add_child(event)
	await event.show_event(load("res://resources/events/el_pozo_de_voces.tres"))
	await frames(30)
	check(event.theme == RitualDesign.get_theme(), "Shared ritual theme")
	check(event._ornament.visible and event.illustration_rect.visible and event.illustration_rect.texture != null, "Augurios use original illustrations with ritual framing")
	check(event.options_container.get_child_count() == 4, "Three choices and decline remain available")
	for button in event.options_container.get_children():
		check(button is RitualChoiceButton and button.size.y >= 82, "Generous choice target")
		check(button._hint.visible and not button._hint.text.is_empty(), "Price is visible without hover")
		check(button.get_theme_stylebox("focus").border_width_left >= 2, "Visible keyboard focus")
		check(button._copy.get_combined_minimum_size().y + 24 <= button.size.y + 1, "Choice text fits target")
	check(event._panel.get_global_rect().end.x <= get_viewport().get_visible_rect().size.x, "Panel fits viewport")
	await capture("augurios-ritual")
	var first: RitualChoiceButton = event.options_container.get_child(0)
	first.grab_focus()
	await frames()
	check(event.consequence_label.text.contains("-8 Vida"), "Keyboard reveals consequence detail")
	await capture("augurios-foco")
	var original := event.description_label.text
	RunState.player_current_sanity = 0
	for i in 10: event._on_glitch_timeout()
	check(event.description_label.text == original and event._ornament.sanity == 0, "Low sanity changes decoration without corrupting text")
	await capture("augurios-cordura-cero")
	event.queue_free()
	await frames()
	event = EventUI.new()
	add_child(event)
	await event.show_event(load("res://resources/events/dados_del_destino.tres"))
	await frames(30)
	check(not event._options_scroll.visible and event.mini_game_container.size.y >= 360, "Game receives the narrative panel space")
	await capture("augurios-dados")
	event.queue_free()
	await frames()
	for resource in ["el_archivo_de_simbolos","ruleta_de_carcosa","tres_puertas_hali"]:
		event = EventUI.new()
		add_child(event)
		await event.show_event(load("res://resources/events/"+resource+".tres"))
		await frames(30)
		check(event.mini_game_container.size.y >= 360, "Game fits: " + resource)
		await capture("augurios-"+resource)
		event.queue_free()
		await frames()
	# Long content remains reachable through the options scroll.
	event = EventUI.new()
	add_child(event)
	var data := EventData.new()
	data.title = "La última representación del teatro de Hali"
	data.description = "Un escenario vacío espera una voz. ".repeat(15)
	for i in 20:
		var option := EventOptionData.new()
		option.option_text = "Aceptar el papel que las sombras han escrito para ti y cruzar el umbral"
		option.consequence_text = "Pierdes 12 de vida. Recuperas 20 de cordura. Obtienes una carta del archivo prohibido."
		data.options.append(option)
	await event.show_event(data)
	await frames(30)
	check(event._options_scroll.get_v_scroll_bar().max_value > event._options_scroll.size.y, "Long choices scroll instead of overflowing")
	await capture("augurios-texto-largo")
	event.queue_free()
	await frames()
	var modal := RewardModal.new()
	add_child(modal)
	modal.show_card(CardPoolManager.get_card("golpe_consagrado"))
	await frames(40)
	await capture("augurios-ofrenda")
	for node in modal.find_children("*", "Button", true, false):
		if node.text == "ACEPTAR": node.pressed.emit()
	await frames(40)
	modal.queue_free()
	await frames()
	modal = RewardModal.new()
	add_child(modal)
	var cards: Array[CardData] = [CardPoolManager.get_card("golpe_consagrado"),CardPoolManager.get_card("letania_de_cassilda"),CardPoolManager.get_card("cenizas_de_ur")]
	modal.show_reward(cards)
	await frames(40)
	await capture("augurios-elegir-recompensa")
	check(modal._skip_btn.get_theme_stylebox("focus").border_width_left == 2, "Reward skip has keyboard focus")
	modal.queue_free()
	await frames()
	AudioManager.stop_all()
	for player in AudioManager._players: player.stream = null
	AudioManager._sounds.clear()
	AudioManager._sfx_variants.clear()
	AudioManager._external_cache.clear()
	Engine.time_scale = 1.0
	await frames(30)
	print("RITUAL_UI_RESULT ",JSON.stringify({"checks":checks,"failures":failures}))
	get_tree().quit(0 if failures.is_empty() else 1)
