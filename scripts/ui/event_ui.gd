class_name EventUI
extends ColorRect

## UI controller for the Sala de Augurios narrative event room.
## All layout is built programmatically in _build_ui() to keep the .tscn minimal.

signal event_finished
var _audio_return_context := ""
var _event_audio_context := ""

const RESCUE_SUMMARY_SCENE = preload("res://scenes/ui/rescue_summary_ui.tscn")

# Node references — assigned in _build_ui()
var illustration_rect: TextureRect
var flavor_banner: Label
var title_label: Label
var description_label: RichTextLabel
var consequence_label: RichTextLabel
var cartas_citadas:Dictionary={}
var consulta

func _enlace_carta(data:CardData)->String:
	var key=str(data.get_instance_id())
	cartas_citadas[key]=data
	return "[url=%s]%s[/url]"%[key,data.card_name]

var mini_game_container: Control
var options_container: VBoxContainer
var _panel: PanelContainer
var _ornament: RitualOrnament
var _state_label: Label
var _consequence_frame: PanelContainer
var _options_scroll: ScrollContainer
var _left_col: VBoxContainer

var _resolution_claimed: bool = false
var _can_continue: bool = false
var _closing: bool = false
var _defeat_continuing: bool = false

var _current_event: EventData
var _is_typing: bool = false
signal typing_ended(completed: bool)
var _type_tween: Tween
var _glitch_timer: Timer
var _original_description: String = ""
var _original_title: String = ""


func _ready() -> void:
	_build_ui()
	visible = false
	modulate.a = 0.0

	_glitch_timer = Timer.new()
	_glitch_timer.wait_time = 0.5
	_glitch_timer.autostart = true
	_glitch_timer.timeout.connect(_on_glitch_timeout)
	add_child(_glitch_timer)

	gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and _is_typing:
			_skip_typing()
	)


func _build_ui() -> void:
	theme = RitualDesign.get_theme()
	color = Color(0.025, 0.035, 0.03, 0.96)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_panel = PanelContainer.new()
	_panel.name = "RitualEventPanel"
	_panel.anchor_left = 0.055
	_panel.anchor_top = 0.065
	_panel.anchor_right = 0.945
	_panel.anchor_bottom = 0.935
	add_child(_panel)
	var margin := MarginContainer.new()
	for side in ["left","right"]: margin.add_theme_constant_override("margin_"+side, 38)
	for side in ["top","bottom"]: margin.add_theme_constant_override("margin_"+side, 28)
	_panel.add_child(margin)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 22)
	margin.add_child(content)
	var masthead := HBoxContainer.new()
	masthead.add_theme_constant_override("separation", 16)
	content.add_child(masthead)
	var room := RitualDesign.label("S A L A   D E   A U G U R I O S", 16, RitualDesign.GOLD)
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	masthead.add_child(room)
	preload("res://scripts/ui/ritual/pulso.gd").fila(masthead,["vida","cordura","oro"] if RunState.letania else ["vida","cordura"])
	_state_label = RitualDesign.label("UNA ELECCIÓN · UN PRECIO", 13, RitualDesign.MUTED)
	masthead.add_child(_state_label)
	content.add_child(_ritual_rule())
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 42)
	content.add_child(body)
	_left_col = VBoxContainer.new()
	_left_col.custom_minimum_size.x = 300
	_left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_left_col.size_flags_stretch_ratio = 0.85
	_left_col.add_theme_constant_override("separation", 16)
	body.add_child(_left_col)
	var plate := PanelContainer.new()
	plate.size_flags_vertical = Control.SIZE_EXPAND_FILL
	plate.add_theme_stylebox_override("panel", RitualDesign.box(Color("#141914"), Color("#3C4537"), 1, 16))
	_left_col.add_child(plate)
	_ornament = RitualOrnament.new()
	plate.add_child(_ornament)
	illustration_rect = TextureRect.new()
	illustration_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	illustration_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	illustration_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(illustration_rect)
	flavor_banner = RitualDesign.label("EL UMBRAL PERMANECE ABIERTO", 13, RitualDesign.MUTED)
	flavor_banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	flavor_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_left_col.add_child(flavor_banner)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_stretch_ratio = 1.5
	right.add_theme_constant_override("separation", 16)
	body.add_child(right)
	title_label = RitualDesign.label("", 38, RitualDesign.IVORY, true)
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(title_label)
	description_label = RichTextLabel.new()
	description_label.bbcode_enabled = true
	description_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	description_label.custom_minimum_size.y = 105
	description_label.add_theme_font_size_override("normal_font_size", 20)
	description_label.add_theme_constant_override("line_separation", 9)
	description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(description_label)
	_consequence_frame = PanelContainer.new()
	_consequence_frame.add_theme_stylebox_override("panel", RitualDesign.box(Color("#1D221B"), Color("#414A39"), 1, 12))
	right.add_child(_consequence_frame)
	consequence_label = RichTextLabel.new()
	consequence_label.bbcode_enabled = true
	consequence_label.custom_minimum_size.y = 40
	consequence_label.add_theme_font_size_override("normal_font_size", 16)
	consequence_label.add_theme_color_override("default_color", RitualDesign.MUTED)
	_consequence_frame.add_child(consequence_label)
	consulta=preload("res://scripts/ui/ritual/carta_citada.gd").crear(consequence_label)
	consequence_label.meta_hover_started.connect(func(key):consulta.mostrar(cartas_citadas.get(key),true))
	consequence_label.meta_hover_ended.connect(func(_key):consulta.hide())
	consequence_label.mouse_exited.connect(consulta.hide)
	mini_game_container = Control.new()
	mini_game_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_child(mini_game_container)
	_options_scroll = ScrollContainer.new()
	_options_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_options_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_options_scroll.size_flags_stretch_ratio = 2.3
	_options_scroll.custom_minimum_size.y = 260
	right.add_child(_options_scroll)
	options_container = VBoxContainer.new()
	options_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options_container.add_theme_constant_override("separation", 10)
	_options_scroll.add_child(options_container)
	content.add_child(_ritual_rule())
	var footer := HBoxContainer.new()
	content.add_child(footer)
	var warning := RitualDesign.label("LAS SOMBRAS TOMAN NOTA DE TU ELECCIÓN", 12, RitualDesign.MUTED)
	warning.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(warning)
	footer.add_child(RitualDesign.label("TAB  Elegir     ENTER  Confirmar", 12, RitualDesign.MUTED))
	var trim := RitualOrnament.new()
	trim.compact = true
	_panel.add_child(trim)

func _ritual_rule() -> ColorRect:
	var rule := ColorRect.new()
	rule.custom_minimum_size.y = 1
	rule.color = Color("#494434")
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rule


func show_event(event: EventData) -> void:
	_restore_event_audio()
	if event.music_mood != EventData.MusicMood.INHERIT:
		_audio_return_context = AudioManager.current_context
		_event_audio_context = "quiet_event" if event.music_mood == EventData.MusicMood.QUIET else "special_event"
		AudioManager.set_context(_event_audio_context)
	_resolution_claimed = false
	_can_continue = false
	_closing = false
	_defeat_continuing = false
	AudioManager.play("lore_reveal")
	cartas_citadas.clear()
	_current_event = event
	_left_col.visible = true
	_options_scroll.visible = true
	_consequence_frame.visible = true
	_state_label.text = "UNA ELECCIÓN · UN PRECIO"
	_ornament.sanity = RunState.player_current_sanity
	description_label.add_theme_color_override("default_color", RitualDesign.IVORY)
	description_label.add_theme_font_size_override("normal_font_size", 20)
	visible = true
	consequence_label.text = ""

	# Clear previous mini-game children
	for child in mini_game_container.get_children():
		child.queue_free()

	# Title
	_original_title = event.title
	title_label.text = _original_title

	# Illustration
	if event.illustration:
		illustration_rect.texture = event.illustration
		illustration_rect.visible = true
	else:
		illustration_rect.visible = false

	# Flavor banner (use madness_description as flavor if no dedicated field)
	flavor_banner.text = "NO TODO LO QUE RESPONDE DESEA SER ESCUCHADO"

	# Pick description based on sanity
	var text = event.description
	if RunState.player_current_sanity < 25 and event.madness_description != "":
		text = event.madness_description

	_original_description = text
	description_label.text = text

	# Clear old options
	for child in options_container.get_children():
		child.queue_free()

	# Fade in
	var tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUINT)
	tween.tween_property(self, "modulate:a", 1.0, 0.4)

	if not await _type_text(text): return

	if _current_event.mini_game_type != "":
		_show_mini_game()
	else:
		_show_options()


# ── TYPING ANIMATION ──────────────────────────────────────────────────────────

func _type_text(text: String) -> bool:
	_end_typing(false)
	_is_typing = true
	description_label.visible_characters = 0
	_type_tween = create_tween()
	_type_tween.tween_property(description_label, "visible_characters", text.length(), text.length() * 0.02)
	_type_tween.finished.connect(_end_typing.bind(true), CONNECT_ONE_SHOT)
	return await typing_ended


func _end_typing(completed: bool) -> void:
	if not _is_typing: return
	_is_typing = false
	if _type_tween and _type_tween.is_valid(): _type_tween.kill()
	_type_tween = null
	if completed: description_label.visible_characters = -1
	# kill() no emite finished. Despertar también a quien espera al salir.
	typing_ended.emit(completed)


func _skip_typing() -> void:
	_end_typing(true)


# ── OPTIONS ───────────────────────────────────────────────────────────────────

func _show_options() -> void:
	for child in options_container.get_children():
		options_container.remove_child(child)
		child.queue_free()
	for option in _current_event.options:
		if _check_requirements(option):
			_create_option_button(option)

	# Al final, siempre con un escape: rechazar el augurio
	_create_decline_button()
	_update_consequence_text("")


func _check_requirements(option: EventOptionData) -> bool:
	var reqs = option.requirements
	if reqs.is_empty(): return true
	if reqs.has("sanity_below") and RunState.player_current_sanity >= reqs["sanity_below"]:
		return false
	if reqs.has("sanity_above") and RunState.player_current_sanity <= reqs["sanity_above"]:
		return false
	return true


func _owns_option_relic(option: EventOptionData) -> bool:
	if not option.effects.has("add_relic"): return false
	var relic := load(str(option.effects.add_relic)) as RelicData
	return relic != null and RelicManager.has_relic(relic.id)

func _create_option_button(option: EventOptionData) -> Button:
	var btn := RitualChoiceButton.new()
	var owned := _owns_option_relic(option)
	btn.setup(option.option_text, "Ya posees esta reliquia." if owned else option.consequence_text, "%02d" % (options_container.get_child_count()+1))
	if not owned:btn.recursos(option.effects)
	btn.disabled = owned
	btn.mouse_entered.connect(func(): _update_consequence_text(option.consequence_text))
	btn.focus_entered.connect(func(): _update_consequence_text(option.consequence_text))
	btn.mouse_exited.connect(func(): _update_consequence_text(""))
	btn.focus_exited.connect(func(): _update_consequence_text(""))
	btn.pressed.connect(func(): _on_option_selected(option))
	options_container.add_child(btn)
	for efecto in ["add_card","add_curse"]:
		var ruta=str(option.effects.get(efecto,""))
		if ruta.is_empty() or not ResourceLoader.exists(ruta):continue
		var data=load(ruta) as CardData
		if data and data.card_name in (option.option_text+" "+option.consequence_text):
			preload("res://scripts/ui/ritual/carta_citada.gd").asociar(btn,data)
			break
	return btn

func _update_consequence_text(text: String) -> void:
	if _resolution_claimed: return
	consequence_label.text = "[b]EL PRECIO[/b]  ·  " + KeywordRegistry.rich(text) if not text.is_empty() else "Cada decisión deja una marca. Su precio figura bajo la opción."


# ── MINI-GAME DISPATCH ────────────────────────────────────────────────────────

func _activate_game_layout() -> void:
	_options_scroll.visible = false
	_consequence_frame.visible = false
	_left_col.visible = false
	description_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	description_label.custom_minimum_size = Vector2(0, 0)
	mini_game_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mini_game_container.custom_minimum_size = Vector2(0, 360)


func _show_mini_game() -> void:
	_activate_game_layout()
	var controller = MiniGameController.new()
	mini_game_container.add_child(controller)
	controller.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	controller.setup(_current_event)
	controller.mini_game_finished.connect(_on_mini_game_finished)


func _on_mini_game_finished(outcome: String, effects: Dictionary) -> void:
	if not _claim_resolution(): return
	for child in mini_game_container.get_children():
		child.queue_free()
	_options_scroll.visible = true
	_consequence_frame.visible = true
	mini_game_container.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	mini_game_container.custom_minimum_size = Vector2(0, 0)
	description_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	description_label.custom_minimum_size = Vector2(0, 100)
	_left_col.visible = true

	await _apply_effects(effects)

	if RunState.player_current_health <= 0:
		await _show_defeat_from_event()
		return

	# Find matching option for twist text and net effect direction
	var matched_opt: EventOptionData = null
	for opt in _current_event.options:
		if opt.mini_game_outcome == outcome:
			matched_opt = opt
			break

	var net := 0
	if matched_opt:
		for key in matched_opt.effects:
			if key in ["hp", "sanity", "max_sanity"]:
				net += matched_opt.effects[key]

	var announce: String
	var announce_color: Color
	if net > 0:
		announce = "⚔   VICTORIA   ⚔"
		announce_color = Color("#C8A84B")
	elif net < 0:
		announce = "✗   DERROTA   ✗"
		announce_color = Color("#CC4444")
	else:
		announce = "⊘   EMPATE   ⊘"
		announce_color = Color("#8A7A5A")

	description_label.add_theme_font_size_override("normal_font_size", 30)
	description_label.add_theme_color_override("default_color", announce_color)
	description_label.text = "[center]%s[/center]" % announce
	description_label.modulate.a = 0.0
	var at = create_tween()
	at.tween_property(description_label, "modulate:a", 1.0, 0.3)
	await get_tree().create_timer(1.4).timeout

	description_label.add_theme_font_size_override("normal_font_size", 20)
	description_label.add_theme_color_override("default_color", RitualDesign.IVORY)
	description_label.modulate.a = 1.0

	var twist = "Las sombras toman nota de tu elección."
	if matched_opt:
		twist = matched_opt.hidden_twist

	_original_description = twist
	description_label.text = twist
	if not await _type_text(twist): return
	_show_continue_button()


## Se reserva antes del primer await: las animaciones no pueden repetir la entrega.
func _claim_resolution() -> bool:
	if _resolution_claimed or _closing or not _current_event: return false
	_resolution_claimed = true
	_state_label.text = "PACTO SELLADO"
	_disable_buttons(options_container)
	_disable_buttons(mini_game_container)
	return true

func _disable_buttons(parent: Node) -> void:
	for child in parent.get_children():
		if child is BaseButton:
			child.disabled = true
			child.release_focus()
		_disable_buttons(child)


# ── OPTION RESOLUTION ─────────────────────────────────────────────────────────

func _on_option_selected(option: EventOptionData) -> void:
	if _owns_option_relic(option): return
	if not _current_event or not _current_event.options.has(option) or not _check_requirements(option): return
	if not _claim_resolution(): return
	AudioManager.play("button_click")
	consequence_label.text = ""

	if not await _apply_effects(option.effects):
		_resolution_claimed = false
		_state_label.text = "UNA ELECCIÓN · UN PRECIO"
		_show_options()
		return

	if RunState.player_current_health <= 0:
		await _show_defeat_from_event()
		return

	for child in options_container.get_children():
		child.queue_free()

	var resolution_text = option.hidden_twist
	if resolution_text == "":
		resolution_text = "Has tomado tu decisión. Las sombras toman nota."

	_original_description = resolution_text
	description_label.text = resolution_text
	if not await _type_text(resolution_text): return
	_show_continue_button()


func _show_continue_button() -> void:
	_can_continue = true
	var btn := Button.new()
	btn.text = "CONTINUAR"
	btn.theme_type_variation = "RitualPrimary"
	btn.custom_minimum_size.y = 54
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.pressed.connect(_close_event)
	options_container.add_child(btn)


func _close_event() -> void:
	if not _can_continue or _closing: return
	_closing = true
	_can_continue = false
	_disable_buttons(options_container)
	var retorno=preload("res://scripts/ui/ritual/umbral.gd")
	await retorno.enrollar()
	visible = false
	_restore_event_audio()
	event_finished.emit()
	retorno.desplegar()


# ── RECHAZAR EL AUGURIO ────────────────────────────────────────────────────────

## Añade el botón de escape. El castigo aplica la cascada:
## reliquia aleatoria → 15% de vida máxima → carta aleatoria.
func _create_decline_button() -> void:
	var btn := RitualChoiceButton.new()
	var price := "Dejas una reliquia para poder marcharte."
	if RelicManager.active_relics.is_empty():
		price = "Sacrificas un 15 % de tu vida máxima."
		if int(RunState.player_max_health * 0.85) < 1:
			price = "Olvidas una carta de tu mazo." if not RunState.current_deck.is_empty() else "Las sombras te dejan partir."
	btn.setup("Rechazar el augurio", price, "×", true)
	if RelicManager.active_relics.is_empty() and int(RunState.player_max_health*.85)>=1:btn.recursos({"max_hp":true})
	btn.pressed.connect(_on_decline_pressed)
	options_container.add_child(btn)


func _on_decline_pressed() -> void:
	if not _claim_resolution(): return
	AudioManager.play("button_click")
	consequence_label.text = ""

	var penalty_text := _apply_decline_penalty()

	for child in options_container.get_children():
		child.queue_free()

	_original_description = penalty_text
	description_label.text = _original_description
	if not await _type_text(_original_description): return
	_show_continue_button()


## Aplica la cascada de castigo y devuelve el texto narrativo del resultado.
func _apply_decline_penalty() -> String:
	# 1) Perder una reliquia al azar si se tiene alguna.
	if not RelicManager.active_relics.is_empty():
		var relic = RelicManager.active_relics[randi() % RelicManager.active_relics.size()]
		RelicManager.remove_relic(relic.id)
		RunState.save_run_to_slot()
		return "[color=#CC4444]Has abandonado la reliquia %s en el umbral para desviar la mirada de las sombras.[/color]" % relic.relic_name

	# 2) Sacrificar 15% de la vida máxima (reducción permanente).
	var new_max: int = int(RunState.player_max_health * 0.85)
	if new_max >= 1:
		AudioManager.pulso("herida")
		RunState.player_max_health = new_max
		RunState.player_current_health = min(RunState.player_current_health, new_max)
		RunState.save_run_to_slot()
		return "[color=#CC4444]Has dejado un fragmento de ti en el umbral. Vida máxima: %d.[/color]" % new_max

	# 3) Perder una carta aleatoria del mazo.
	if not RunState.current_deck.is_empty():
		var idx = randi() % RunState.current_deck.size()
		var card = RunState.current_deck.pop_at(idx)
		RunState.save_run_to_slot()
		return "[color=#CC4444]Has olvidado la carta %s, y con ello la sombra te deja partir.[/color]" % card.card_name

	return "[color=#8A7A5A]Sin nada que ofrecer, las sombras te dejan partir... por ahora.[/color]"


# ── DERROTA DESDE EVENTO ───────────────────────────────────────────────────────

## Se llama cuando un efecto del evento lleva la vida del jugador a 0.
## Muestra el texto de muerte y un botón que cierra la run (igual que en combate).
func _show_defeat_from_event() -> void:
	if preload("res://scripts/map/verde.gd").green():
		AudioManager.run_defeat()
	else:
		AudioManager.play("defeat")
	for child in options_container.get_children():
		child.queue_free()

	description_label.add_theme_color_override("default_color", Color("#CC4444"))
	_original_description = "La sangre abandona tus venas. Las sombras te reclaman y tu viaje por Valdris termina aquí."
	description_label.text = _original_description
	if not await _type_text(_original_description): return

	var btn := Button.new()
	btn.text = "CONTINUAR"
	btn.theme_type_variation = "RitualDanger"
	btn.custom_minimum_size.y = 54
	btn.pressed.connect(_on_event_defeat_continue)
	options_container.add_child(btn)


## Cierra la run tras morir en un evento: cuenta la derrota, consolida logros
## y vuelve al menú principal (mismo flujo que morir en combate).
func _on_event_defeat_continue() -> void:
	if _defeat_continuing: return
	_defeat_continuing = true
	_disable_buttons(options_container)
	ProgressionManager.add_stat("runs_failed", 1)
	RunState.finish_metrics("event_defeat")
	ProgressionManager.finalize_run()

	if not ProgressionManager.session_achievements.is_empty():
		AudioManager.open_rescues()
		AudioManager.folio("volver",.86)
		var summary = RESCUE_SUMMARY_SCENE.instantiate()
		add_child(summary)
		summary.show_summary(ProgressionManager.session_achievements)
		await summary.closed
		summary.queue_free()
		ProgressionManager.reset_session()

	RunState.reset_run_state()
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")


# ── EFFECTS ───────────────────────────────────────────────────────────────────

func _choose_removals(count: int) -> Array[CardData]:
	var chosen: Array[CardData] = []
	var remaining: Array[CardData] = RunState.current_deck.duplicate()
	for index in mini(count,remaining.size()):
		var picker: DeckViewer = preload("res://scenes/ui/deck_viewer.tscn").instantiate()
		picker.name = "EventRemovalPicker"
		add_child(picker)
		var selection: Array[CardData] = []
		picker.card_selected.connect(func(card: CardData): selection.append(card))
		var sanity := RunState.player_current_sanity
		var threshold := 0 if sanity >= 75 else (1 if sanity >= 50 else (2 if sanity >= 25 else 3))
		picker.open(remaining,sanity,threshold,0,"Elige la carta que olvidarás (%d/%d)" % [index+1,mini(count,remaining.size()+chosen.size())],"selection")
		await picker.closed
		picker.queue_free()
		if selection.is_empty(): return []
		var card := selection[0]
		if not remaining.has(card): return []
		chosen.append(card)
		remaining.erase(card)
	return chosen

func _apply_effects(effects: Dictionary) -> bool:
	if effects.is_empty(): return true
	var removals: Array[CardData] = []
	var remove_count := mini(maxi(0,int(effects.get("remove_card",0))),RunState.current_deck.size())
	if remove_count > 0:
		removals = await _choose_removals(remove_count)
		if removals.size() != remove_count: return false


	# Pre-load cards/curses so we can name them in the summary and show modals after commit.
	var relics_to_notify: Array[RelicData] = []
	var cards_to_notify: Array = []  # [[CardData, bool is_curse], ...]

	var summary_parts: Array[String] = []
	for key in effects.keys():
		var val = effects[key]
		match key:
			"hp":
				var sign_str: String = "+" if val >= 0 else ""
				summary_parts.append("[color=#FF897E]Vida %s%d[/color]" % [sign_str, val])
			"max_hp":
				var sign_str: String = "+" if val >= 0 else ""
				summary_parts.append("[color=#FF897E]Vida máx %s%d[/color]" % [sign_str, val])
			"sanity":
				var sign_str: String = "+" if val >= 0 else ""
				summary_parts.append("[color=#D6A5FF]Cordura %s%d[/color]" % [sign_str, val])
			"max_sanity":
				var sign_str: String = "+" if val >= 0 else ""
				summary_parts.append("[color=#D6A5FF]Cordura máx %s%d[/color]" % [sign_str, val])
			"strength":
				var sign_str: String = "+" if val >= 0 else ""
				summary_parts.append("[color=#C8A84B]Fuerza %s%d[/color]" % [sign_str, val])
			"add_card":
				if FileAccess.file_exists(val):
					var card := load(val) as CardData
					if card:
						summary_parts.append("[color=#85B7EB]+1 carta: %s[/color]" % _enlace_carta(card))
						cards_to_notify.append([card, false])
					else:
						push_error("EVENTO: No es CardData: " + val)
				else:
					push_error("EVENTO: Carta no existe: " + val)
			"add_curse":
				if FileAccess.file_exists(val):
					var card := load(val) as CardData
					if card:
						summary_parts.append("[color=#CC4444]MALDICIÓN: %s[/color]" % _enlace_carta(card))
						cards_to_notify.append([card, true])
					else:
						push_error("EVENTO: No es CardData (maldición): " + val)
				else:
					push_error("EVENTO: Carta maldición no existe: " + val)
			"add_relic":
				var relic := load(str(val)) as RelicData
				if relic and not RelicManager.has_relic(relic.id):
					summary_parts.append("[color=#C8AC69]Reliquia: %s[/color]" % relic.relic_name)
					relics_to_notify.append(relic)
				elif relic:
					summary_parts.append("Ya posees " + relic.relic_name)
			"remove_card":
				summary_parts.append("[color=#CC4444]Olvidas: %s[/color]" % ", ".join(removals.map(func(card): return _enlace_carta(card))))

	if not summary_parts.is_empty():
		consequence_label.text = "[center]%s[/center]" % "  |  ".join(summary_parts)
		consequence_label.modulate.a = 0.0
		var tw_in := create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUINT)
		tw_in.tween_property(consequence_label, "modulate:a", 1.0, 0.2)
		await get_tree().create_timer(1.2).timeout
		var tw_out := create_tween().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
		tw_out.tween_property(consequence_label, "modulate:a", 0.0, 0.2)
		await tw_out.finished
		consequence_label.text = ""
		consequence_label.modulate.a = 1.0

	var vida_previa:=RunState.player_current_health
	var mente_previa:=RunState.player_current_sanity
	# Commit numeric and deck effects to RunState
	for key in effects.keys():
		var val = effects[key]
		match key:
			"hp":
				RunState.player_current_health = clamp(
					RunState.player_current_health + val, 0, RunState.player_max_health)
			"max_hp":
				RunState.player_max_health += val
				RunState.player_current_health = clamp(
					RunState.player_current_health, 0, RunState.player_max_health)
			"sanity":
				RunState.player_current_sanity = clamp(
					RunState.player_current_sanity + val, 0, RunState.player_max_sanity)
			"max_sanity":
				RunState.player_max_sanity += val
				RunState.player_current_sanity = clamp(
					RunState.player_current_sanity, 0, RunState.player_max_sanity)
			"strength":
				RunState.pending_strength_bonus += val
			"add_card", "add_curse":
				if FileAccess.file_exists(val):
					var card = load(val)
					if card is CardData:
						RunState.current_deck.append(card)
			"remove_card":
				for card in removals:
					RunState.current_deck.erase(card)

	AudioManager.cambios(RunState.player_current_health-vida_previa,RunState.player_current_sanity-mente_previa)
	for relic in relics_to_notify:
		RelicManager.add_relic(relic)
	RunState.save_run_to_slot()

	for relic in relics_to_notify:
		var modal := RewardModal.new()
		add_child(modal)
		await modal.show_relic(relic)
		modal.queue_free()

	# Show full-screen notification modal for each card or curse received
	for entry in cards_to_notify:
		await _show_card_modal(entry[0], entry[1])

	return true

func _show_card_modal(card: CardData, is_curse: bool) -> void:
	var modal := RewardModal.new()
	add_child(modal)
	await modal.show_card(card, is_curse)
	modal.queue_free()


# ── GLITCH SYSTEM ─────────────────────────────────────────────────────────────

func _on_glitch_timeout() -> void:
	if visible and _ornament:
		_ornament.sanity = RunState.player_current_sanity

func _restore_event_audio() -> void:
	if not _event_audio_context.is_empty() and AudioManager.current_context == _event_audio_context:
		AudioManager.set_context(_audio_return_context if not _audio_return_context.is_empty() else "map")
	_event_audio_context = ""
	_audio_return_context = ""

func _exit_tree() -> void:
	_end_typing(false)
	_restore_event_audio()
